import Foundation
import Testing
@testable import lily

/// The Coaching pane's reads as one look: the coach's bookings and the packs asked of the coach are asked
/// together and each keeps its own state, a look that failed is told once however many lists failed, and a
/// refresh asks the own coach only once both lists answered.
@MainActor
struct CoachingPaneReadsTests {
    private typealias Harness = CoachingDashboardHarness

    /// The pane's two view models and the reads over them, as the composition root hands them to the pane.
    @MainActor
    private struct Pane {
        let bookings: CoachingDashboardViewModel
        let packs: CoachingPacksViewModel
        let reads: CoachingPaneReads
    }

    private let harness = Harness()
    private var bookings: FakeBookingRepository { harness.repository }
    private var packs: FakePackRepository { harness.packRepository }
    private var ownCoach: FakeMyCoachRepository { harness.coaching.ownCoach }

    private func makePane() -> Pane {
        let bookings = harness.makeViewModel()
        let packs = harness.makePacksViewModel()
        let reads = CoachingPaneReads(bookings: bookings, packs: packs, ownCoach: harness.store)
        return Pane(bookings: bookings, packs: packs, reads: reads)
    }

    @Test func aLookReadsBothListsAndAsksNothingWhileTheyAreFresh() async {
        harness.seed("piotr", "2026-12-08", "18:00")
        harness.seedPackRequest("pack-piotr")
        let pane = makePane()

        let answered = await pane.reads.loadIfStale()

        #expect(answered && harness.reports == 0)
        #expect(bookings.listedRoles == [.coach] && packs.listedRoles == [.coach])
        #expect(pane.bookings.agenda.requests.map(\.id) == ["piotr"])
        #expect(pane.packs.layout.requests.map(\.id) == ["pack-piotr"])

        let again = await pane.reads.loadIfStale()
        #expect(again && bookings.listedRoles.count == 1 && packs.listedRoles.count == 1, "fresh: nothing is asked")
        let reloaded = await pane.reads.reload()
        #expect(reloaded && bookings.listedRoles.count == 2 && packs.listedRoles.count == 2, "Try again always reads")
        #expect(ownCoach.loadCount == 0, "the own coach is a refresh's to read")
    }

    /// Offline, every list fails for the one reason: the popup is raised once per look, not once per list, and
    /// a refresh that failed does not go on to the own coach.
    @Test func aLookThatFailedOnBothListsIsToldOnce() async {
        bookings.listError = AppError.network
        packs.listError = AppError.network
        ownCoach.loadError = AppError.network
        let pane = makePane()

        let answered = await pane.reads.loadIfStale()

        #expect(!answered && harness.reports == 1 && harness.presentedError == .network)
        #expect(bookings.listedRoles == [.coach] && packs.listedRoles == [.coach], "both were asked")
        #expect(pane.bookings.state == .failed && pane.packs.hasAnswered)

        await pane.reads.refresh()
        #expect(harness.reports == 2, "the refresh that failed is told once more, once")
        #expect(bookings.listedRoles.count == 2 && packs.listedRoles.count == 2 && ownCoach.loadCount == 0)
    }

    /// The packs' read is quiet beside the bookings', so when it alone fails the store tells what it kept, with
    /// nothing asked twice; the bookings stand read.
    @Test func aFailedReadOfThePacksAloneIsToldOnceAndLeavesTheBookingsRead() async {
        harness.seed("piotr", "2026-12-08", "18:00")
        packs.listError = AppError.bookingsUnavailable
        let pane = makePane()

        let answered = await pane.reads.loadIfStale()

        #expect(!answered && harness.reports == 1 && harness.presentedError == .bookingsUnavailable)
        #expect(packs.listedRoles == [.coach] && pane.bookings.state == .content)
        #expect(pane.bookings.agenda.requests.map(\.id) == ["piotr"])

        let again = await pane.reads.loadIfStale()
        #expect(!again && harness.reports == 1 && packs.listedRoles.count == 1, "left alone for the cooldown, told once")
    }

