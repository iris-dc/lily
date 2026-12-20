import Foundation

/// What the backend holds about the caller's Premium: the truth on every device and platform, whichever store sold
/// the subscription.
nonisolated struct PremiumState: Hashable, Codable, Sendable {
    /// Whether the account is Premium now; the backend judges it at the read.
    let premium: Bool
    /// The account's place among the members, given once and kept; absent until it first subscribed.
    let memberNumber: Int?
    /// The subscription on record, an ended one too; absent for an account that never had one.
    let subscription: Subscription?

    nonisolated struct Subscription: Hashable, Codable, Sendable {
        let source: PremiumSource
        let productId: String
        let expiresAt: Date
        /// Whether the period on record is a free trial; absent means it is paid.
        let trial: Bool?

        init(source: PremiumSource, productId: String, expiresAt: Date, trial: Bool? = nil) {
            self.source = source
            self.productId = productId
            self.expiresAt = expiresAt
            self.trial = trial
        }
    }

    init(premium: Bool, memberNumber: Int? = nil, subscription: Subscription?) {
        self.premium = premium
        self.memberNumber = memberNumber
        self.subscription = subscription
    }

    static let none = PremiumState(premium: false, subscription: nil)

    /// A subscription that ran out: what Home says once, gently.
    var lapsed: Subscription? { premium ? nil : subscription }
}

/// The store a subscription was bought in. One a newer backend names (another platform's) is kept by name.
nonisolated enum PremiumSource: WireNamedKind {
    case apple
    case unknown(String)

    static let known: [PremiumSource] = [.apple]

    private static let appleName = "apple"

    var wireName: String {
        switch self {
        case .apple: Self.appleName
        case .unknown(let name): name
        }
    }
}

/// The body of a claim: the transaction as the App Store signed it.
nonisolated struct PremiumClaim: Equatable, Codable, Sendable {
    let signedTransaction: String
}
