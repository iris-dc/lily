import Foundation

/// The `booking` payload of the five booking kinds (`booking_requested`, `booking_approved`, `booking_declined`,
/// `booking_cancelled`, `booking_reminder`): a snapshot of the session and of both sides' names, written for one
/// side. A notice, not an invite: nothing is answered here, the card opens the Coaching pane for a coach and
/// My sessions for the person who booked.
nonisolated struct BookingNoticePayload: Hashable, Codable, Sendable {
    let bookingId: String
    let coachId: String
    let coachName: String
    let bookerId: String
    let bookerName: String
    let offerName: String
    let minutes: Int
    let startsAt: Date
    let locationName: String
    /// The side this notice was written for.
    let recipientRole: BookingRole
    /// Only on a cancellation: which side called the session off.
    let cancelledBy: BookingRole?

    init(bookingId: String,
         coachId: String,
         coachName: String,
         bookerId: String,
         bookerName: String,
         offerName: String,
         minutes: Int,
         startsAt: Date,
         locationName: String,
         recipientRole: BookingRole,
         cancelledBy: BookingRole? = nil) {
        self.bookingId = bookingId
        self.coachId = coachId
        self.coachName = coachName
        self.bookerId = bookerId
        self.bookerName = bookerName
        self.offerName = offerName
        self.minutes = minutes
        self.startsAt = startsAt
        self.locationName = locationName
        self.recipientRole = recipientRole
        self.cancelledBy = cancelledBy
    }

    var endsAt: Date { startsAt.addingTimeInterval(TimeInterval(minutes) * .minute) }

    /// The other side of the booking, as the reader of the notice sees it: the booker for a coach, the coach for
    /// the person who booked.
    var counterpartName: String { recipientRole == .coach ? bookerName : coachName }

    /// Whoever called the session off, by name; the other side when the notice does not say.
    var cancellerName: String {
        switch cancelledBy {
        case .coach: coachName
        case .booker: bookerName
        case .unknown, nil: counterpartName
        }
    }

    /// The card's caption over its sentence, by kind; `nil` for a kind that is no booking notice.
    static func title(for kind: InboxItemKind) -> String? {
        let copy = AppBranding.Coaches.Notice.self
        switch kind {
        case .bookingRequested: return copy.requestedTitle
        case .bookingApproved: return copy.approvedTitle
        case .bookingDeclined: return copy.declinedTitle
        case .bookingCancelled: return copy.cancelledTitle
        case .bookingReminder: return copy.reminderTitle
        case .groupInvite, .eventReminder, .tournamentInvite, .matchReminder, .eventInvite, .eventCancelled,
             .groupOwnershipTransferred, .unknown:
            return nil
        }
    }

    /// Who and what in one line, by kind: "Piotr asks for Lesson", "Private lesson with Marta Kowalska is
    /// confirmed"; `nil` for a kind that is no booking notice.
    func sentence(for kind: InboxItemKind) -> String? {
        sentence(for: kind, person: nil, offer: offerName)
    }

    /// The same line with stand-ins for the person and the offer, so a card can set the two in bold wherever a
    /// language puts them. `person` stands for whoever the sentence names; `nil` reads the name itself.
    func sentence(for kind: InboxItemKind, person: String?, offer: String) -> String? {
        let copy = AppBranding.Coaches.Notice.self
        switch kind {
        case .bookingRequested: return copy.requested(by: person ?? bookerName, offer: offer)
        case .bookingApproved: return copy.approved(by: person ?? coachName, offer: offer)
        case .bookingDeclined: return copy.declined(by: person ?? coachName, offer: offer)
        case .bookingCancelled: return copy.cancelled(by: person ?? cancellerName, offer: offer)
        case .bookingReminder: return copy.session(offer: offer, with: person ?? counterpartName)
        case .groupInvite, .eventReminder, .tournamentInvite, .matchReminder, .eventInvite, .eventCancelled,
             .groupOwnershipTransferred, .unknown:
            return nil
        }
    }

    /// The name `sentence(for:)` puts in the person's place.
    func personName(for kind: InboxItemKind) -> String {
        switch kind {
        case .bookingRequested: bookerName
        case .bookingApproved, .bookingDeclined: coachName
        case .bookingCancelled: cancellerName
        case .bookingReminder, .groupInvite, .eventReminder, .tournamentInvite, .matchReminder, .eventInvite, .eventCancelled,
             .groupOwnershipTransferred, .unknown:
            counterpartName
        }
    }

    /// "Tomorrow, 18:00 – 19:00": the session's day and hours.
    func sessionLine(now: Date, format: SessionTimeFormat = SessionTimeFormat()) -> String {
        format.session(from: startsAt, to: endsAt, relativeTo: now)
    }
}
