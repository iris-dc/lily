import Foundation

/// The booking notices of a mock inbox, one of each kind: a reminder of a session with Marta, Jonas declining and
/// Tomasz cancelling (snapshots of sessions the mock world no longer holds, as an inbox keeps them), Aylin's
/// approval of the caller's Saturday session and, when the caller is a coach, Piotr's request. None is newer than
/// any other fixture and all carry ids that sort before theirs, so the cards the inbox opens on stay where they were.
nonisolated extension MockInboxFixtures {
    static let bookingReminderID = bookingNoticeID(1)
    static let bookingDeclinedID = bookingNoticeID(2)
    static let bookingCancelledID = bookingNoticeID(3)
    static let bookingRequestedID = bookingNoticeID(4)
    static let bookingApprovedID = bookingNoticeID(5)

    /// Before `idPrefix` in string order, so every booking notice sorts ahead of the other fixtures.
    private static let bookingIDPrefix = "01J8MOCKNA"
    private static let reminderDaysAgo = 6
    private static let declinedAge: TimeInterval = 5 * .day
    private static let cancelledAge: TimeInterval = 4 * .day
    private static let requestedAge: TimeInterval = 2 * .day + .hour
    private static let approvedAge: TimeInterval = 2 * .day
    private static let eveningHour = 18

    private static func bookingNoticeID(_ index: Int) -> String {
        bookingIDPrefix + String(format: "%016d", index)
    }

    /// `coaches` and `bookings` are the mock coaches world's, as stored (the caller under its marker).
    static func bookingNotices(coaches: [String: Coach], bookings: [String: Booking], now: Date) -> [InboxItem] {
        let fixtures = MockCoachFixtures.self
        let pastEvening = fixtures.daysAgo(reminderDaysAgo, at: eveningHour, from: now)
        let notices: [InboxItem?] = [
            snapshot(.bookingReminder,
                     bookingReminderID,
                     with: coaches[fixtures.martaID],
                     startsAt: pastEvening,
                     at: pastEvening - .hour),
            snapshot(.bookingDeclined,
                     bookingDeclinedID,
                     with: coaches[fixtures.jonasID],
                     startsAt: pastEvening + 2 * .day,
                     at: now - declinedAge),
            snapshot(.bookingCancelled,
                     bookingCancelledID,
                     with: coaches[fixtures.tomaszID],
                     startsAt: pastEvening + 3 * .day,
                     at: now - cancelledAge),
            stored(.bookingRequested,
                   bookingRequestedID,
                   bookings[fixtures.piotrRequestID],
                   for: .coach,
                   at: now - requestedAge),
            stored(.bookingApproved,
                   bookingApprovedID,
                   bookings[fixtures.callerUpcomingBookingID],
                   for: .booker,
                   at: now - approvedAge),
        ]
        return notices.compactMap { $0 }
    }

    /// A notice to the caller as the person who booked, about a session with `coach` the world no longer lists.
    private static func snapshot(_ kind: InboxItemKind,
                                 _ id: String,
                                 with coach: Coach?,
                                 startsAt: Date,
                                 at createdAt: Date) -> InboxItem? {
        guard let coach, let offer = coach.offers.first else { return nil }
        let payload = BookingNoticePayload(bookingId: id.lowercased(),
                                           coachId: coach.id,
                                           coachName: coach.displayName,
                                           bookerId: MockCoachFixtures.callerMarker,
                                           bookerName: AppBranding.Groups.Create.mockOwnerName,
                                           offerName: offer.name,
                                           minutes: offer.minutes,
                                           startsAt: startsAt,
                                           locationName: coach.locationName,
                                           recipientRole: .booker,
                                           cancelledBy: kind == .bookingCancelled ? .coach : nil)
        return InboxItem(id: id, kind: kind, createdAt: createdAt, booking: payload)
    }

    /// A notice about a booking the world holds, written for `role`; `nil` when the run has no such booking.
    private static func stored(_ kind: InboxItemKind,
                               _ id: String,
                               _ booking: Booking?,
                               for role: BookingRole,
                               at createdAt: Date) -> InboxItem? {
        guard let booking else { return nil }
        let payload = BookingNoticePayload(bookingId: booking.id,
                                           coachId: booking.coachId,
                                           coachName: booking.coachName,
                                           bookerId: booking.bookerId,
                                           bookerName: booking.bookerName,
                                           offerName: booking.offer.name,
                                           minutes: booking.offer.minutes,
                                           startsAt: booking.startsAt,
                                           locationName: booking.locationName,
                                           recipientRole: role)
        return InboxItem(id: id, kind: kind, createdAt: createdAt, booking: payload)
    }
}
