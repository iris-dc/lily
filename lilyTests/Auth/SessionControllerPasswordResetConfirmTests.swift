import Foundation
import Testing
@testable import lily

/// Setting the new password with the emailed code: the sign-in that follows, and what a refused code, an expired
/// one, a lost answer, a second submit and a dismissed form each come to.
extension SessionControllerPasswordResetTests {
    @Test func confirmSetsThePasswordThenSignsInWithItAsAnAccountThatExisted() async {
        let harness = SessionHarness()
        let observer = SpySessionObserver()
        harness.controller.addObserver(observer)

        let outcome = await confirm(harness)

        #expect(outcome == .signedIn)
        #expect(harness.auth.resetConfirmations
            == [FakeAuthService.ResetConfirmation(email: email, code: code, newPassword: newPassword)])
        #expect(harness.auth.signInProviders == [.email(newCredentials)])
        #expect(harness.controller.state == .signedIn(TestFixtures.user))
        #expect(harness.controller.authenticatingProvider == nil)
        #expect(observer.signInsOfNewAccounts == [false])
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "Password reset confirmed") == 1)
        #expect(harness.errorCenter.current == nil)
        expectNothingPersonalLogged(harness)
    }

    /// The code is spent, so the form must not offer it again: it returns to sign-in, and the failed sign-in has
    /// shown its own popup, the only one.
    @Test func aResetWhoseSignInDidNotLandAnswersResetWithoutSignIn() async {
        let harness = SessionHarness()
        harness.auth.signInResult = .failure(.network)

        let outcome = await confirm(harness)

        #expect(outcome == .resetWithoutSignIn)
        #expect(harness.auth.signInProviders == [.email(newCredentials)])
        #expect(harness.errorCenter.current?.error == .network)
        #expect(harness.controller.state == .signedOut)
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "returns to sign-in") == 1)
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "Password reset confirmed") == 2,
                "the confirmation's line and the return's")
    }

    /// `nonisolated`: `@Test(arguments:)` reads it off the main actor.
    nonisolated private static let refusals: [AppError] = [
        .invalidConfirmationCode, .recovery(.codeExpired), .recovery(.passwordNotAccepted), .tooManyAttempts,
    ]

    /// A wrong code, an expired one, a password the pool refuses and a limit each keep the step: no sign-in is
    /// tried, the popup says which, and the line is a warning, since the form expects them.
    @Test(arguments: refusals)
    func aRefusedResetKeepsTheStepAndTriesNoSignIn(refusal: AppError) async {
        let harness = SessionHarness()
        harness.auth.confirmResetError = refusal

        let outcome = await confirm(harness)

        #expect(outcome == .failed)
        #expect(harness.auth.signInProviders.isEmpty)
        #expect(harness.controller.state == .signedOut && harness.controller.authenticatingProvider == nil)
        #expect(harness.errorCenter.current?.error == refusal)
        #expect(harness.logger.count(in: .auth, at: .warning, mentioning: "Password reset refused") == 1)
        #expect(harness.logger.messages(in: .auth, at: .error).isEmpty)
        #expect(harness.logger.count(in: .auth, mentioning: "Password reset confirmed") == 0)
        expectNothingPersonalLogged(harness)
    }

    /// An expired code is answered with its own copy, and a new code then sets the password.
    @Test func anExpiredCodeIsToldApartAndANewCodeSetsThePassword() async {
        let harness = SessionHarness()
        harness.auth.confirmResetError = .recovery(.codeExpired)
        #expect(await confirm(harness) == .failed)
        #expect(harness.errorCenter.current.map { ErrorMessageMapper.message(for: $0.error).title } == "That code has expired")

        #expect(await harness.controller.requestPasswordReset(email: email))
        harness.auth.confirmResetError = nil
        let outcome = await harness.controller.confirmPasswordReset(email: email, code: "654321", newPassword: newPassword)

        #expect(outcome == .signedIn)
        #expect(harness.auth.resetConfirmations.map(\.code) == [code, "654321"])
    }

    /// The pool commits before it answers, so a lost answer may hide a reset that landed. It is shown as the network
    /// failure it is and nothing else changes; the pool's answer to a repeat decides.
    @Test func aLostAnswerIsShownAsTheNetworkAndARepeatIsDecidedByThePool() async {
        let harness = SessionHarness()
        harness.auth.confirmResetError = .network

        #expect(await confirm(harness) == .failed)
        #expect(harness.errorCenter.current?.error == .network)
        #expect(harness.auth.signInProviders.isEmpty && harness.controller.state == .signedOut)
        #expect(harness.logger.count(in: .auth, at: .warning, mentioning: "Password reset refused") == 1)

        // The first one had not landed: the same code sets the password now.
        harness.auth.confirmResetError = nil
        #expect(await confirm(harness) == .signedIn)
    }

    /// The other half of a lost answer: the first one had landed, so the code is spent and the repeat is told to
    /// ask for a new one, which sets the password again.
    @Test func aRepeatAfterALostAnswerThatHadLandedIsToldTheCodeIsSpent() async {
        let harness = SessionHarness()
        harness.auth.confirmResetError = .network
        #expect(await confirm(harness) == .failed)

        harness.auth.confirmResetError = .recovery(.codeExpired)
        #expect(await confirm(harness) == .failed)

        #expect(harness.errorCenter.current?.error == .recovery(.codeExpired))
        #expect(harness.auth.signInProviders.isEmpty, "no password is tried on a guess")
        #expect(harness.controller.state == .signedOut)
    }

    /// A failure without a name of its own reads as a failed reset, never as a failed sign-in, and is a fault.
    @Test func anUnnamedFailureReadsAsAFailedResetAndLogsAtError() async {
        let harness = SessionHarness()
        harness.auth.confirmResetError = .unknown

        #expect(await confirm(harness) == .failed)

        #expect(harness.errorCenter.current?.error == .recovery(.resetFailed))
        #expect(harness.logger.count(in: .auth, at: .error, mentioning: "Password reset failed") == 1)
    }

    @Test func aSecondConfirmWhileOneIsOutIsTurnedAwayBeforeThePool() async {
        let harness = SessionHarness()
        harness.auth.holdsRequests = true

        let first = Task { await confirm(harness) }
        await settle(until: { harness.auth.isHolding })
        let second = await confirm(harness)
        let provider = await harness.controller.signIn(with: .apple)
        harness.auth.releaseRequests()

        #expect(await first.value == .signedIn)
        #expect(second == .failed && !provider, "the slot is the reset's until it ends")
        #expect(harness.auth.resetConfirmations.count == 1)
        #expect(harness.auth.signInProviders == [.email(newCredentials)])
    }

    /// The pool took the new password although the sheet was swiped away: the reset stands, but nobody is signed
    /// in behind the user's back and nothing pops up. The new password signs in whenever they come back. The
    /// caller that went away is not kept waiting for it: it hears nothing of the request.
    @Test func aResetThatLandedAfterItsFormWasDismissedSignsNobodyIn() async {
        let harness = SessionHarness()
        harness.auth.holdsRequests = true
        harness.auth.answersCancelledCalls = true

        let reset = Task { await confirm(harness) }
        await settle(until: { harness.auth.isHolding })
        reset.cancel()
        harness.auth.releaseRequests()
        await harness.theRequestsEnd()

        #expect(await reset.value == .failed)
        #expect(harness.auth.resetConfirmations.count == 1, "the pool took it")
        #expect(harness.auth.signInProviders.isEmpty)
        #expect(harness.controller.state == .signedOut && harness.controller.authenticatingProvider == nil)
        #expect(harness.errorCenter.current == nil)
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "landed after it was given up") == 1)
    }

    /// A refusal that arrives after the form is gone is nobody's to read.
    @Test func aRefusalAfterItsFormWasDismissedShowsNoPopup() async {
        let harness = SessionHarness()
        harness.auth.holdsRequests = true
        harness.auth.answersCancelledCalls = true
        harness.auth.confirmResetError = .invalidConfirmationCode

        let reset = Task { await confirm(harness) }
        await settle(until: { harness.auth.isHolding })
        reset.cancel()
        harness.auth.releaseRequests()
        await harness.theRequestsEnd()

        #expect(await reset.value == .failed)
        #expect(harness.errorCenter.current == nil)
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "Password reset cancelled") == 1)
        #expect(harness.logger.messages(in: .auth, at: .warning).isEmpty)
    }
}
