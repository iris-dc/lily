import Foundation
import Testing
@testable import lily

/// A sign-out asked for inside the app: the profile sheet lowered and waited for, the shell covered meanwhile. The
/// clock is held throughout, so a wait that ends was ended by what the test did, never by the deadline.
@MainActor
struct AppNavigationLeavingTests {
    private let clock = HeldSleep()
    private let deadline = AppConfig.Shell.profileDismissalWait
    private let fade = Duration.seconds(DesignTokens.Duration.landingFade)

    private func makeNavigation(profileUp: Bool = true) -> AppNavigation {
        let navigation = AppNavigation { [clock] in try await clock.sleep(for: $0) }
        navigation.isProfilePresented = profileUp
        return navigation
    }

    /// Starts `work` and counts its return, so a wait that never ends fails an expectation instead of hanging.
    private func start(_ work: @escaping () async -> Void, counting returned: Counter) {
        Task {
            await work()
            returned.value += 1
        }
    }

    private final class Counter {
        var value = 0
    }

    /// Until the waiters stand parked under their deadlines.
    private func parked(_ waiters: Int) async {
        await settle { clock.held.filter { $0 == deadline }.count == waiters }
        await drain()
    }

    /// A second ask while the sheet is on its way down waits for the same dismissal.
    @Test func closingTheProfileReturnsOnceTheSheetHasGone() async {
        let navigation = makeNavigation()
        let returned = Counter()

        start(navigation.closeProfile, counting: returned)
        start(navigation.closeProfile, counting: returned)
        await parked(2)
        #expect(returned.value == 0 && !navigation.isProfilePresented, "the sheet is still on its way down")

        navigation.profileDidDismiss()
        await settle { returned.value == 2 }
        #expect(returned.value == 2)
    }

    @Test func closingAProfileThatIsNotUpReturnsAtOnce() async {
        let navigation = makeNavigation(profileUp: false)
        let returned = Counter()

        start(navigation.closeProfile, counting: returned)
        await settle { returned.value == 1 }

        #expect(returned.value == 1 && clock.requested.isEmpty)
    }

    /// Neither a sheet raised again before it had gone nor the session's end is followed by the dismissal's
    /// callback, and a sign-out must not be left waiting for it.
    @Test func aRaisedSheetAndASessionEndBothLetTheWaitGo() async {
        let navigation = makeNavigation()
        let returned = Counter()

        start(navigation.closeProfile, counting: returned)
        await parked(1)
        navigation.isProfilePresented = true
        await settle { returned.value == 1 }
        #expect(returned.value == 1, "raised again")

        await settle { clock.held.isEmpty }
        start(navigation.closeProfile, counting: returned)
        await parked(1)
        navigation.sessionDidEnd()
        await settle { returned.value == 2 }
        #expect(returned.value == 2, "the session ended")
    }

    /// The safety net under a view callback that never comes: the wait ends by the clock, for everyone waiting.
    @Test func aDismissalNeverToldHoldsTheCallersOnlyUntilTheDeadline() async {
        let navigation = makeNavigation()
        let returned = Counter()

        start(navigation.closeProfile, counting: returned)
        start(navigation.closeProfile, counting: returned)
        await parked(2)
        #expect(returned.value == 0)

        clock.release()
        await settle { returned.value == 2 }
        #expect(returned.value == 2 && !navigation.isProfilePresented)

        start(navigation.closeProfile, counting: returned)
        await settle { returned.value == 3 }
        #expect(returned.value == 3, "with the sheet down and nobody waiting, the next ask returns at once")
    }

    /// Leaving covers the shell at once and is held until the sheet has gone and the landing has had its fade,
    /// in whichever order they come; the session's end uncovers the shell.
    @Test(arguments: [true, false])
    func leavingTheShellCoversItUntilTheSheetHasGoneAndTheFadeHasRun(fadeFirst: Bool) async {
        let navigation = makeNavigation()
        let returned = Counter()

        start(navigation.leaveShell, counting: returned)
        await settle { clock.held.contains(fade) }
        await parked(1)
        #expect(navigation.isLeavingShell && !navigation.isProfilePresented && returned.value == 0)

        if fadeFirst { clock.release(where: { $0 == fade }) } else { navigation.profileDidDismiss() }
        await drain()
        #expect(returned.value == 0, "one of the two is still out")

        if fadeFirst { navigation.profileDidDismiss() } else { clock.release(where: { $0 == fade }) }
        await settle { returned.value == 1 }
        #expect(returned.value == 1 && navigation.isLeavingShell, "covered until the session has ended")

        navigation.sessionDidEnd()
        #expect(!navigation.isLeavingShell)
    }

    /// A sign-out that stood down leaves the shell in view.
    @Test func aLeaveThatSettledWithoutTheSessionEndingUncoversTheShell() async {
        let navigation = makeNavigation(profileUp: false)
        let returned = Counter()

        start(navigation.leaveShell, counting: returned)
        await settle { clock.held.contains(fade) }
        #expect(navigation.isLeavingShell)
        clock.release()
        await settle { returned.value == 1 }

        navigation.shellLeaveDidSettle()
        #expect(!navigation.isLeavingShell)
    }
}
