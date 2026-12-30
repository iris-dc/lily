import Foundation
import Testing
@testable import lily

/// Nobody signs in while a session is being ended, and every last word is followed by the end: what an observer
/// swept or shut for one account is never met by the next.
@MainActor
struct SessionControllerSignOutSlotTests {
    private let other = AuthSession(user: AuthUser(id: "u-2", email: "other@example.com"))

    /// A sign-in asked for while a sign-out has its last word waits for the sign-out to be over, the pool's part
    /// included: every observer hears the first session's end before the next begins, whoever signs in.
    @Test(arguments: [true, false])
    func aSignInAskedForInsideASignOutIsSentOnceItIsOver(sameAccount: Bool) async {
        let harness = SessionHarness()
        let observers = [SpySessionObserver(), SpySessionObserver(), SpySessionObserver()]
        let slow = observers[1]
        for observer in observers { harness.controller.addObserver(observer) }
        await harness.controller.signIn(with: .apple)
        let next = sameAccount ? TestFixtures.session : other
        harness.auth.signInResult = .success(next)
        slow.holdsWillEnd = true
        var stateWhenEnded: SessionState?
        var callsWhenEnded: [String] = []
        observers[2].onSessionEnd = {
            stateWhenEnded = harness.controller.state
            callsWhenEnded = harness.auth.calls
        }

        let signingOut = Task { await harness.controller.signOut() }
        await settle { slow.willEndCount == 1 }
        let signingIn = Task { await harness.controller.signIn(with: .google) }
        await drain()
        #expect(harness.controller.state == .signedIn(TestFixtures.user))
        #expect(harness.auth.calls == ["signIn"], "the pool is not asked while the session ends")

        slow.releaseWillEnd()
        await signingOut.value
        let signedIn = await signingIn.value

        #expect(signedIn && harness.controller.state == .signedIn(next.user))
        #expect(stateWhenEnded == .signedOut && callsWhenEnded == ["signIn"], "the end is told before anyone signs in")
        #expect(harness.auth.calls == ["signIn", "signOut", "signIn"], "the pool hears the sign-out first")
        #expect(harness.auth.signOutEndings == [.userSignedOut(account: TestFixtures.user.email)])
        for observer in observers {
            #expect(observer.willEndCount == 1 && observer.endCount == 1)
            #expect(observer.signInsOverShell == [false, false])
        }
    }

    /// A request the pool was asked before the sign-out began signs nobody in when it answers inside the last
    /// word: it is signed out of the pool again, and the session ends as it was asked to.
    @Test func aSignInStillOutWhenASignOutBeginsSignsNobodyIn() async {
        let harness = SessionHarness()
        let slow = SpySessionObserver()
        harness.controller.addObserver(slow)
        harness.controller.continueAsGuest()
        harness.auth.holdsRequests = true
        harness.auth.answersCancelledCalls = true
        let signingIn = Task { await harness.controller.signIn(with: .apple) }
        await settle { harness.auth.isHolding }
        slow.holdsWillEnd = true

        let signingOut = Task { await harness.controller.signOut() }
        await settle { slow.willEndCount == 1 }
        harness.auth.releaseRequests()
        let signedIn = await signingIn.value
        #expect(!signedIn && harness.controller.state == .guest, "the answer came inside the last word")

        slow.releaseWillEnd()
        await signingOut.value

        #expect(harness.controller.state == .signedOut && harness.store.stored == nil)
        #expect(slow.endCount == 1 && slow.signInsOverShell.isEmpty)
        #expect(harness.auth.signOutEndings == [.unasked, .userSignedOut(account: nil)])
        #expect(harness.logger.messages(in: .auth, at: .info).contains { $0.contains("a session is ending") })
    }

    /// A request given up while it waited for the sign-out is never sent.
    @Test func aSignInGivenUpWhileItWaitedForTheSignOutIsNeverSent() async {
        let harness = SessionHarness()
        let slow = SpySessionObserver()
        harness.controller.addObserver(slow)
        await harness.controller.signIn(with: .apple)
        slow.holdsWillEnd = true

        let signingOut = Task { await harness.controller.signOut() }
        await settle { slow.willEndCount == 1 }
        let signingIn = Task { await harness.controller.signIn(with: .google) }
        await drain()
        signingIn.cancel()
        slow.releaseWillEnd()
        await signingOut.value
        let signedIn = await signingIn.value
        await settle { harness.controller.flight == nil }

        #expect(!signedIn && harness.controller.state == .signedOut && harness.auth.calls == ["signIn", "signOut"])
        #expect(harness.logger.messages(in: .auth, at: .info).contains { $0.contains("never sent") })
    }

    /// The launch's check answers with a pool session while a sign-out has its last word: the answer signs
    /// nobody in, and the sign-out ends that session at the pool with the rest.
    @Test func aRestoreAnswerInsideASignOutSignsNobodyIn() async {
        let harness = SessionHarness()
        harness.store.stored = .guest
        let controller = harness.makeController()
        let slow = SpySessionObserver()
        slow.holdsWillEnd = true
        controller.addObserver(slow)
        harness.auth.restoreResult = .success(TestFixtures.session)
        harness.auth.holdsRequests = true
        let check = Task { await controller.restore() }
        await settle { harness.auth.restoreCount == 1 }

        let signingOut = Task { await controller.signOut() }
        await settle { slow.willEndCount == 1 }
        harness.auth.releaseRequests()
        await check.value
        #expect(controller.state == .guest && slow.restoreCount == 0)

        slow.releaseWillEnd()
        await signingOut.value

        #expect(controller.state == .signedOut && slow.endCount == 1)
        #expect(harness.auth.signOutEndings == [.userSignedOut(account: nil)])
        #expect(harness.logger.messages(in: .auth, at: .debug).contains { $0.contains("A sign-out is running") })
    }

    /// Every last word is followed by the end. A choice to browse made inside one stands and the pool is left
    /// alone, and the observers are told the end all the same: what they shut for it opens again.
    @Test func aChoiceToBrowseInsideALastWordStandsAndTheEndIsStillTold() async {
        let harness = SessionHarness()
        let slow = SpySessionObserver()
        slow.holdsWillEnd = true
        harness.controller.addObserver(slow)

        let signingOut = Task { await harness.controller.signOut() }
        await settle { slow.willEndCount == 1 }
        harness.controller.continueAsGuest()
        slow.releaseWillEnd()
        await signingOut.value

        #expect(harness.controller.state == .guest && harness.store.stored == .guest)
        #expect(slow.willEndCount == 1 && slow.endCount == 1 && harness.auth.signOutCount == 0)
    }
}
