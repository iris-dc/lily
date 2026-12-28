import Foundation
import Testing
@testable import lily

/// What a request still out answers once its step was left or its fields changed: the answer is for what was
/// typed before, on a step the form is no longer on, so it is dropped. The form over the real session and the
/// real service, with a scripted pool that holds its calls and answers them whatever became of the caller.
@MainActor
struct EmailSignInViewModelLeftStepTests {
    private let credentials = TestFixtures.credentials

    private func makeViewModel(_ harness: PoolSessionHarness) -> EmailSignInViewModel {
        let viewModel = EmailSignInViewModel(session: harness.controller)
        viewModel.email = credentials.email
        viewModel.password = credentials.password
        return viewModel
    }

    /// The sign-in is out and the form waits for it.
    private func submittedAndWaiting(_ harness: PoolSessionHarness) async -> EmailSignInViewModel {
        harness.client.holdsRequests = true
        let viewModel = makeViewModel(harness)
        viewModel.submit()
        await settle(until: { harness.client.isHolding && !harness.deadline.held.isEmpty })
        return viewModel
    }

    /// The sign-in is out, the form was released from it at the deadline and its popup was read.
    private func releasedAtTheDeadline(_ harness: PoolSessionHarness) async -> EmailSignInViewModel {
        let viewModel = await submittedAndWaiting(harness)
        await harness.passTheDeadline()
        await settle(until: { !viewModel.isBusy })
        #expect(harness.errorCenter.current?.error == .authTimedOut)
        harness.errorCenter.dismiss()
        return viewModel
    }

    private func thePoolAnswers(_ harness: PoolSessionHarness) async {
        harness.client.releaseRequests()
        await harness.theRequestsEnd()
    }

    /// The sign-in that landed late was undone at the pool, and nothing was said of it.
    private func theLateSignInWasDropped(_ harness: PoolSessionHarness) -> Bool {
        harness.controller.state == .signedOut && harness.client.calls == ["signIn", "signOut"]
            && harness.errorCenter.current == nil
    }

    // MARK: The step is switched while the form waits

    /// "Create account" tapped five seconds into a sign-in: the sign-in is no longer what the form asks for.
    /// The form is free for the new step at once, no popup comes at the deadline, and the sign-in that lands
    /// later signs nobody in on the sign-up step.
    @Test func switchingTheStepWhileTheFormWaitsDropsTheRequest() async {
        let harness = PoolSessionHarness()
        let viewModel = await submittedAndWaiting(harness)

        viewModel.toggleMode()
        await settle(until: { !viewModel.isBusy })

        #expect(viewModel.mode == .signUp && viewModel.submitTask == nil)
        #expect(harness.controller.authenticatingProvider == nil, "the slot is free for the new step")
        await settle(until: { harness.deadline.held.isEmpty })
        await thePoolAnswers(harness)
        #expect(theLateSignInWasDropped(harness))
        #expect(viewModel.mode == .signUp, "the answer moved nothing")
    }

    /// "Forgot password?" out, then the step switched: the answer that the mail was asked opens no code step
    /// on a form that moved on.
    @Test func switchingTheStepWhileAResetIsAskedOpensNoCodeStep() async {
        let harness = PoolSessionHarness()
        harness.client.holdsRequests = true
        let viewModel = makeViewModel(harness)
        viewModel.requestPasswordReset()
        await settle(until: { harness.client.isHolding })

        viewModel.toggleMode()
        await thePoolAnswers(harness)
        await settle(until: { !viewModel.isBusy })

        #expect(viewModel.mode == .signUp && viewModel.password == credentials.password)
        #expect(harness.errorCenter.current == nil)
    }

    // MARK: A field changes after the form was released

    /// "Taking longer than usual", then the address or the password is put right: the sign-in still out was for
    /// what stood there before, and must not sign that in a minute later.
    @Test(arguments: [true, false])
    func anEditAfterTheFormWasReleasedDropsTheRequestStillOut(editsTheAddress: Bool) async {
        let harness = PoolSessionHarness()
        let viewModel = await releasedAtTheDeadline(harness)

        if editsTheAddress {
            viewModel.email = "jane.d@example.com"
        } else {
            viewModel.password += "!"
        }
        await thePoolAnswers(harness)

        #expect(theLateSignInWasDropped(harness))
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "its step was left") == 1)
    }

    /// The same on a code step: a code typed again after the popup is another code, so the confirmation still
    /// out goes on to no sign-in.
    @Test func aCodeTypedAgainAfterTheFormWasReleasedDropsTheConfirmationStillOut() async {
        let harness = PoolSessionHarness()
        let viewModel = makeViewModel(harness)
        viewModel.toggleMode()
        viewModel.submit()
        await viewModel.submitTask?.value
        #expect(viewModel.mode == .confirm)
        viewModel.code = "123456"
        harness.client.holdsRequests = true
        viewModel.submit()
        await settle(until: { harness.client.isHolding && !harness.deadline.held.isEmpty })
        await harness.passTheDeadline()
        await settle(until: { !viewModel.isBusy })
        harness.errorCenter.dismiss()

        viewModel.code = "654321"
        await thePoolAnswers(harness)

        #expect(harness.client.confirmations.count == 1 && harness.client.signIns.isEmpty)
        #expect(harness.controller.state == .signedOut && harness.errorCenter.current == nil)
    }

    // MARK: What drops nothing

    /// A field changed while the form still waits: the request is the form's to hear, and the user asked for it.
    @Test func anEditWhileTheFormStillWaitsDropsNothing() async {
        let harness = PoolSessionHarness()
        let viewModel = await submittedAndWaiting(harness)

        viewModel.password += "!"
        harness.client.releaseRequests()
        await viewModel.submitTask?.value

        #expect(harness.controller.state.isSignedIn && harness.client.calls == ["signIn"])
    }

    /// A field written with what it holds already (a binding that writes back, a paste of the same text) is no
    /// change: the user stayed on the step, and the late sign-in is theirs.
    @Test func aFieldWrittenWithWhatItHoldsDropsNothing() async {
        let harness = PoolSessionHarness()
        let viewModel = await releasedAtTheDeadline(harness)

        viewModel.email = credentials.email
        viewModel.password = credentials.password
        viewModel.code = ""
        await thePoolAnswers(harness)

        #expect(harness.controller.state.isSignedIn && harness.client.calls == ["signIn"])
    }
}
