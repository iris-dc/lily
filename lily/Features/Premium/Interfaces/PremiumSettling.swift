import Foundation

/// What the shell asks of Premium on every run: the caller's state is read once a session, and purchases the
/// store holds for them reach the backend.
protocol PremiumSettling {
    func settle() async
}
