import Foundation
import Testing
@testable import lily

/// The deadline every step of the email form runs under: a pool that does not answer gives the slot back with one
/// popup while its request stays out, the answer that comes later still counts for a user who stayed on the
/// step, and is dropped for one who left it or whose form went away.
@MainActor
struct SessionControllerDeadlineTests {
    private let credentials = TestFixtures.credentials
    private let code = "123456"

    private typealias Step<Outcome> = @MainActor (SessionController) async -> Outcome

    /// Starts `step` against a held pool and waits until its call is out and its deadline's timer is waiting.
    private func started<Outcome: Sendable>(_ harness: SessionHarness,
                                            _ step: @escaping Step<Outcome>) async -> Task<Outcome, Never> {
        harness.auth.holdsRequests = true
        let controller = harness.controller
        let task = Task { await step(controller) }
        await settle(until: { harness.auth.isHolding && !harness.deadline.held.isEmpty })
        return task
    }

    /// A sign-in the pool has not answered by its deadline: the form was released and its popup read.
    private func signInReleasedAtItsDeadline(_ harness: SessionHarness) async {
        let signIn = await started(harness) { await $0.signIn(withEmail: self.credentials) }
        await harness.passTheDeadline()
        #expect(await signIn.value == .failed)
        harness.errorCenter.dismiss()
    }

    /// The pool answers what it was holding, and everything queued behind it runs out.
    private func thePoolAnswers(_ harness: SessionHarness) async {
        harness.auth.releaseRequests()
        await harness.theRequestsEnd()
    }

    // MARK: A pool that does not answer in time

    @Test func aSignInNotAnsweredInTimeReleasesTheFormWithOnePopupAndStaysOut() async {
        let harness = SessionHarness()
        let signIn = await started(harness) { await $0.signIn(withEmail: self.credentials) }
        #expect(harness.deadline.held == [AppConfig.Auth.stepDeadline])
        #expect(harness.controller.authenticatingProvider == .email)

        await harness.passTheDeadline()

        #expect(await signIn.value == .failed)
        #expect(harness.errorCenter.current?.error == .authTimedOut)
        #expect(harness.controller.authenticatingProvider == nil, "the slot is given back")
        #expect(harness.controller.flight != nil, "the request the pool was asked is still out")
        #expect(harness.logger.count(in: .auth, at: .warning, mentioning: "no answer within the deadline") == 1)
        #expect(harness.logger.count(in: .auth, at: .warning, mentioning: "the sign-in request stays out") == 1)
        await thePoolAnswers(harness)
    }

    /// Every step of the form holds the slot under the same deadline; the new password's popup says what to do
    /// if the pool took it all the same.
    @Test func everyStepOfTheFormIsReleasedAtTheDeadline() async {
        let email = credentials.email, password = credentials.password, code = code
        let steps: [(run: Step<Bool>, popup: AppError)] = [
            ({ await $0.signUp(email: email, password: password) == .failed }, .authTimedOut),
            ({ await $0.confirmSignUp(email: email, code: code, password: password) == .failed }, .authTimedOut),
            ({ await $0.resendConfirmationCode(email: email) == .failed }, .authTimedOut),
            ({ await $0.requestPasswordReset(email: email) == false }, .authTimedOut),
            ({ await $0.confirmPasswordReset(email: email, code: code, newPassword: password) == .failed },
             .recovery(.resetUnanswered)),
        ]
        for (index, step) in steps.enumerated() {
            let harness = SessionHarness()
            let attempt = await started(harness, step.run)

            await harness.passTheDeadline()

            #expect(await attempt.value, "step \(index) answers as failed")
            #expect(harness.errorCenter.current?.error == step.popup, "step \(index)")
            #expect(harness.controller.authenticatingProvider == nil, "step \(index)")
            await thePoolAnswers(harness)
        }
    }

    /// An attempt that answers in time never meets its deadline: the timer is put away with it.
    @Test func anAnswerInTimeLeavesNoDeadlineBehind() async {
        let harness = SessionHarness()

        #expect(await harness.controller.signIn(withEmail: credentials) == .signedIn)
        await settle(until: { harness.deadline.held.isEmpty })

        #expect(harness.deadline.requested == [AppConfig.Auth.stepDeadline])
        #expect(harness.errorCenter.current == nil && harness.controller.flight == nil)
    }

    /// A provider that opens a sheet of its own, where a person types, is waited for as long as it takes.
    @Test func aProvidersOwnSheetHasNoDeadline() async {
        let harness = SessionHarness()
        harness.auth.holdsRequests = true
        let controller = harness.controller
        let signIn = Task { await controller.signIn(with: .apple) }
        await settle(until: { harness.auth.isHolding })

        #expect(harness.deadline.requested.isEmpty)

        harness.auth.releaseRequests()
        #expect(await signIn.value)
    }

    // MARK: The answer that comes after the deadline

