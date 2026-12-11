import Foundation
import Testing
@testable import lily

/// The week the grid draws, in the device's zone, from a slots answer or from the coach's own schedule.
struct WeekGridTests {
    /// The week of Monday 7 December 2026.
    private static let monday = CoachTime.day("2026-12-07")

    private func slot(_ day: String, _ time: String, free: Bool = true, in zone: TimeZone = CoachTime.berlin) -> CoachSlot {
        CoachSlot(startsAt: CoachTime.instant(day, time, in: zone), free: free)
    }

    private func span(_ first: CalendarDay = monday, in zone: TimeZone = CoachTime.berlin) -> WeekSpan {
        WeekSpan(first: first, zone: zone)
    }

    @Test func aWeekIsSevenDaysOfTheDevicesCalendar() {
        let week = span()
        #expect(week.days.count == 7 && week.days.first == Self.monday && week.days.last == CoachTime.day("2026-12-13"))
        #expect(week.start == CoachTime.instant("2026-12-07", "00:00") && week.end == CoachTime.instant("2026-12-14", "00:00"))
        #expect(week.contains(week.start) && !week.contains(week.end))
        #expect(week.next.first == CoachTime.day("2026-12-14") && week.previous.first == CoachTime.day("2026-11-30"))
    }

    /// The week that holds a date starts on the calendar's first weekday: Monday in Germany, Sunday in the US.
    @Test func theWeekOfADateFollowsTheCalendarsFirstWeekday() {
        var german = Calendar(identifier: .gregorian)
        german.timeZone = CoachTime.berlin
        german.firstWeekday = 2
        var american = german
        american.firstWeekday = 1
        let tuesday = CoachTime.instant("2026-12-08", "18:00")
        #expect(WeekSpan(containing: tuesday, calendar: german).first == Self.monday)
        #expect(WeekSpan(containing: tuesday, calendar: american).first == CoachTime.day("2026-12-06"))
    }

    /// The coach's dates a week touches: seven in the coach's own zone, eight when the device sits west of it.
    @Test func aWeekAsksForTheCoachsDatesItCovers() {
        let home = span().query(in: CoachTime.berlin)
        #expect(home.from == Self.monday && home.days == 7)
        let abroad = span(in: CoachTime.newYork).query(in: CoachTime.berlin)
        #expect(abroad.from == Self.monday && abroad.days == 8, "Sunday evening in New York is Monday morning in Berlin")
        let east = span(in: CoachTime.kathmandu).query(in: CoachTime.berlin)
        #expect(east.from == CoachTime.day("2026-12-06") && east.days == 8)
    }

    @Test func slotsLandOnTheirDayAndTimeFreeOrTaken() {
        let slots = [slot("2026-12-08", "16:00"), slot("2026-12-08", "16:30", free: false), slot("2026-12-12", "09:00")]
        let grid = WeekGrid(slots: slots, span: span())
        #expect(grid.rows.map(\.wireText) == ["09:00", "16:00", "16:30"], "only the times that hold a start")
        #expect(grid.days.map(\.date) == span().days && grid.days[1].start == CoachTime.instant("2026-12-08", "00:00"))
        #expect(grid.cell(day: 1, row: CoachTime.time("16:00")) == .free(startsAt: slots[0].startsAt))
        #expect(grid.cell(day: 1, row: CoachTime.time("16:30")) == .taken(startsAt: slots[1].startsAt))
        #expect(grid.cell(day: 5, row: CoachTime.time("09:00")) == .free(startsAt: slots[2].startsAt))
        #expect(grid.cell(day: 1, row: CoachTime.time("09:00")) == .closed)
        #expect(grid.cell(day: 0, row: CoachTime.time("16:00")) == .closed)
        #expect(grid.hasCells(onDay: 1) && !grid.hasCells(onDay: 0) && !grid.isEmpty)
        #expect(WeekGrid(slots: [], span: span()).isEmpty && WeekGrid(slots: [], span: span()).rows.isEmpty)
    }

    /// Someone in New York books a Berlin coach: the same instants, six hours earlier on the clock, and a start
    /// after Berlin's midnight is the evening before.
    /// A choice made earlier is judged against a newer answer by its instant, whatever zone the grid is drawn in.
    @Test func aStartIsFreeOnlyWhileTheGridOffersItFree() {
        let slots = [slot("2026-12-08", "16:00"), slot("2026-12-08", "16:30", free: false)]
        for zone in [CoachTime.berlin, CoachTime.newYork, CoachTime.kathmandu] {
            let grid = WeekGrid(slots: slots, span: span(in: zone))
            #expect(grid.isFree(CoachTime.instant("2026-12-08", "16:00")))
            #expect(!grid.isFree(CoachTime.instant("2026-12-08", "16:30")), "taken")
            #expect(!grid.isFree(CoachTime.instant("2026-12-08", "17:00")), "no start at all")
            #expect(!grid.isFree(CoachTime.instant("2026-12-15", "16:00")), "another week")
        }
    }

