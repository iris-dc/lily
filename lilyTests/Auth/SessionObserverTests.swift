import Foundation
import Testing
@testable import lily

@MainActor
struct SessionObserverTests {
    /// Per-user state elsewhere in the app clears itself on this call, so it must come after the state has changed.
    @Test func signOutTellsObserversAfterTheStateChanged() async {
        let harness = SessionHarness()
        let observer = SpySessionObserver()
        var stateWhenTold: SessionState?
        observer.onSessionEnd = { stateWhenTold = harness.controller.state }
        harness.controller.addObserver(observer)
        await harness.controller.signIn(with: .apple)

        await harness.controller.signOut()

        #expect(observer.endCount == 1)
        #expect(stateWhenTold == .signedOut)
    }

    /// A caller's own preparation (the profile sheet going down) runs beside the observers' last word, and the session
    /// ends only once both are done: the last word is not kept waiting for the sheet, nor the sheet cut short by it.
    @Test func signOutEndsTheSessionOnceTheLastWordAndTheCallersPreparationAreBothDone() async {
        let harness = SessionHarness()
        let observer = SpySessionObserver()
        harness.controller.addObserver(observer)
        await harness.controller.signIn(with: .apple)
        let preparation = RequestHold()
        preparation.isEnabled = true

        let signingOut = Task { await harness.controller.signOut(after: preparation.wait) }
        await settle { preparation.isHolding && observer.willEndCount == 1 }
        await drain()
        #expect(harness.controller.state != .signedOut, "the last word is said, the preparation is not done")

        preparation.release()
        await signingOut.value
        #expect(harness.controller.state == .signedOut && observer.endCount == 1)
    }

    /// A second sign-out while one is in flight is turned away before its preparation: what the caller prepared
    /// for the first (a cover over the shell) is the first one's to take back.
    @Test func aSignOutTurnedAwayNeverRunsItsPreparation() async {
        let harness = SessionHarness()
        let observer = SpySessionObserver()
        harness.controller.addObserver(observer)
        await harness.controller.signIn(with: .apple)
        observer.holdsWillEnd = true
        var prepared = 0

        let first = Task { await harness.controller.signOut { prepared += 1 } }
        await settle { observer.willEndCount == 1 && prepared == 1 }
        await harness.controller.signOut { prepared += 1 }
        #expect(prepared == 1 && harness.controller.state != .signedOut)

        observer.releaseWillEnd()
        await first.value
        #expect(harness.controller.state == .signedOut)
    }

    /// Observers hear of a sign-in in the turn the state changes, with where it happened: on the landing, or inside the
    /// app for a guest. A sign-in that fails tells nobody.
    @Test func aSignInTellsObserversWhetherTheShellWasAlreadyShowing() async {
        let harness = SessionHarness()
        let observer = SpySessionObserver()
        harness.controller.addObserver(observer)

        await harness.controller.signIn(with: .apple)
        #expect(observer.signInsOverShell == [false], "signed in on the landing")

        await harness.controller.signOut()
        harness.controller.continueAsGuest()
        await harness.controller.signIn(with: .apple)
        #expect(observer.signInsOverShell == [false, true], "a guest was already inside")

        await harness.controller.signOut()
        harness.auth.signInResult = .failure(.network)
        await harness.controller.signIn(with: .apple)
        #expect(observer.signInsOverShell.count == 2 && harness.controller.state == .signedOut)
        #expect(observer.signInsOfNewAccounts == [false, false], "an account that existed")
    }

    /// Only the sign-in that completes a registration made here is told as a new account's: straight after a sign-up
    /// the pool confirmed itself, or after the emailed code.
    @Test func aSignInThatCompletesARegistrationIsToldAsANewAccounts() async {
        let harness = SessionHarness()
        let observer = SpySessionObserver()
        harness.controller.addObserver(observer)

        harness.auth.signUpOutcome = .signedUp
        await harness.controller.signUp(email: "jane@example.com", password: "long-enough")
        #expect(observer.signInsOfNewAccounts == [true], "the pool needed no code")

        await harness.controller.signOut()
        harness.auth.signUpOutcome = .confirmationRequired
        await harness.controller.signUp(email: "joan@example.com", password: "long-enough")
        #expect(observer.signInsOfNewAccounts == [true], "nobody is signed in until the code is confirmed")
        await harness.controller.confirmSignUp(email: "joan@example.com", code: "123456", password: "long-enough")
        #expect(observer.signInsOfNewAccounts == [true, true] && observer.signInsOverShell == [false, false])

        await harness.controller.signOut()
        _ = await harness.controller.signIn(withEmail: EmailCredentials(email: "joan@example.com", password: "long-enough"))
        #expect(observer.signInsOfNewAccounts == [true, true, false], "signing in again is an account that existed")
    }

    /// The sign-in that follows the code may fail and the form then returns to sign-in: the one that lands for that
    /// email is still the new account's, however it is typed, and no other account's is.
    @Test func aRegistrationIsRememberedUntilItsSignInLands() async {
        let harness = SessionHarness()
        let observer = SpySessionObserver()
        harness.controller.addObserver(observer)
        harness.auth.signUpOutcome = .confirmationRequired
        await harness.controller.signUp(email: "joan@example.com", password: "long-enough")
        harness.auth.signInResult = .failure(.network)
        let controller = harness.controller
        let confirmed = await controller.confirmSignUp(email: "joan@example.com", code: "123456", password: "long-enough")
        #expect(confirmed == .confirmedButSignInFailed && observer.signInsOfNewAccounts.isEmpty)

        harness.auth.signInResult = .success(TestFixtures.session)
        await harness.controller.signIn(with: .apple)
        #expect(observer.signInsOfNewAccounts == [false], "another account's sign-in is not the registration's")

        await harness.controller.signOut()
        _ = await harness.controller.signIn(withEmail: EmailCredentials(email: " Joan@Example.com", password: "long-enough"))
        #expect(observer.signInsOfNewAccounts == [false, true])

        await harness.controller.signOut()
        _ = await harness.controller.signIn(withEmail: EmailCredentials(email: "joan@example.com", password: "long-enough"))
        #expect(observer.signInsOfNewAccounts == [false, true, false], "told once")
    }

    /// The landing stays up for an instant after a registration on it; entering as a guest then must not write the
    /// guest choice over the session that just began.
    @Test func enteringAsAGuestIsRefusedWhileAUserIsSignedIn() async {
        let harness = SessionHarness()
        await harness.controller.signIn(with: .apple)

        harness.controller.continueAsGuest()

        #expect(harness.controller.state == .signedIn(TestFixtures.user))
        #expect(harness.store.load() != .guest)
    }

    /// A device is unregistered while the Bearer still goes out, so the warning comes with the user still signed in.
    @Test func signOutTellsObserversBeforeTheStateChangesToo() async {
        let harness = SessionHarness()
        let observer = SpySessionObserver()
        var stateWhenWarned: SessionState?
        observer.onSessionWillEnd = { stateWhenWarned = harness.controller.state }
        harness.controller.addObserver(observer)
        await harness.controller.signIn(with: .apple)

        await harness.controller.signOut()

        #expect(observer.willEndCount == 1 && observer.endCount == 1)
        #expect(stateWhenWarned?.user != nil)
    }

    /// Registering must not keep an observer alive: stores come and go with their owners, the controller lives forever.
    @Test func observersAreHeldWeakly() async {
        let harness = SessionHarness()
        var observer: SpySessionObserver? = SpySessionObserver()
        weak let weakObserver = observer
        harness.controller.addObserver(observer!)

        observer = nil
        await harness.controller.signOut()

        #expect(weakObserver == nil)
    }
}
