import Foundation

/// One finished coach session as Activity lists it: the booking, and the side of it the caller was on.
nonisolated struct ActivitySession: Identifiable, Equatable, Sendable {
    let booking: Booking
    /// The caller's side: `.booker` for a session they took, `.coach` for one they gave.
    let role: BookingRole

    var id: String { booking.id }

    /// "Private lesson · Marta Nowak": what the session was and who the other side was, under the name every row
    /// of that person shows.
    var title: String {
        AppBranding.Groups.caption([booking.offer.name, booking.counterpart(for: role).name])
    }

    /// "Your coach · 12 Dec 2026 · Tennis Club Mitte": who that person was to the caller, which says the side,
    /// then the day and the venue; a session that had none leaves it out. The day is read on `calendar`'s clock,
    /// the device's, as the session's own page reads its times (`SessionTimeFormat`): a session near midnight
    /// is on one day in the row and on the page it opens.
    func caption(on calendar: Calendar = .current) -> String {
        let side = role == .coach ? AppBranding.Activity.yourClient : AppBranding.Activity.yourCoach
        var day = LilyTheme.DateStyles.date
        day.timeZone = calendar.timeZone
        var parts = [side, booking.startsAt.formatted(day)]
        if let venue = booking.venueName { parts.append(venue) }
        return AppBranding.Groups.caption(parts)
    }

    /// The confirmed sessions that have ended by `now` on both sides, the latest start first: `taken` are the
    /// caller's bookings as the person who booked, `given` their bookings as a coach. A request that was
    /// declined, cancelled or left unanswered took no place and is no history.
    static func history(taken: [Booking], given: [Booking], now: Date) -> [ActivitySession] {
        let sessions = taken.map { ActivitySession(booking: $0, role: .booker) }
            + given.map { ActivitySession(booking: $0, role: .coach) }
        return sessions.filter { $0.booking.status == .approved && $0.booking.hasEnded(now: now) }
            .sorted { ($0.booking.startsAt, $0.id) > ($1.booking.startsAt, $1.id) }
    }
}
