import Foundation

/// Decodes the backend's `Booking` directly: same keys, same optionality. One session a person asked a coach for; the
/// id is the `clientBookingId` the booker's device chose. The offer, the sports, the spot, the venue with its
/// meeting point where the coach had one, and the zone are the coach's as they were at the request; the time is
/// the request's until a proposed one is accepted. The mutating copies are what the mock repository stores and
/// answers; the backend builds the same shapes.
nonisolated struct Booking: Identifiable, Hashable, Codable, Sendable {
    let id: String
    private(set) var coachId: String
    let coachName: String
    let coachDeleted: Bool?
    private(set) var bookerId: String
    let bookerName: String
    let bookerDeleted: Bool?
    let offer: CoachOffer
    private(set) var startsAt: Date
    private(set) var endsAt: Date
    private(set) var status: BookingStatus
    private(set) var cancelledBy: BookingRole?
    let note: String?
    let types: [EventType]
    /// The coach's venue by name, as it was at the request; absent when the coach had none, and the two agree
    /// where they meet.
    let locationName: String?
    let latitude: Double
    let longitude: Double
    /// Where exactly the two meet at the venue, as the coach had it at the request; absent when there was none.
    let meetingPoint: String?
    let timeZone: String
    let createdAt: Date
    private(set) var answeredAt: Date?
    /// A review of the session exists.
    private(set) var reviewed: Bool
    /// The caller is the booker of an approved session that ended, not yet reviewed, inside the review window.
    private(set) var canReview: Bool
    /// On the coach's reads only: earlier approved, finished sessions with this booker.
    private(set) var sessionsTogether: Int?
    /// A new time one side proposed and the other has yet to answer, as the backend sent it: one at a time. What
    /// a screen offers goes by `standingProposal(now:)`, which knows when it stopped standing.
    private(set) var proposal: BookingProposal?
    /// What the coach wrote after the session, for both sides to read; absent until then.
    private(set) var notes: BookingNotes?
    /// The pack the session was taken from, and how many sessions that pack holds; absent for a session asked
    /// for by itself.
    private(set) var packId: String?
    private(set) var packSessions: Int?

    /// A pending request as `POST /api/coaches/{id}/bookings` stores one: the coach's snapshot, the offer's length
    /// from `startsAt`.
    init(id: String,
         coach: Coach,
         bookerId: String,
         bookerName: String,
         offer: CoachOffer,
         startsAt: Date,
         note: String? = nil,
         createdAt: Date) {
        self.id = id
        coachId = coach.id
        coachName = coach.displayName
        // A coach who can be asked has an account: the flag comes only with the backend's answer.
        coachDeleted = nil
        self.bookerId = bookerId
        self.bookerName = bookerName
        bookerDeleted = nil
        self.offer = offer
        self.startsAt = startsAt
        endsAt = startsAt.addingTimeInterval(TimeInterval(offer.minutes) * .minute)
        status = .pending
        self.note = note
        types = coach.types
        locationName = coach.locationName
        latitude = coach.latitude
        longitude = coach.longitude
        meetingPoint = coach.meetingPoint
        timeZone = coach.timeZone
        self.createdAt = createdAt
        reviewed = false
        canReview = false
    }

    var coordinate: Coordinate { Coordinate(latitude: latitude, longitude: longitude) }
    /// The coach's zone at the request; a name this device does not know reads as GMT, and the instants still hold.
    var zone: TimeZone { TimeZone(identifier: timeZone) ?? .gmt }
    var isCoachDeleted: Bool { coachDeleted ?? false }
    var isBookerDeleted: Bool { bookerDeleted ?? false }
    /// For the coach's request card: nobody they have coached before.
    var isNewClient: Bool { (sessionsTogether ?? 0) < 1 }

    /// Which side of the booking `userID` is on; `nil` for a guest or an outsider.
    func role(of userID: String?) -> BookingRole? {
        guard let userID else { return nil }
        if bookerId == userID { return .booker }
        return coachId == userID ? .coach : nil
    }

    func hasStarted(now: Date) -> Bool { startsAt <= now }
    func hasEnded(now: Date) -> Bool { endsAt <= now }

    /// The status as it reads at `now`: a request whose start passed without an answer is expired, whatever a list
    /// loaded earlier still says.
    func status(now: Date) -> BookingStatus {
        status == .pending && hasStarted(now: now) ? .expired : status
    }

    /// Either side may cancel a request or a confirmed session before it starts.
    func canCancel(now: Date) -> Bool {
        (status == .pending || status == .approved) && !hasStarted(now: now)
    }

    /// The coach may approve or decline a request before its start.
    func canAnswer(now: Date) -> Bool {
        status == .pending && !hasStarted(now: now)
    }

    /// Whether the booking keeps its half hours from other people at `now`: a request until its start, a confirmed
    /// session for good.
    func holdsTime(now: Date) -> Bool {
        status == .approved || canAnswer(now: now)
    }

    func approving(at date: Date) -> Booking {
        answering(.approved, at: date)
    }

    func declining(at date: Date) -> Booking {
        answering(.declined, at: date)
    }

    /// A cancel is no answer: `answeredAt` stays absent on a withdrawn request and the approval's on a session.
    /// A time proposed for the booking goes with it.
    func cancelling(by role: BookingRole) -> Booking {
        var copy = self
        copy.status = .cancelled
        copy.cancelledBy = role
        copy.proposal = nil
        return copy
    }

    /// The booking with a new time waiting for the other side's answer.
    func proposing(_ proposal: BookingProposal) -> Booking {
        var copy = self
        copy.proposal = proposal
        return copy
    }

    /// The proposed time taken: the session moves to it, the proposal is gone, and a request is approved by it,
    /// which is its answer. Without a proposal nothing changes.
    func acceptingProposal(at date: Date) -> Booking {
        guard let proposal else { return self }
        var copy = self
        copy.startsAt = proposal.startsAt
        copy.endsAt = proposal.endsAt
        copy.proposal = nil
        if status == .pending {
            copy.status = .approved
            copy.answeredAt = date
        }
        return copy
    }

    /// The proposal declined or withdrawn: the booking keeps its time.
    func droppingProposal() -> Booking {
        var copy = self
        copy.proposal = nil
        return copy
    }

    /// The coach's notes as a save stores them: the first save stamps `writtenAt`, which a later one keeps
    /// beside its own `updatedAt`.
    func writingNotes(_ draft: SessionNotesDraft, at date: Date) -> Booking {
        var copy = self
        copy.notes = BookingNotes(summary: draft.trimmedSummary,
                                  homework: draft.trimmedHomework,
                                  writtenAt: notes?.writtenAt ?? date,
                                  updatedAt: notes == nil ? nil : date)
        return copy
    }

    /// The notes taken down by the coach: both parts and both times go.
    func removingNotes() -> Booking {
        var copy = self
        copy.notes = nil
        return copy
    }

    /// The request as one taken from a pack of `sessions`.
    func takenFromPack(id: String, sessions: Int) -> Booking {
        var copy = self
        copy.packId = id
        copy.packSessions = sessions
        return copy
    }

    func markingReviewed() -> Booking {
        var copy = self
        copy.reviewed = true
        copy.canReview = false
        return copy
    }

    /// The booking as one reader sees it at `now`, by the backend's read rules: an unanswered request past its start
    /// reads expired, a proposed time is left out once its start or the booking's own has passed, `canReview` is
    /// the booker's alone and never for a coach whose account is gone, and `sessionsTogether` is the coach's alone.
    func read(by role: BookingRole, now: Date, sessionsTogether together: Int? = nil) -> Booking {
        var copy = self
        copy.status = status(now: now)
        if standingProposal(now: now) == nil { copy.proposal = nil }
        let isOpenForReview = status == .approved && hasEnded(now: now) && !reviewed
            && now <= endsAt.addingTimeInterval(AppConfig.Coaches.reviewWindow)
        copy.canReview = role == .booker && isOpenForReview && coachDeleted != true
        copy.sessionsTogether = role == .coach ? together : nil
        return copy
    }

    /// The mock stores the caller as a marker; on the way out the marker's seat is read as the signed-in user.
    func replacingUser(_ marker: String, with userID: String?) -> Booking {
        guard let userID else { return self }
        var copy = self
        if coachId == marker { copy.coachId = userID }
        if bookerId == marker { copy.bookerId = userID }
        return copy
    }

    /// The coach's answer settles the request at its own time: a time proposed for it is dropped.
    private func answering(_ status: BookingStatus, at date: Date) -> Booking {
        var copy = self
        copy.status = status
        copy.answeredAt = date
        copy.proposal = nil
        return copy
    }
}

