import Foundation

/// A purchase as the store holds it: the signed transaction the backend verifies, and what the app reads off it
/// without trusting it.
nonisolated struct PremiumReceipt: Equatable, Sendable {
    /// The store's transaction id.
    let id: UInt64
    let productID: String
    /// The transaction as the App Store signed it; the backend's to verify, never logged.
    let signedTransaction: String
    let expires: Date?
    /// The account the purchase was made for (`AccountToken`); `nil` on one made outside the app.
    let accountToken: UUID?
}

/// How a purchase ended.
nonisolated enum PremiumPurchaseOutcome: Equatable, Sendable {
    case bought(PremiumReceipt)
    /// The store took the request and waits for someone else (a parent's approval, the bank); it arrives later
    /// among the store's updates.
    case pending
    /// The caller closed the store's sheet.
    case cancelled
}