    @Test func theDeviceShowsTheStartsInItsOwnZone() {
        let slots = [slot("2026-12-08", "16:00"), slot("2026-12-09", "01:00"), slot("2026-12-07", "05:00")]
        let grid = WeekGrid(slots: slots, span: span(in: CoachTime.newYork))
        #expect(grid.cell(day: 1, row: CoachTime.time("10:00")) == .free(startsAt: slots[0].startsAt))
        #expect(grid.cell(day: 1, row: CoachTime.time("19:00")) == .free(startsAt: slots[1].startsAt), "Wednesday 01:00 at home")
        #expect(grid.rows.map(\.wireText) == ["10:00", "19:00"], "Monday 05:00 in Berlin is Sunday in New York: another week")
    }

    /// Nepal is five and three quarter hours ahead of UTC, so a start on Berlin's hour is on a quarter there.
    @Test func aZoneOffTheHalfHourGetsItsOwnRows() {
        let slots = [slot("2026-12-08", "16:00"), slot("2026-12-08", "16:30")]
        let grid = WeekGrid(slots: slots, span: span(in: CoachTime.kathmandu))
        #expect(grid.rows.map(\.wireText) == ["20:45", "21:15"])
        #expect(grid.cell(day: 1, row: CoachTime.time("20:45")).startsAt == CoachTime.instant("2026-12-08", "16:00"))
    }

    /// The week the clocks change in Berlin (28 March 2027): 16:00 every day stays one row for a device in Berlin,
    /// and becomes two rows for one in New York, which changed two weeks earlier.
    @Test func aClockChangeInsideTheWeekKeepsTheWallClock() {
        let week = CoachTime.day("2027-03-22")
        let slots = (0..<7).map { slot(week.adding(days: $0).wireText, "16:00") }
        let home = WeekGrid(slots: slots, span: span(week))
        #expect(home.rows.map(\.wireText) == ["16:00"])
        #expect((0..<7).allSatisfy { home.cell(day: $0, row: CoachTime.time("16:00")) != .closed })
        let abroad = WeekGrid(slots: slots, span: span(week, in: CoachTime.newYork))
        #expect(abroad.rows.map(\.wireText) == ["10:00", "11:00"])
        #expect(abroad.cell(day: 5, row: CoachTime.time("11:00")) != .closed)
        #expect(abroad.cell(day: 6, row: CoachTime.time("10:00")) != .closed)
    }

    /// The hour Berlin repeats on 31 October 2027: two instants show 02:30, and the cell keeps the earlier.
    @Test func twoInstantsOnOneCellKeepTheEarlier() throws {
        let first = try #require(APIJSONCoding.parseInstant("2027-10-31T00:30:00Z"))
        let second = try #require(APIJSONCoding.parseInstant("2027-10-31T01:30:00Z"))
        let slots = [CoachSlot(startsAt: second, free: false), CoachSlot(startsAt: first, free: true)]
        let grid = WeekGrid(slots: slots, span: span(CoachTime.day("2027-10-25")))
        #expect(grid.rows == [CoachTime.time("02:30")])
        #expect(grid.cell(day: 6, row: CoachTime.time("02:30")) == .free(startsAt: first))
    }

