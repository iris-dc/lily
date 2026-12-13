import Foundation

/// Decodes the backend's `Pack` directly: same keys, same optionality. Several sessions of one offer that a person
/// asked a coach for at one price; the id is the `clientPackId` the booker's device chose. The coach approves the
/// request, after which sessions are booked from the pack until none is left or either side closes it; a pack
/// whose every session took place is closed by the backend, by nobody. The offer, the count and the price are as
/// they stood at the request. Money stays outside the app: a pack is an agreement and a count. The mutating copies
/// are what the mock repository stores and answers; the backend builds the same shapes.
nonisolated struct SessionPack: Identifiable, Hashable, Codable, Sendable {
    let id: String
    private(set) var coachId: String
    let coachName: String
    let coachDeleted: Bool?
    private(set) var bookerId: String
    let bookerName: String
    let bookerDeleted: Bool?
    let offer: PackOffer
    /// How many sessions the pack holds.
    let sessions: Int
    /// The whole pack's price, in the offer's currency.
    let price: Price
    private(set) var status: PackStatus
    /// Who closed an active pack; absent otherwise, and for a pack that ended because every session took place.
    private(set) var closedBy: BookingRole?
    /// The pack's sessions that are confirmed, whenever they are, or asked for and not yet started. A session
    /// declined, cancelled or expired does not count, so one cancelled before its start is back at once.
    private(set) var used: Int
    /// `sessions` less `used`, never below nothing.
    private(set) var remaining: Int
    let createdAt: Date
    /// When the coach approved or declined the request.
    private(set) var answeredAt: Date?
    /// When the pack ended otherwise: withdrawn before an answer, or closed.
    private(set) var closedAt: Date?

    /// A pending request as `POST /api/coaches/{coachId}/packs` stores one: the coach's and the offer's snapshot,
    /// nothing used yet.
    init(id: String, coach: Coach, bookerId: String, bookerName: String, offer: CoachOffer, pack: OfferPack, createdAt: Date) {
        self.id = id
        coachId = coach.id
        coachName = coach.displayName
        coachDeleted = coach.deleted
        self.bookerId = bookerId
        self.bookerName = bookerName
        bookerDeleted = nil
        self.offer = PackOffer(id: offer.id, name: offer.name, minutes: offer.minutes)
        sessions = pack.sessions
        price = pack.price
        status = .pending
        used = 0
        remaining = pack.sessions
        self.createdAt = createdAt
    }

    var isCoachDeleted: Bool { coachDeleted ?? false }
    var isBookerDeleted: Bool { bookerDeleted ?? false }
    /// The names every row shows: the localized "Deleted user" once the account behind one is gone.
    var shownCoachName: String { Tombstone.displayName(coachName, deleted: coachDeleted) }
    var shownBookerName: String { Tombstone.displayName(bookerName, deleted: bookerDeleted) }
    /// The pack as an offer lists one: its count and its price.
    var terms: OfferPack { OfferPack(sessions: sessions, price: price) }
    /// A session can be booked from the pack: it is approved and one is left.
    var canBook: Bool { status == .active && remaining > 0 }
    /// When the pack stopped being a request or a pack to book from; `nil` while it is either.
    var endedAt: Date? {
        switch status {
        case .pending, .active, .unknown: nil
        case .declined: answeredAt ?? createdAt
        case .cancelled, .closed: closedAt ?? answeredAt ?? createdAt
        }
    }

    /// Which side of the pack `userID` is on; `nil` for a guest or an outsider.
    func role(of userID: String?) -> BookingRole? {
        guard let userID else { return nil }
        if bookerId == userID { return .booker }
        return coachId == userID ? .coach : nil
    }

    /// The coach approves or declines a request.
    func canAnswer(as role: BookingRole) -> Bool {
        role == .coach && status == .pending
    }

    /// The person who asked takes a request back before it is answered.
    func canWithdraw(as role: BookingRole) -> Bool {
        role == .booker && status == .pending
    }

    /// Either side closes an approved pack: no further session is booked from it, and its sessions stay.
    func canClose(as role: BookingRole) -> Bool {
        (role == .booker || role == .coach) && status == .active
    }

    /// The coach for the person who asked, and that person for the coach. A side this build cannot name reads
    /// as the booker's, the side everyone has.
    func counterpart(for role: BookingRole) -> SessionCounterpart {
        role == .coach
            ? SessionCounterpart(id: bookerId, name: shownBookerName, isDeleted: isBookerDeleted)
            : SessionCounterpart(id: coachId, name: shownCoachName, isDeleted: isCoachDeleted)
    }

    /// Whether `booking` is a session of this pack.
    func holds(_ booking: Booking) -> Bool {
        booking.packId == id
    }

    /// The backend's order of a list: the newest request first, two of one instant by their ids.
    static func listsBefore(_ lhs: SessionPack, _ rhs: SessionPack) -> Bool {
        lhs.createdAt == rhs.createdAt ? lhs.id < rhs.id : lhs.createdAt > rhs.createdAt
    }

    func approving(at date: Date) -> SessionPack {
        answering(.active, at: date)
    }

    func declining(at date: Date) -> SessionPack {
        answering(.declined, at: date)
    }

    /// A withdrawal is no answer: `answeredAt` stays absent.
    func cancelling(at date: Date) -> SessionPack {
        var copy = self
        copy.status = .cancelled
        copy.closedAt = date
        return copy
    }

    func closing(by role: BookingRole, at date: Date) -> SessionPack {
        var copy = self
        copy.status = .closed
        copy.closedBy = role
        copy.closedAt = date
        return copy
    }

    /// The pack once every session of it took place: closed, by nobody.
    func finishing(at date: Date) -> SessionPack {
        var copy = self
        copy.status = .closed
        copy.closedAt = date
        return copy
    }

    /// The pack with `used` of its sessions taken, as a read counts them from its bookings.
    func counting(used count: Int) -> SessionPack {
        var copy = self
        copy.used = max(count, 0)
        copy.remaining = max(sessions - copy.used, 0)
        return copy
    }

    /// The mock stores the caller as a marker; on the way out the marker's seat is read as the signed-in user.
    func replacingUser(_ marker: String, with userID: String?) -> SessionPack {
        guard let userID else { return self }
        var copy = self
        if coachId == marker { copy.coachId = userID }
        if bookerId == marker { copy.bookerId = userID }
        return copy
    }

    private func answering(_ status: PackStatus, at date: Date) -> SessionPack {
        var copy = self
        copy.status = status
        copy.answeredAt = date
        return copy
    }
}

/// The offer a pack is of, as it stood at the request: enough to name it and to find it on the coach.
nonisolated struct PackOffer: Hashable, Codable, Sendable {
    let id: String
    let name: String
    let minutes: Int
}

/// Where a pack stands. A request is `pending` until the coach approves it (`active`) or declines it, or the person
/// who asked withdraws it (`cancelled`); either side ends an active pack (`closed`). A status a newer backend sends
/// is kept by name: nothing is offered for such a pack.
nonisolated enum PackStatus: WireNamedKind {
    case pending
    case active
    case declined
    case cancelled
    case closed
    case unknown(String)

    static let known: [PackStatus] = [.pending, .active, .declined, .cancelled, .closed]

    private static let pendingName = "pending"
    private static let activeName = "active"
    private static let declinedName = "declined"
    private static let cancelledName = "cancelled"
    private static let closedName = "closed"

    var wireName: String {
        switch self {
        case .pending: Self.pendingName
        case .active: Self.activeName
        case .declined: Self.declinedName
        case .cancelled: Self.cancelledName
        case .closed: Self.closedName
        case .unknown(let name): name
        }
    }
}
