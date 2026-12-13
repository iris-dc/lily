import Foundation

/// One row the backend would have posted for a booking.
nonisolated enum MockBookingRow {
    case requested
    /// The coach's approval or decline, a cancellation, the coach's notes: each once per booking.
    case update(BookingEvent)
    case invitation(String)
    /// A new time proposed, by the side that proposed it, in place of the start the session had then.
    case proposed(BookingProposal, replacing: Date)
    /// What became of a proposed time (`time_accepted`, `time_declined`, `time_withdrawn`), by the side that
    /// acted, as the coaches world keeps it.
    case answered(EndedProposal)

    var kind: MessageKind {
        switch self {
        case .requested: .bookingRequested
        case .update, .proposed, .answered: .bookingUpdate
        case .invitation: .text
        }
    }

    var isInvitation: Bool {
        if case .invitation = self { true } else { false }
    }

    /// The coach's approval or decline of the request.
    var isAnswer: Bool {
        switch self {
        case .update(.approved), .update(.declined): true
        case .requested, .update, .invitation, .proposed, .answered: false
        }
    }

    /// For the log, and the row's part of its once key.
    var name: String {
        switch self {
        case .requested: "request"
        case .update(let event): event.wireName
        case .invitation: "invitation"
        case .proposed: BookingEvent.timeProposed.wireName
        case .answered(let ended): ended.event.wireName
        }
    }

    /// The key the row is posted once under, as the backend keeps one per booking and event, and one per
    /// proposal for a row about a new time.
    func onceKey(of booking: Booking) -> String {
        let key = "\(booking.id)#\(name)"
        switch self {
        case .proposed(let proposal, _): return "\(key)#\(proposal.id)"
        case .answered(let ended): return "\(key)#\(ended.proposal.id)"
        case .requested, .update, .invitation: return key
        }
    }

    /// Whoever acted: the booker asks, the coach answers, invites and writes the notes, a cancellation is its
    /// side's, and a new time is proposed and answered by the side the world names.
    func actor(of booking: Booking) -> BookingRole {
        switch self {
        case .requested: .booker
        case .update(.cancelled): booking.cancelledBy ?? .booker
        case .update, .invitation: .coach
        case .proposed(let proposal, _): proposal.by
        case .answered(let ended): ended.by
        }
    }

    /// When it happened, where the world says: the request at its creation, the coach's answer and invitation
    /// at the answer, a proposal when it was made and its answer when it was given, the notes when they were
    /// written. A cancellation keeps no time, so its row is stamped as it is added.
    func moment(of booking: Booking) -> Date? {
        switch self {
        case .requested: booking.createdAt
        case .update(.approved), .update(.declined), .invitation: booking.answeredAt
        case .update(.notes): booking.notes?.writtenAt
        case .proposed(let proposal, _): proposal.createdAt
        case .answered(let ended): ended.at
        case .update: nil
        }
    }

    func text(of booking: Booking) -> String? {
        switch self {
        case .requested: booking.note
        case .invitation(let text): text
        case .update, .proposed, .answered: nil
        }
    }

    /// The `booking` the row carries, with the session's start as the row's event left it. The request and the
    /// coach's answer speak of `asked`, the start that was asked for, whatever time the session moved to since;
    /// a proposal, and one turned down or taken back, of the start it would have replaced beside the proposed
    /// time; an accepted one of the proposed start, which is the session's by then; a cancellation and the notes
    /// of the session as it stands. A row that settles the session (an approval, a new time accepted) says where
    /// the two meet, a cancellation which side called it off. The invitation is an ordinary message and carries
    /// none.
    func payload(of booking: Booking, asked: Date) -> BookingRef? {
        switch self {
        case .requested:
            return BookingRef(bookingId: booking.id,
                              offerName: booking.offer.name,
                              minutes: booking.offer.minutes,
                              startsAt: asked)
        case .update(let event):
            return Self.card(of: booking, event: event, startsAt: isAnswer ? asked : booking.startsAt)
        case .proposed(let proposal, let replacing):
            return Self.card(of: booking, event: .timeProposed, startsAt: replacing, proposed: Self.time(of: proposal))
        case .answered(let ended):
            guard ended.event != .timeAccepted else {
                return Self.card(of: booking, event: .timeAccepted, startsAt: ended.proposal.startsAt)
            }
            let proposed = Self.time(of: ended.proposal)
            return Self.card(of: booking, event: ended.event, startsAt: ended.replacedStartsAt, proposed: proposed)
        case .invitation:
            return nil
        }
    }

    private static func time(of proposal: BookingProposal) -> DateInterval {
        DateInterval(start: proposal.startsAt, end: max(proposal.startsAt, proposal.endsAt))
    }

    private static func card(of booking: Booking,
                             event: BookingEvent,
                             startsAt: Date,
                             proposed: DateInterval? = nil) -> BookingRef {
        let settles = event.settlesTheSession
        return BookingRef(bookingId: booking.id,
                          offerName: booking.offer.name,
                          minutes: booking.offer.minutes,
                          startsAt: startsAt,
                          event: event,
                          locationName: settles ? booking.locationName : nil,
                          latitude: settles ? booking.latitude : nil,
                          longitude: settles ? booking.longitude : nil,
                          meetingPoint: settles ? booking.meetingPoint : nil,
                          cancelledBy: event == .cancelled ? booking.cancelledBy : nil,
                          proposedStartsAt: proposed?.start,
                          proposedEndsAt: proposed?.end)
    }
}

