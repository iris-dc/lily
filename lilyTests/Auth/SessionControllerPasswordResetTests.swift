import Foundation
import Testing
@testable import lily

/// The password reset: asking for the code, setting the new password with it, and what a double submit, a lost
/// answer, a dismissed form and an expired code each come to.
@MainActor
struct SessionControllerPasswordResetTests {
    let email = TestFixtures.credentials.email
    let newPassword = "brand-new-password"
    let code = "123456"

    var newCredentials: EmailCredentials { EmailCredentials(email: email, password: newPassword) }

    func confirm(_ harness: SessionHarness) async -> PasswordResetOutcome {
        await harness.controller.confirmPasswordReset(email: email, code: code, newPassword: newPassword)
    }

    /// No line of the reset may carry the address, the code or a password.
    func expectNothingPersonalLogged(_ harness: SessionHarness, sourceLocation: SourceLocation = #_sourceLocation) {
        for line in harness.logger.entries.map(\.message) {
            #expect(!line.localizedCaseInsensitiveContains(email) && !line.contains(newPassword) && !line.contains(code),
                    "leaked in: \(line)",
                    sourceLocation: sourceLocation)
        }
    }

    // MARK: Asking

    @Test func aResetIsAskedOfThePoolOnceAndSaidInOneLine() async {
        let harness = SessionHarness()

        let asked = await harness.controller.requestPasswordReset(email: email)

        #expect(asked)
        #expect(harness.auth.resetEmails == [email])
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "Password reset asked") == 1)
        #expect(harness.errorCenter.current == nil)
        #expect(harness.controller.state == .signedOut && harness.controller.authenticatingProvider == nil)
        expectNothingPersonalLogged(harness)
    }

    /// Judged on the device: nothing is sent, the popup says what is missing.
    @Test(arguments: ["", "   ", "not-an-address", "two@@example.com"])
    func aResetWithoutAValidAddressIsRefusedBeforeThePoolIsAsked(typed: String) async {
        let harness = SessionHarness()

        let asked = await harness.controller.requestPasswordReset(email: typed)

        #expect(!asked)
        #expect(harness.auth.resetEmails.isEmpty)
        #expect(harness.errorCenter.current?.error == .recovery(.emailNeeded))
        #expect(harness.logger.count(in: .auth, at: .warning, mentioning: "Password reset not asked") == 1)
        #expect(harness.logger.messages(in: .auth, at: .error).isEmpty)
    }

    /// `nonisolated`: `@Test(arguments:)` reads it off the main actor.
    nonisolated private static let requestFailures: [(AppError, LogLevel)] = [
        (.tooManyAttempts, .warning), (.network, .warning), (.recovery(.resetFailed), .error),
    ]

    /// A limit to wait out and a lost connection are what the form expects; anything else is a fault.
    @Test(arguments: requestFailures)
    func aFailedRequestIsShownAndLoggedOnceAtItsLevel(failure: AppError, level: LogLevel) async {
        let harness = SessionHarness()
        harness.auth.resetError = failure

        let asked = await harness.controller.requestPasswordReset(email: email)

        #expect(!asked)
        #expect(harness.errorCenter.current?.error == failure)
        let word = level == .warning ? "refused" : "failed"
        #expect(harness.logger.count(in: .auth, at: level, mentioning: "Password reset request", word) == 1)
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "Password reset asked") == 0)
        #expect(harness.controller.authenticatingProvider == nil)
        expectNothingPersonalLogged(harness)
    }

    /// A lost answer to the request is shown as what it is; asking again is safe, the pool mails a newer code.
    @Test func aRequestWhoseAnswerWasLostCanBeRepeated() async {
        let harness = SessionHarness()
        harness.auth.resetError = .network
        #expect(await harness.controller.requestPasswordReset(email: email) == false)
        #expect(harness.errorCenter.current?.error == .network)

        harness.auth.resetError = nil
        #expect(await harness.controller.requestPasswordReset(email: email))
        #expect(harness.auth.resetEmails == [email, email])
    }

    @Test func aSecondRequestWhileOneIsOutIsTurnedAwayBeforeThePool() async {
        let harness = SessionHarness()
        harness.auth.holdsRequests = true

        let first = Task { await harness.controller.requestPasswordReset(email: email) }
        await settle(until: { harness.auth.isHolding })
        let second = await harness.controller.requestPasswordReset(email: email)
        harness.auth.releaseRequests()

        #expect(await first.value)
        #expect(!second)
        #expect(harness.auth.resetEmails == [email], "one mail, not two")
        #expect(harness.errorCenter.current == nil)
        #expect(harness.logger.count(in: .auth, at: .debug, mentioning: "Ignored authentication") == 1)
    }

    /// The pool answers although the form is gone; whatever it answers, the dismissed form hears nothing and no
    /// popup comes up over the screen the user went to.
    @Test(arguments: [AppError?.none, .network, .tooManyAttempts])
    func aRequestWhoseFormWasDismissedSaysNothing(answer: AppError?) async {
        let harness = SessionHarness()
        harness.auth.holdsRequests = true
        harness.auth.answersCancelledCalls = true
        harness.auth.resetError = answer

        let request = Task { await harness.controller.requestPasswordReset(email: email) }
        await settle(until: { harness.auth.isHolding })
        request.cancel()
        harness.auth.releaseRequests()
        await harness.theRequestsEnd()

        #expect(await request.value == false)
        #expect(harness.errorCenter.current == nil)
        #expect(harness.logger.messages(in: .auth, at: .warning).isEmpty)
        #expect(harness.logger.messages(in: .auth, at: .error).isEmpty)
        #expect(harness.controller.authenticatingProvider == nil)
    }
}