    /// The user stayed on the step: the sign-in that lands late is the one they asked for.
    @Test func aSignInAnsweredAfterTheDeadlineStillSignsInWhileTheUserWaits() async {
        let harness = SessionHarness()
        await signInReleasedAtItsDeadline(harness)

        await thePoolAnswers(harness)

        #expect(harness.controller.state == .signedIn(TestFixtures.user))
        #expect(harness.auth.signOutCount == 0 && harness.errorCenter.current == nil)
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "Sign-in succeeded") == 1)
    }

    @Test func aRefusalAnsweredAfterTheDeadlineIsShownWhileTheUserWaits() async {
        let harness = SessionHarness()
        harness.auth.signInResult = .failure(.invalidCredentials)
        await signInReleasedAtItsDeadline(harness)

        await thePoolAnswers(harness)

        #expect(harness.errorCenter.current?.error == .invalidCredentials)
        #expect(harness.controller.state == .signedOut)
    }

    /// The pool took the new password late: the sign-in that follows it still runs for a user who stayed.
    @Test func aResetAnsweredAfterTheDeadlineStillSignsInWhileTheUserWaits() async {
        let harness = SessionHarness()
        let email = credentials.email
        let reset = await started(harness) {
            await $0.confirmPasswordReset(email: email, code: "123456", newPassword: "brand-new-one")
        }
        await harness.passTheDeadline()
        #expect(await reset.value == .failed)

        await thePoolAnswers(harness)

        #expect(harness.controller.state == .signedIn(TestFixtures.user))
        #expect(harness.auth.signInProviders.count == 1)
    }

    // MARK: A step that was left

    /// The user went back after the popup: the sign-in that lands is ended at the pool again, nobody is signed
    /// in and no second popup comes.
    @Test func aSignInAnsweredAfterItsStepWasLeftIsSignedOutAgainAndSignsNobodyIn() async {
        let harness = SessionHarness()
        harness.auth.answersCancelledCalls = true
        await signInReleasedAtItsDeadline(harness)

        harness.controller.dropUnansweredAttempt()
        await thePoolAnswers(harness)

        #expect(harness.auth.signOutEndings == [.unasked], "the late session is ended at the pool, nothing paid")
        #expect(harness.controller.state == .signedOut && harness.errorCenter.current == nil)
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "its step was left") == 1)
        #expect(harness.logger.count(in: .auth, at: .warning, mentioning: "after it was given up") == 1)
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "Sign-in succeeded") == 0)
    }

    /// Browsing as a guest after the popup is a choice too: the late sign-in does not take it back.
    @Test func aGuestChoiceMadeAfterTheDeadlineDropsTheSignInStillOut() async {
        let harness = SessionHarness()
        harness.auth.answersCancelledCalls = true
        await signInReleasedAtItsDeadline(harness)

        harness.controller.continueAsGuest()
        await thePoolAnswers(harness)

        #expect(harness.auth.signOutEndings == [.unasked])
        #expect(harness.controller.state == .guest && harness.store.stored == .guest)
    }

    /// The pool took the new password after its step was left: the sign-in that would follow never starts.
    @Test func aResetAnsweredAfterItsStepWasLeftSignsNobodyIn() async {
        let harness = SessionHarness()
        harness.auth.answersCancelledCalls = true
        let email = credentials.email
        let reset = await started(harness) {
            await $0.confirmPasswordReset(email: email, code: "123456", newPassword: "brand-new-one")
        }
        await harness.passTheDeadline()
        #expect(await reset.value == .failed)
        harness.errorCenter.dismiss()

        harness.controller.dropUnansweredAttempt()
        await thePoolAnswers(harness)

        #expect(harness.auth.signInProviders.isEmpty && harness.controller.state == .signedOut)
        #expect(harness.errorCenter.current == nil)
    }

    /// A failure that comes for a step the user left is nobody's to read.
    @Test func aFailureAnsweredAfterItsStepWasLeftRaisesNoPopup() async {
        let harness = SessionHarness()
        harness.auth.answersCancelledCalls = true
        harness.auth.signInResult = .failure(.invalidCredentials)
        await signInReleasedAtItsDeadline(harness)

        harness.controller.dropUnansweredAttempt()
        await thePoolAnswers(harness)

        #expect(harness.errorCenter.current == nil)
    }

    /// A request a caller is waiting on is that caller's: nobody else's leaving drops it.
    @Test func leavingAStepDropsNothingACallerIsStillWaitingOn() async {
        let harness = SessionHarness()
        let signIn = await started(harness) { await $0.signIn(withEmail: self.credentials) }

        harness.controller.dropUnansweredAttempt()
        harness.auth.releaseRequests()

        #expect(await signIn.value == .signedIn)
    }

    // MARK: A form that went away

    /// The sheet was dismissed while the pool was signing the user in: the sign-in that lands is undone, nobody
    /// is signed in behind the sheet's back, and nothing pops up.
    @Test func aSignInThatLandsAfterItsFormWentIsUndoneAndSaysNothing() async {
        let harness = SessionHarness()
        harness.auth.answersCancelledCalls = true
        let signIn = await started(harness) { await $0.signIn(withEmail: self.credentials) }

        signIn.cancel()
        harness.auth.releaseRequests()

        #expect(await signIn.value == .failed)
        #expect(harness.auth.signOutCount == 1)
        #expect(harness.controller.state == .signedOut && harness.errorCenter.current == nil)
    }

    /// The form is gone and the pool never answers: the slot is given back at the deadline, without a popup
    /// nobody is there to read.
    @Test func aDeadlinePassedForAFormThatWentRaisesNoPopup() async {
        let harness = SessionHarness()
        let signIn = await started(harness) { await $0.signIn(withEmail: self.credentials) }

        signIn.cancel()
        await harness.passTheDeadline()

        #expect(await signIn.value == .failed)
        #expect(harness.errorCenter.current == nil)
        #expect(harness.controller.authenticatingProvider == nil)
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "given up with its form") == 1)
        await thePoolAnswers(harness)
    }
}
