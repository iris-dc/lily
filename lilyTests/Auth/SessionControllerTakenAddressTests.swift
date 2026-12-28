import Foundation
import Testing
@testable import lily

/// A sign-up for an address that has an account already, confirmed or not (the app is not told which): one popup,
/// the form back on sign-in, and nothing mailed, confirmed or signed in on the way.
@MainActor
struct SessionControllerTakenAddressTests {
    private let email = TestFixtures.credentials.email
    private let typedPassword = TestFixtures.credentials.password

    private func takenHarness() -> SessionHarness {
        let harness = SessionHarness()
        harness.auth.signUpError = .emailTaken
        return harness
    }

    @Test func aSignUpForATakenAddressSaysSoOnceAndSendsTheFormBackToSignIn() async {
        let harness = takenHarness()

        let result = await harness.controller.signUp(email: email, password: typedPassword)

        #expect(result == .accountExists)
        #expect(harness.errorCenter.current?.error == .emailTaken)
        #expect(harness.controller.state == .signedOut && harness.controller.authenticatingProvider == nil)
    }

    /// The mailbox's owner is mailed nothing and nothing is confirmed, reset or signed in for the address: whoever
    /// made the account, the way into it is its password or that password's reset.
    @Test func aSignUpForATakenAddressAsksThePoolForNothingElse() async {
        let harness = takenHarness()

        await harness.controller.signUp(email: email, password: typedPassword)

        #expect(harness.auth.resendEmails.isEmpty && harness.auth.confirmations.isEmpty)
        #expect(harness.auth.resetEmails.isEmpty && harness.auth.resetConfirmations.isEmpty)
        #expect(harness.auth.signInProviders.isEmpty)
    }

    /// A refusal the form expects: one line at warning, none at error, and neither the address nor the password in it.
    @Test func theRefusalIsLoggedOnceAtWarningWithNoAddress() async {
        let harness = takenHarness()

        await harness.controller.signUp(email: email, password: typedPassword)

        #expect(harness.logger.count(in: .auth, at: .warning, mentioning: "Sign-up refused") == 1)
        #expect(harness.logger.count(in: .auth, at: .error, mentioning: "Sign-up") == 0)
        #expect(!harness.logger.entries.contains { $0.message.contains(email) || $0.message.contains(typedPassword) })
    }

    /// The pool answers although the form is gone: no popup comes up and the form is sent nowhere.
    @Test func aTakenAddressAnsweredAfterItsFormWasDismissedSaysNothing() async {
        let harness = takenHarness()
        harness.auth.holdsRequests = true

        let asking = Task { await harness.controller.signUp(email: email, password: typedPassword) }
        await settle(until: { harness.auth.isHolding })
        asking.cancel()
        harness.auth.releaseRequests()
        await harness.theRequestsEnd()

        #expect(await asking.value == .failed)
        #expect(harness.errorCenter.current == nil)
        #expect(harness.logger.count(in: .auth, at: .warning, mentioning: "Sign-up refused") == 0)
    }

    /// Every other refusal of a sign-up is reported as it was.
    @Test func anyOtherSignUpRefusalIsShownAsItself() async {
        let harness = SessionHarness()
        harness.auth.signUpError = .tooManyAttempts

        #expect(await harness.controller.signUp(email: email, password: typedPassword) == .failed)

        #expect(harness.auth.resendEmails.isEmpty)
        #expect(harness.errorCenter.current?.error == .tooManyAttempts)
    }

    // MARK: The user's own sign-up, whose answer the form never heard

    /// What the pool says to the repeat of a sign-up that made the account: taken, and the sign-in with the
    /// password typed finds it unconfirmed.
    private func thePoolHasTheAccountUnconfirmed(_ harness: SessionHarness) {
        harness.auth.signUpError = .emailTaken
        harness.auth.signInResult = .failure(.emailNotConfirmed)
    }

