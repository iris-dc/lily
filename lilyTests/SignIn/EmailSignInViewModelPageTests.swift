import Testing
@testable import lily

/// What the form's page reads off the view model beyond its fields: when nobody may leave it and when a call
/// that is never answered lets it go, and the reset step's word on a code that does not come.
extension EmailSignInViewModelTests {
    private var newPassword: String { "brand-new-password" }

    private func onTheResetStep(_ harness: SessionHarness) async -> EmailSignInViewModel {
        let viewModel = makeViewModel(harness)
        viewModel.requestPasswordReset()
        await viewModel.submitTask?.value
        viewModel.code = "123456"
        viewModel.password = newPassword
        return viewModel
    }

    /// Runs `call` against a held pool and answers whether the page was held while it was out; the call is let
    /// through before this returns.
    private func isPageHeld(_ viewModel: EmailSignInViewModel,
                            _ harness: SessionHarness,
                            during call: () -> Void) async -> Bool {
        harness.auth.holdsRequests = true
        call()
        let task = viewModel.submitTask
        await settle(until: { harness.auth.isHolding })
        let held = viewModel.holdsThePage
        #expect(viewModel.isBusy, "the call is out")
        harness.auth.releaseRequests()
        await task?.value
        return held
    }

    // MARK: Nobody leaves a code step while its call is out

    @Test func theResetStepsSubmitAndResendHoldThePageUntilTheyAreAnswered() async {
        let harness = SessionHarness()
        let viewModel = makeViewModel(harness)
        viewModel.requestPasswordReset()
        await viewModel.submitTask?.value
        #expect(viewModel.mode == .resetPassword && !viewModel.holdsThePage, "nothing is out yet")
        harness.passTheMailPause()

        let heldByTheResend = await isPageHeld(viewModel, harness) { viewModel.resendCode() }
        #expect(heldByTheResend)
        #expect(!viewModel.holdsThePage, "answered")

        viewModel.code = "123456"
        viewModel.password = newPassword
        let heldByTheSubmit = await isPageHeld(viewModel, harness) { viewModel.submit() }
        #expect(heldByTheSubmit)
        #expect(!viewModel.holdsThePage)
    }

    @Test func theSignUpsCodeStepHoldsThePageWhileItConfirms() async {
        let harness = SessionHarness()
        harness.auth.signUpOutcome = .confirmationRequired
        let viewModel = makeViewModel(harness)
        viewModel.toggleMode()
        viewModel.submit()
        await viewModel.submitTask?.value
        #expect(viewModel.mode == .confirm)

        viewModel.code = "123456"
        let held = await isPageHeld(viewModel, harness) { viewModel.submit() }
        #expect(held)
    }

    /// The credential steps are left as they were: a form that goes cancels its call.
    @Test func aCredentialStepsCallNeverHoldsThePage() async {
        let harness = SessionHarness()
        let viewModel = makeViewModel(harness)
        harness.auth.signInResult = .failure(.invalidCredentials)

        let heldByTheSignIn = await isPageHeld(viewModel, harness) { viewModel.submit() }
        #expect(!heldByTheSignIn)
        #expect(viewModel.mode == .signIn)
        let heldByTheRequest = await isPageHeld(viewModel, harness) { viewModel.requestPasswordReset() }
        #expect(!heldByTheRequest, "asking for the reset is still the sign-in step's call")
        #expect(viewModel.mode == .resetPassword)
    }

    // MARK: A call that is never answered lets the page go

    /// The pool does not answer the new password in time: at the step's deadline the page is free again, one
    /// popup says it is taking long and what to do if it went through, and the step stays as it was.
    @Test func aCodeStepWhoseCallIsNeverAnsweredIsReleasedAtTheDeadline() async {
        let harness = SessionHarness()
        let viewModel = await onTheResetStep(harness)
        harness.auth.holdsRequests = true

        viewModel.submit()
        await settle(until: { harness.auth.isHolding && !harness.deadline.held.isEmpty })
        #expect(viewModel.holdsThePage)
        #expect(harness.deadline.held == [AppConfig.Auth.stepDeadline])
        await harness.passTheDeadline()
        await viewModel.submitTask?.value

        #expect(!viewModel.holdsThePage && !viewModel.isBusy)
        #expect(viewModel.mode == .resetPassword && viewModel.code == "123456")
        #expect(harness.errorCenter.current?.error == .recovery(.resetUnanswered))
        #expect(harness.controller.authenticatingProvider == nil)
        harness.auth.releaseRequests()
        await harness.theRequestsEnd()
    }

