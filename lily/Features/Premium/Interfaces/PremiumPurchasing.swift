import Foundation

/// The store's side of Premium: what it sells, the purchase itself, and what the signed-in store account holds.
protocol PremiumPurchasing {
    /// The plans on sale, in the order `AppConfig.Premium.productIDs` names them; none where the store has none.
    func plans() async throws -> [PremiumPlan]
    /// Buys `plan` for the account `token` names; the store's own sheet asks the caller.
    func purchase(_ plan: PremiumPlan, for token: UUID) async throws -> PremiumPurchaseOutcome
    /// The subscriptions the store account holds now, whoever they were bought for.
    func receipts() async -> [PremiumReceipt]
    /// Purchases that arrive by themselves: a renewal, an approval that was waited for, one made on another device.
    func updates() -> AsyncStream<PremiumReceipt>
    /// Tells the store the purchase was delivered; one never finished is offered again among `updates()`.
    func finish(_ receipt: PremiumReceipt) async
    /// Asks the store account for its purchases again ("Restore purchases"); the store may ask the caller to sign in.
    func restore() async throws
    /// Raises the store's own page where a subscription is changed or cancelled.
    func manage() async throws
}
