import Foundation
import Testing
@testable import lily

/// The sign-out slot over every way a session ends and every kind of request: an end the pool, a deleted account
/// or the launch's check brings holds a sign-in back like a sign-out does; a sign-up, a confirmation and a
/// password reset still out when an end begins sign nobody in; and a request that wakes into the next sign-out
/// goes on waiting, and is never sent once that one gave it up.
@MainActor
struct SessionControllerSlotEndsTests {
    private let other = AuthSession(user: AuthUser(id: "u-2", email: "other@example.com"))
    private let credentials = TestFixtures.credentials

    /// A harness with its user signed in and an observer listening; the next sign-in answers as `other`, and the
    /// pool holds whatever sign-out it is told.
    private func signedIn() async -> (harness: SessionHarness, observer: SpySessionObserver) {
        let harness = SessionHarness()
        let observer = SpySessionObserver()
        harness.controller.addObserver(observer)
        await harness.controller.signIn(with: .apple)
        harness.auth.signInResult = .success(other)
        harness.auth.holdsSignOut = true
        return (harness, observer)
    }

    /// The sign-in asked for while `ending` is parked at the pool is sent once the pool has answered.
    private func expectASignInWaitsOut(_ ending: Task<Void, Never>,
                                       in harness: SessionHarness,
                                       heardBy observer: SpySessionObserver) async {
        await settle { harness.auth.isHoldingSignOut }
        #expect(harness.controller.state == .signedOut && observer.endCount == 1, "the session ended on the device")
        let signingIn = Task { await harness.controller.signIn(with: .google) }
        await drain()
        #expect(harness.auth.calls == ["signIn", "signOut"] && harness.controller.state == .signedOut)
        #expect(harness.controller.authenticatingProvider == .google, "the request waits")

        harness.auth.releaseSignOut()
        await ending.value
        let signedIn = await signingIn.value

        #expect(signedIn && harness.controller.state == .signedIn(other.user))
        #expect(harness.auth.calls == ["signIn", "signOut", "signIn"], "the sign-in follows the pool's answer")
        #expect(observer.endCount == 1 && observer.signInsOverShell == [false, false])
    }

    /// A session the pool ended: the popup says so, and a sign-in tapped while the pool is told waits for it.
    @Test func aSignInWaitsOutASessionThePoolEnded() async {
        let (harness, observer) = await signedIn()
        let controller = harness.controller

        let ending = Task { await controller.endExpiredSession() }
        await expectASignInWaitsOut(ending, in: harness, heardBy: observer)

        #expect(harness.auth.signOutEndings == [.unasked] && observer.willEndCount == 1)
        #expect(harness.errorCenter.current?.error == .sessionExpired, "the end's own popup, and none for the sign-in")
    }

    /// A deleted account: no popup shows, the pool is told the account is gone, and a sign-in waits the same.
    @Test func aSignInWaitsOutADeletedAccountsEnd() async {
        let (harness, observer) = await signedIn()
        let controller = harness.controller
        controller.beginAccountDeletion()

        let ending = Task { await controller.endDeletedSession() }
        await expectASignInWaitsOut(ending, in: harness, heardBy: observer)

        #expect(harness.auth.signOutEndings == [.accountDeleted(account: TestFixtures.user.email)])
        #expect(observer.willEndCount == 1 && harness.errorCenter.current == nil && !controller.isDeletingAccount)
    }

    /// The launch's check finds the pool without the cached session and ends it on the device. A sign-in asked
    /// for inside that end's last word is sent once every observer has heard the end; the pool is told nothing.
    @Test func aSignInWaitsOutTheEndTheRestoreBrings() async {
        let harness = SessionHarness()
        harness.store.stored = .signedIn(TestFixtures.session)
        harness.auth.restoreResult = .success(nil)
        harness.auth.signInResult = .success(other)
        let controller = harness.makeController()
        let observer = SpySessionObserver()
        observer.holdsWillEnd = true
        controller.addObserver(observer)
        var stateWhenEnded: SessionState?
        observer.onSessionEnd = { stateWhenEnded = controller.state }

        let check = Task { await controller.restore() }
        await settle { observer.willEndCount == 1 }
        let signingIn = Task { await controller.signIn(with: .google) }
        await drain()
        #expect(controller.state == .signedIn(TestFixtures.user) && harness.auth.calls.isEmpty, "nobody signs in inside the end")

        observer.releaseWillEnd()
        await check.value
        let signedIn = await signingIn.value

        #expect(signedIn && controller.state == .signedIn(other.user) && stateWhenEnded == .signedOut)
        #expect(harness.auth.calls == ["signIn"] && observer.endCount == 1 && observer.signInsOverShell == [false])
    }

