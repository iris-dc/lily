import Foundation
import Testing
@testable import lily

/// The pool's part of a sign-out: the session has ended on the device and the landing takes touches while the
/// pool is still being told. It is the one stretch of a sign-out a person can act in, and the sign-out slot is
/// held through it: nothing is asked of the pool, nobody is signed in and no second sign-out starts until the
/// pool has answered, or failed to. The last word's stretch is in `SessionControllerSignOutSlotTests`.
@MainActor
struct SessionControllerPoolSignOutTests {
    private let other = AuthSession(user: AuthUser(id: "u-2", email: "other@example.com"))

    /// A harness with its user signed in, whose sign-out has ended the session on the device and is parked at
    /// the pool; the next sign-in answers as `other`.
    private func signingOutAtThePool(_ harness: SessionHarness) async -> Task<Void, Never> {
        await harness.controller.signIn(with: .apple)
        harness.auth.signInResult = .success(other)
        harness.auth.holdsSignOut = true
        let controller = harness.controller
        let signingOut = Task { await controller.signOut() }
        await settle { harness.auth.isHoldingSignOut }
        return signingOut
    }

    /// A sign-in tapped on the landing while the pool is still being told is sent once the pool has answered,
    /// whatever it answered: a sign-out the pool refuses is over all the same, and the request goes on.
    @Test(arguments: [false, true])
    func aSignInAskedForWhileThePoolIsBeingToldIsSentOnceItHasAnswered(poolRefuses: Bool) async {
        let harness = SessionHarness()
        let observer = SpySessionObserver()
        harness.controller.addObserver(observer)
        harness.auth.signOutError = poolRefuses ? .network : nil
        let signingOut = await signingOutAtThePool(harness)
        #expect(harness.controller.state == .signedOut && observer.endCount == 1, "the session ended on the device")

        let signingIn = Task { await harness.controller.signIn(with: .google) }
        await drain()
        #expect(harness.auth.calls == ["signIn", "signOut"], "nothing is asked while the pool is being told")
        #expect(harness.controller.state == .signedOut && harness.controller.authenticatingProvider == .google)

        harness.auth.releaseSignOut()
        await signingOut.value
        let signedIn = await signingIn.value

        #expect(signedIn && harness.controller.state == .signedIn(other.user))
        #expect(harness.auth.calls == ["signIn", "signOut", "signIn"], "the sign-in follows the pool's answer")
        #expect(observer.willEndCount == 1 && observer.endCount == 1 && observer.signInsOverShell == [false, false])
        #expect(harness.logger.hasLine(in: .auth, at: .warning, mentioning: "Remote sign-out failed") == poolRefuses)
        #expect(harness.errorCenter.current == nil)
    }

    /// A second sign-out while the pool is being told is turned away before its preparation: no observer has a
    /// second last word, the pool is not told twice, and a request waiting for the first is not let through.
    @Test func aSecondSignOutWhileThePoolIsBeingToldIsTurnedAwayAndWakesNobody() async {
        let harness = SessionHarness()
        let observer = SpySessionObserver()
        harness.controller.addObserver(observer)
        let first = await signingOutAtThePool(harness)
        let signingIn = Task { await harness.controller.signIn(with: .google) }
        await drain()
        var prepared = 0

        let second = Task { await harness.controller.signOut { prepared += 1 } }
        await drain()
        #expect(prepared == 0 && observer.willEndCount == 1 && observer.endCount == 1 && harness.auth.signOutCount == 1)
        #expect(harness.auth.calls == ["signIn", "signOut"] && harness.controller.state == .signedOut, "the request still waits")
        #expect(harness.logger.messages(in: .auth, at: .debug).contains { $0.contains("another sign-out is in progress") })

        harness.auth.releaseSignOut()
        await first.value
        await second.value
        let signedIn = await signingIn.value

        #expect(signedIn && harness.controller.state == .signedIn(other.user))
        #expect(harness.auth.calls == ["signIn", "signOut", "signIn"] && observer.willEndCount == 1)
    }

    /// The launch's check was still out when the person signed in and out again. Its answer, a pool session,
    /// arrives while the pool is being told to end it: it signs nobody in.
    @Test func aRestoreAnswerWhileThePoolIsBeingToldSignsNobodyIn() async {
        let harness = SessionHarness()
        let observer = SpySessionObserver()
        harness.controller.addObserver(observer)
        harness.auth.restoreResult = .success(TestFixtures.session)
        harness.auth.holdsRequests = true
        let controller = harness.controller
        let check = Task { await controller.restore() }
        await settle { harness.auth.restoreCount == 1 }
        // The check stays out; the calls that follow are answered.
        harness.auth.holdsRequests = false
        let signingOut = await signingOutAtThePool(harness)

        harness.auth.releaseRequests()
        await check.value
        #expect(harness.controller.state == .signedOut && observer.restoreCount == 0)
        #expect(harness.logger.messages(in: .auth, at: .debug).contains { $0.contains("A sign-out is running") })

        harness.auth.releaseSignOut()
        await signingOut.value
        #expect(harness.controller.state == .signedOut && observer.endCount == 1 && observer.signInsOverShell == [false])
        #expect(harness.auth.signOutEndings == [.userSignedOut(account: TestFixtures.user.email)])
    }

