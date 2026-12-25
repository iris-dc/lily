import Foundation
import Testing
@testable import lily

/// What reaches the pool's client when its calls take long. Amplify hears no cancellation and runs one call at a
/// time, so the session does the same on purpose: a repeat of the request still out joins it, a different one
/// waits its turn behind it, and one given up while it waited is never sent. Run over the real service and a
/// scripted client, so "never sent" is what the client saw.
@MainActor
struct SessionControllerRequestQueueTests {
    private let credentials = TestFixtures.credentials
    private let code = "123456"

    private typealias Step = @MainActor (SessionController) async -> Bool

    /// One step of the form: its call (true when it was answered as busy or failed) and how often the pool's
    /// client was asked for it.
    private struct FormStep {
        let name: String
        let run: Step
        let reached: @MainActor (FakeCognitoClient) -> Int
    }

    private var steps: [FormStep] {
        let email = credentials.email, password = credentials.password, code = code
        return [
            FormStep(name: "sign-up",
                     run: { await $0.signUp(email: email, password: password) == .failed },
                     reached: { $0.signUps.count }),
            FormStep(name: "confirmation",
                     run: { await $0.confirmSignUp(email: email, code: code, password: password) == .failed },
                     reached: { $0.confirmations.count }),
            FormStep(name: "resend",
                     run: { await $0.resendConfirmationCode(email: email) == .failed },
                     reached: { $0.resendEmails.count }),
            FormStep(name: "reset request",
                     run: { await $0.requestPasswordReset(email: email) == false },
                     reached: { $0.resetEmails.count }),
            FormStep(name: "new password",
                     run: { await $0.confirmPasswordReset(email: email, code: code, newPassword: password) == .failed },
                     reached: { $0.resetConfirmations.count }),
        ]
    }

    /// Starts `step` and waits until a caller holds the slot with its deadline's timer waiting.
    private func started(_ harness: PoolSessionHarness, _ step: @escaping Step) async -> Task<Bool, Never> {
        let controller = harness.controller
        let task = Task { await step(controller) }
        await settle(until: { harness.controller.authenticatingProvider == .email && !harness.deadline.held.isEmpty })
        return task
    }

    /// A sign-in the client holds, released from the form at its deadline: the request is still out.
    private func harnessWithASignInStillOut() async -> PoolSessionHarness {
        let harness = PoolSessionHarness()
        harness.client.holdsRequests = true
        let credentials = credentials
        let signIn = await started(harness) { await $0.signIn(withEmail: credentials) == .failed }
        await settle(until: { harness.client.isHolding })
        await harness.passTheDeadline()
        #expect(await signIn.value)
        harness.errorCenter.dismiss()
        return harness
    }

    private func thePoolAnswers(_ harness: PoolSessionHarness) async {
        harness.client.releaseRequests()
        await harness.theRequestsEnd()
    }

    // MARK: Given up while it waited its turn

    /// The case the deadline is for: a stalled call, a second step tried behind it and given up too. When the
    /// first call ends, the second must not go out after all: no mail, no password set, no account made.
    @Test func aStepGivenUpWhileItWaitedBehindAStalledCallNeverReachesThePool() async {
        for step in steps {
            let harness = await harnessWithASignInStillOut()

            let second = await started(harness, step.run)
            #expect(step.reached(harness.client) == 0, "\(step.name) waits its turn")
            await harness.passTheDeadline()
            #expect(await second.value, "\(step.name) is answered as given up")
            #expect(harness.errorCenter.current != nil, "\(step.name) has its popup")

            await thePoolAnswers(harness)

            #expect(step.reached(harness.client) == 0, "\(step.name) was never sent")
            #expect(harness.logger.count(in: .auth, at: .info, mentioning: "never sent") == 1, "\(step.name)")
            #expect(harness.logger.count(in: .auth, at: .warning, mentioning: "request was never sent") == 1, "\(step.name)")
        }
    }

    /// The same for a second sign-in, with another password: the first is still out, the second never follows it.
    @Test func aSecondSignInGivenUpWhileItWaitedNeverReachesThePool() async {
        let harness = await harnessWithASignInStillOut()
        let other = EmailCredentials(email: credentials.email, password: "another-password")

        let second = await started(harness) { await $0.signIn(withEmail: other) == .failed }
        await harness.passTheDeadline()
        #expect(await second.value)
        await thePoolAnswers(harness)

        #expect(harness.client.signIns == [credentials])
        #expect(harness.controller.state == .signedOut && !harness.client.signedIn, "the first, dropped, was undone")
    }

    /// A caller that went away while its request waited its turn takes the request with it.
    @Test func aStepWhoseFormWentWhileItWaitedNeverReachesThePool() async {
        let harness = await harnessWithASignInStillOut()
        let email = credentials.email

        let second = await started(harness) { await $0.requestPasswordReset(email: email) == false }
        second.cancel()
        await thePoolAnswers(harness)

        #expect(await second.value)
        #expect(harness.client.resetEmails.isEmpty && harness.errorCenter.current == nil)
    }

    /// A step that waited its turn and was not given up is sent once the call before it has ended, and only then.
    @Test func aStepThatWaitedItsTurnIsSentOnceTheCallBeforeItEnded() async {
        let harness = await harnessWithASignInStillOut()
        let email = credentials.email

        let second = await started(harness) { await $0.requestPasswordReset(email: email) }
        #expect(harness.client.resetEmails.isEmpty, "the pool is never asked two things at once")
        harness.client.releaseRequests()

        #expect(await second.value)
        #expect(harness.client.resetEmails == [email])
    }

