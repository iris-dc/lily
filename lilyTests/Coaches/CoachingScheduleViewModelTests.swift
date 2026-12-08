import Foundation
import Testing
@testable import lily

/// The coach's own schedule page: the week it shows and when it reads it, which half hours a tap may toggle, the way
/// from a requested one to its request, a changed day and its reset, and what a failed read leaves on screen.
@MainActor
struct CoachingScheduleViewModelTests {
    private typealias Harness = CoachingScheduleHarness
    private typealias Write = ScriptedScheduleRepository.HoursWrite
    private typealias Read = ScriptedScheduleRepository.Read

    /// Sunday 6 December, the day the clock stands on: the last column of the week the page opens on.
    private static let today = CoachTime.day("2026-12-06")
    private static let todayColumn = 6

    private let harness = Harness()
    private var repository: ScriptedScheduleRepository { harness.repository }

    private func at(_ text: String) -> ClockTime {
        CoachTime.time(text)
    }

    @Test func thePageOpensOnThisWeekAndReadsItOnce() async {
        let viewModel = harness.makeViewModel()
        #expect(viewModel.week.first == CoachTime.day("2026-11-30") && viewModel.state == .loading && viewModel.grid == nil)

        await viewModel.load()
        await viewModel.load()

        #expect(repository.reads == [Read(from: CoachTime.day("2026-11-30"), days: 7)], "an answer in hand is kept")
        #expect(viewModel.grid?.rows.first == at("06:00") && viewModel.grid?.rows.last == at("21:30"),
                "the rows a coach can open are there before any hour is")
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "schedule opened") == 1)
    }

    /// A change to anything of coaches makes every kept week stale: the one on screen is read again, its grid
    /// staying up meanwhile, and another when it is next shown.
    @Test func aChangeElsewhereReadsTheWeekAgainAndKeepsItsGridMeanwhile() async {
        let viewModel = harness.makeViewModel()
        await viewModel.load()
        viewModel.showNextWeek()
        await viewModel.load()
        viewModel.showPreviousWeek()
        await viewModel.load()
        viewModel.showNextWeek()
        #expect(repository.weekReads.count == 2, "a week the page has seen costs no read")
        let before = viewModel.loadKey

        harness.coaching.changes.recordChange()
        harness.open([HoursInterval("09:00", "12:00")])
        #expect(viewModel.loadKey != before && viewModel.tuesdayCell("09:00") == .closed, "the grid stays until the answer")
        await viewModel.load()

        #expect(repository.weekReads.count == 3 && viewModel.canToggleTuesday("09:00"))
        #expect(viewModel.tuesdayCell("09:00") == .open(startsAt: CoachTime.instant("2026-12-08", "09:00")))
        viewModel.showPreviousWeek()
        await viewModel.load()
        #expect(repository.weekReads.count == 4, "the other week's answer was stale too")
    }

    /// Never before the week that holds today, never a week that begins past the sixty days of the horizon.
    @Test func theWeeksStopAtThisWeekAndAtTheHorizon() {
        let viewModel = harness.makeViewModel()
        #expect(!viewModel.canShowPreviousWeek && viewModel.canShowNextWeek)
        viewModel.showPreviousWeek()
        #expect(viewModel.week.first == CoachTime.day("2026-11-30"))

        var steps = 0
        while viewModel.canShowNextWeek, steps < 20 {
            viewModel.showNextWeek()
            steps += 1
        }
        #expect(steps == 9 && viewModel.week.first == CoachTime.day("2027-02-01") && viewModel.canShowPreviousWeek)
        viewModel.showNextWeek()
        #expect(viewModel.week.first == CoachTime.day("2027-02-01"), "the arrow that is off does nothing")
    }

    /// Nothing of the past takes hours: a half hour that already began is no toggle, open or closed.
    @Test func aHalfHourThatBeganIsNoToggle() async {
        let column = Self.todayColumn
        repository.general[Self.today] = [HoursInterval("09:00", "12:00")]
        let viewModel = harness.makeViewModel()
        #expect(!viewModel.canToggle(day: column, row: at("10:30")), "nothing toggles before the week answered")
        await viewModel.load()

        #expect(!viewModel.canToggle(day: column, row: at("09:30")) && !viewModel.canToggle(day: column, row: at("10:00")))
        #expect(viewModel.canToggle(day: column, row: at("10:30")) && viewModel.canToggle(day: column, row: at("15:00")))
        #expect(!viewModel.canToggle(day: 0, row: at("15:00")), "Monday is behind")
        await viewModel.tap(day: column, row: at("09:30"))
        await viewModel.tap(day: 0, row: at("15:00"))
        #expect(harness.writes.isEmpty)
    }

    /// No date past the booking horizon takes hours of its own: sixty days on is Thursday 4 February.
    @Test func aDatePastTheHorizonIsNoToggle() async {
        let viewModel = harness.makeViewModel()
        for _ in 0..<12 { viewModel.showNextWeek() }
        await viewModel.load()
        #expect(viewModel.week.first == CoachTime.day("2027-02-01"))

        #expect(viewModel.canToggle(day: 3, row: at("15:00")) && !viewModel.canToggle(day: 4, row: at("15:00")))
        await viewModel.tap(day: 4, row: at("15:00"))
        #expect(harness.writes.isEmpty)
        await viewModel.tap(day: 3, row: at("15:00"))
        #expect(harness.writes == [Write(day: CoachTime.day("2027-02-04"), hours: [HoursInterval("15:00", "15:30")])])
    }

    /// A half hour somebody asked for or holds is no toggle; a tap on a requested one leads to its request.
    @Test func aRequestedHalfHourLeadsToItsRequestAndABookedOneDoesNothing() async {
        let request = Booking.fixture(id: "request", startsAt: CoachTime.instant("2026-12-08", "10:00"))
        let session = Booking.fixture(id: "session", startsAt: CoachTime.instant("2026-12-08", "11:00"))
            .approving(at: harness.clock.now)
        harness.open([HoursInterval("09:00", "12:00")])
        repository.bookings = [request, session]
        let viewModel = await harness.makeLoadedViewModel()

        #expect(viewModel.tuesdayCell("10:30") == .requested(request, startsAt: CoachTime.instant("2026-12-08", "10:30")))
        #expect(viewModel.tuesdayCell("11:00")?.booking == session)
        #expect(viewModel.canToggleTuesday("09:00") && !viewModel.canToggleTuesday("10:00"))
        #expect(!viewModel.canToggleTuesday("10:30") && !viewModel.canToggleTuesday("11:30"))

        await viewModel.tapTuesday("10:30")
        await viewModel.tapTuesday("11:00")

        #expect(harness.opened.values == [request] && harness.writes.isEmpty)
    }

    /// A date with hours of its own can go back to the general ones; the week is then read for what they are.
    @Test func aChangedDayIsResetToTheGeneralHours() async {
        let column = Harness.tuesdayColumn
        harness.open([HoursInterval("09:00", "12:00")])
        repository.overrides[Harness.tuesday] = [HoursInterval("14:00", "16:00")]
        let viewModel = await harness.makeLoadedViewModel()
        #expect(viewModel.isChanged(day: column) && !viewModel.isChanged(day: 0) && !viewModel.isChanged(day: 9))

        await viewModel.resetDay(0)
        #expect(harness.writes.isEmpty && repository.weekReads.count == 1, "a day on the general hours has none to drop")

        await viewModel.resetDay(column)
        #expect(harness.writes == [Write(day: Harness.tuesday, hours: nil)] && repository.weekReads.count == 2)
        #expect(!viewModel.isChanged(day: column) && viewModel.tuesdayCell("14:00") == .closed)
        #expect(viewModel.tuesdayCell("09:00") == .open(startsAt: CoachTime.instant("2026-12-08", "09:00")))
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Hours of 2026-12-08 reset") == 1)
    }

    /// A date that is behind takes no reset, so its mark is not shown; today still does.
    @Test func aPastDatesOwnHoursAreNotOfferedForReset() async {
        repository.overrides[CoachTime.day("2026-11-30")] = [HoursInterval("09:00", "12:00")]
        repository.overrides[Self.today] = [HoursInterval("09:00", "12:00")]
        let viewModel = harness.makeViewModel()

        await viewModel.load()

        #expect(!viewModel.isChanged(day: 0) && viewModel.isChanged(day: Self.todayColumn))
    }

    @Test func aResetThatFailedIsReportedAndTheDayStaysChanged() async {
        repository.overrides[Harness.tuesday] = [HoursInterval("14:00", "16:00")]
        let viewModel = await harness.makeLoadedViewModel()
        repository.writeError = AppError.availabilityUpdateFailed

        await viewModel.resetDay(Harness.tuesdayColumn)

        #expect(harness.presentedError == .availabilityUpdateFailed && viewModel.isChanged(day: Harness.tuesdayColumn))
        #expect(viewModel.tuesdayCell("14:00") == .open(startsAt: CoachTime.instant("2026-12-08", "14:00")))
        #expect(repository.weekReads.count == 2, "the failed write reads the week again, once")
    }

    /// Nothing to show and the read failed: the page offers a retry. A failed re-read keeps the grid it has.
    @Test func aFailedReadOffersARetryAndAFailedRereadKeepsTheGrid() async {
        repository.scheduleError = AppError.scheduleUnavailable
        let viewModel = harness.makeViewModel()

        await viewModel.load()
        #expect(viewModel.state == .failed && harness.presentedError == .scheduleUnavailable)
        #expect(harness.logger.count(in: .coaches, at: .error, mentioning: "2026-11-30", "failed") == 1)

        repository.scheduleError = nil
        await viewModel.load()
        #expect(viewModel.grid != nil, "a failure is no answer: the next look reads again")

        repository.scheduleError = AppError.network
        await viewModel.reload()
        #expect(viewModel.grid != nil && harness.presentedError == .network)
    }

    /// A read the page left behind (the week was flipped under it) is nobody's failure.
    @Test func aCancelledReadIsNotAFailure() async {
        repository.scheduleError = CancellationError()
        let viewModel = harness.makeViewModel()

        await viewModel.load()

        #expect(viewModel.state == .loading && harness.presentedError == nil)
    }
}

