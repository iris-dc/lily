import Foundation
import Testing
@testable import lily

/// The page where a session's new time is picked: the week it opens on and what it asks the backend for, the
/// rules of the choice, and the proposal as it lands and when it is tapped twice. What a refusal does, to the
/// proposal or to the read of the starts, is in `NewTimeRefusalTests`.
@MainActor
struct NewTimeViewModelTests {
    private typealias Harness = NewTimeHarness

    private let harness = Harness()
    private var bookings: FakeBookingRepository { harness.bookings }
    private var logger: SpyLogger { harness.coaching.logger }

    /// The page opens where the session stands and reads the starts this booking could move to, as the coach's
    /// dates, the week after in the same request and then the week before, a page in as it is: the booking's
    /// own read, never the one a new request picks from. The session's own hour reads as taken.
    @Test func thePageOpensOnTheSessionsWeekAndReadsTheStartsTheBookingCouldMoveTo() async throws {
        let session = harness.seedSession()
        let viewModel = harness.makeViewModel(for: session)
        #expect(viewModel.week.first == CoachTime.day("2026-12-07") && viewModel.state == .loading)
        #expect(viewModel.selectedStart == nil && viewModel.selectedEnd == nil)

        await viewModel.load()
        await viewModel.load()

        let asked = MoveSlotRequest(bookingID: "session", from: CoachTime.day("2026-12-07"), days: 14)
        let before = MoveSlotRequest(bookingID: "session", from: CoachTime.day("2026-11-30"), days: 7)
        #expect(bookings.moveSlotRequests == [asked, before], "an answer in hand is kept")
        let grid = try #require(viewModel.grid)
        #expect(grid.cell(day: 1, row: CoachTime.time("16:00")) == .taken(startsAt: Harness.sessionStart))
        #expect(grid.cell(day: 1, row: CoachTime.time("18:00")) == .free(startsAt: Harness.tuesdayAtSix))
        #expect(grid.cell(day: 5, row: CoachTime.time("09:00")) == .free(startsAt: Harness.saturdayAtNine))
        #expect(logger.count(in: .coaches, at: .info, mentioning: "New time of booking session opened by the booker") == 1)
    }

    /// The start the session has is no new time: it reads taken and is no choice, even where the read calls
    /// it free, and nothing is proposed for it.
    @Test func theStartTheSessionHasIsNeverAChoiceWhateverTheReadSays() async {
        harness.answer([CoachSlot(startsAt: Harness.sessionStart, free: true),
                        CoachSlot(startsAt: Harness.tuesdayAtSix, free: true)])
        let viewModel = await harness.makeLoadedViewModel(for: harness.seedSession())

        #expect(viewModel.grid?.cell(day: 1, row: CoachTime.time("16:00")) == .taken(startsAt: Harness.sessionStart))
        viewModel.tap(Harness.sessionStart)
        let proposed = await viewModel.propose()

        #expect(viewModel.selectedStart == nil && !proposed && bookings.sessionChanges.isEmpty)
        #expect(viewModel.grid?.cell(day: 1, row: CoachTime.time("18:00")) == .free(startsAt: Harness.tuesdayAtSix))
    }

    /// Never before the week that holds today, and never a week that begins past the horizon; a session in this
    /// week opens on it.
    @Test func theWeeksStopAtThisWeekAndAtTheHorizon() {
        let viewModel = harness.makeViewModel(for: harness.seedSession())
        #expect(viewModel.canShowPreviousWeek && viewModel.canShowNextWeek)
        viewModel.showPreviousWeek()
        #expect(viewModel.week.first == CoachTime.day("2026-11-30") && !viewModel.canShowPreviousWeek)
        viewModel.showPreviousWeek()
        #expect(viewModel.week.first == CoachTime.day("2026-11-30"), "the arrow that is off does nothing")

        var steps = 0
        while viewModel.canShowNextWeek, steps < 20 {
            viewModel.showNextWeek()
            steps += 1
        }
        #expect(steps == 9 && viewModel.week.first == CoachTime.day("2027-02-01"))

        let today = harness.seedSession("today", startsAt: CoachTime.instant("2026-12-06", "18:00"))
        #expect(harness.makeViewModel(for: today).week.first == CoachTime.day("2026-11-30"))
    }

    /// A free start is chosen, the chosen one let go by a second tap; a taken start, the session's own hour
    /// among them, is no choice. The session keeps its length, and the choice stays while its week is off screen.
    @Test func onlyAFreeStartCanBeChosenAndItStaysWhileItsWeekIsOffScreen() async {
        let viewModel = await harness.makeLoadedViewModel(for: harness.seedSession())

        viewModel.tap(Harness.sessionStart, free: false)
        viewModel.select(.closed)
        #expect(viewModel.selectedStart == nil)

        viewModel.tap(Harness.tuesdayAtSix)
        #expect(viewModel.selectedStart == Harness.tuesdayAtSix && viewModel.selectedEnd == Harness.tuesdayAtSix + .hour)
        #expect(viewModel.week.choice(viewModel.selectedStart) == Harness.tuesdayAtSix, "what the week's grid draws chosen")
        viewModel.tap(Harness.saturdayAtNine)
        #expect(viewModel.selectedStart == Harness.saturdayAtNine, "one choice at a time")
        viewModel.tap(Harness.saturdayAtNine)
        #expect(viewModel.selectedStart == nil)

        viewModel.tap(Harness.tuesdayAtSix)
        viewModel.showNextWeek()
        #expect(viewModel.selectedStart == Harness.tuesdayAtSix && viewModel.week.first == CoachTime.day("2026-12-14"))
        #expect(viewModel.selectedEnd == Harness.tuesdayAtSix + .hour)
        #expect(viewModel.week.choice(viewModel.selectedStart) == nil, "chosen still, and no cell of the week on screen")
    }

