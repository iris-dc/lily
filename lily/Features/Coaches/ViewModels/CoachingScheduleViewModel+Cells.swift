import Foundation

/// What a cell and a column of the coach's grid are: whether a half hour can be toggled, and which of the coach's
/// dates under a column have hours of their own.
extension CoachingScheduleViewModel {
    /// Whether the week on screen is, as far as the device knows, what the backend holds: only then is it a base
    /// for an edit.
    var isCurrent: Bool { answers[week.first]?.version == changes.version }

    /// Whether any of the coach's dates the column shows has hours of its own.
    func isChanged(day column: Int) -> Bool {
        !changedDates(inColumn: column).isEmpty
    }

    func canToggle(day: Int, row: ClockTime, on grid: WeekGrid, of schedule: CoachSchedule) -> Bool {
        guard let instant = grid.instant(day: day, row: row) else { return false }
        switch grid.cell(day: day, row: row) {
        case .open, .closed:
            return instant > now() && CalendarDay(instant, in: schedule.zone) <= lastEditableDate(in: schedule.zone)
        case .free, .taken, .requested, .booked, .proposed:
            return false
        }
    }

    /// The last of the coach's dates that still takes hours of its own.
    private func lastEditableDate(in zone: TimeZone) -> CalendarDay {
        CalendarDay(now().addingTimeInterval(AppConfig.Coaches.bookingHorizon), in: zone)
    }

    /// The coach's dates with hours of their own that the column's day touches, today or later. The device's day
    /// is one of the coach's dates where the two share a clock, and can touch two where they do not.
    func changedDates(inColumn column: Int) -> [CalendarDay] {
        guard let schedule = answers[week.first]?.schedule, (0..<AppConfig.Coaches.weekLength).contains(column) else { return [] }
        let start = week.first.adding(days: column).start(in: week.zone)
        let end = week.first.adding(days: column + 1).start(in: week.zone)
        let today = CalendarDay(now(), in: schedule.zone)
        return schedule.days
            .filter { $0.overridden && $0.date >= today }
            .map(\.date)
            .filter { $0.start(in: schedule.zone) < end && start < $0.adding(days: 1).start(in: schedule.zone) }
    }
}
