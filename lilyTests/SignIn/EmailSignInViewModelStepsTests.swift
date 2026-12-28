import Foundation
import Testing
@testable import lily

/// The form's steps round a taken address and a code that is mailed: where each answer leads, the pause between
/// two mails, what leaves with a step, and what each step of the form holds.
extension EmailSignInViewModelTests {
    /// The popup says the address has an account and the form is on sign-in, where the reset is offered, with the
    /// fields kept in case the password typed is the account's.
    @Test func aSignUpForATakenAddressReturnsToSignInWithThePopup() async {
        let harness = SessionHarness()
        harness.auth.signUpError = .emailTaken
        let viewModel = makeViewModel(harness)
        viewModel.toggleMode()

        viewModel.submit()
        await viewModel.submitTask?.value

        #expect(viewModel.mode == .signIn && viewModel.mode.offersPasswordReset)
        #expect(viewModel.email == credentials.email && viewModel.password == credentials.password)
        #expect(harness.errorCenter.current?.error == .emailTaken)
        #expect(harness.auth.resendEmails.isEmpty && harness.auth.resetEmails.isEmpty)
    }

    /// The sign-up's and the sign-in's code step keeps its address.
    @Test func theCodeStepAfterASignUpKeepsTheAddressTheSignUpWasSentWith() async {
        let harness = SessionHarness()
        harness.auth.signUpOutcome = .confirmationRequired
        let viewModel = makeViewModel(harness)
        viewModel.toggleMode()
        viewModel.submit()
        await viewModel.submitTask?.value
        viewModel.email = "someone.else@example.com"
        viewModel.code = "123456"

        #expect(viewModel.subtitle == "We sent a code to \(credentials.email)")
        viewModel.submit()
        await viewModel.submitTask?.value

        #expect(harness.auth.confirmations == [FakeAuthService.ConfirmationRequest(email: credentials.email, code: "123456")])
    }

    /// The pool mails nothing when it refuses a sign-in as unconfirmed, and the sign-up's code may be days old:
    /// the step asks for a new one itself, once, so "We sent a code" is true.
    @Test func anUnconfirmedSignInAsksForAFreshCode() async {
        let harness = SessionHarness()
        harness.auth.signInResult = .failure(.emailNotConfirmed)
        let viewModel = makeViewModel(harness)

        viewModel.submit()
        await viewModel.submitTask?.value

        #expect(viewModel.mode == .confirm && harness.auth.resendEmails == [credentials.email])
        #expect(!viewModel.canResend, "a code is on its way: the next one waits out the pause")
        #expect(harness.errorCenter.current == nil)
    }

    /// Confirmed since on another device: nothing is left to confirm, and one tap on Sign in finishes.
    @Test func anUnconfirmedSignInOfAnAccountConfirmedMeanwhileReturnsToSignIn() async {
        let harness = SessionHarness()
        harness.auth.signInResult = .failure(.emailNotConfirmed)
        harness.auth.resendError = .recovery(.alreadyConfirmed)
        let viewModel = makeViewModel(harness)

        viewModel.submit()
        await viewModel.submitTask?.value

        #expect(viewModel.mode == .signIn && viewModel.email == credentials.email)
    }

    // MARK: The pause between two mails

    private func onTheCodeStepOfASignUp(_ harness: SessionHarness) async -> EmailSignInViewModel {
        harness.auth.signUpOutcome = .confirmationRequired
        let viewModel = makeViewModel(harness)
        viewModel.toggleMode()
        viewModel.submit()
        await viewModel.submitTask?.value
        return viewModel
    }

    /// The sign-up mailed a code a moment ago: the resend waits, says for how long, and a tap sends nothing.
    @Test func resendIsHeldForAMomentAfterTheSignUpsMailAndSaysForHowLong() async {
        let harness = SessionHarness()
        let viewModel = await onTheCodeStepOfASignUp(harness)
        let pause = Int(AppConfig.Auth.mailPause)

        #expect(!viewModel.canResend && viewModel.resendFreeAt != nil)
        #expect(viewModel.resendLabel == AppBranding.resendCodeAction(inSeconds: pause))
        harness.clock.advance(by: 12.5)
        #expect(viewModel.resendLabel == AppBranding.resendCodeAction(inSeconds: pause - 12), "the seconds left, rounded up")

        viewModel.resendCode()
        await viewModel.submitTask?.value
        #expect(harness.auth.resendEmails.isEmpty)
    }