    /// The chosen start is proposed through the booking writer; with the booking in hand the page is left, once,
    /// handing that booking on, and nothing is read or sent after it.
    @Test func aChosenStartIsProposedAndThePageIsLeftWithTheBooking() async throws {
        let session = harness.seedSession()
        let viewModel = await harness.makeLoadedViewModel(for: session)
        viewModel.tap(Harness.tuesdayAtSix)

        let landed = await viewModel.propose()

        #expect(landed && viewModel.hasLeft && !viewModel.isProposing && harness.presentedError == nil)
        #expect(bookings.sessionChanges == [.proposed(id: "session", startsAt: Harness.tuesdayAtSix)])
        let handed = try #require(harness.handed.first)
        #expect(harness.left.values.count == 1 && handed.proposal?.startsAt == Harness.tuesdayAtSix)
        #expect(handed.proposal?.by == .booker && handed.startsAt == Harness.sessionStart, "the session keeps its time")
        #expect(harness.coaching.myBookings.booking(id: "session")?.proposal != nil, "My sessions follows")

        await viewModel.load()
        let again = await viewModel.propose()
        #expect(!again && bookings.moveSlotRequests.count == 2 && bookings.sessionChanges.count == 1)
        #expect(bookings.lookedUpIDs.isEmpty, "a proposal that landed asks nothing more of the booking")
        #expect(logger.count(in: .coaches, at: .info, mentioning: "New time of booking session proposed by the booker") == 1)
    }

    /// The coach of a session proposes as the coach, for the starts that session could move to.
    @Test func theCoachProposesForASessionTheyCoach() async {
        let session = harness.seedSession("coached", coached: true)
        let viewModel = await harness.makeLoadedViewModel(for: session, role: .coach)
        viewModel.tap(Harness.saturdayAtNine)

        let landed = await viewModel.propose()

        #expect(landed && harness.handed.first?.proposal?.by == .coach)
        #expect(bookings.moveSlotRequests.first?.bookingID == "coached")
        #expect(harness.coaching.changes.version == 1, "the lists behind the pages are told")
    }

    @Test func nothingIsProposedWithoutAChoice() async {
        let viewModel = await harness.makeLoadedViewModel(for: harness.seedSession())

        let landed = await viewModel.propose()

        #expect(!landed && bookings.sessionChanges.isEmpty && harness.left.values.isEmpty)
    }

    /// A second tap while the proposal is out is dropped, and the choice stands meanwhile, whatever week the
    /// pages turn to.
    @Test func aSecondTapWhileTheProposalIsOutIsDropped() async {
        let viewModel = await harness.makeLoadedViewModel(for: harness.seedSession())
        viewModel.tap(Harness.tuesdayAtSix)
        harness.writes.proposalHold.isEnabled = true

        let first = Task { await viewModel.propose() }
        await settle { harness.writes.proposalHold.isHolding }
        #expect(viewModel.isProposing)
        let second = await viewModel.propose()
        viewModel.tap(Harness.saturdayAtNine)
        viewModel.showNextWeek()
        #expect(!second && viewModel.selectedStart == Harness.tuesdayAtSix)
        #expect(viewModel.week.first == CoachTime.day("2026-12-14"), "the pages still turn; the choice is what stands")

        harness.writes.proposalHold.release()
        let landed = await first.value
        #expect(landed && bookings.sessionChanges.count == 1 && harness.left.values.count == 1)
    }

    /// A change to anything of coaches makes the kept answers stale: the week on screen is read again, its old
    /// grid staying up meanwhile; the week before, read as the page opened, is not.
    @Test func aChangeAnywhereReadsTheWeekAgainAndKeepsItsGridMeanwhile() async {
        let viewModel = await harness.makeLoadedViewModel(for: harness.seedSession())
        let before = viewModel.loadKey

        harness.coaching.changes.recordChange()
        #expect(viewModel.loadKey != before && viewModel.grid != nil)
        harness.answer([CoachSlot(startsAt: Harness.tuesdayAtSix, free: false)])
        await viewModel.load()

        #expect(bookings.moveSlotRequests.count == 3)
        #expect(viewModel.grid?.cell(day: 1, row: CoachTime.time("18:00")) == .taken(startsAt: Harness.tuesdayAtSix))
    }

    /// A read that fails with nothing to show is reported and offers the retry, which passes once the network
    /// does; a week without a start says so.
    @Test func aFailedReadOffersARetryAndAWeekWithoutAStartSaysSo() async {
        bookings.moveSlotsError = .network
        let viewModel = await harness.makeLoadedViewModel(for: harness.seedSession())
        #expect(viewModel.state == .failed && harness.presentedError == .network && !viewModel.hasLeft)

        bookings.moveSlotsError = nil
        await viewModel.reload()
        #expect(viewModel.grid != nil && bookings.moveSlotRequests.count == 2)

        viewModel.showNextWeek()
        await viewModel.load()
        #expect(viewModel.state == .empty, "none of the answer's starts falls in that week")
    }

    /// The page says whose clock its times are on only where the device's shows another time than the coach's.
    @Test func theClockIsNamedOnlyWhereTheDevicesIsNotTheCoachs() {
        let session = harness.seedSession()
        #expect(!harness.makeViewModel(for: session).showsOwnZone)
        #expect(harness.makeViewModel(for: session, in: CoachTime.newYork).showsOwnZone)
    }
}
