import Foundation

/// A start time inside a coach's open hours for one offer. `free` is false while any half hour of the session is
/// held, the start is sooner than the lead time allows, or it lies past the booking horizon.
nonisolated struct CoachSlot: Hashable, Codable, Sendable {
    let startsAt: Date
    let free: Bool
}

/// The answer of `GET /api/coaches/{id}/slots`: the starts of one offer over `days` dates from `from`, both in the
/// coach's zone. The starts travel as instants; the device draws them in its own zone (`WeekGrid`).
nonisolated struct CoachSlots: Hashable, Codable, Sendable {
    let timeZone: String
    let stepMinutes: Int
    let from: CalendarDay
    let days: Int
    let slots: [CoachSlot]

    /// The first start that can still be asked for.
    var firstFree: CoachSlot? { slots.first(where: \.free) }
}

/// One date of the caller's own schedule: its effective hours in the coach's zone, and whether they are that date's
/// own (an override) or the general ones.
nonisolated struct ScheduleDay: Hashable, Codable, Sendable {
    let date: CalendarDay
    let hours: [HoursInterval]
    let overridden: Bool
}

/// The answer of `GET /api/me/coach/schedule`: each date's effective hours and the pending and approved bookings in
/// the range, as the coach reads them.
nonisolated struct CoachSchedule: Hashable, Codable, Sendable {
    let timeZone: String
    let stepMinutes: Int
    let days: [ScheduleDay]
    let bookings: [Booking]

    /// The zone the dates and hours are local to; a name this device does not know reads as GMT.
    var zone: TimeZone { TimeZone(identifier: timeZone) ?? .gmt }

    func day(_ date: CalendarDay) -> ScheduleDay? {
        days.first { $0.date == date }
    }
}
