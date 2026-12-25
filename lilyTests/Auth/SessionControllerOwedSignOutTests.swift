import Foundation
import Testing
@testable import lily

/// The sign-out everywhere a password reset owes, through the controller as the app runs it: over the real
/// service and the one store both write, where the controller clears the stored session before the pool is told.
/// Paid at the user's own sign-out, struck with a deleted account, left alone by an expired session and by a
/// launch.
@MainActor
struct SessionControllerOwedSignOutTests {
    private let email = TestFixtures.credentials.email
    private let newPassword = "brand-new-password"

    /// A user signed in after a reset whose sign-out everywhere the pool never took: not right after the reset,
    /// and not at the sign-in that followed. The pool takes the next one.
    private func signedInAndOwing() async -> PoolSessionHarness {
        let harness = PoolSessionHarness()
        harness.client.signOutEverywhereError = .network
        let outcome = await harness.controller.confirmPasswordReset(email: email, code: "123456", newPassword: newPassword)
        #expect(outcome == .signedIn && harness.controller.state.isSignedIn)
        #expect(harness.store.owedSignOuts.count == 1, "the ending is owed")
        harness.client.signOutEverywhereError = nil
        return harness
    }

    // MARK: The user's own sign-out

    /// The store is empty by the time the pool is told, so the controller names the account: its sessions end
    /// everywhere as this one ends, and nothing is owed after.
    @Test func theUsersSignOutEndsTheOwingAccountsSessionsEverywhere() async {
        let harness = await signedInAndOwing()
        let before = harness.client.calls.count

        await harness.controller.signOut()

        #expect(harness.calls(after: before) == ["signOutEverywhere", "signOut"])
        #expect(harness.store.owedSignOuts.isEmpty && harness.store.stored == nil)
        #expect(harness.controller.state == .signedOut)
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "Earlier sessions ended at a sign-out") == 1)
    }

    /// The pool refuses again: the session on the device ends all the same, and the ending stays owed.
    @Test func aSignOutWhoseEndingIsRefusedStillSignsOutAndStaysOwing() async {
        let harness = await signedInAndOwing()
        harness.client.signOutEverywhereError = .limitExceeded
        let before = harness.client.calls.count

        await harness.controller.signOut()

        #expect(harness.calls(after: before) == ["signOutEverywhere", "signOut"])
        #expect(harness.store.owedSignOuts.count == 1 && harness.store.stored == nil)
        #expect(harness.controller.state == .signedOut && !harness.client.signedIn)
    }

    @Test func theSignOutOfAnAccountThatOwesNothingIsPlain() async {
        let harness = PoolSessionHarness()
        #expect(await harness.controller.signIn(withEmail: TestFixtures.credentials) == .signedIn)
        let before = harness.client.calls.count

        await harness.controller.signOut()

        #expect(harness.calls(after: before) == ["signOut"])
    }

    // MARK: Ends the user did not ask for

    /// A session the pool refuses to refresh cannot ask the pool for anything: the ending stays owed.
    @Test func anExpiredSessionLeavesTheEndingOwed() async {
        let harness = await signedInAndOwing()
        let before = harness.client.calls.count

        await harness.controller.endExpiredSession()

        #expect(harness.calls(after: before) == ["signOut"])
        #expect(harness.store.owedSignOuts.count == 1)
    }

    /// The backend ends a deleted account's sessions itself, so its mark goes with it, and no request is made
    /// in the dead account's name.
    @Test func aDeletedAccountOwesNothingAnyMoreAndIsNotAskedToPay() async {
        let harness = await signedInAndOwing()
        let before = harness.client.calls.count

        harness.controller.beginAccountDeletion()
        await harness.controller.endDeletedSession()

        #expect(harness.calls(after: before) == ["signOut"])
        #expect(harness.store.owedSignOuts.isEmpty && harness.store.stored == nil)
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "the account was deleted") == 1)
    }

    /// A launch never pays: it would end the session the user is in, without a word.
    @Test func aLaunchLeavesTheOwingAccountSignedInAndOwing() async {
        let harness = await signedInAndOwing()
        let before = harness.client.calls.count
        let relaunched = harness.makeController()

        await relaunched.restore()

        #expect(relaunched.state.isSignedIn && harness.client.signedIn)
        #expect(harness.calls(after: before).isEmpty && harness.client.freshTokenRequestCount == 0)
        #expect(harness.store.owedSignOuts.count == 1)
        #expect(harness.errorCenter.current == nil)
    }

    // MARK: A sign-in undone

    /// A sign-in the client still holds, released from the form at its deadline.
    private func harnessWithASignInStillOut() async -> PoolSessionHarness {
        let harness = PoolSessionHarness()
        harness.client.holdsRequests = true
        let controller = harness.controller
        let signIn = Task { await controller.signIn(withEmail: TestFixtures.credentials) }
        await settle(until: { harness.client.isHolding && !harness.deadline.held.isEmpty })
        await harness.passTheDeadline()
        #expect(await signIn.value == .failed)
        harness.errorCenter.dismiss()
        return harness
    }

    private func theSignInLands(_ harness: PoolSessionHarness) async {
        harness.client.releaseRequests()
        await harness.theRequestsEnd()
    }

    /// "Explore events" after the popup: the service stored the late sign-in and cleared it again, and the
    /// guest's choice is what the next launch reads.
    @Test func aSignInUndoneLeavesTheGuestChoiceMadeMeanwhileInTheStore() async {
        let harness = await harnessWithASignInStillOut()
        harness.controller.continueAsGuest()

        await theSignInLands(harness)

        #expect(harness.client.calls == ["signIn", "signOut"] && !harness.client.signedIn)
        #expect(harness.controller.state == .guest && harness.store.stored == .guest)
    }

    /// The sign-out that undoes it fails: the service's marker stays, so the next launch finishes the sign-out
    /// instead of waking up signed in.
    @Test func aSignInWhoseUndoingFailsLeavesTheMarkerForTheNextLaunch() async {
        let harness = await harnessWithASignInStillOut()
        harness.client.signOutError = .network
        harness.controller.dropUnansweredAttempt()

        await theSignInLands(harness)

        #expect(harness.store.stored == .signingOut && harness.client.signedIn)
        #expect(harness.controller.state == .signedOut)
        harness.client.signOutError = nil
        let relaunched = harness.makeController()
        await relaunched.restore()
        #expect(relaunched.state == .signedOut && !harness.client.signedIn && harness.store.stored == nil)
    }

    /// Undone with nothing chosen meanwhile, the store is as the service's sign-out left it: empty.
    @Test func aSignInUndoneWithNothingChosenLeavesTheStoreEmpty() async {
        let harness = await harnessWithASignInStillOut()
        harness.controller.dropUnansweredAttempt()

        await theSignInLands(harness)

        #expect(harness.store.stored == nil && !harness.client.signedIn)
    }
}
