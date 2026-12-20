import Foundation

/// What the mock store "signs" and the mock backend reads back: the facts a real signed transaction carries, as
/// JSON, so the mock backend can refuse what Laurel refuses.
nonisolated struct MockPremiumTransaction: Equatable, Codable, Sendable {
    let productID: String
    let accountToken: UUID
    let expires: Date
    /// Whether the period bought is the plan's free trial.
    let isTrial: Bool

    var signed: String {
        guard let data = try? JSONEncoder().encode(self) else { return "" }
        return String(bytes: data, encoding: .utf8) ?? ""
    }

    init(productID: String, accountToken: UUID, expires: Date, isTrial: Bool = false) {
        self.productID = productID
        self.accountToken = accountToken
        self.expires = expires
        self.isTrial = isTrial
    }

    /// `nil` for text the mock store never signed.
    init?(signed: String) {
        guard let transaction = try? JSONDecoder().decode(Self.self, from: Data(signed.utf8)) else { return nil }
        self = transaction
    }
}