    // MARK: A repeat of the request still out

    /// "Taking longer than usual", then the same tap again: the pool is not asked a second time, and the answer
    /// of the one request is shown when it comes.
    @Test func aRepeatOfTheSignInStillOutJoinsItAndIsShownItsAnswer() async {
        let harness = await harnessWithASignInStillOut()
        let credentials = credentials

        let repeated = await started(harness) { await $0.signIn(withEmail: credentials) == .signedIn }
        #expect(harness.deadline.held == [AppConfig.Auth.stepDeadline], "the repeat waits under a deadline of its own")
        harness.client.releaseRequests()

        #expect(await repeated.value, "the repeat is told the answer")
        #expect(harness.client.signIns == [credentials], "one request reached the pool")
        #expect(harness.controller.state.isSignedIn && harness.client.signedIn)
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "still on its way") == 1)
    }

    /// Every step joins its own request: three taps on a stalled connection are one mail, one code used, one account.
    @Test func aRepeatOfAnyStepStillOutIsNotSentAgain() async {
        for step in steps {
            let harness = PoolSessionHarness()
            harness.client.holdsRequests = true
            let first = await started(harness, step.run)
            await settle(until: { harness.client.isHolding })
            await harness.passTheDeadline()
            #expect(await first.value, "\(step.name)")
            harness.errorCenter.dismiss()

            let repeated = await started(harness, step.run)
            await harness.passTheDeadline()
            #expect(await repeated.value, "\(step.name): the repeat is released at its own deadline")
            let third = await started(harness, step.run)
            harness.client.releaseRequests()
            _ = await third.value
            await harness.theRequestsEnd()

            #expect(step.reached(harness.client) == 1, "\(step.name) reached the pool once")
        }
    }

    /// A repeat with something else typed is another request: it does not take the first one's answer for its own.
    @Test func aRepeatWithAnotherPasswordIsNotJoinedToTheFirst() async {
        let harness = await harnessWithASignInStillOut()
        let other = EmailCredentials(email: credentials.email, password: "another-password")

        let second = await started(harness) { await $0.signIn(withEmail: other) == .signedIn }
        harness.client.releaseRequests()

        #expect(await second.value)
        #expect(harness.client.signIns == [credentials, other])
        #expect(harness.client.calls == ["signIn", "signOut", "signIn"], "the first is undone before the second is sent")
    }

    /// A mistyped address put right after the popup is another request: it waits its turn and is not shown the
    /// first one's answer.
    @Test func aRepeatWithACorrectedAddressIsNotJoinedToTheFirst() async {
        let harness = await harnessWithASignInStillOut()
        let corrected = EmailCredentials(email: "jane.d@example.com", password: credentials.password)

        let second = await started(harness) { await $0.signIn(withEmail: corrected) == .signedIn }
        #expect(harness.client.signIns == [credentials], "the corrected address waits its turn")
        harness.client.releaseRequests()

        #expect(await second.value)
        #expect(harness.client.signIns == [credentials, corrected])
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "still on its way") == 0, "nothing was joined")
    }

    /// The address is one account whatever its case: retyped, it is the same request.
    @Test func aRepeatWithTheAddressRetypedInAnotherCaseIsTheSameRequest() async {
        let harness = await harnessWithASignInStillOut()
        let retyped = EmailCredentials(email: " \(credentials.email.uppercased()) ", password: credentials.password)

        let repeated = await started(harness) { await $0.signIn(withEmail: retyped) == .signedIn }
        harness.client.releaseRequests()

        #expect(await repeated.value)
        #expect(harness.client.signIns.count == 1)
    }

    // MARK: The pause between mails, asked when the turn comes

    /// "Forgot password?" on a stalled connection, left and tapped again: the first request's mail is noted when
    /// it lands, and the one that waited behind it asks for no second mail.
    @Test func aResetRequestThatWaitedBehindItsOwnTwinAsksForNoSecondMail() async {
        let harness = PoolSessionHarness()
        harness.client.holdsRequests = true
        let email = credentials.email
        let first = await started(harness) { await $0.requestPasswordReset(email: email) == false }
        await settle(until: { harness.client.isHolding })
        await harness.passTheDeadline()
        #expect(await first.value)
        harness.errorCenter.dismiss()
        harness.controller.dropUnansweredAttempt()

        let second = await started(harness) { await $0.requestPasswordReset(email: email) }
        harness.client.releaseRequests()

        #expect(await second.value, "the code that was mailed stands")
        #expect(harness.client.resetEmails == [email])
    }

    @Test func noLineOfItCarriesWhatWasTyped() async {
        let harness = await harnessWithASignInStillOut()
        let credentials = credentials
        let repeated = await started(harness) { await $0.signIn(withEmail: credentials) == .signedIn }
        await harness.passTheDeadline()
        _ = await repeated.value
        await thePoolAnswers(harness)

        for line in harness.logger.entries.map(\.message) {
            #expect(!line.localizedCaseInsensitiveContains(credentials.email), "leaked in: \(line)")
            #expect(!line.contains(credentials.password), "leaked in: \(line)")
        }
    }
}
