import Foundation

/// The backend's side of Premium: the state it keeps per account, and the claim that hands it a purchase.
protocol PremiumRepository {
    func state() async throws -> PremiumState
    /// Hands over a transaction the App Store signed; the backend verifies it, records it for the caller and
    /// answers the state. The same transaction again answers the same.
    func claim(signedTransaction: String) async throws -> PremiumState
}