    /// A sign-up the pool was asked before a sign-out began makes the account all the same, and signs nobody in:
    /// its sign-in is never sent.
    @Test func aSignUpStillOutWhenASignOutBeginsSignsNobodyIn() async {
        let harness = parkedHarness()
        let signingUp = Task { await harness.controller.signUp(email: credentials.email, password: credentials.password) }
        await settle { harness.auth.signUpRequests.count == 1 }

        await harness.controller.signOut()
        harness.auth.releaseRequests()

        let outcome = await signingUp.value
        #expect(outcome == .failed)
        expectNobodySignedIn(by: harness, saying: "Sign-in via email not started: its attempt was given up")
    }

    /// A confirmation still out confirms the address and goes no further.
    @Test func aConfirmationStillOutWhenASignOutBeginsSignsNobodyIn() async {
        let harness = parkedHarness()
        let confirming = Task {
            await harness.controller.confirmSignUp(email: credentials.email, code: "123456", password: credentials.password)
        }
        await settle { harness.auth.confirmations.count == 1 }

        await harness.controller.signOut()
        harness.auth.releaseRequests()

        let outcome = await confirming.value
        #expect(outcome == .confirmedButSignInFailed)
        expectNobodySignedIn(by: harness, saying: "Sign-in via email not started: its attempt was given up")
    }

    /// A new password still out is taken by the pool, and nobody is signed in with it.
    @Test func aNewPasswordStillOutWhenASignOutBeginsSignsNobodyIn() async {
        let harness = parkedHarness()
        let resetting = Task {
            await harness.controller.confirmPasswordReset(email: credentials.email, code: "123456", newPassword: "another-horse")
        }
        await settle { harness.auth.resetConfirmations.count == 1 }

        await harness.controller.signOut()
        harness.auth.releaseRequests()

        let outcome = await resetting.value
        #expect(outcome == .resetWithoutSignIn)
        expectNobodySignedIn(by: harness, saying: "Password reset landed after it was given up: nobody is signed in")
    }

    /// The request for a reset's code still out is answered to nobody.
    @Test func aResetRequestStillOutWhenASignOutBeginsIsHeardByNobody() async {
        let harness = parkedHarness()
        let asking = Task { await harness.controller.requestPasswordReset(email: credentials.email) }
        await settle { harness.auth.resetEmails.count == 1 }

        await harness.controller.signOut()
        harness.auth.releaseRequests()

        let asked = await asking.value
        #expect(!asked)
        expectNobodySignedIn(by: harness, saying: "Password reset asked")
    }

    /// A harness whose pool parks every request but the sign-out and answers it even when it was given up, as
    /// the pool does once a request has left.
    private func parkedHarness() -> SessionHarness {
        let harness = SessionHarness()
        harness.auth.holdsRequests = true
        harness.auth.answersCancelledCalls = true
        return harness
    }

    private func expectNobodySignedIn(by harness: SessionHarness,
                                      saying line: String,
                                      sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(harness.controller.state == .signedOut && harness.auth.calls == ["signOut"], sourceLocation: sourceLocation)
        #expect(harness.controller.authenticatingProvider == nil && harness.errorCenter.current == nil,
                sourceLocation: sourceLocation)
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "given up: a session is ending") == 1,
                sourceLocation: sourceLocation)
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: line) == 1, sourceLocation: sourceLocation)
    }

    /// A request waiting behind one sign-out wakes into the next, which began the moment the first was over: it
    /// goes on waiting, the second gives it up before it was ever sent, and it is never sent.
    @Test func aRequestWaitingAcrossTwoSignOutsIsGivenUpByTheSecondAndNeverSent() async {
        let (harness, observer) = await signedIn()
        let controller = harness.controller
        let first = Task { await controller.signOut() }
        await settle { harness.auth.isHoldingSignOut }
        // Queued ahead of the request, so it runs first when the sign-out ends, and begins the next in that turn.
        let second = Task {
            await controller.signOutInFlightEnds()
            await controller.signOut()
        }
        await drain()
        let signingIn = Task { await controller.signIn(with: .google) }
        await drain()

        harness.auth.releaseSignOut()
        harness.auth.holdsSignOut = true
        await first.value
        await settle { harness.auth.signOutCount == 2 && harness.auth.isHoldingSignOut }
        #expect(harness.auth.calls == ["signIn", "signOut", "signOut"], "not sent between the two")
        #expect(controller.authenticatingProvider == .google && controller.state == .signedOut)
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "given up: a session is ending") == 1)

        harness.auth.releaseSignOut()
        await second.value
        let signedIn = await signingIn.value

        #expect(!signedIn && controller.state == .signedOut && controller.authenticatingProvider == nil)
        #expect(harness.auth.calls == ["signIn", "signOut", "signOut"], "never sent")
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "given up while it waited its turn: never sent") == 1)
        #expect(observer.endCount == 2 && observer.signInsOverShell == [false] && harness.errorCenter.current == nil)
    }
}
