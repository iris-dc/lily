import Foundation

/// The dates the coach changed on the schedule page whose writes have no outcome yet. The page draws them over
/// the week's answer, which stays what the backend was last known to hold: a read replaces the answer and
/// leaves the edits standing, a landed write joins the answer, and one that failed or was called off simply
/// goes, so the grid falls back to the stored hours with no read needed. An edit carries the hours it was
/// computed over; a date's override is written whole, so an edit whose base is no longer what is stored (the
/// date changed elsewhere before the write went out) must not be sent.
nonisolated struct PendingScheduleEdits: Equatable, Sendable {
    struct Edit: Equatable, Sendable {
        let id: Int
        /// The first day of the week the edit was made on.
        let week: CalendarDay
        /// The date as its write will leave it.
        let day: ScheduleDay
        /// The date as it was drawn when the edit was made.
        let base: ScheduleDay?
    }

    private(set) var edits: [Edit] = []
    private var sequence = 0

    func holds(_ edit: Edit) -> Bool {
        edits.contains { $0.id == edit.id }
    }

    /// `schedule`, the answer of `week`, with the edits made on that week over it, in the order they were made.
    func applied(to schedule: CoachSchedule, of week: CalendarDay) -> CoachSchedule {
        edits.filter { $0.week == week }.reduce(schedule) { $0.replacing($1.day) }
    }

    /// Notes `day` as drawn over `schedule`, the answer of `week`, from now until its write has an outcome.
    mutating func add(_ day: ScheduleDay, in week: CalendarDay, over schedule: CoachSchedule) -> Edit {
        sequence += 1
        let edit = Edit(id: sequence, week: week, day: day, base: applied(to: schedule, of: week).day(day.date))
        edits.append(edit)
        return edit
    }

    mutating func remove(_ edit: Edit) {
        edits.removeAll { $0.id == edit.id }
    }

    /// Takes out the edits of `week` that no longer stand on `stored`, a fresh answer for it: each date's first
    /// edit must have been computed over the stored hours and every later one over the edit before it. Answers
    /// the ones taken out.
    mutating func removeEdits(of week: CalendarDay, notStandingOn stored: CoachSchedule) -> [Edit] {
        var standing: [CalendarDay: ScheduleDay] = [:]
        var kept: [Edit] = []
        var removed: [Edit] = []
        for edit in edits {
            guard edit.week == week else {
                kept.append(edit)
                continue
            }
            if edit.base == standing[edit.day.date] ?? stored.day(edit.day.date) {
                standing[edit.day.date] = edit.day
                kept.append(edit)
            } else {
                removed.append(edit)
            }
        }
        edits = kept
        return removed
    }
}

nonisolated extension CoachSchedule {
    /// The schedule with one of its dates as `day` has it; a date it does not hold changes nothing.
    func replacing(_ day: ScheduleDay) -> CoachSchedule {
        CoachSchedule(timeZone: timeZone,
                      stepMinutes: stepMinutes,
                      days: days.map { $0.date == day.date ? day : $0 },
                      bookings: bookings)
    }
}