    /// The sign-up's answer came after the form was released at the deadline: the account is the user's own, so
    /// the repeat leads to its code step with no word of an address in use.
    @Test func aSignUpRepeatedAfterItsAnswerCameUnheardLeadsToItsCodeStep() async {
        let harness = SessionHarness()
        harness.auth.signUpOutcome = .confirmationRequired
        harness.auth.holdsRequests = true
        let controller = harness.controller, email = email, password = typedPassword
        let first = Task { await controller.signUp(email: email, password: password) }
        await settle(until: { harness.auth.isHolding && !harness.deadline.held.isEmpty })
        await harness.passTheDeadline()
        #expect(await first.value == .failed)
        harness.errorCenter.dismiss()
        harness.auth.releaseRequests()
        await harness.theRequestsEnd()
        thePoolHasTheAccountUnconfirmed(harness)

        let repeated = await harness.controller.signUp(email: email.uppercased(), password: typedPassword)

        #expect(repeated == .confirmationRequired)
        #expect(harness.errorCenter.current == nil, "no popup about an address in use")
        #expect(harness.auth.signInProviders == [.email(EmailCredentials(email: email.uppercased(), password: typedPassword))])
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "signed up here unheard") == 1)
    }

    /// A sign-up lost on its way may have made the account all the same: its repeat is treated as the user's own.
    @Test func aSignUpRepeatedAfterItWasLostOnItsWayLeadsToItsCodeStep() async {
        let harness = SessionHarness()
        harness.auth.signUpError = .network
        #expect(await harness.controller.signUp(email: email, password: typedPassword) == .failed)
        harness.errorCenter.dismiss()
        thePoolHasTheAccountUnconfirmed(harness)

        #expect(await harness.controller.signUp(email: email, password: typedPassword) == .confirmationRequired)
        #expect(harness.errorCenter.current == nil)
    }

    /// The password typed at the repeat is the only thing tried: a different one is only wrong.
    @Test func theRepeatWithAnotherPasswordIsToldItsDetailsAreWrong() async {
        let harness = SessionHarness()
        harness.auth.signUpError = .network
        await harness.controller.signUp(email: email, password: typedPassword)
        harness.auth.signUpError = .emailTaken
        harness.auth.signInResult = .failure(.invalidCredentials)

        #expect(await harness.controller.signUp(email: email, password: "another-password") == .failed)
        #expect(harness.errorCenter.current?.error == .invalidCredentials)
    }

    /// Only the address just tried is the user's own: any other taken address is the one popup it always was.
    @Test func anotherTakenAddressIsStillOnePopupAfterAnUnheardSignUp() async {
        let harness = SessionHarness()
        harness.auth.signUpError = .network
        await harness.controller.signUp(email: email, password: typedPassword)
        harness.errorCenter.dismiss()
        harness.auth.signUpError = .emailTaken

        #expect(await harness.controller.signUp(email: "someone.else@example.com", password: typedPassword) == .accountExists)
        #expect(harness.errorCenter.current?.error == .emailTaken && harness.auth.signInProviders.isEmpty)
    }

    /// A sign-up the form heard is not remembered: the code step it led to is where the account is finished.
    @Test func aSignUpTheFormHeardIsNotTakenForUnheardLater() async {
        let harness = SessionHarness()
        harness.auth.signUpOutcome = .confirmationRequired
        #expect(await harness.controller.signUp(email: email, password: typedPassword) == .confirmationRequired)
        harness.auth.signUpError = .emailTaken

        #expect(await harness.controller.signUp(email: email, password: typedPassword) == .accountExists)
        #expect(harness.errorCenter.current?.error == .emailTaken)
    }
}

/// The same over the mock the UI tests and debug runs use: the address it documents as taken, a sign-up that
/// waits for its code, and the way of someone who made that sign-up and knows its password.
@MainActor
struct TakenAddressOverTheMockTests {
    @MainActor private struct Harness {
        let store = InMemorySessionStore()
        let logger = SpyLogger()
        let errorCenter: ErrorCenter
        let auth: MockAuthService
        let controller: SessionController

        init(behavior: MockAuthBehavior = .succeed) {
            errorCenter = ErrorCenter(logger: logger)
            auth = MockAuthService(behavior: behavior, delay: .zero, store: store)
            controller = SessionController(authService: auth, sessionStore: store, errorCenter: errorCenter, logger: logger)
        }
    }

    private let code = AppConfig.Auth.mockConfirmationCode
    private let email = TestFixtures.credentials.email

    @Test func theAddressWithAConfirmedAccountSendsASignUpBackToSignIn() async {
        let harness = Harness()

        let result = await harness.controller.signUp(email: AppConfig.Auth.mockTakenEmail, password: "long-enough")

        #expect(result == .accountExists)
        #expect(harness.errorCenter.current?.error == .emailTaken)
        #expect(harness.controller.state == .signedOut)
    }

    /// A sign-up left at its code step holds the address: a second sign-up for it is refused like any taken
    /// address, with nothing to tell that the first was never finished.
    @Test func anAddressWhoseSignUpWasNeverFinishedIsRefusedLikeAnyTakenOne() async {
        let harness = Harness(behavior: .requireConfirmation(code: code))
        #expect(await harness.controller.signUp(email: email, password: "the-first-password") == .confirmationRequired)

        let second = await harness.controller.signUp(email: email.uppercased(), password: "another-password")

        #expect(second == .accountExists)
        #expect(harness.errorCenter.current?.error == .emailTaken)
    }

    /// Whoever knows the unfinished account's password made it: the sign-in leads to its code step and the code
    /// signs in. A wrong password is only wrong, and reaches no code step.
    @Test func theOwnPasswordOfAnUnfinishedSignUpLeadsToItsCodeAndSignsIn() async {
        let harness = Harness(behavior: .requireConfirmation(code: code))
        let password = "the-first-password"
        await harness.controller.signUp(email: email, password: password)

        let guess = await harness.controller.signIn(withEmail: EmailCredentials(email: email, password: "a-wrong-guess"))
        #expect(guess == .failed && harness.errorCenter.current?.error == .invalidCredentials)

        let own = await harness.controller.signIn(withEmail: EmailCredentials(email: email, password: password))
        #expect(own == .confirmationRequired)
        #expect(await harness.controller.confirmSignUp(email: email, code: code, password: password) == .signedIn)
        #expect(harness.controller.state.isSignedIn)
    }

    /// A reset for any address, as a user who forgot the password walks it: the code is asked for first, a
    /// refused code or password spends nothing, and the code that set the password is spent.
    @Test func aForgottenPasswordIsResetWithTheMockCodeAndSignsIn() async {
        let harness = Harness()

        #expect(await harness.controller.requestPasswordReset(email: email))
        let expired = AppConfig.Auth.mockExpiredCode
        #expect(await harness.controller.confirmPasswordReset(email: email, code: expired, newPassword: "long-enough") == .failed)
        #expect(harness.errorCenter.current?.error == .recovery(.codeExpired))
        #expect(await harness.controller.confirmPasswordReset(email: email, code: code, newPassword: "short") == .failed)
        #expect(harness.errorCenter.current?.error == .recovery(.passwordNotAccepted))
        #expect(await harness.controller.confirmPasswordReset(email: email, code: code, newPassword: "long-enough") == .signedIn)
        #expect(harness.controller.state.isSignedIn)
    }
}
