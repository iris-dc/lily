import Foundation
@testable import lily

/// Scripted backend side of Premium: answers `stateResult` and `claimResult` (after `claimFailures`, one a claim),
/// counts the reads and keeps the claims.
@MainActor
final class FakePremiumRepository: PremiumRepository, HoldsRequests {
    var stateResult: Result<PremiumState, AppError> = .success(.none)
    var claimResult: Result<PremiumState, AppError> = .success(.premium(until: PremiumSamples.later))
    var claimFailures: [AppError] = []
    /// What a claim of one transaction is answered whatever else is scripted, by the transaction as signed.
    var claimVerdicts: [String: AppError] = [:]
    let hold = RequestHold()
    private(set) var stateCount = 0
    private(set) var claims: [String] = []

    func state() async throws -> PremiumState {
        stateCount += 1
        try await hold.waitOrThrow()
        return try stateResult.get()
    }

    func claim(signedTransaction: String) async throws -> PremiumState {
        claims.append(signedTransaction)
        try await hold.waitOrThrow()
        if let verdict = claimVerdicts[signedTransaction] { throw verdict }
        if !claimFailures.isEmpty { throw claimFailures.removeFirst() }
        return try claimResult.get()
    }
}

/// Scripted store: sells what `purchaseResult` says, holds `held`, and sends by itself what a test yields.
@MainActor
final class FakePremiumPurchaser: PremiumPurchasing {
    var plansResult: Result<[PremiumPlan], AppError> = .success([PremiumSamples.yearly, PremiumSamples.monthly])
    var purchaseResult: Result<PremiumPurchaseOutcome, AppError> = .success(.cancelled)
    var restoreError: AppError?
    var held: [PremiumReceipt] = []
    private(set) var purchases: [(plan: PremiumPlan, token: UUID)] = []
    private(set) var finished: [UInt64] = []
    private(set) var restoreCount = 0
    private(set) var manageCount = 0
    private(set) var updatesCount = 0
    var manageError: AppError?
    private(set) var receiptsCount = 0
    private let stream = AsyncStream<PremiumReceipt>.makeStream()

    func plans() async throws -> [PremiumPlan] { try plansResult.get() }

    func purchase(_ plan: PremiumPlan, for token: UUID) async throws -> PremiumPurchaseOutcome {
        purchases.append((plan, token))
        return try purchaseResult.get()
    }

    func receipts() async -> [PremiumReceipt] {
        receiptsCount += 1
        return held
    }

    func updates() -> AsyncStream<PremiumReceipt> {
        updatesCount += 1
        return stream.stream
    }

    func finish(_ receipt: PremiumReceipt) async {
        finished.append(receipt.id)
    }

    func restore() async throws {
        restoreCount += 1
        if let restoreError { throw restoreError }
    }

    func manage() async throws {
        manageCount += 1
        if let manageError { throw manageError }
    }

    /// The store sends a purchase by itself (a renewal, an approval).
    func send(_ receipt: PremiumReceipt) {
        stream.continuation.yield(receipt)
    }
}

/// Counts the shell's asks.
@MainActor
final class SpyPremiumSettling: PremiumSettling {
    private(set) var settleCount = 0

    func settle() async {
        settleCount += 1
    }
}

enum PremiumSamples {
    static let now = Date(timeIntervalSince1970: 1_800_000_000)
    static let later = now.addingTimeInterval(30 * 24 * 3600)
    static let muchLater = now.addingTimeInterval(365 * 24 * 3600)
    static let yearlyID = AppConfig.Premium.productIDs[0]
    static let monthlyID = AppConfig.Premium.productIDs[1]

    static let yearly = PremiumPlan(id: yearlyID,
                                    price: Decimal(string: "99.99") ?? 0,
                                    displayPrice: "99,99 zł",
                                    monthlyDisplayPrice: "8,33 zł",
                                    period: PremiumPlan.Period(unit: .year, count: 1),
                                    trial: PremiumPlan.Period(unit: .week, count: 1))
    static let monthly = PremiumPlan(id: monthlyID,
                                     price: Decimal(string: "29.99") ?? 0,
                                     displayPrice: "29,99 zł",
                                     monthlyDisplayPrice: "29,99 zł",
                                     period: PremiumPlan.Period(unit: .month, count: 1),
                                     trial: nil)

    /// A purchase made for `userID`, as the store holds it.
    static func receipt(id: UInt64 = 1,
                        productID: String = monthlyID,
                        for userID: String? = TestFixtures.user.id,
                        expires: Date? = later) -> PremiumReceipt {
        PremiumReceipt(id: id,
                       productID: productID,
                       signedTransaction: "signed-\(id)",
                       expires: expires,
                       accountToken: userID.map(AccountToken.token(for:)))
    }
}

extension PremiumState {
    static func premium(until expires: Date,
                        productID: String = PremiumSamples.monthlyID,
                        memberNumber: Int? = nil) -> PremiumState {
        PremiumState(premium: true,
                     memberNumber: memberNumber,
                     subscription: Subscription(source: .apple, productId: productID, expiresAt: expires))
    }

    /// A subscription that ran out at `expires`; `trial` when what ran out was the free trial.
    static func lapsed(at expires: Date, trial: Bool = true) -> PremiumState {
        PremiumState(premium: false,
                     memberNumber: 7,
                     subscription: Subscription(source: .apple,
                                                productId: PremiumSamples.monthlyID,
                                                expiresAt: expires,
                                                trial: trial ? true : nil))
    }
}

/// Keeps the games a join was noted for.
@MainActor
final class SpyGameJoinNoting: GameJoinNoting {
    private(set) var games: [String] = []

    func noteJoinedGame(_ eventID: String) {
        games.append(eventID)
    }
}

/// A welcome offer a test raises and lowers.
@MainActor
final class StubWelcomeOffering: WelcomeOffering {
    var isDue = false
    private(set) var dropCount = 0

    func dropIfMember() {
        dropCount += 1
    }
}
