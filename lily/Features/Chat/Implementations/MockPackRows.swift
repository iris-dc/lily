import Foundation

#if DEBUG
/// The rows a pack of sessions has earned in the conversation of its two people as it stands, read off the pack
/// as the coaches world keeps it and as the caller reads it: the request from the person who asked; then by
/// where it stands the coach's approval or decline, the request taken back by the person who asked, or, for a
/// pack that ran and was closed, the approval and the close from whoever closed it. A close with no side this
/// build knows posts nothing, since nobody could be named as its sender.
nonisolated struct MockPackRows {
    let pack: SessionPack

    /// Every event the pack has earned, in the order they happened.
    var earned: [PackEvent] {
        switch pack.status {
        case .pending, .unknown: return [.requested]
        case .active: return [.requested, .approved]
        case .declined: return [.requested, .declined]
        case .cancelled: return [.requested, .cancelled]
        case .closed: return closer == nil ? [.requested, .approved] : [.requested, .approved, .closed]
        }
    }

    /// The side that closed the pack, where the pack names one this build knows.
    private var closer: BookingRole? {
        pack.closedBy.flatMap { $0.isUnknown ? nil : $0 }
    }

    /// The earned rows, each with its once key, who posted it, what it carries and the moment it happened:
    /// where the pack says when, else `now`.
    func postings(at now: Date) -> [MockPackPosting] {
        earned.map { event in
            MockPackPosting(pack: pack,
                            event: event,
                            key: Self.onceKey(of: pack, event),
                            by: side(posting: event),
                            payload: payload(of: event),
                            at: moment(of: event) ?? now)
        }
    }

    /// The key a row is posted once under, as the backend keeps one per pack and event; never a booking's.
    static func onceKey(of pack: SessionPack, _ event: PackEvent) -> String {
        "pack-\(pack.id)#\(event.wireName)"
    }

    /// Whoever acted: the person who asked requests and withdraws, the coach answers, a close is its side's.
    private func side(posting event: PackEvent) -> BookingRole {
        switch event {
        case .requested, .cancelled, .unknown: .booker
        case .approved, .declined: .coach
        case .closed: closer ?? .booker
        }
    }

    /// The request at the pack's creation, the coach's answer when it was given, a withdrawal and a close when
    /// the pack ended.
    private func moment(of event: PackEvent) -> Date? {
        switch event {
        case .requested: pack.createdAt
        case .approved, .declined: pack.answeredAt
        case .cancelled, .closed: pack.closedAt
        case .unknown: nil
        }
    }

    /// The `pack` the row carries: the pack and its coach, the offer, the size and the price as the pack holds
    /// them, what happened, and on a close which side closed it.
    private func payload(of event: PackEvent) -> PackRef {
        PackRef(packId: pack.id,
                coachId: pack.coachId,
                offerName: pack.offer.name,
                sessions: pack.sessions,
                price: pack.price,
                event: event,
                closedBy: event == .closed ? closer : nil)
    }
}

/// A row a pack has earned: which pack it is about, what happened, the key it is posted once under, the side
/// that posted it, the `pack` it carries and the moment it happened.
nonisolated struct MockPackPosting {
    let pack: SessionPack
    let event: PackEvent
    let key: String
    /// The side that posted it.
    let by: BookingRole
    let payload: PackRef
    let at: Date
}

/// A row the coaches world has earned in a conversation, a pack's or a booking's, so the two are placed in one
/// order: by the moment each happened.
nonisolated enum MockCoachingPosting {
    case pack(MockPackPosting)
    case booking(MockBookingPosting)

    var key: String {
        switch self {
        case .pack(let posting): posting.key
        case .booking(let posting): posting.key
        }
    }

    var at: Date {
        switch self {
        case .pack(let posting): posting.at
        case .booking(let posting): posting.at
        }
    }
}
#endif
