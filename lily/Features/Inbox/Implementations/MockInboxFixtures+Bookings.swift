import Foundation

#if DEBUG
/// The booking notices of a mock inbox: a reminder of a session with Marta, Jonas declining and Tomasz cancelling
/// (snapshots of sessions the mock world no longer holds, as an inbox keeps them), Aylin's approval of the
/// caller's Saturday session, Marta's notes on the session of six days ago and the new time she proposes for the
/// later Saturday session and, when the caller is a coach, Piotr's request and the new time Felix proposes. Then
/// the two about a pack of sessions: Marta's approval of the caller's pack of five and, when the caller is a
/// coach, Piotr's request for one. None is newer than any other fixture and all carry ids that sort before
/// theirs, so the cards the inbox opens on stay where they were; the ones about a session's change and about a
/// pack are therefore stamped with the approval, not at the hour the world says each happened.
nonisolated extension MockInboxFixtures {
    static let bookingReminderID = bookingNoticeID(1)
    static let bookingDeclinedID = bookingNoticeID(2)
    static let bookingCancelledID = bookingNoticeID(3)
    static let bookingRequestedID = bookingNoticeID(4)
    static let bookingApprovedID = bookingNoticeID(5)
    static let bookingNotesID = bookingNoticeID(6)
    static let bookingTimeProposedID = bookingNoticeID(7)
    /// The mock coach's notice of the new time a client proposes.
    static let clientTimeProposedID = bookingNoticeID(8)
    /// The notice that Marta approved the caller's pack.
    static let packApprovedID = bookingNoticeID(9)
    /// The mock coach's notice of the pack Piotr asks for.
    static let packRequestedID = bookingNoticeID(10)

    /// Before `idPrefix` in string order, so every booking notice sorts ahead of the other fixtures.
    private static let bookingIDPrefix = "01J8MOCKNA"
    private static let reminderDaysAgo = 6
    private static let declinedAge: TimeInterval = 5 * .day
    private static let cancelledAge: TimeInterval = 4 * .day
    private static let requestedAge: TimeInterval = 2 * .day + .hour
    private static let approvedAge: TimeInterval = 2 * .day
    /// Of the notices about a session's change: as old as the approval, the newest a booking notice may be.
    private static let changeAge = approvedAge
    private static let eveningHour = 18

    private static func bookingNoticeID(_ index: Int) -> String {
        bookingIDPrefix + String(format: "%016d", index)
    }

    /// `coaches`, `bookings` and `packs` are the mock coaches world's, as stored (the caller under its marker).
    /// The notices about a pack follow the bookings'.
    static func bookingNotices(coaches: [String: Coach],
                               bookings: [String: Booking],
                               packs: [String: SessionPack],
                               now: Date) -> [InboxItem] {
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
            noted(bookingNotesID, bookings[fixtures.callerNotedBookingID], at: now - changeAge),
            proposed(bookingTimeProposedID, bookings[fixtures.callerNewTimeBookingID], at: now - changeAge),
            proposed(clientTimeProposedID, bookings[fixtures.felixSessionID], at: now - changeAge),
        ]
        return notices.compactMap { $0 } + packNotices(packs: packs, now: now)
    }

    /// The notices about a pack of sessions, read off the packs the coaches world holds: the approval of the
    /// caller's pack with Marta, to the person who asked, and the request that waits for the caller as a coach,
    /// to the coach; none for a pack the world does not hold.
    private static func packNotices(packs: [String: SessionPack], now: Date) -> [InboxItem] {
        let fixtures = MockCoachFixtures.self
        let notices: [InboxItem?] = [
            told(.packApproved, packApprovedID, packs[fixtures.callerActivePackID], for: .booker, at: now - changeAge),
            told(.packRequested, packRequestedID, packs[fixtures.piotrPackRequestID], for: .coach, at: now - changeAge),
        ]
        return notices.compactMap { $0 }
    }

    /// A notice about a pack, written for `role`; `nil` when the run has no such pack.
    private static func told(_ kind: InboxItemKind,
                             _ id: String,
                             _ pack: SessionPack?,
                             for role: BookingRole,
                             at createdAt: Date) -> InboxItem? {
        guard let pack else { return nil }
        let payload = PackNoticePayload(packId: pack.id,
                                        coachId: pack.coachId,
                                        bookerId: pack.bookerId,
                                        coachName: pack.coachName,
                                        bookerName: pack.bookerName,
                                        offerName: pack.offer.name,
                                        sessions: pack.sessions,
                                        price: pack.price,
                                        recipientRole: role)
        return InboxItem(id: id, kind: kind, createdAt: createdAt, pack: payload)
    }

    /// The notice of the coach's notes on a booking the world holds, to the person who booked; `nil` when the
    /// run has no such booking or nothing is written on it as the run starts. The inbox is filled once, so the
    /// notice stays when the notes are taken down later, as the backend's does.
    private static func noted(_ id: String, _ booking: Booking?, at createdAt: Date) -> InboxItem? {
        guard let booking, booking.notes != nil else { return nil }
        return stored(.bookingNotes, id, booking, for: .booker, at: createdAt)
    }

    /// The notice that a new time is proposed for a booking the world holds, to the side that answers; `nil`
    /// when the run has no such booking or nothing is proposed for it.
    private static func proposed(_ id: String, _ booking: Booking?, at createdAt: Date) -> InboxItem? {
        guard let booking, let proposal = booking.proposal else { return nil }
        return stored(.bookingTimeProposed,
                      id,
                      booking,
                      for: proposal.by == .coach ? .booker : .coach,
                      proposing: proposal.startsAt,
                      at: createdAt)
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

    /// A notice about a booking the world holds, written for `role`, with the proposed start on one about a new
    /// time; `nil` when the run has no such booking.
    private static func stored(_ kind: InboxItemKind,
                               _ id: String,
                               _ booking: Booking?,
                               for role: BookingRole,
                               proposing proposedStartsAt: Date? = nil,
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
                                           recipientRole: role,
                                           proposedStartsAt: proposedStartsAt)
        return InboxItem(id: id, kind: kind, createdAt: createdAt, booking: payload)
    }
}
#endif
