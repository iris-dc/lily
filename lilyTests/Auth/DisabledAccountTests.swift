import Amplify
import Foundation
import Testing
@testable import lily

/// An account the pool holds switched off (suspended, or being deleted) is told so where it tries to come back
/// in, with the address a suspension is appealed at: without a session the contact form is out of reach.
@MainActor
struct DisabledAccountTests {
    /// The pool's refusal is "not authorized" for both; only its words tell a switched-off account from a wrong
    /// password. What the pool really says is not proven here, only what the app makes of it.
    @Test func thePoolsWordsTellASwitchedOffAccountFromAWrongPassword() {
        #expect(CognitoClientError(amplify: AuthError.notAuthorized("User is disabled.", "", nil)) == .userDisabled)
        #expect(CognitoClientError(amplify: AuthError.notAuthorized("Incorrect username or password.", "", nil))
            == .notAuthorized)
        #expect(CognitoClientError(amplify: AuthError.notAuthorized("", "", nil)) == .notAuthorized)
        #expect(AppConfig.Cognito.disabledAccountMark == "User is disabled")
    }

    @Test func aSwitchedOffAccountIsRefusedAsItselfAtASignInAndAReset() {
        #expect(CognitoClientError.userDisabled.appError == .recovery(.accountDisabled))
        #expect(CognitoClientError.userDisabled.passwordResetError == .recovery(.accountDisabled))
        #expect(CognitoClientError.userDisabled.confirmResetError == .recovery(.accountDisabled))
        #expect(!CognitoClientError.userDisabled.provesNoPasswordWasSet, "it depends on the account, not on what was typed")
    }

    /// The copy holds for a suspension and for a deletion under way, and the address is the config's one.
    @Test func theMessageNamesTheSupportAddressAndClaimsNeitherCause() {
        let message = ErrorMessageMapper.message(for: .recovery(.accountDisabled))

        #expect(message.title == "This account can't sign in")
        #expect(message.body
            == "It was suspended or is being deleted. To appeal a suspension, write to \(AppConfig.Moderation.supportEmail).")
        #expect(message != ErrorMessageMapper.message(for: .accountSuspended))
        #expect(message != ErrorMessageMapper.message(for: .invalidCredentials))
    }

    /// A refusal the form expects: shown once in the shared popup, logged at warning, nobody signed in.
    @Test func aRefusedSignInShowsThePopupOnceAndLogsAWarning() async {
        let harness = SessionHarness()
        harness.auth.signInResult = .failure(.recovery(.accountDisabled))

        let signedIn = await harness.controller.signIn(with: .email(TestFixtures.credentials))

        #expect(!signedIn && harness.controller.state == .signedOut)
        #expect(harness.errorCenter.current?.error == .recovery(.accountDisabled))
        #expect(harness.logger.count(in: .auth, at: .warning, mentioning: "Sign-in", "refused", "accountDisabled") == 1)
        #expect(harness.logger.count(in: .auth, at: .error, mentioning: "Sign-in") == 0)
        #expect(!harness.logger.entries.contains { $0.message.contains(TestFixtures.credentials.email) }, "no email in the log")
    }

    /// The mock pool's documented address is refused as the pool refuses a switched-off account: whatever the
    /// password and its case, at a sign-in and at a reset, and it holds its address against a sign-up.
    @Test func theMocksSwitchedOffAddressIsRefusedWhateverThePassword() async {
        let store = InMemorySessionStore()
        let service = MockAuthService(delay: .zero, store: store)
        let address = AppConfig.Auth.mockDisabledEmail

        for password in ["any-password", "another-one"] {
            await #expect(throws: AppError.recovery(.accountDisabled)) {
                try await service.signIn(with: .email(EmailCredentials(email: address.uppercased(), password: password)))
            }
        }
        await #expect(throws: AppError.recovery(.accountDisabled)) { try await service.resetPassword(email: address) }
        await #expect(throws: AppError.emailTaken) { try await service.signUp(email: address, password: "long-enough") }
        #expect(store.stored == nil, "nobody is signed in")
    }

    @Test func aRefusedResetRequestShowsTheSamePopup() async {
        let harness = SessionHarness()
        harness.auth.resetError = .recovery(.accountDisabled)

        let asked = await harness.controller.requestPasswordReset(email: TestFixtures.credentials.email)

        #expect(!asked)
        #expect(harness.errorCenter.current?.error == .recovery(.accountDisabled))
        #expect(harness.logger.count(in: .auth, at: .warning, mentioning: "Password reset request", "refused") == 1)
    }
}
