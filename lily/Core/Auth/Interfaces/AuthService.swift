import Foundation

/// Authentication boundary. Shaped after Amplify.Auth, so `CognitoAuthService` and `MockAuthService` are interchangeable.
protocol AuthService {
    /// Returns the current session if credentials are still valid, `nil` if nobody is signed in.
    func restoreSession() async throws -> AuthSession?
    /// Throws `AppError.emailNotConfirmed` for an account whose email was never confirmed, so the form can offer the code step.
    /// For an account whose earlier sessions are still to be ended after a reset, it ends them on the way.
    func signIn(with provider: AuthProvider) async throws -> AuthSession
    /// Throws `AppError.emailTaken` for an address that has an account, confirmed or not.
    func signUp(email: String, password: String) async throws -> SignUpOutcome
    /// Throws `AppError.recovery(.alreadyConfirmed)` for an account whose address is confirmed already.
    func confirmSignUp(email: String, code: String) async throws
    /// Mails a new code to an account that never confirmed its address; throws `AppError.recovery(.alreadyConfirmed)`
    /// for one that did.
    func resendConfirmationCode(email: String) async throws
    /// Asks for a password reset code by mail. An address without an account, or without a confirmed one, is
    /// answered as sent, like one that has; a limit and an account in a state the pool does not reset are still
    /// refused as themselves.
    func resetPassword(email: String) async throws
    /// Sets the new password with the mailed code and tries to end the sessions the account had; an ending that
    /// did not land stays owed and is tried again at the account's next sign-in and at the user's own sign-out of
    /// it, never at a launch. A reset whose outcome is unknown (no answer, a spent code, a limit, a failure that
    /// cannot be read) owes it too: the pool may have taken the password. Nobody is signed in by it. Throws
    /// `AppError.invalidConfirmationCode`, `.recovery(.codeExpired)` or `.recovery(.passwordNotAccepted)` for
    /// what the user can put right.
    func confirmResetPassword(email: String, code: String, newPassword: String) async throws
    /// Ends the session at the pool. `ending` says why, and whose session it was: the caller's stored session
    /// is gone by now, and what the account still owes of a password reset is settled by it.
    func signOut(_ ending: SessionEnding) async throws
}
