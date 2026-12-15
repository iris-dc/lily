import Foundation

nonisolated extension InboxItemKind {
    /// What a booking notice says happened, in the word a conversation's row has for the same thing; `nil` for a
    /// request and a reminder, which no update's row tells, and for every kind that is no booking's.
    var bookingEvent: BookingEvent? {
        switch self {
        case .bookingApproved: .approved
        case .bookingDeclined: .declined
        case .bookingCancelled: .cancelled
        case .bookingTimeProposed: .timeProposed
        case .bookingTimeAccepted: .timeAccepted
        case .bookingTimeDeclined: .timeDeclined
        case .bookingTimeWithdrawn: .timeWithdrawn
        case .bookingNotes: .notes
        case .bookingExpired: .expired
        case .bookingWithdrawn: .withdrawn
        case .bookingRequested, .bookingReminder, .groupInvite, .eventReminder, .tournamentInvite, .matchReminder,
             .eventInvite, .eventCancelled, .groupOwnershipTransferred, .packRequested, .packApproved, .packDeclined,
             .packClosed, .packCancelled, .unknown:
            nil
        }
    }
}

/// What the notices about a session's change say: a new time proposed (to the side that answers), taken or
/// turned down (to the side that proposed) or taken back (to the side that was asked), the coach's notes (to
/// the person who booked), a request that reached its start unanswered (to both sides, each in its own words)
/// and one its author took back while it waited (to the coach). Each names the other side; none carries a
/// word of the notes.
nonisolated extension BookingNoticePayload {
    /// "Marta Kowalska proposes a new time for Private lesson", "Piotr accepts the new time for Lesson",
    /// "Lesson with Piotr keeps its time" (a proposed time turned down or taken back), "Marta Kowalska leaves
    /// notes on Private lesson", and for a request that lapsed "Piotr's request for Lesson was not answered in
    /// time" to its coach and "Your request to Marta Kowalska for Private lesson was not answered in time" to
    /// everyone else, and "Piotr withdraws the request for Lesson" for a request taken back; `nil` for any
    /// other kind.
    func changeSentence(for kind: InboxItemKind, person: String, offer: String) -> String? {
        let copy = AppBranding.Coaches.BookingUpdate.self
        switch kind.bookingEvent {
        case .timeProposed: return copy.timeProposed(by: person, offer: offer)
        case .timeAccepted: return copy.timeAccepted(by: person, offer: offer)
        case .timeDeclined, .timeWithdrawn: return copy.keepsItsTime(offer: offer, with: person)
        case .notes: return copy.notesLeft(by: person, offer: offer)
        case .expired:
            return recipientRole == .coach
                ? copy.requestExpired(of: person, offer: offer)
                : copy.yourRequestExpired(to: person, offer: offer)
        case .withdrawn: return copy.requestWithdrawn(by: person, offer: offer)
        case .approved, .declined, .cancelled, .unknown, nil: return nil
        }
    }

    /// The start the notice's clock line shows: the proposed one on a notice that a new time was proposed or
    /// taken, where the notice names it; the session's own on every other, which is the time it keeps where a
    /// proposed one was turned down or taken back.
    func shownStart(for kind: InboxItemKind) -> Date {
        switch kind.bookingEvent {
        case .timeProposed, .timeAccepted: proposedStartsAt ?? startsAt
        case .approved, .declined, .cancelled, .timeDeclined, .timeWithdrawn, .notes, .expired, .withdrawn, .unknown,
             nil:
            startsAt
        }
    }

    /// A notice of a proposed time that names it: its card sets that time over the one it would replace.
    private func setsTwoTimes(for kind: InboxItemKind) -> Bool {
        kind == .bookingTimeProposed && proposedStartsAt != nil
    }

    /// "Tomorrow, 18:00 – 19:00": the day and hours the notice is about, the session's length from
    /// `shownStart(for:)`, with the day as an agenda names it. Over the time it would replace a proposed time
    /// spells its date as that line does, so the card's two lines name their days the same way.
    func sessionLine(for kind: InboxItemKind, now: Date, format: SessionTimeFormat = SessionTimeFormat()) -> String {
        let start = shownStart(for: kind)
        return format.session(from: start,
                              to: start.addingTimeInterval(length),
                              relativeTo: setsTwoTimes(for: kind) ? nil : now)
    }

    /// "Instead of Sat 19 Dec, 12:00 – 13:00": the time a proposed one would replace, on a proposal that names
    /// its time and on no other notice. The date is spelled, never "Tomorrow": it stands inside a sentence.
    func replacedTimeLine(for kind: InboxItemKind, format: SessionTimeFormat = SessionTimeFormat()) -> String? {
        guard setsTwoTimes(for: kind) else { return nil }
        return AppBranding.Coaches.SessionProposals.insteadOf(format.session(from: startsAt, to: endsAt))
    }
}