/// Where a booking stands. Every request starts `pending` and holds its time until the coach approves or declines it;
/// either side may cancel before the start; a request whose start passed unanswered reads `expired`. A status a newer
/// backend sends is kept by name: nothing is offered for such a booking, and it shows the raw name.
nonisolated enum BookingStatus: WireNamedKind {
    case pending
    case approved
    case declined
    case cancelled
    case expired
    case unknown(String)

    static let known: [BookingStatus] = [.pending, .approved, .declined, .cancelled, .expired]

    private static let pendingName = "pending"
    private static let approvedName = "approved"
    private static let declinedName = "declined"
    private static let cancelledName = "cancelled"
    private static let expiredName = "expired"

    var wireName: String {
        switch self {
        case .pending: Self.pendingName
        case .approved: Self.approvedName
        case .declined: Self.declinedName
        case .cancelled: Self.cancelledName
        case .expired: Self.expiredName
        case .unknown(let name): name
        }
    }

    var displayName: String {
        switch self {
        case .pending: AppBranding.Coaches.statusPending
        case .approved: AppBranding.Coaches.statusApproved
        case .declined: AppBranding.Coaches.statusDeclined
        case .cancelled: AppBranding.Coaches.statusCancelled
        case .expired: AppBranding.Coaches.statusExpired
        case .unknown(let name): name
        }
    }
}

/// A side of a booking: who cancelled it, which side a list is asked for (`role=booker|coach`) and which side a
/// notice is addressed to. A side a newer backend names (an operator's cancel, say) is kept by name.
nonisolated enum BookingRole: WireNamedKind {
    case booker
    case coach
    case unknown(String)

    static let known: [BookingRole] = [.booker, .coach]

    private static let bookerName = "booker"
    private static let coachName = "coach"

    var wireName: String {
        switch self {
        case .booker: Self.bookerName
        case .coach: Self.coachName
        case .unknown(let name): name
        }
    }
}
