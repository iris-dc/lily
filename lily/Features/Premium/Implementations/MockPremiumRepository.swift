import Foundation

#if DEBUG
/// The backend's Premium in memory, with Laurel's rules: a claim must be a transaction the (mock) store signed, of
/// a product on sale; the latest expiry stands, and Premium is judged at the read. Whose a purchase is follows
/// the subscription's holder, as on the backend: a purchase under the caller's own token makes them its holder;
/// one that names no account is theirs only when they hold its subscription or it is the one on their record;
/// one under another account's token is that account's while it stands, and goes once, to whoever presents it
/// first, when that account or the subscription's holder was deleted. A transaction the store took back is
/// refused as one that does not stand, for its buyer and its holder too, and binds nobody; to anybody else it
/// stays another account's, which says nothing of the refund.
final class MockPremiumRepository: PremiumRepository {
    /// What stands on an account's record, with the transaction that put it there.
    private struct Record {
        let subscription: PremiumState.Subscription
        let subscriptionID: String
        let transactionID: UInt64
    }

    private var records: [String: Record] = [:]
    /// The members in the order they first subscribed; a place in it is a member number.
    private var members: [String] = []
    /// Who holds each subscription, by its id.
    private var holders: [String: String] = [:]
    /// The accounts that were deleted: what they bought and held goes to whoever presents it first.
    private var deletedAccounts: Set<String> = []
    /// The transactions the store took back.
    private var takenBack: Set<UInt64> = []
    private let identity: any IdentityProvider
    private let logger: any Logging
    private let now: () -> Date

    /// A caller met for the first time had a free trial that ended yesterday (`-mock-premium lapsed`).
    private let startsLapsed: Bool
    private var met: Set<String> = []

    init(identity: any IdentityProvider,
         logger: any Logging,
         startsLapsed: Bool = false,
         now: @escaping () -> Date = { .now }) {
        self.identity = identity
        self.logger = logger
        self.startsLapsed = startsLapsed
        self.now = now
    }

    func state() async throws -> PremiumState {
        state(for: try caller())
    }

    func claim(signedTransaction: String) async throws -> PremiumState {
        let userID = try caller()
        guard let transaction = MockPremiumTransaction(signed: signedTransaction),
              AppConfig.Premium.productIDs.contains(transaction.productID) else {
            logger.warning(.premium, "Mock claim refused for \(userID): not a purchase of ours")
            throw AppError.premium(.notVerified)
        }
        guard isTheirs(transaction, userID) else {
            logger.warning(.premium, "Mock claim refused for \(userID): bought for another account")
            throw AppError.premium(.notYours)
        }
        guard !takenBack.contains(transaction.id) else {
            logger.warning(.premium, "Mock claim refused for \(userID): the store took the purchase back")
            throw AppError.premium(.notVerified)
        }
        holders[transaction.subscriptionID] = userID
        if let standing = records[userID], standing.subscription.expiresAt > transaction.expires {
            return state(for: userID)
        }
        let subscription = PremiumState.Subscription(source: .apple,
                                                     productId: transaction.productID,
                                                     expiresAt: transaction.expires,
                                                     trial: transaction.isTrial ? true : nil)
        records[userID] = Record(subscription: subscription,
                                 subscriptionID: transaction.subscriptionID,
                                 transactionID: transaction.id)
        if !members.contains(userID) { members.append(userID) }
        logger.info(.premium, "Mock claim of \(transaction.productID) recorded for \(userID)")
        return state(for: userID)
    }

    /// The account was deleted, as its own deletion would leave it: its record goes, and what it bought or held
    /// is free for a successor.
    func noteDeleted(userID: String) {
        deletedAccounts.insert(userID)
        records[userID] = nil
        logger.info(.premium, "Mock premium of deleted account \(userID) is free for a successor")
    }

    /// The store took a transaction back (a refund): a record it put there ends, and the transaction posted
    /// again is refused.
    func takeBack(transactionID: UInt64) {
        takenBack.insert(transactionID)
        for (userID, record) in records where record.transactionID == transactionID {
            records[userID] = nil
        }
        logger.info(.premium, "Mock store took purchase \(transactionID) back")
    }

    /// Laurel's three proofs, and nothing else: the token names the caller; no token, and the subscription is the
    /// caller's by its holder or by their own record; or the account it was bought or held for is gone and nobody
    /// took it since.
    private func isTheirs(_ transaction: MockPremiumTransaction, _ userID: String) -> Bool {
        let holder = holders[transaction.subscriptionID]
        let holderIsGone = holder.map(deletedAccounts.contains) ?? false
        guard let token = transaction.accountToken else {
            return holder == userID || records[userID]?.subscriptionID == transaction.subscriptionID || holderIsGone
        }
        if token == AccountToken.token(for: userID) { return true }
        let buyerIsGone = deletedAccounts.contains { AccountToken.token(for: $0) == token }
        guard buyerIsGone || holderIsGone else { return false }
        // One successor: whoever holds it now keeps it, and the first to present it where its holder is gone.
        return holder == nil || holderIsGone || holder == userID
    }

    private func caller() throws -> String {
        guard let userID = identity.currentUserID else { throw AppError.sessionExpired }
        if startsLapsed, met.insert(userID).inserted {
            members.append(userID)
            let subscription = PremiumState.Subscription(source: .apple,
                                                         productId: AppConfig.Premium.productIDs[0],
                                                         expiresAt: now().addingTimeInterval(-.day),
                                                         trial: true)
            records[userID] = Record(subscription: subscription, subscriptionID: "mock-subscription-lapsed", transactionID: 0)
        }
        return userID
    }

    private func state(for userID: String) -> PremiumState {
        guard let record = records[userID] else { return .none }
        return PremiumState(premium: record.subscription.expiresAt > now(),
                            memberNumber: members.firstIndex(of: userID).map { $0 + 1 },
                            subscription: record.subscription)
    }
}
#endif
