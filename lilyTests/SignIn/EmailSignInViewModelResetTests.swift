import Testing
@testable import lily

/// The form's steps of a forgotten password: "Forgot password?", then the code and the new password.
extension EmailSignInViewModelTests {
    private var newPassword: String { "brand-new-password" }

    /// A view model on the reset step, entered the way a user enters it.
    private func makeResetting(_ harness: SessionHarness) async -> EmailSignInViewModel {
        let viewModel = makeViewModel(harness)
        viewModel.requestPasswordReset()
        await viewModel.submitTask?.value
        return viewModel
    }

    // MARK: Forgot password

    @Test func forgotPasswordAsksForACodeAndOpensTheResetStepWithTheTriedPasswordDropped() async {
        let harness = SessionHarness()
        let viewModel = makeViewModel(harness)
        viewModel.email = " \(credentials.email) "

        viewModel.requestPasswordReset()
        #expect(viewModel.isRequestingReset && viewModel.isBusy && !viewModel.canSubmit)
        await viewModel.submitTask?.value

        #expect(harness.auth.resetEmails == [credentials.email])
        #expect(viewModel.mode == .resetPassword)
        #expect(viewModel.password.isEmpty, "the field is the new password's from here")
        #expect(viewModel.code.isEmpty && !viewModel.isRequestingReset)
        #expect(viewModel.subtitle == AppBranding.PasswordReset.subtitle(email: credentials.email))
        #expect(viewModel.subtitle.contains(credentials.email))
        #expect(harness.errorCenter.current == nil)
    }

    /// The action never hides or disables for want of an address: it says what is missing and nothing is sent.
    @Test func forgotPasswordWithoutAValidEmailSaysSoAndStaysOnSignIn() async {
        let harness = SessionHarness()
        let viewModel = EmailSignInViewModel(session: harness.controller)
        viewModel.password = "whatever-was-tried"

        viewModel.requestPasswordReset()
        await viewModel.submitTask?.value

        #expect(harness.auth.resetEmails.isEmpty)
        #expect(harness.errorCenter.current?.error == .recovery(.emailNeeded))
        #expect(viewModel.mode == .signIn && viewModel.password == "whatever-was-tried")
        #expect(!viewModel.isBusy)
    }

    @Test func aFailedResetRequestStaysOnSignInWithItsFieldsKept() async {
        let harness = SessionHarness()
        harness.auth.resetError = .tooManyAttempts
        let viewModel = makeViewModel(harness)

        viewModel.requestPasswordReset()
        await viewModel.submitTask?.value

        #expect(viewModel.mode == .signIn && viewModel.password == credentials.password)
        #expect(harness.errorCenter.current?.error == .tooManyAttempts)
    }

    @Test func forgotPasswordIsTheSignInStepsAloneAndIgnoredWhileACallIsOut() async {
        let harness = SessionHarness()
        let viewModel = makeViewModel(harness)
        viewModel.toggleMode()
        viewModel.requestPasswordReset()
        #expect(viewModel.submitTask == nil, "not from the sign-up step")

        viewModel.toggleMode()
        harness.auth.holdsRequests = true
        viewModel.submit()
        await settle(until: { harness.auth.isHolding })
        viewModel.requestPasswordReset()
        harness.auth.releaseRequests()
        await viewModel.submitTask?.value

        #expect(harness.auth.resetEmails.isEmpty, "not while the sign-in is out")
    }

    // MARK: The code and the new password

    @Test func theResetStepSubmitsOnlyACompleteCodeWithAPasswordTheSignUpRuleTakes() async {
        let harness = SessionHarness()
        let viewModel = await makeResetting(harness)

        #expect(!viewModel.canSubmit)
        viewModel.code = "123456"
        #expect(!viewModel.canSubmit, "no password yet")
        viewModel.password = "short"
        #expect(!viewModel.canSubmit, "below the rule sign-up holds a password to")
        viewModel.password = newPassword
        #expect(viewModel.canSubmit)
        viewModel.code = "12345"
        #expect(!viewModel.canSubmit)
    }

