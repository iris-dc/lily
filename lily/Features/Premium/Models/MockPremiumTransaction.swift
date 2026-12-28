import Foundation

#if DEBUG
/// What the mock store "signs" and the mock backend reads back: the facts a real signed transaction carries, as
/// JSON, so the mock backend can refuse what Laurel refuses.
nonisolated struct MockPremiumTransaction: Equatable, Codable, Sendable {
    let productID: String
    /// The account the purchase was made for; `nil` on one made on the store's own pages, which names none.
    let accountToken: UUID?
    let expires: Date
    /// Whether the period bought is the plan's free trial.
    let isTrial: Bool
    /// The store's id of this transaction: what a refund names.
    let id: UInt64
    /// The subscription the transaction is a period of (Apple's `originalTransactionId`): a renewal carries the
    /// one of its first purchase.
    let subscriptionID: String

    var signed: String {
        guard let data = try? JSONEncoder().encode(self) else { return "" }
        return String(bytes: data, encoding: .utf8) ?? ""
    }

    /// A transaction that names no subscription is the first period of one of its own.
    init(productID: String,
         accountToken: UUID?,
         expires: Date,
         isTrial: Bool = false,
         id: UInt64 = 0,
         subscriptionID: String? = nil) {
        self.productID = productID
        self.accountToken = accountToken
        self.expires = expires
        self.isTrial = isTrial
        self.id = id
        self.subscriptionID = subscriptionID ?? "mock-subscription-\(id)"
    }

    /// `nil` for text the mock store never signed.
    init?(signed: String) {
        guard let transaction = try? JSONDecoder().decode(Self.self, from: Data(signed.utf8)) else { return nil }
        self = transaction
    }
}
#endif
