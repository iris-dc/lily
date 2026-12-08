import Foundation
import Testing
@testable import lily

/// The one rule both week grids draw their rows by: the hours that hold something, and one marked gap for the
/// hours between them. The coach's grid adds a margin to lengthen a stretch by a tap, the hours the coach asked to
/// see, and the gaps before its first and after its last row; the booking grid leaves out what cannot be asked for
/// yet.
@MainActor
struct WeekGridLinesTests {
    private static let monday = CoachTime.day("2026-12-07")
    private static let whole = CoachTime.time("06:00")...CoachTime.time("21:30")

    private let span = WeekSpan(first: monday, zone: CoachTime.berlin)

    private func slot(_ day: String, _ time: String, free: Bool = true) -> CoachSlot {
        CoachSlot(startsAt: CoachTime.instant(day, time), free: free)
    }

    private func grid(_ hours: [CalendarDay: [HoursInterval]], expanded: [ClosedRange<ClockTime>] = []) -> WeekGrid {
        let days = span.days.map { ScheduleDay(date: $0, hours: hours[$0] ?? [], overridden: false) }
        let schedule = CoachSchedule(timeZone: "Europe/Berlin", stepMinutes: 30, days: days, bookings: [])
        let editor = WeekGrid.EditorRows(whole: Self.whole, margin: 60, expanded: expanded)
        return WeekGrid(schedule: schedule, span: span, now: CoachTime.instant("2026-12-06", "10:00"), editor: editor)
    }

    private func gap(_ from: String, _ to: String) -> WeekGrid.Line {
        .gap(CoachTime.time(from)...CoachTime.time(to))
    }

    private func texts(_ lines: [WeekGrid.Line]) -> [String] {
        lines.map { line in
            switch line {
            case .row(let row): row.wireText
            case .gap(let range): "\(range.lowerBound.wireText)…\(range.upperBound.wireText)"
            }
        }
    }

    /// Morning starts on Saturday and evening ones on Monday: the hours between are one mark, not rows.
    @Test func theBookingGridMarksTheHoursItsRowsSkip() {
        let grid = WeekGrid(slots: [slot("2026-12-12", "09:00"), slot("2026-12-12", "09:30"),
                                    slot("2026-12-07", "16:00"), slot("2026-12-07", "16:30", free: false)],
                            span: span)

        #expect(texts(grid.lines()) == ["09:00", "09:30", "10:00…15:30", "16:00", "16:30"])
        #expect(grid.lines().first == .row(CoachTime.time("09:00")), "nothing is marked before the first row")
    }

    /// Starts a quarter hour off each other (a device in a zone 45 minutes off the coach's beside rows on the half
    /// hours) are rows that follow each other: less than a step is no gap, and no range is built backwards.
    @Test func rowsLessThanAStepApartAreNoGap() {
        let grid = WeekGrid(slots: [slot("2026-12-07", "09:00"), slot("2026-12-07", "09:45"),
                                    slot("2026-12-07", "11:15")],
                            span: span)

        #expect(texts(grid.lines()) == ["09:00", "09:45", "10:15…10:45", "11:15"])
        #expect(texts(grid.lines(within: CoachTime.time("08:45")...CoachTime.time("11:30")))
            == ["09:00", "09:45", "10:15…10:45", "11:15"],
                "a quarter hour before the first row and after the last is no gap either")
    }

    /// An evening coach's grid: an hour around the open hours to lengthen them by a tap, a mark for the rest.
    @Test func theCoachsGridDrawsTheHoursThatMatterAndMarksTheRest() {
        let grid = grid([Self.monday: [HoursInterval("17:00", "19:00")]])

        #expect(grid.rows.map(\.wireText) == ["16:00", "16:30", "17:00", "17:30", "18:00", "18:30", "19:00", "19:30"])
        let lines = grid.lines(within: Self.whole)
        #expect(lines.first == gap("06:00", "15:30") && lines.last == gap("20:00", "21:30"))
        #expect(lines.count == grid.rows.count + 2)
    }

    @Test func aGapTheCoachAskedToSeeIsDrawnAsRows() {
        let morning = CoachTime.time("06:00")...CoachTime.time("15:30")
        let grid = grid([Self.monday: [HoursInterval("17:00", "19:00")]], expanded: [morning])

        #expect(grid.rows.first == CoachTime.time("06:00") && grid.rows.count == 28)
        #expect(grid.lines(within: Self.whole).first == .row(CoachTime.time("06:00")))
        #expect(grid.cell(day: 0, row: CoachTime.time("07:00")) == .closed)
    }

    /// A week without any hours shows the whole day's rows: there must be something to open.
    @Test func aWeekThatHoldsNothingShowsEveryRowOfTheEditor() {
        let grid = grid([:])

        #expect(grid.rows.first == Self.whole.lowerBound && grid.rows.last == Self.whole.upperBound)
        #expect(!grid.lines(within: Self.whole).contains { if case .gap = $0 { true } else { false } })
    }

    /// Hours beside midnight keep their margin inside the day.
    @Test func theMarginStaysInsideTheDay() {
        let grid = grid([Self.monday: [HoursInterval("23:00", "24:00")]])

        #expect(grid.rows.map(\.wireText) == ["22:00", "22:30", "23:00", "23:30"])
        #expect(texts(grid.lines(within: Self.whole)) == ["06:00…21:30", "22:00", "22:30", "23:00", "23:30"])
    }

    /// A start past the booking horizon is nobody's: it cannot be asked for yet, and is not drawn as taken.
    @Test func startsPastTheHorizonAreNotDrawn() {
        let slots = [slot("2026-12-08", "16:00"), slot("2026-12-09", "16:00", free: false),
                     slot("2026-12-11", "16:00", free: false)]

        let grid = WeekGrid(slots: slots, span: span, horizon: CoachTime.instant("2026-12-10", "10:00"))

        #expect(grid.cell(day: 1, row: CoachTime.time("16:00")) == .free(startsAt: CoachTime.instant("2026-12-08", "16:00")))
        #expect(grid.cell(day: 2, row: CoachTime.time("16:00")) == .taken(startsAt: CoachTime.instant("2026-12-09", "16:00")))
        #expect(grid.cell(day: 4, row: CoachTime.time("16:00")) == .closed && !grid.hasCells(onDay: 4))
    }
}