    @Test func resendIsFreeOnceThePauseIsOverAndThenHeldAgain() async {
        let harness = SessionHarness()
        let viewModel = await onTheCodeStepOfASignUp(harness)

        harness.passTheMailPause()
        #expect(viewModel.canResend && viewModel.resendFreeAt == nil)
        #expect(viewModel.resendLabel == AppBranding.resendCodeAction)
        viewModel.resendCode()
        await viewModel.submitTask?.value

        #expect(harness.auth.resendEmails == [credentials.email])
        #expect(!viewModel.canResend, "the resend's own mail starts the pause again")
    }

    /// A reset asked for a moment ago is not asked again: its code stands, and the step opens with the resend held.
    @Test func forgotPasswordWithinThePauseOpensTheStepWithoutASecondMail() async {
        let harness = SessionHarness()
        let viewModel = makeViewModel(harness)
        viewModel.requestPasswordReset()
        await viewModel.submitTask?.value
        viewModel.toggleMode()

        viewModel.requestPasswordReset()
        await viewModel.submitTask?.value

        #expect(viewModel.mode == .resetPassword)
        #expect(harness.auth.resetEmails == [credentials.email], "one mail")
        #expect(!viewModel.canResend)
        #expect(harness.errorCenter.current == nil)
    }

    /// The pause is one address's and one kind of mail's: another address is mailed at once, and so is a reset
    /// after a confirmation's code.
    @Test func thePauseIsTheAddressesAndTheMailsOwn() async {
        let harness = SessionHarness()
        let viewModel = await onTheCodeStepOfASignUp(harness)
        viewModel.toggleMode()

        viewModel.requestPasswordReset()
        await viewModel.submitTask?.value
        #expect(harness.auth.resetEmails == [credentials.email], "a reset is not the confirmation's mail")
        viewModel.toggleMode()
        viewModel.email = "someone.else@example.com"
        viewModel.requestPasswordReset()
        await viewModel.submitTask?.value

        #expect(harness.auth.resetEmails == [credentials.email, "someone.else@example.com"])
    }

    /// A mail that could not be asked for starts no pause: the resend is free to try again.
    @Test func aResendThatFailedStartsNoPause() async {
        let harness = SessionHarness()
        let viewModel = await onTheCodeStepOfASignUp(harness)
        harness.passTheMailPause()
        harness.auth.resendError = .network

        viewModel.resendCode()
        await viewModel.submitTask?.value

        #expect(harness.errorCenter.current?.error == .network)
        #expect(viewModel.canResend)
    }

    // MARK: Lost answers and what leaves with a step

    /// An earlier confirmation landed and its answer was lost: the resend is told there is nothing to confirm, the
    /// popup says so, and the form is on sign-in with its fields kept, where one tap finishes.
    @Test func aResendForAnAccountConfirmedAlreadyReturnsToSignInWithTheFieldsKept() async {
        let harness = SessionHarness()
        let viewModel = await onTheCodeStepOfASignUp(harness)
        harness.passTheMailPause()
        harness.auth.resendError = .recovery(.alreadyConfirmed)

        viewModel.resendCode()
        await viewModel.submitTask?.value

        #expect(viewModel.mode == .signIn)
        #expect(viewModel.email == credentials.email && viewModel.password == credentials.password)
        #expect(harness.errorCenter.current?.error == .recovery(.alreadyConfirmed))
    }

    /// The same lost answer met by the code itself: the account is confirmed, so the sign-in follows.
    @Test func aCodeForAnAccountConfirmedAlreadyGoesOnToTheSignIn() async {
        let harness = SessionHarness()
        let viewModel = await onTheCodeStepOfASignUp(harness)
        harness.auth.confirmError = .recovery(.alreadyConfirmed)
        viewModel.code = "123456"

        viewModel.submit()
        await viewModel.submitTask?.value

        #expect(harness.controller.state == .signedIn(TestFixtures.user))
        #expect(harness.auth.signInProviders == [.email(credentials)])
        #expect(harness.errorCenter.current == nil)
    }