    /// The bookings' failure takes nothing from the packs: they are read, drawn and counted, in the block and
    /// in the pane's title alike.
    @Test func aFailedReadOfTheBookingsLeavesThePacksReadAndCounted() async {
        harness.seedPackRequest("pack-piotr")
        bookings.listError = AppError.bookingsUnavailable
        let pane = makePane()

        let answered = await pane.reads.loadIfStale()

        #expect(!answered && harness.reports == 1 && pane.bookings.state == .failed)
        #expect(pane.packs.layout.requests.map(\.id) == ["pack-piotr"], "the packs stand by their own read")
        let block = CoachingToAnswer(agenda: pane.bookings.agenda,
                                     packs: pane.packs.layout,
                                     bookings: pane.bookings.state,
                                     packsAnswered: pane.packs.hasAnswered)
        #expect(block.lead == .failed && block.count == 1 && block.packRequests.map(\.id) == ["pack-piotr"])
        let counts = CoachPaneCounts(bookings: harness.coaching.myBookings, coaching: pane.bookings, packs: harness.packs)
        #expect(counts.waiting(on: .coaching, at: harness.clock.now) == block.count, "the title counts what is drawn")
    }

    /// The root read both lists for the pane's title, quietly, and both failed: the pane, looked at within the
    /// cooldown, says so once and asks nothing again.
    @Test func whatTheTitlesQuietReadsKeptIsToldOnceWhenThePaneIsLookedAt() async {
        bookings.listError = AppError.network
        packs.listError = AppError.network
        let pane = makePane()
        await pane.bookings.preload()
        await harness.packs.loadIfStale(as: .coach, quietly: true)
        #expect(harness.reports == 0)

        let answered = await pane.reads.loadIfStale()

        #expect(!answered && harness.reports == 1)
        #expect(bookings.listedRoles.count == 1 && packs.listedRoles.count == 1, "left alone for the cooldown")
    }

    /// A failure of the packs that stood silent behind the bookings' is told by the first look the bookings
    /// answer, if the packs still fail; once they answer too there is nothing left to tell.
    @Test func thePacksKeptFailureIsToldOnceTheBookingsAnswer() async {
        bookings.listError = AppError.network
        packs.listError = AppError.network
        let pane = makePane()
        await pane.reads.loadIfStale()
        #expect(harness.reports == 1)

        bookings.listError = nil
        let retried = await pane.reads.reload()
        #expect(!retried && harness.reports == 2 && pane.bookings.state == .empty, "the bookings answered, the packs did not")

        packs.listError = nil
        let settled = await pane.reads.reload()
        #expect(settled && harness.reports == 2 && pane.packs.hasAnswered)
    }

    /// A pack the backend no longer has: the refused close records a change, the pane's look is keyed on that
    /// change, and the look it starts takes the row away, with nothing more told.
    @Test func aLookAfterAWriteOnAPackThatIsGoneTakesItsRowAway() async {
        let mia = SessionPack.active(id: "pack-mia", coach: Harness.own, bookerId: "u-mia", used: 1)
        packs.stored[mia.id] = mia
        let pane = makePane()
        await pane.reads.loadIfStale()
        #expect(pane.packs.layout.held.map(\.id) == ["pack-mia"])
        packs.stored[mia.id] = nil
        let before = harness.coaching.changes.version

        let closed = await pane.packs.close(mia)
        #expect(!closed && harness.reports == 1 && harness.presentedError == .packNotFound)
        #expect(harness.coaching.changes.version == before + 1, "what the pane's task is keyed on")

        let answered = await pane.reads.loadIfStale()
        #expect(answered && pane.packs.layout.held.isEmpty && harness.reports == 1)
        #expect(bookings.listedRoles.count == 2 && packs.listedRoles.count == 2, "both lists are stale by the change")
    }

    /// The rating in the week's line is the own coach's, so a refresh reads it too, after the lists; when it
    /// alone fails, its failure is the refresh's one.
    @Test func aRefreshReadsTheOwnCoachOnceBothListsAnswered() async {
        harness.seed("piotr", "2026-12-08", "18:00")
        let pane = makePane()

        await pane.reads.refresh()
        #expect(ownCoach.loadCount == 1 && harness.reports == 0)

        ownCoach.loadError = AppError.network
        await pane.reads.refresh()
        #expect(ownCoach.loadCount == 2 && harness.reports == 1 && harness.presentedError == .network)
        #expect(bookings.listedRoles.count == 2 && packs.listedRoles.count == 2)
    }

    /// A guest has neither list: nothing is asked, told or answered.
    @Test func aGuestIsAskedNothing() async {
        harness.coaching.identity.currentUserID = nil
        let pane = makePane()

        let answered = await pane.reads.loadIfStale()
        await pane.reads.refresh()

        #expect(!answered && harness.reports == 0 && ownCoach.loadCount == 0)
        #expect(bookings.listedRoles.isEmpty && packs.listedRoles.isEmpty)
    }
}