/// The rows a booking has earned as it stands, read off what the coaches world keeps of it: the request; the
/// coach's answer (an approval and then its invitation, or a decline); for every proposed time that was taken,
/// turned down or taken back, its proposal and then what became of it, from whoever acted (`EndedProposal`);
/// the proposal that stands; a cancellation; the notes the booking carries. So far a conversation tells the
/// same whenever it is first read. Two things the world keeps no word of, which the backend's conversation
/// tells whenever it is read and this one only where it was read in time: a proposal that went with the
/// coach's approval or decline of the request or with a cancellation (the world drops it there, so its row is
/// earned only while it stands), and notes the coach took down again.
nonisolated struct MockBookingRows {
    let booking: Booking
    /// What the coach sent with the approval.
    let invitation: String?
    /// The booking's proposed times that no longer wait, oldest first, as the coaches world keeps them.
    let ended: [EndedProposal]

    /// Every row the booking has earned, in the order the backend posts those of one moment. An approval is
    /// told from its answer's stamp, which a later cancellation leaves in place; a request that was confirmed
    /// by taking a proposed time has no approval of its own, that row says it. A cancellation with no side this
    /// build knows posts nothing, since nobody could be named as its sender.
    var earned: [MockBookingRow] {
        var rows: [MockBookingRow] = [.requested]
        let wasApproved = booking.status == .approved || (booking.status == .cancelled && booking.answeredAt != nil)
        if wasApproved, !ended.contains(where: \.confirmedARequest) {
            rows.append(.update(.approved))
            if let invitation { rows.append(.invitation(invitation)) }
        }
        if booking.status == .declined { rows.append(.update(.declined)) }
        for past in ended {
            rows.append(.proposed(past.proposal, replacing: past.replacedStartsAt))
            rows.append(.answered(past))
        }
        if let standing = booking.proposal { rows.append(.proposed(standing, replacing: booking.startsAt)) }
        if booking.status == .cancelled, let side = booking.cancelledBy, !side.isUnknown { rows.append(.update(.cancelled)) }
        if booking.notes != nil { rows.append(.update(.notes)) }
        return rows
    }

    /// The start the session was asked for: the one the first accepted time replaced, or the one it still has.
    var askedStart: Date {
        ended.first { $0.event == .timeAccepted }?.replacedStartsAt ?? booking.startsAt
    }

    /// The earned rows, each with its once key, what it carries and the moment it happened: where the world
    /// says when, else `now`.
    func postings(at now: Date) -> [MockBookingPosting] {
        let asked = askedStart
        return earned.map { row in
            MockBookingPosting(row: row,
                               booking: booking,
                               key: row.onceKey(of: booking),
                               payload: row.payload(of: booking, asked: asked),
                               at: row.moment(of: booking) ?? now)
        }
    }
}

/// A row a booking has earned: which booking it is about, the key it is posted once under, the `booking` it
/// carries and the moment it happened.
nonisolated struct MockBookingPosting {
    let row: MockBookingRow
    let booking: Booking
    let key: String
    let payload: BookingRef?
    let at: Date
}