    /// A new password typed on the reset step and never set is no account's password: the user's own way back
    /// drops it with the code, and keeps the address.
    @Test func backToSignInFromTheResetStepDropsTheNewPasswordThatWasNeverSet() async {
        let harness = SessionHarness()
        let viewModel = makeViewModel(harness)
        viewModel.requestPasswordReset()
        await viewModel.submitTask?.value
        viewModel.code = "123"
        viewModel.password = "a-new-password"

        viewModel.toggleMode()

        #expect(viewModel.mode == .signIn)
        #expect(viewModel.password.isEmpty && viewModel.code.isEmpty)
        #expect(viewModel.email == credentials.email)
        #expect(!viewModel.canSubmit)
    }

    /// The confirmation's step keeps the password on the way back: it is the one the sign-up was made with.
    @Test func backToSignInFromTheConfirmationKeepsThePassword() async {
        let harness = SessionHarness()
        let viewModel = await onTheCodeStepOfASignUp(harness)

        viewModel.toggleMode()

        #expect(viewModel.mode == .signIn && viewModel.password == credentials.password)
    }

    // MARK: The rule under the password

    /// The line names what the pool would refuse in the password typed, so a disabled submit is never a riddle.
    @Test func theRuleLineSaysWhatIsWrongWithThePasswordTyped() {
        let viewModel = makeViewModel(SessionHarness())
        let length = AppBranding.passwordHint(minimumLength: AppConfig.Auth.minimumPasswordLength)

        #expect(viewModel.passwordHint == length)
        viewModel.password = ""
        #expect(viewModel.passwordHint == length)
        viewModel.password = "long-enough "
        #expect(viewModel.passwordHint == AppBranding.passwordEdgeSpaceHint && !viewModel.canSubmit)
        viewModel.password = String(repeating: "a", count: AppConfig.Auth.maximumPasswordLength + 1)
        #expect(viewModel.passwordHint == AppBranding.passwordTooLongHint(maximumLength: AppConfig.Auth.maximumPasswordLength))
        #expect(!viewModel.canSubmit)
    }

    // MARK: What each step holds

    /// What the form draws by: email, password, code, a password that is chosen, the reset's action, the agreement.
    @Test func eachStepSaysWhatItsPageHolds() {
        #expect(EmailAuthMode.signIn.asksForEmail && EmailAuthMode.signIn.asksForPassword && !EmailAuthMode.signIn.asksForCode)
        #expect(EmailAuthMode.signIn.offersPasswordReset && !EmailAuthMode.signIn.choosesPassword)
        #expect(EmailAuthMode.signUp.asksForEmail && EmailAuthMode.signUp.choosesPassword)
        #expect(!EmailAuthMode.signUp.offersPasswordReset && !EmailAuthMode.signUp.asksForCode)
        let confirm = EmailAuthMode.confirm
        #expect(confirm.asksForCode && !confirm.asksForEmail && !confirm.asksForPassword && !confirm.choosesPassword)
        #expect(!confirm.offersPasswordReset && confirm.mail == .confirmation)
        let reset = EmailAuthMode.resetPassword
        #expect(reset.asksForCode && reset.asksForPassword && reset.choosesPassword && !reset.asksForEmail)
        #expect(!reset.offersPasswordReset && reset.mail == .passwordReset)
        #expect(reset.toggled == .signIn && reset.toggleLabel == AppBranding.backToSignInAction)
        #expect([EmailAuthMode.signIn, .signUp, .confirm, .resetPassword].filter(\.showsAgreement) == [.signUp])
    }

    @Test func thePasswordFieldIsCalledNewOnTheResetStepAlone() async {
        let harness = SessionHarness()
        let viewModel = makeViewModel(harness)
        #expect(viewModel.passwordPlaceholder == AppBranding.passwordFieldPlaceholder)

        viewModel.requestPasswordReset()
        await viewModel.submitTask?.value

        #expect(viewModel.passwordPlaceholder == AppBranding.PasswordReset.newPasswordPlaceholder)
    }
}
