import Foundation
import Observation

/// The caller's Premium: what the backend last answered, the purchase, and the way a purchase the store holds
/// reaches the backend. The backend's answer is the truth, on every device and whichever store sold the
/// subscription; the store on this device is only where a purchase is made and found again. A purchase is made
/// under the caller's `AccountToken`, and only one that carries it is ever claimed, so the store account's
/// subscription never follows another iskra account that signs in on the same phone. A purchase is finished with
/// the store once the backend took it or refused it for good; one whose claim was lost stays open, and the store
/// offers it again (`listen()`, `settle()`).
@Observable
final class PremiumStore: PremiumSettling, SessionObserver {
    /// What the backend last answered for the caller; `nil` until it was asked.
    private(set) var state: PremiumState?
    /// Whether the caller bought, or restored a purchase, in this session: a member by their own tap just now,
    /// not one the backend already knew. Set ahead of the claim, so it stands when the state turns, and for a
    /// purchase left waiting for someone's approval, which is the caller's own when it lands.
    private(set) var boughtHere = false

    private let repository: any PremiumRepository
    private let purchaser: any PremiumPurchasing
    private let identity: any IdentityProvider
    private let logger: any Logging
    private let sleep: Sleep
    private let now: () -> Date
    /// The purchases the backend refused for good in this launch; asking again would earn the same answer.
    @ObservationIgnored private var refused: Set<UInt64> = []
    /// The purchases whose claim is out, and the ones the backend took in this session: neither is handed over
    /// again by itself. A purchase the backend took without adopting it (an older one beside a running record)
    /// would otherwise be claimed at every run.
    @ObservationIgnored private var claiming: Set<UInt64> = []
    @ObservationIgnored private var claimed: Set<UInt64> = []
    @ObservationIgnored private var listening: Task<Void, Never>?

    init(repository: any PremiumRepository,
         purchaser: any PremiumPurchasing,
         identity: any IdentityProvider,
         logger: any Logging,
         sleep: @escaping Sleep = systemSleep,
         now: @escaping () -> Date = { .now }) {
        self.repository = repository
        self.purchaser = purchaser
        self.identity = identity
        self.logger = logger
        self.sleep = sleep
        self.now = now
    }

    deinit {
        listening?.cancel()
    }

    var isPremium: Bool { state?.premium ?? false }

    /// Whether the backend has answered for the caller at all. Until it has, nobody is drawn as "no member": a
    /// member whose state was not read yet would be offered what they have.
    var isKnown: Bool { state != nil }

    /// The store's own page where the subscription is changed or cancelled.
    func manage() async throws {
        try await purchaser.manage()
    }

    /// Reads the caller's state from the backend. A guest has none.
    func load() async throws {
        guard let userID = identity.currentUserID else { return }
        let answer = try await repository.state()
        apply(answer, for: userID)
    }

    /// The plans on sale, the first to lead with.
    func plans() async throws -> [PremiumPlan] {
        try await purchaser.plans()
    }

    /// Buys `plan` for the caller and hands the purchase to the backend. A purchase that went through and could not
    /// be handed over is `.premium(.activationFailed)`: it is paid, stays open with the store and is claimed later.
    func buy(_ plan: PremiumPlan) async throws -> PremiumPurchaseOutcome {
        guard let userID = identity.currentUserID else { throw AppError.sessionExpired }
        let outcome = try await purchaser.purchase(plan, for: AccountToken.token(for: userID))
        guard case .bought(let receipt) = outcome else {
            // A purchase waiting for someone's approval is the caller's own: when it lands, it was made here.
            if outcome == .pending { boughtHere = true }
            logger.info(.premium, "Purchase of \(plan.id) by \(userID) ended \(outcome == .pending ? "pending" : "cancelled")")
            return outcome
        }
        try await claimAsked(receipt, for: userID)
        return outcome
    }

    /// "Restore purchases": the store account is asked for its purchases again, and what it holds for the caller
    /// is claimed, a purchase refused earlier in this launch included: the caller asked, and is owed the answer.
    func restore() async throws {
        guard let userID = identity.currentUserID else { return }
        try await purchaser.restore()
        refused = []
        for receipt in await heldReceipts(for: userID) {
            try await claimAsked(receipt, for: userID)
        }
        logger.info(.premium, "Purchases restored for \(userID); premium \(isPremium)")
    }

    /// Reads the caller's state once a session, so the app knows who is a member before anyone opens a Premium
    /// screen, then hands the backend what the store holds for the caller and the backend does not reflect yet:
    /// a purchase whose claim was lost, a renewal that arrived while the app was closed. A record whose
    /// subscription has run out is stale: a renewal the device holds is claimed, whose answer is the state, and
    /// with nothing to claim the record is read again. Nobody asked, so a failure is logged and the next run
    /// tries again.
    func settle() async {
        guard let userID = identity.currentUserID else { return }
        do {
            if state == nil { try await load() }
            let owed = await heldReceipts(for: userID).filter(isOwed)
            // A record that ran out beside a renewal the device holds: the claim's answer is the state, and
            // reading first would say "no member" for the length of the claim.
            if hasRunOut, owed.isEmpty { try await load() }
            for receipt in owed where isOwed(receipt) {
                try await claim(receipt, for: userID)
            }
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.warning(.premium, "Premium of \(userID) not settled: \(error)")
        }
    }

