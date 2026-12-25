import Foundation

/// What `SessionController` answers to a password reset's code and new password. `.resetWithoutSignIn`: the pool
/// took the new password (the code is spent, a second submit would be refused) and nobody was signed in, because the
/// sign-in after it failed and showed its own popup, or the form was gone by then; the form returns to sign-in with
/// the new password kept.
nonisolated enum PasswordResetOutcome: Hashable, Sendable {
    case signedIn
    case resetWithoutSignIn
    case failed
}
