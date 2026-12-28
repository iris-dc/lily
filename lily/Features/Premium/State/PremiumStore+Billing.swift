import Foundation

/// What the delete-account flow reads of the caller's subscription.
extension PremiumStore: SubscriptionBillingReading {
    var billing: SubscriptionBilling {
        if isPremium || holdsPurchase == true { return .subscribed }
        return isKnown ? .none : .unknown
    }

    /// The device is asked first: it answers at once and without a connection, so a purchase whose claim never
    /// landed still counts. The backend is asked only where nobody has read the caller's state in this session.
    func readBilling() async {
        guard let userID = identity.currentUserID else { return }
        let token = AccountToken.token(for: userID)
        let held = await purchaser.receipts().contains { $0.accountToken == token }
        guard identity.isStillCaller(userID, orDrop: "Purchases held on the device", logger: logger) else { return }
        holdsPurchase = held
        guard !isKnown else { return }
        do {
            try await load()
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.warning(.premium, "Premium of \(userID) not read before the account's deletion: \(error)")
        }
    }
}