    /// Takes what the store sends by itself, for the app's lifetime; started once.
    func listen() {
        guard listening == nil else { return }
        listening = Task { [weak self, purchaser] in
            for await receipt in purchaser.updates() {
                await self?.take(receipt)
            }
        }
    }

    func sessionDidEnd() {
        state = nil
        boughtHere = false
        refused = []
        claimed = []
    }

    private func take(_ receipt: PremiumReceipt) async {
        guard let userID = identity.currentUserID, receipt.accountToken == AccountToken.token(for: userID),
              !refused.contains(receipt.id) else {
            logger.info(.premium, "Purchase \(receipt.id) from the store is not the caller's to claim; left open")
            return
        }
        guard !claiming.contains(receipt.id) else { return }
        do {
            try await claim(receipt, for: userID)
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.warning(.premium, "Purchase \(receipt.id) from the store not claimed: \(error)")
        }
    }

    /// A member on record whose subscription ended by the record's own date: the record is stale.
    private var hasRunOut: Bool {
        guard let state, state.premium, let subscription = state.subscription else { return false }
        return subscription.expiresAt <= now()
    }

    /// Whether a purchase the device holds is still owed to the backend by itself: the record does not run as
    /// long, no claim of it is out, and the backend did not already take it in this session.
    private func isOwed(_ receipt: PremiumReceipt) -> Bool {
        !reflects(receipt) && !claiming.contains(receipt.id) && !claimed.contains(receipt.id)
    }

    /// A claim the caller asked for and waits on. A refusal for good is told as it is. An answer that never came
    /// may hide a claim that landed (the backend commits before it answers), so the record is read once: when it
    /// runs as long as the purchase, the claim went through. Anything else leaves a purchase that is paid and not
    /// active yet, which is what the caller is told.
    private func claimAsked(_ receipt: PremiumReceipt, for userID: String) async throws {
        boughtHere = true
        do {
            try await claim(receipt, for: userID)
        } catch let error as AppError where Self.isVerdict(error) {
            throw error
        } catch {
            guard !AppError.isCancellation(error) else { throw error }
            try? await load()
            guard reflects(receipt) else { throw AppError.premium(.activationFailed) }
            await purchaser.finish(receipt)
            claimed.insert(receipt.id)
            logger.info(.premium, "Purchase \(receipt.id) is on record for \(userID) though its claim got no answer")
        }
    }

    /// The backend takes the purchase, or refuses it for good: either way the store is told it is done with. A
    /// claim that lost a race on the backend is made once more.
    private func claim(_ receipt: PremiumReceipt, for userID: String) async throws {
        claiming.insert(receipt.id)
        defer { claiming.remove(receipt.id) }
        do {
            let answer = try await LostRace.attemptTwice(delay: AppConfig.API.tryAgainDelay,
                                                         sleep: sleep,
                                                         logger: logger,
                                                         category: .premium,
                                                         retrying: "Claim of purchase \(receipt.id)") {
                try await repository.claim(signedTransaction: receipt.signedTransaction)
            }
            await purchaser.finish(receipt)
            claimed.insert(receipt.id)
            logger.info(.premium,
                        "Purchase \(receipt.id) of \(receipt.productID) claimed for \(userID); premium \(answer.premium)")
            apply(answer, for: userID)
        } catch let error as AppError where Self.isVerdict(error) {
            refused.insert(receipt.id)
            await purchaser.finish(receipt)
            logger.warning(.premium, "Purchase \(receipt.id) of \(receipt.productID) refused for \(userID): \(error)")
            throw error
        } catch {
            if !AppError.isCancellation(error) {
                logger.error(.premium, "Purchase \(receipt.id) of \(receipt.productID) not claimed for \(userID): \(error)")
            }
            throw error
        }
    }

    private func apply(_ answer: PremiumState, for userID: String) {
        guard identity.isStillCaller(userID, orDrop: "Premium state", logger: logger) else { return }
        state = answer
    }

    /// The store account's subscriptions that were bought for this caller and not refused in this launch.
    private func heldReceipts(for userID: String) async -> [PremiumReceipt] {
        let token = AccountToken.token(for: userID)
        return await purchaser.receipts().filter { $0.accountToken == token && !refused.contains($0.id) }
    }

    /// Whether the backend's record already runs as long as `receipt` says, to the second: the backend keeps
    /// whole seconds, and a store's date may carry more.
    private func reflects(_ receipt: PremiumReceipt) -> Bool {
        guard let subscription = state?.subscription, let expires = receipt.expires else { return false }
        return subscription.expiresAt.timeIntervalSince(expires) > -1
    }

    /// A refusal that the same purchase would earn again.
    private static func isVerdict(_ error: AppError) -> Bool {
        error == .premium(.notVerified) || error == .premium(.notYours)
    }
}
