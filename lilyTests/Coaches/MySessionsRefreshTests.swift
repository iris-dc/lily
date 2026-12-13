import Foundation
import Testing
@testable import lily

/// Pull-to-refresh on My sessions over the real stores: both lists are asked again, and a refresh that fails is
/// reported once, whichever list it failed on.
@MainActor
struct MySessionsRefreshTests {
    private let harness = CoachScheduleHarness()

    private var refresh: MySessionsRefresh {
        MySessionsRefresh(bookings: harness.coaching.myBookings, packs: harness.myPacks)
    }

    /// How many popups were raised.
    private var reports: Int {
        harness.coaching.logger.count(in: .ui, at: .info, mentioning: "Presenting error")
    }

    @Test func aRefreshAsksForTheSessionsAndThePacksEveryTime() async {
        await refresh.run()
        #expect(harness.bookings.listedRoles == [.booker] && harness.packs.listedRoles == [.booker] && reports == 0)

        await refresh.run()
        #expect(harness.bookings.listedRoles.count == 2 && harness.packs.listedRoles.count == 2, "a pull always asks")
    }

    /// No connection: the sessions' failure is the refresh's, told once; the packs are not asked for beside it.
    @Test func aRefreshThatFailsWholeSaysSoOnce() async {
        harness.bookings.listError = AppError.network
        harness.packs.listError = AppError.network

        await refresh.run()

        #expect(reports == 1 && harness.presentedError == .network && harness.coaching.myBookings.loadFailed)
        #expect(harness.packs.listedRoles.isEmpty, "one popup for the pane, not one per list")
    }

    /// The sessions answer and the packs do not: that is told, once.
    @Test func aRefreshWhosePacksFailSaysSoOnce() async {
        harness.packs.listError = AppError.network

        await refresh.run()

        #expect(reports == 1 && harness.presentedError == .network)
        #expect(harness.myPacks.loadFailed(as: .booker) && !harness.coaching.myBookings.loadFailed)
    }
}