    /// The coach's own week: open half hours, with a request and a confirmed session over the ones they cover; a
    /// request whose start passed holds nothing.
    @Test func theCoachsGridShowsOpenRequestedAndBookedHalfHours() {
        let now = CoachTime.instant("2026-12-08", "12:00")
        let request = Booking.fixture(id: "request", startsAt: CoachTime.instant("2026-12-08", "17:00"))
        let session = Booking.fixture(id: "session", startsAt: CoachTime.instant("2026-12-08", "18:00")).approving(at: now)
        let expired = Booking.fixture(id: "expired", startsAt: CoachTime.instant("2026-12-07", "17:00"))
        let days = [ScheduleDay(date: Self.monday, hours: [HoursInterval("17:00", "18:00")], overridden: false),
                    ScheduleDay(date: CoachTime.day("2026-12-08"), hours: [HoursInterval("16:00", "18:30")], overridden: true)]
        let bookings = [request, session, expired]
        let schedule = CoachSchedule(timeZone: "Europe/Berlin", stepMinutes: 30, days: days, bookings: bookings)
        let grid = WeekGrid(schedule: schedule, span: span(), now: now)
        #expect(grid.rows.map(\.wireText) == ["16:00", "16:30", "17:00", "17:30", "18:00", "18:30"])
        #expect(grid.cell(day: 1, row: CoachTime.time("16:00")) == .open(startsAt: CoachTime.instant("2026-12-08", "16:00")))
        let halfPastFive = CoachTime.instant("2026-12-08", "17:30")
        #expect(grid.cell(day: 1, row: CoachTime.time("17:30")) == .requested(request, startsAt: halfPastFive))
        #expect(grid.cell(day: 1, row: CoachTime.time("18:00")).booking == session)
        let halfPastSix = CoachTime.instant("2026-12-08", "18:30")
        #expect(grid.cell(day: 1, row: CoachTime.time("18:30")) == .booked(session, startsAt: halfPastSix),
                "a session keeps its half hours even past the day's hours")
        #expect(grid.cell(day: 0, row: CoachTime.time("17:00")) == .open(startsAt: CoachTime.instant("2026-12-07", "17:00")))
        #expect(grid.cell(day: 2, row: CoachTime.time("17:00")) == .closed)
    }

    /// The editor asks for rows the coach can open, and every cell, drawn or closed, answers its instant.
    @Test func coveringRowsAndClosedCellsAnswerTheirInstant() {
        let days = [ScheduleDay(date: Self.monday, hours: [HoursInterval("17:00", "18:00")], overridden: false)]
        let schedule = CoachSchedule(timeZone: "Europe/Berlin", stepMinutes: 30, days: days, bookings: [])
        let editor = WeekGrid.EditorRows(whole: CoachTime.time("06:00")...CoachTime.time("21:30"), margin: 60)
        let grid = WeekGrid(schedule: schedule, span: span(), now: CoachTime.instant("2026-12-07", "08:00"), editor: editor)
        #expect(grid.rows.map(\.wireText) == ["16:00", "16:30", "17:00", "17:30", "18:00", "18:30"])
        #expect(grid.instant(day: 0, row: CoachTime.time("17:00")) == CoachTime.instant("2026-12-07", "17:00"))
        let thursday = CoachTime.instant("2026-12-10", "16:30")
        #expect(grid.instant(day: 3, row: CoachTime.time("16:30")) == thursday, "closed, still an instant")
        #expect(grid.instant(day: 7, row: CoachTime.time("16:30")) == nil)
    }

    /// One tap on the coach's grid names the coach's date and that date's hours with the half hour flipped, even
    /// when the grid was drawn in another zone.
    @Test func aTapBecomesTheCoachsDateAndItsNewHours() throws {
        let schedule = CoachSchedule(timeZone: "Europe/Berlin",
                                     stepMinutes: 30,
                                     days: [ScheduleDay(date: CoachTime.day("2026-12-09"),
                                                        hours: [HoursInterval("00:00", "02:00")],
                                                        overridden: false)],
                                     bookings: [])
        let grid = WeekGrid(schedule: schedule, span: span(in: CoachTime.newYork), now: CoachTime.instant("2026-12-07", "08:00"))
        let tapped = try #require(grid.instant(day: 1, row: CoachTime.time("19:00")), "Tuesday 19:00 in New York")
        let change = try #require(schedule.toggling(tapped))
        #expect(change.date == CoachTime.day("2026-12-09"), "Wednesday 01:00 in Berlin")
        #expect(change.hours == [HoursInterval("00:00", "01:00"), HoursInterval("01:30", "02:00")])
        #expect(schedule.toggling(CoachTime.instant("2026-12-20", "10:00")) == nil, "a date the schedule does not hold")
    }

    /// A week nothing is known of yet names its seven days and holds no cell: the head a page draws before the
    /// answer.
    @Test func aWeekNotAnsweredYetNamesItsDaysAndHoldsNoCell() {
        let grid = WeekGrid(span: span())
        #expect(grid.span == span() && grid.days.map(\.date) == span().days)
        #expect(grid.isEmpty && grid.rows.isEmpty && grid.days.indices.allSatisfy { !grid.hasCells(onDay: $0) })
    }

    /// A fade is keyed on the state without the grid it carries: two grids are one phase, every other state its own.
    @Test func aStatesPhaseLeavesItsGridOut() {
        let answered = CoachScheduleState.grid(WeekGrid(slots: [slot("2026-12-08", "16:00")], span: span()))
        let changed = CoachScheduleState.grid(WeekGrid(span: span()))
        #expect(answered != changed && answered.phase == changed.phase && answered.phase == .grid)
        let others: [CoachScheduleState] = [.loading, .empty, .failed]
        #expect(others.map(\.phase) == [.loading, .empty, .failed])
    }
}
