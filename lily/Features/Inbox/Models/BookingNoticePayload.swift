import Foundation

/// The `booking` payload of the twelve booking kinds (`booking_requested`, `booking_approved`, `booking_declined`,
/// `booking_cancelled`, `booking_reminder`, `booking_time_proposed`, `booking_time_accepted`,
/// `booking_time_declined`, `booking_time_withdrawn`, `booking_notes`, `booking_expired`, `booking_withdrawn`):
/// a snapshot of the session and of both sides' names, written for one side. A notice, not an invite: nothing
/// is answered here, the card opens the session's own page, over the Coaching pane for the booking's coach and
/// over My sessions for the person who booked. What the kinds about a new time, the notes, a request that
/// lapsed and one taken back say is in `BookingNoticePayload+SessionChanges.swift`.
nonisolated struct BookingNoticePayload: Hashable, Codable, Sendable {
    let bookingId: String
    let coachId: String
    let coachName: String
    let bookerId: String
    let bookerName: String
    let offerName: String
    let minutes: Int
    /// The session's start as what happened left it: the new one once a proposed time was accepted.
    let startsAt: Date
    /// The venue by name; absent for a session whose coach named none.
    let locationName: String?
    /// The side this notice was written for.
    let recipientRole: BookingRole
    /// Only on a cancellation and on a request taken back: which side called it off.
    let cancelledBy: BookingRole?
    /// Only on the four notices about a new time: the start that was proposed.
    let proposedStartsAt: Date?

    init(bookingId: String,
         coachId: String,
         coachName: String,
         bookerId: String,
         bookerName: String,
         offerName: String,
         minutes: Int,
         startsAt: Date,
         locationName: String? = nil,
         recipientRole: BookingRole,
         cancelledBy: BookingRole? = nil,
         proposedStartsAt: Date? = nil) {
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
        self.proposedStartsAt = proposedStartsAt
    }

    var length: TimeInterval { TimeInterval(minutes) * .minute }
    /// The venue's name; `nil` without one, a blank name reading as none.
    var venueName: String? { locationName.nonBlankTrimmed }
    var endsAt: Date { startsAt.addingTimeInterval(length) }

    /// The side of the booking `userID` is on, by the two parties the notice names: where the session's page
    /// opens for them. Where neither party is theirs (a mock's notice names the caller by a marker, a guest has
    /// no id) it is the side the notice was written for.
    func side(of userID: String?) -> BookingRole {
        guard let userID else { return recipientRole }
        if coachId == userID { return .coach }
        return bookerId == userID ? .booker : recipientRole
    }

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

    /// The card's caption over its sentence, by kind; `nil` for a kind that is no booking notice. A notice of
    /// what a conversation's row also tells is captioned as that row's card is.
    static func title(for kind: InboxItemKind) -> String? {
        switch kind {
        case .bookingRequested:
            return AppBranding.Coaches.Notice.requestedTitle
        case .bookingReminder:
            return AppBranding.Coaches.Notice.reminderTitle
        case .bookingApproved, .bookingDeclined, .bookingCancelled, .bookingTimeProposed, .bookingTimeAccepted,
             .bookingTimeDeclined, .bookingNotes, .bookingExpired, .bookingTimeWithdrawn, .bookingWithdrawn:
            return kind.bookingEvent?.title
        case .groupInvite, .eventReminder, .tournamentInvite, .matchReminder, .eventInvite, .eventCancelled,
             .groupOwnershipTransferred, .packRequested, .packApproved, .packDeclined, .packClosed, .packCancelled,
             .unknown:
            return nil
        }
    }

    /// Who and what in one line, by kind: "Piotr asks for Lesson", "Private lesson with Marta Kowalska is
    /// confirmed", "Marta Kowalska proposes a new time for Private lesson"; `nil` for a kind that is no booking
    /// notice.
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
        case .bookingTimeProposed, .bookingTimeAccepted, .bookingTimeDeclined, .bookingNotes, .bookingExpired,
             .bookingTimeWithdrawn, .bookingWithdrawn:
            return changeSentence(for: kind, person: person ?? personName(for: kind), offer: offer)
        case .groupInvite, .eventReminder, .tournamentInvite, .matchReminder, .eventInvite, .eventCancelled,
             .groupOwnershipTransferred, .packRequested, .packApproved, .packDeclined, .packClosed, .packCancelled,
             .unknown:
            return nil
        }
    }

    /// The name `sentence(for:)` puts in the person's place: whoever acted, or the other side of the session,
    /// which is whom a notice of something nobody did (a request that lapsed) names.
    func personName(for kind: InboxItemKind) -> String {
        switch kind {
        case .bookingRequested, .bookingWithdrawn: bookerName
        case .bookingApproved, .bookingDeclined, .bookingNotes: coachName
        case .bookingCancelled: cancellerName
        case .bookingReminder, .bookingTimeProposed, .bookingTimeAccepted, .bookingTimeDeclined, .groupInvite,
             .eventReminder, .tournamentInvite, .matchReminder, .eventInvite, .eventCancelled,
             .groupOwnershipTransferred, .packRequested, .packApproved, .packDeclined, .packClosed, .bookingExpired,
             .bookingTimeWithdrawn, .packCancelled, .unknown:
            counterpartName
        }
    }
}
