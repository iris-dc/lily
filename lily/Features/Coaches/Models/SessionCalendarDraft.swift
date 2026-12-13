import Foundation

nonisolated extension Booking {
    /// The session as a calendar event for the side `role` is on: named by the offer and the other person, at the
    /// coach's place, from its start to its end, kept in the coach's zone.
    func calendarDraft(for role: BookingRole) -> CalendarDraft {
        CalendarDraft(title: AppBranding.Coaches.Notice.session(offer: offer.name, with: counterpart(for: role).name),
                      locationName: locationName,
                      coordinate: coordinate,
                      start: startsAt,
                      end: endsAt,
                      timeZone: zone)
    }
}