    @Test func theResetSetsThePasswordAndSignsInWithIt() async {
        let harness = SessionHarness()
        let viewModel = await makeResetting(harness)
        viewModel.code = "123456"
        viewModel.password = newPassword

        viewModel.submit()
        #expect(viewModel.isSubmitting)
        await viewModel.submitTask?.value

        #expect(harness.auth.resetConfirmations
            == [FakeAuthService.ResetConfirmation(email: credentials.email, code: "123456", newPassword: newPassword)])
        #expect(harness.auth.signInProviders == [.email(EmailCredentials(email: credentials.email, password: newPassword))])
        #expect(harness.controller.state == .signedIn(TestFixtures.user))
        #expect(!viewModel.isSubmitting)
    }

    /// The code is spent, so the form returns to sign-in with the new password kept: one tap on Sign in finishes.
    @Test func aResetWhoseSignInFailedReturnsToSignInWithTheNewPasswordKept() async {
        let harness = SessionHarness()
        let viewModel = await makeResetting(harness)
        harness.auth.signInResult = .failure(.network)
        viewModel.code = "123456"
        viewModel.password = newPassword
        viewModel.submit()
        await viewModel.submitTask?.value

        #expect(viewModel.mode == .signIn && viewModel.code.isEmpty)
        #expect(viewModel.email == credentials.email && viewModel.password == newPassword)
        #expect(harness.errorCenter.current?.error == .network)

        harness.auth.signInResult = .success(TestFixtures.session)
        viewModel.submit()
        await viewModel.submitTask?.value

        #expect(harness.auth.resetConfirmations.count == 1, "the spent code is never sent again")
        #expect(harness.controller.state == .signedIn(TestFixtures.user))
    }

    @Test(arguments: [AppError.invalidConfirmationCode, .recovery(.codeExpired), .recovery(.passwordNotAccepted), .network])
    func aRefusedResetKeepsTheStepItsCodeAndThePassword(refusal: AppError) async {
        let harness = SessionHarness()
        let viewModel = await makeResetting(harness)
        harness.auth.confirmResetError = refusal
        viewModel.code = "123456"
        viewModel.password = newPassword

        viewModel.submit()
        await viewModel.submitTask?.value

        #expect(viewModel.mode == .resetPassword && viewModel.code == "123456" && viewModel.password == newPassword)
        #expect(harness.auth.signInProviders.isEmpty)
        #expect(harness.errorCenter.current?.error == refusal)
        #expect(viewModel.canSubmit, "the same fields can be sent again")
    }

    @Test func resendOnTheResetStepAsksForANewResetCodeNotAConfirmation() async {
        let harness = SessionHarness()
        let viewModel = await makeResetting(harness)
        harness.passTheMailPause()

        viewModel.resendCode()
        #expect(viewModel.isResending)
        await viewModel.submitTask?.value

        #expect(harness.auth.resetEmails == [credentials.email, credentials.email])
        #expect(harness.auth.resendEmails.isEmpty)
        #expect(viewModel.mode == .resetPassword && !viewModel.isResending)
    }

    /// The step's calls and its subtitle keep to the address it was entered with, whatever the email field holds since.
    @Test func aCodeStepKeepsTheAddressItWasEnteredWith() async {
        let harness = SessionHarness()
        let viewModel = await makeResetting(harness)
        viewModel.email = "someone.else@example.com"
        viewModel.code = "123456"
        viewModel.password = newPassword

        #expect(viewModel.subtitle.contains(credentials.email))
        viewModel.submit()
        await viewModel.submitTask?.value

        #expect(harness.auth.resetConfirmations.map(\.email) == [credentials.email])
    }

    @Test func aSecondSubmitWhileTheResetIsOutIsIgnored() async {
        let harness = SessionHarness()
        let viewModel = await makeResetting(harness)
        harness.auth.holdsRequests = true
        viewModel.code = "123456"
        viewModel.password = newPassword

        viewModel.submit()
        let task = viewModel.submitTask
        await settle(until: { harness.auth.isHolding })
        viewModel.submit()
        viewModel.resendCode()
        harness.auth.releaseRequests()
        await task?.value

        #expect(harness.auth.resetConfirmations.count == 1)
        #expect(harness.auth.resetEmails == [credentials.email], "the first request's alone")
        #expect(harness.controller.state == .signedIn(TestFixtures.user))
    }

    /// The pool took the new password after the sheet went: nobody is signed in and nothing pops up.
    @Test func aDismissedFormCancelsTheResetWithoutSigningInOrAnError() async {
        let harness = SessionHarness()
        let viewModel = await makeResetting(harness)
        harness.auth.holdsRequests = true
        harness.auth.answersCancelledCalls = true
        viewModel.code = "123456"
        viewModel.password = newPassword

        viewModel.submit()
        let task = viewModel.submitTask
        await settle(until: { harness.auth.isHolding })
        viewModel.cancel()
        harness.auth.releaseRequests()
        await task?.value
        await harness.theRequestsEnd()

        #expect(harness.controller.state == .signedOut)
        #expect(harness.auth.signInProviders.isEmpty)
        #expect(harness.errorCenter.current == nil)
        #expect(viewModel.submitTask == nil && !viewModel.isSubmitting)
    }

    @Test func backToSignInFromTheResetStepDropsTheCode() async {
        let harness = SessionHarness()
        let viewModel = await makeResetting(harness)
        viewModel.code = "123456"

        viewModel.toggleMode()

        #expect(viewModel.mode == .signIn && viewModel.code.isEmpty)
        #expect(viewModel.subtitle == AppBranding.emailSignInSubtitle)
    }
}
