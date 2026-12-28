import Foundation

/// The signed-in Cognito user: `sub` is the id the backend reads from the token. The pool's own user name is
/// its handle and is not read: no name is ever made from it.
nonisolated struct CognitoUser: Hashable, Sendable {
    let sub: String
}

nonisolated enum CognitoSignInStep: Hashable, Sendable {
    case done
    /// The account exists but its email was never confirmed.
    case confirmationRequired
    /// A challenge the app does not handle (MFA, a new password, ...), named for the log.
    case otherStep(String)
}

nonisolated enum CognitoSignUpStep: Hashable, Sendable {
    case done
    case confirmationRequired
}

/// What can go wrong at the pool, without Amplify's types, so the service and its tests never import them.
nonisolated enum CognitoClientError: Error, Hashable, Sendable {
    case notAuthorized
    /// The pool holds the account switched off and refuses it whatever the password: an operator suspended it,
    /// or its deletion is under way.
    case userDisabled
    case userNotFound
    case userNotConfirmed
    case usernameExists
    case invalidPassword
    case codeMismatch
    case codeExpired
    case limitExceeded
    /// The pool refused a value of the request. What it means depends on the call: a resend is answered so for an
    /// account that is confirmed already, a reset for one with no confirmed address to mail.
    case invalidParameter
    case network
    case sessionExpired
    case other(String)
}

/// The thin, mockable surface over Amplify that `CognitoAuthService` needs. Token refresh stays inside the implementation.
protocol CognitoClient {
    func isSignedIn() async throws -> Bool
    /// The current access token, refreshed if needed; `nil` when nobody is signed in.
    func accessToken() async throws -> String?
    /// An access token refreshed at the pool now, whatever the current one's expiry; `nil` when nobody is signed in.
    func freshAccessToken() async throws -> String?
    func currentUser() async throws -> CognitoUser
    /// The signed-in user's verified email attribute, when the pool has one.
    func fetchEmail() async throws -> String?
    func signIn(username: String, password: String) async throws -> CognitoSignInStep
    /// `languageCode` is the app's language, sent as client metadata so the pool mails the code in it.
    func signUp(email: String, password: String, languageCode: String) async throws -> CognitoSignUpStep
    func confirmSignUp(email: String, code: String) async throws
    func resendCode(email: String, languageCode: String) async throws
    /// Starts the pool's forgot-password, which mails a code to a confirmed address; `languageCode` as for a sign-up.
    func resetPassword(email: String, languageCode: String) async throws
    /// Sets `newPassword` with the code the reset mailed; from then on no earlier password signs in.
    func confirmResetPassword(email: String, code: String, newPassword: String) async throws
    func signOut() async throws
    /// Ends every session of the signed-in user at the pool, this device's with them; throws unless the pool did.
    func signOutEverywhere() async throws
}
