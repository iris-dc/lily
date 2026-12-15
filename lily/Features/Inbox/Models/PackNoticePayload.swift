import Foundation

/// The `pack` payload of the five pack kinds (`pack_requested`, `pack_approved`, `pack_declined`, `pack_closed`,
/// `pack_cancelled`): a snapshot of a pack of sessions and of both sides' names, written for one side. Only the
/// three ids are counted on; everything else is read where the notice brings it and draws what it has. A
/// notice, not an invite: nothing is answered here, and a pack has no page of its own, so the card lands on the
/// pane the pack stands on for its reader, the Coaching pane for the pack's coach and My sessions for the
/// person who asked.
nonisolated struct PackNoticePayload: Hashable, Codable, Sendable {
    let packId: String
    let coachId: String
    let bookerId: String
    let coachName: String?
    let bookerName: String?
    let offerName: String?
    /// How many sessions the pack holds.
    let sessions: Int?
    /// The whole pack's price.
    let price: Price?
    /// The side this notice was written for, where the backend says.
    let recipientRole: BookingRole?
    /// Only on a close: which side closed the pack.
    let closedBy: BookingRole?

    init(packId: String,
         coachId: String,
         bookerId: String,
         coachName: String? = nil,
         bookerName: String? = nil,
         offerName: String? = nil,
         sessions: Int? = nil,
         price: Price? = nil,
         recipientRole: BookingRole? = nil,
         closedBy: BookingRole? = nil) {
        self.packId = packId
        self.coachId = coachId
        self.bookerId = bookerId
        self.coachName = coachName
        self.bookerName = bookerName
        self.offerName = offerName
        self.sessions = sessions
        self.price = price
        self.recipientRole = recipientRole
        self.closedBy = closedBy
    }

    /// The side of the pack the notice's reader is on: the one it was written for, where the backend names a
    /// side this build knows; else the coach's exactly when `userID` is the pack's coach.
    func side(of userID: String?) -> BookingRole {
        if let recipientRole, !recipientRole.isUnknown { return recipientRole }
        return userID != nil && coachId == userID ? .coach : .booker
    }

    /// The other side of the pack as the reader of the notice sees it, by name: the person who asked for the
    /// coach, the coach for the person who asked; `nil` where the notice does not say whom it was written for.
    var counterpartName: String? {
        switch recipientRole {
        case .coach: bookerName
        case .booker: coachName
        case .unknown, nil: nil
        }
    }

    /// Whoever closed the pack, by name; the other side when the notice does not say, since a close is told to
    /// the side that did not close.
    var closerName: String? {
        switch closedBy {
        case .coach: coachName
        case .booker: bookerName
        case .unknown, nil: counterpartName
        }
    }

    /// The card's caption over its sentence, by kind, as the conversation's card of the same event is
    /// captioned; `nil` for a kind that is no pack's notice.
    static func title(for kind: InboxItemKind) -> String? {
        kind.packEvent?.title
    }

    /// The name the sentence puts in the person's place, whoever acted: the person who asked on a request and
    /// on one taken back, the coach on an answer, whoever closed on a close; `nil` where the notice does not
    /// name them.
    func personName(for kind: InboxItemKind) -> String? {
        switch kind.packEvent {
        case .requested, .cancelled: bookerName
        case .approved, .declined: coachName
        case .closed: closerName
        case .unknown, nil: nil
        }
    }

    /// Who and what in one line, with stand-ins for the person and the offer, so a card can set the two in bold
    /// wherever a language puts them: whoever acted, as the side that did not act is told, which is the side a
    /// notice is written for. `nil` for a kind that is no pack's notice.
    func sentence(for kind: InboxItemKind, person: String, offer: String) -> String? {
        let copy = AppBranding.Coaches.PackUpdate.self
        switch kind.packEvent {
        case .requested: return copy.requested(by: person, offer: offer)
        case .approved: return copy.approved(by: person, offer: offer)
        case .declined: return copy.declined(by: person, offer: offer)
        case .cancelled: return copy.withdrawn(by: person, offer: offer)
        case .closed: return copy.closed(by: person, offer: offer)
        case .unknown, nil: return nil
        }
    }

    /// The same line with the names in it: "Piotr asks for the Lesson pack", "Marta Kowalska confirms the
    /// Private lesson pack", "Piotr withdraws the request for the Lesson pack"; `nil` also where the notice
    /// names no person or no offer.
    func sentence(for kind: InboxItemKind) -> String? {
        guard let person = personName(for: kind).nonBlankTrimmed, let offer = offerName.nonBlankTrimmed else { return nil }
        return sentence(for: kind, person: person, offer: offer)
    }

    /// "5 sessions for €210": the pack's terms as every screen says them, from what the notice names of them;
    /// `nil` where it names neither the size nor the price.
    var termsLine: String? { OfferPack.termsLine(sessions: sessions, price: price) }
}

nonisolated extension InboxItemKind {
    /// What a pack's notice says happened, in the word a conversation's row has for the same thing; `nil` for
    /// every kind that is no pack's.
    var packEvent: PackEvent? {
        switch self {
        case .packRequested: .requested
        case .packApproved: .approved
        case .packDeclined: .declined
        case .packClosed: .closed
        case .packCancelled: .cancelled
        case .groupInvite, .eventReminder, .tournamentInvite, .matchReminder, .eventInvite, .eventCancelled,
             .groupOwnershipTransferred, .bookingRequested, .bookingApproved, .bookingDeclined, .bookingCancelled,
             .bookingReminder, .bookingTimeProposed, .bookingTimeAccepted, .bookingTimeDeclined, .bookingNotes,
             .bookingExpired, .bookingTimeWithdrawn, .bookingWithdrawn, .unknown:
            nil
        }
    }
}