/// A booking of several half hours is drawn as one block from its first cell.
@MainActor
struct CoachSlotRunTests {
    private static let start = CoachTime.instant("2026-12-08", "18:00")

    /// The half hour `offset` into a session of `minutes` that begins at six.
    private func run(at offset: TimeInterval, lasting minutes: Double) -> CoachSlotRun {
        CoachSlotRun(start: Self.start + offset, from: Self.start, to: Self.start + minutes * .minute)
    }

    @Test func theFirstHalfHourSpansTheSessionAndTheLaterOnesDrawNothing() {
        #expect(run(at: 0, lasting: 30) == .first(span: 1))
        #expect(run(at: 0, lasting: 45) == .first(span: 2), "a session that ends inside a half hour takes it whole")
        #expect(run(at: 0, lasting: 60) == .first(span: 2) && run(at: 30 * .minute, lasting: 60) == .rest)
        #expect(run(at: 0, lasting: 90) == .first(span: 3))
        #expect(run(at: 30 * .minute, lasting: 90) == .rest && run(at: .hour, lasting: 90) == .rest)
        #expect(CoachSlotRun(start: Self.start, from: Self.start, to: Self.start + .hour, step: 15) == .first(span: 4))
    }

    @Test func aBlockIsAsTallAsItsCellsAndTheGapsBetweenThem() {
        let gap = DesignTokens.Layout.slotGap

        #expect(CoachSlotRun.first(span: 1).blockHeight(cellHeight: 34) == 34)
        #expect(CoachSlotRun.first(span: 3).blockHeight(cellHeight: 34) == 34 * 3 + gap * 2)
        #expect(CoachSlotRun.rest.blockHeight(cellHeight: 34) == 0)
    }
}
