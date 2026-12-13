import Foundation

/// The backend's slot rules as a pure value, for the mock and for anything that must agree with it: a date's hours
/// are its override when one exists, else the weekly rules of its weekday; the two ends of an interval become
/// instants and a start is every step of real time from the first while the session fits before the second; a start
/// is free unless the session overlaps a held half hour, it is sooner than the lead time, or it lies past the
/// horizon. Dates and hours are local to `zone`; starts travel as instants.
nonisolated struct SlotCalendar: Sendable {
    let zone: TimeZone
    let weeklyHours: [WeeklyHours]
    let overrides: [CalendarDay: [HoursInterval]]
    /// The half hours other requests hold, each by the instant it begins.
    var held: Set<Date> = []
    var stepMinutes = AppConfig.Coaches.slotStepMinutes
    var minLead = AppConfig.Coaches.minLead
    var horizon = AppConfig.Coaches.bookingHorizon

    /// The half hours a session of `minutes` covers from `start`, each by the instant it begins: what a request holds.
    static func halfHours(from start: Date,
                          minutes: Int,
                          stepMinutes: Int = AppConfig.Coaches.slotStepMinutes) -> [Date] {
        guard minutes > 0, stepMinutes > 0 else { return [] }
        let count = (minutes + stepMinutes - 1) / stepMinutes
        return (0..<count).map { start.addingTimeInterval(TimeInterval($0 * stepMinutes) * .minute) }
    }

    /// The starts a session of `minutes` may take inside `hours` on a date. Across a clock change the steps are
    /// real time: the night the clocks go forward has fewer starts, the night they go back walks the repeated hour
    /// twice.
    static func starts(in hours: [HoursInterval],
                       on day: CalendarDay,
                       zone: TimeZone,
                       minutes: Int,
                       stepMinutes: Int = AppConfig.Coaches.slotStepMinutes) -> [Date] {
        guard minutes > 0, stepMinutes > 0 else { return [] }
        let length = TimeInterval(minutes) * .minute
        return hours.merged.flatMap { interval -> [Date] in
            let opens = day.moment(of: interval.from, in: zone)
            let lastStart = day.moment(of: interval.to, in: zone).addingTimeInterval(-length)
            return Array(stride(from: opens, through: lastStart, by: TimeInterval(stepMinutes) * .minute))
        }
    }

    func isOverridden(_ day: CalendarDay) -> Bool {
        overrides[day] != nil
    }

    /// The effective hours of a date, merged.
    func hours(on day: CalendarDay) -> [HoursInterval] {
        (overrides[day] ?? weeklyHours.hours(onWeekday: day.weekday)).merged
    }

    /// The starts a session of `minutes` may take on a date, earliest first.
    func starts(on day: CalendarDay, minutes: Int) -> [Date] {
        Self.starts(in: hours(on: day), on: day, zone: zone, minutes: minutes, stepMinutes: stepMinutes)
    }

    /// Whether `start` is one of its date's starts for a session of `minutes`.
    func isStart(_ start: Date, minutes: Int) -> Bool {
        starts(on: CalendarDay(start, in: zone), minutes: minutes).contains(start)
    }

    /// Whether a fresh request may take `start`: no sooner than the lead time, inside the horizon and held by
    /// nobody.
    func isFree(_ start: Date, minutes: Int, now: Date) -> Bool {
        guard start >= now.addingTimeInterval(minLead), start <= now.addingTimeInterval(horizon) else { return false }
        return isUnheld(start, minutes: minutes)
    }

    /// Whether a booking may move to `start`: ahead of `now`, inside the horizon and held by nobody. A new time
    /// owes no lead, unlike a fresh request.
    func isOpen(_ start: Date, minutes: Int, now: Date) -> Bool {
        start > now && start <= now.addingTimeInterval(horizon) && isUnheld(start, minutes: minutes)
    }

    /// A held half hour is judged by overlap, so a session that ends inside one is refused by it whole.
    func isUnheld(_ start: Date, minutes: Int) -> Bool {
        let end = start.addingTimeInterval(TimeInterval(minutes) * .minute)
        let halfHour = TimeInterval(stepMinutes) * .minute
        return !held.contains { $0 < end && start < $0.addingTimeInterval(halfHour) }
    }

    /// Every start of `days` dates from `first`, free or not, as `GET .../slots` answers them.
    func slots(from first: CalendarDay, days: Int, minutes: Int, now: Date) -> [CoachSlot] {
        (0..<max(days, 0)).flatMap { offset in
            starts(on: first.adding(days: offset), minutes: minutes).map { start in
                CoachSlot(startsAt: start, free: isFree(start, minutes: minutes, now: now))
            }
        }
    }

    /// The first free start of a session of `minutes` within the horizon: a coach's `nextFreeAt`.
    func nextFree(minutes: Int, now: Date) -> Date? {
        let today = CalendarDay(now, in: zone)
        let last = CalendarDay(now.addingTimeInterval(horizon), in: zone)
        for offset in 0...max(today.days(until: last), 0) {
            let free = starts(on: today.adding(days: offset), minutes: minutes).first { isFree($0, minutes: minutes, now: now) }
            if let free { return free }
        }
        return nil
    }
}