    /// The email form's sign-in waits behind the pool's answer under its step's deadline, like any request
    /// waiting its turn: past it the form is given back with the popup and the request is never sent. The same
    /// tap again, still before the pool has answered, is sent once it has, and signs in.
    @Test func anEmailSignInPastItsDeadlineBehindThePoolIsNeverSentAndTheNextTapIs() async {
        let harness = SessionHarness()
        let credentials = TestFixtures.credentials
        let signingOut = await signingOutAtThePool(harness)

        let signingIn = Task { await harness.controller.signIn(withEmail: credentials) }
        await harness.passTheDeadline()
        let first = await signingIn.value
        #expect(first == .failed && harness.errorCenter.current?.error == .authTimedOut)
        #expect(harness.controller.authenticatingProvider == nil && harness.auth.calls == ["signIn", "signOut"])
        #expect(harness.logger.count(in: .auth, at: .warning, mentioning: "the sign-in request was never sent") == 1)

        harness.errorCenter.dismiss()
        let again = Task { await harness.controller.signIn(withEmail: credentials) }
        await drain()
        #expect(harness.auth.calls == ["signIn", "signOut"] && harness.controller.state == .signedOut)
        harness.auth.releaseSignOut()
        await signingOut.value
        let second = await again.value

        #expect(second == .signedIn && harness.controller.state == .signedIn(other.user))
        #expect(harness.auth.calls == ["signIn", "signOut", "signIn"], "the request given up was never sent")
        #expect(harness.errorCenter.current == nil)
    }

    /// Apple's and Google's sign-in wait for their turn under the same deadline as the email form's: past it
    /// the buttons are given back with the popup and the request is never sent. The same tap again, still
    /// before the pool has answered, is sent once it has, and signs in.
    @Test(arguments: [false, true])
    func aProviderSignInPastTheDeadlineBehindThePoolIsNeverSentAndTheNextTapIs(google: Bool) async {
        let harness = SessionHarness()
        let provider: AuthProvider = google ? .google : .apple
        let signingOut = await signingOutAtThePool(harness)

        let signingIn = Task { await harness.controller.signIn(with: provider) }
        await harness.passTheDeadline()
        let first = await signingIn.value
        #expect(!first && harness.errorCenter.current?.error == .authTimedOut)
        #expect(harness.controller.authenticatingProvider == nil && harness.auth.calls == ["signIn", "signOut"])
        #expect(harness.logger.count(in: .auth, at: .warning, mentioning: "the sign-in request was never sent") == 1)

        harness.errorCenter.dismiss()
        let again = Task { await harness.controller.signIn(with: provider) }
        await drain()
        #expect(harness.auth.calls == ["signIn", "signOut"] && harness.controller.state == .signedOut)
        harness.auth.releaseSignOut()
        await signingOut.value
        let second = await again.value

        #expect(second && harness.controller.state == .signedIn(other.user))
        #expect(harness.auth.calls == ["signIn", "signOut", "signIn"], "the request given up was never sent")
        #expect(harness.errorCenter.current == nil)
    }

    /// The deadline is for the turn alone. Once the pool is asked, a provider's sign-in is waited for to its
    /// end, since its sheet takes a person's time: the deadline that passes then gives nothing back.
    @Test func aProviderSignInSentAfterItsTurnOutlastsTheDeadline() async {
        let harness = SessionHarness()
        let signingOut = await signingOutAtThePool(harness)
        let signingIn = Task { await harness.controller.signIn(with: .google) }
        await drain()
        harness.auth.holdsRequests = true
        harness.auth.releaseSignOut()
        await signingOut.value
        await settle { harness.auth.calls == ["signIn", "signOut", "signIn"] }

        await harness.passTheDeadline()
        await drain()
        #expect(harness.controller.authenticatingProvider == .google && harness.errorCenter.current == nil)

        harness.auth.releaseRequests()
        let signedIn = await signingIn.value
        #expect(signedIn && harness.controller.state == .signedIn(other.user))
    }

    /// With nothing to wait behind, a provider's sign-in sets no deadline at all.
    @Test func aProviderSignInWithNothingAheadSetsNoDeadline() async {
        let harness = SessionHarness()
        harness.auth.holdsRequests = true
        let signingIn = Task { await harness.controller.signIn(with: .apple) }
        await settle { harness.auth.calls == ["signIn"] }
        await drain()

        #expect(harness.deadline.requested.isEmpty && harness.controller.authenticatingProvider == .apple)
        harness.auth.releaseRequests()
        let signedIn = await signingIn.value
        #expect(signedIn)
    }
}
