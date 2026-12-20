import Foundation

/// The backend's Premium in memory, with Laurel's rules: a claim must be a transaction the (mock) store signed, of
/// a product on sale, bought for the caller; the latest expiry stands, and Premium is judged at the read.
final class MockPremiumRepository: PremiumRepository {
    private var subscriptions: [String: PremiumState.Subscription] = [:]
    /// The members in the order they first subscribed; a place in it is a member number.
    private var members: [String] = []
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
        guard transaction.accountToken == AccountToken.token(for: userID) else {
            logger.warning(.premium, "Mock claim refused for \(userID): bought for another account")
            throw AppError.premium(.notYours)
        }
        if let standing = subscriptions[userID], standing.expiresAt > transaction.expires {
            return state(for: userID)
        }
        subscriptions[userID] = PremiumState.Subscription(source: .apple,
                                                          productId: transaction.productID,
                                                          expiresAt: transaction.expires,
                                                          trial: transaction.isTrial ? true : nil)
        if !members.contains(userID) { members.append(userID) }
        logger.info(.premium, "Mock claim of \(transaction.productID) recorded for \(userID)")
        return state(for: userID)
    }

    private func caller() throws -> String {
        guard let userID = identity.currentUserID else { throw AppError.sessionExpired }
        if startsLapsed, met.insert(userID).inserted {
            members.append(userID)
            subscriptions[userID] = PremiumState.Subscription(source: .apple,
                                                              productId: AppConfig.Premium.productIDs[0],
                                                              expiresAt: now().addingTimeInterval(-.day),
                                                              trial: true)
        }
        return userID
    }

    private func state(for userID: String) -> PremiumState {
        guard let subscription = subscriptions[userID] else { return .none }
        return PremiumState(premium: subscription.expiresAt > now(),
                            memberNumber: members.firstIndex(of: userID).map { $0 + 1 },
                            subscription: subscription)
    }
}
