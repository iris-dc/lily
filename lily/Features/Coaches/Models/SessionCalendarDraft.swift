import Foundation

nonisolated extension Booking {
    /// The session as a calendar event for the side `role` is on: named by the offer and the other person, at the
    /// coach's venue, from its start to its end, kept in the coach's zone. A session without a venue is an event
    /// without a place: the spot alone is the centre of the coach's area, where nobody is expected.
    func calendarDraft(for role: BookingRole) -> CalendarDraft {
        CalendarDraft(title: AppBranding.Coaches.Notice.session(offer: offer.name, with: counterpart(for: role).name),
                      locationName: venue?.name,
                      coordinate: venue?.coordinate,
                      start: startsAt,
                      end: endsAt,
                      timeZone: zone)
    }
}
