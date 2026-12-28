import Foundation

/// A start time inside a coach's open hours for one offer. `free` is false while any half hour of the session is
/// held, the start is sooner than the lead time allows, or it lies past the booking horizon.
nonisolated struct CoachSlot: Hashable, Codable, Sendable {
    let startsAt: Date
    let free: Bool
}

nonisolated extension CoachSlot {
    /// Whether a start can still be asked for in a booking request at `moment`, by the backend's own rule
    /// (`min-lead`). An answer is true of the moment it was given: a free start a page keeps stops being one as
    /// its time comes, and no notice from anywhere says so.
    static func canBeAskedFor(_ startsAt: Date, at moment: Date) -> Bool {
        startsAt >= moment.addingTimeInterval(AppConfig.Coaches.minLead)
    }

    /// Whether a start can still be proposed as a session's new time at `moment`. The backend asks no lead of
    /// one, only that it lies ahead: a session that runs late is moved by half an hour.
    static func canBeProposed(_ startsAt: Date, at moment: Date) -> Bool {
        startsAt > moment
    }
}

/// The answer of `GET /api/coaches/{id}/slots`: the starts of one offer over `days` dates from `from`, both in the
/// coach's zone. The starts travel as instants; the device draws them in its own zone (`WeekGrid`).
nonisolated struct CoachSlots: Hashable, Codable, Sendable {
    let timeZone: String
    let stepMinutes: Int
    let from: CalendarDay
    let days: Int
    let slots: [CoachSlot]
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