    /// The reset step with its new password out and the form released at the deadline, its popup read.
    private func releasedFromTheResetStep(_ harness: SessionHarness) async -> EmailSignInViewModel {
        let viewModel = await onTheResetStep(harness)
        harness.auth.holdsRequests = true
        harness.auth.answersCancelledCalls = true
        viewModel.submit()
        await settle(until: { harness.auth.isHolding })
        await harness.passTheDeadline()
        await viewModel.submitTask?.value
        harness.errorCenter.dismiss()
        return viewModel
    }

    /// The user stayed on the step: the pool's late answer signs them in, as they asked.
    @Test func anAnswerAfterTheDeadlineStillSignsInAUserWhoStayedOnTheStep() async {
        let harness = SessionHarness()
        _ = await releasedFromTheResetStep(harness)

        harness.auth.releaseRequests()
        await harness.theRequestsEnd()

        #expect(harness.controller.state.isSignedIn && harness.auth.signInProviders.count == 1)
        #expect(harness.errorCenter.current == nil, "no second popup")
    }

    /// The same tap again while the request is out sends nothing new and is shown the one answer.
    @Test func aSecondSubmitWhileTheRequestIsOutJoinsIt() async {
        let harness = SessionHarness()
        let viewModel = await releasedFromTheResetStep(harness)

        viewModel.submit()
        await settle(until: { harness.controller.authenticatingProvider == .email })
        #expect(viewModel.holdsThePage, "the page waits again")
        harness.auth.releaseRequests()
        await viewModel.submitTask?.value

        #expect(harness.auth.resetConfirmations.count == 1, "the code was sent once")
        #expect(harness.controller.state.isSignedIn)
    }

    /// "Back to sign in" after the popup: the answer that comes changes nothing and signs nobody in.
    @Test func anAnswerAfterTheStepWasLeftMovesNothingAndSignsNobodyIn() async {
        let harness = SessionHarness()
        let viewModel = await releasedFromTheResetStep(harness)

        viewModel.toggleMode()
        harness.auth.releaseRequests()
        await harness.theRequestsEnd()

        #expect(viewModel.mode == .signIn)
        #expect(harness.controller.state == .signedOut && harness.auth.signInProviders.isEmpty)
        #expect(harness.errorCenter.current == nil, "no second popup")
    }

    /// The form went away after the popup (the sheet closed, a page was pushed over it): the same.
    @Test func anAnswerAfterTheFormWentSignsNobodyIn() async {
        let harness = SessionHarness()
        let viewModel = await releasedFromTheResetStep(harness)

        viewModel.cancel()
        harness.auth.releaseRequests()
        await harness.theRequestsEnd()

        #expect(harness.controller.state == .signedOut && harness.auth.signInProviders.isEmpty)
    }

    // MARK: The reset step's word on a code that does not come

    @Test func theResetStepSaysWhatToDoWhenNoCodeComes() async {
        let harness = SessionHarness()
        let viewModel = makeViewModel(harness)
        #expect(viewModel.missingCodeHelp == nil, "not on the sign-in step")

        viewModel.requestPasswordReset()
        await viewModel.submitTask?.value
        #expect(viewModel.missingCodeHelp == AppBranding.PasswordReset.missingCodeHelp)

        viewModel.toggleMode()
        #expect(viewModel.missingCodeHelp == nil, "gone with the step")
    }

    /// One line each on what was mailed, naming the address once; the fields say what to do with it.
    @Test func eachCodeStepsSubtitleNamesTheAddressOnceInItsOwnWords() {
        let address = credentials.email
        let subtitles = [AppBranding.confirmEmailSubtitle(email: address), AppBranding.PasswordReset.subtitle(email: address)]
        for subtitle in subtitles {
            #expect(subtitle.ranges(of: address).count == 1, "the address once: \(subtitle)")
        }
        #expect(Set(subtitles).count == subtitles.count, "each step has its own words")
    }
}
