import Foundation

#if DEBUG
/// Session packs in the mock, by the backend's rules and in its order: a guest is refused first, then what the
/// body's validation refuses (a bare `400`, which reads as the route's fallback), then the rest. A request must
/// be for a pack the offer lists now, of sessions of the length the person saw, of a coach who takes bookings,
/// by someone else; at most `pendingPacksLimit` wait at once and `maxPackRequestsPerDay` are made within a day;
/// a repeat under the same id and details answers the stored pack. The coach answers a request, the person who
/// asked withdraws it, either side closes an approved pack, and a repeat of any of them that landed answers the
/// pack again. What a row reads as (its count, the pack that finished, the row that lapsed), the session a
/// booking takes from a pack and what holds an offer are in `+PackRules`. Blocks, the notices and the
/// conversation's rows are not mirrored here.
extension MockCoachRepository: PackRepository {
    /// A stored id answers first, as a replay is judged before anything else, so a repeat is never refused by
    /// a cap. Then the body, the coach (a paused one is not found), the offer, the pack as the offer lists it
    /// now at the length the person saw, oneself, and the caller's two caps.
    func request(_ request: PackRequest) async throws -> SessionPack {
        try requireCaller()
        if let existing = unlapsedPack(request.clientPackId) { return try replay(of: existing, for: request) }
        guard AppConfig.Coaches.packSessionsRange.contains(request.pack.sessions), request.pack.price.amount > 0 else {
            throw AppError.bookingRequestFailed
        }
        guard let coach = storedCoaches[key(for: request.coachID)], coach.listed else { throw AppError.coachNotFound }
        guard let offer = coach.offer(id: request.offer.id) else { throw AppError.offerNotFound }
        guard offer.lists(request.pack), offer.minutes == request.offer.minutes else { throw AppError.offerChanged }
        let marker = MockCoachFixtures.callerMarker
        guard coach.id != marker else { throw AppError.cannotBookSelf }
        try requireRoomForARequest()
        let pack = SessionPack(id: request.clientPackId,
                               coach: coach,
                               bookerId: marker,
                               bookerName: AppBranding.Groups.Create.mockOwnerName,
                               offer: offer,
                               pack: request.pack,
                               createdAt: now())
        keep(pack)
        logger.info(.coaches, "Mock pack \(pack.id) requested of coach \(coach.id)")
        return read(pack)
    }

    /// Newest first: every request waiting, every approved pack, and what ended for as long as its row is
    /// kept; the coach's side is for a coach alone. A pack that finished is closed by the read that meets it.
    func packs(as role: BookingRole) async throws -> [SessionPack] {
        try requireCaller()
        let marker = MockCoachFixtures.callerMarker
        let mine: [SessionPack]
        switch role {
        case .booker:
            mine = storedPacks.values.filter { $0.bookerId == marker }
        case .coach:
            _ = try ownCoach()
            mine = storedPacks.values.filter { $0.coachId == marker }
        case .unknown:
            throw AppError.bookingsUnavailable
        }
        let moment = now()
        logger.debug(.coaches, "Mock packs served for the \(role.wireName)")
        return mine.filter { !isLapsed($0, at: moment) }
            .map { viewed($0) }
            .sorted(by: SessionPack.listsBefore)
    }

    func pack(coachID: String, id: String) async throws -> SessionPack {
        viewed(try party(toPack: id, of: coachID).pack)
    }

    func approve(coachID: String, id: String) async throws -> SessionPack {
        try answered(id, of: coachID, with: .active)
    }

    func decline(coachID: String, id: String) async throws -> SessionPack {
        try answered(id, of: coachID, with: .declined)
    }

    /// The person who asked alone, of a request that waits; a repeat on a withdrawn one answers it again.
    func cancel(coachID: String, id: String) async throws -> SessionPack {
        let (pack, role) = try party(toPack: id, of: coachID)
        guard role == .booker else { throw AppError.notYourPack }
        if pack.status == .cancelled { return viewed(pack) }
        guard pack.status == .pending else { throw AppError.packNotPending }
        let withdrawn = pack.cancelling(at: now())
        keep(withdrawn)
        logger.info(.coaches, "Mock pack \(id) withdrawn before an answer")
        return read(withdrawn)
    }

    /// Either side, of an approved pack; a repeat on a closed one answers it again, and its bookings stay. A
    /// pack that finished and no read has closed yet is still approved: the close is its caller's.
    func close(coachID: String, id: String) async throws -> SessionPack {
        let (pack, role) = try party(toPack: id, of: coachID)
        if pack.status == .closed { return viewed(pack) }
        guard pack.status == .active else { throw AppError.packNotActive }
        let closed = pack.closing(by: role, at: now())
        keep(closed)
        logger.info(.coaches, "Mock pack \(id) closed by the \(role.wireName)")
        return read(closed)
    }

    /// Every pack between the caller and one other person, on either side, oldest first, as the caller reads
    /// them: what their conversation tells of. When each was asked for, answered and ended, and by whom, is on
    /// the pack.
    func packs(with userID: String) -> [SessionPack] {
        let marker = MockCoachFixtures.callerMarker
        return storedPacks.values
            .filter { ($0.coachId == userID && $0.bookerId == marker) || ($0.coachId == marker && $0.bookerId == userID) }
            .sorted { ($0.createdAt, $0.id) < ($1.createdAt, $1.id) }
            .map { read($0) }
    }

    /// The stored pack under a coach's path and the caller's side of it: a guest is refused first; a pack that
    /// is not there, whose row has lapsed, that is not this coach's or not the caller's is `PACK_NOT_FOUND`.
    private func party(toPack id: String, of coachID: String) throws -> (pack: SessionPack, role: BookingRole) {
        try requireCaller()
        guard let pack = unlapsedPack(id), pack.coachId == key(for: coachID),
              let role = pack.role(of: MockCoachFixtures.callerMarker) else {
            throw AppError.packNotFound
        }
        return (pack, role)
    }

    /// The request as the coach's answer leaves it: the coach alone; a repeat of the same answer is the stored
    /// pack again; one answered otherwise, withdrawn or closed since is not pending.
    private func answered(_ id: String, of coachID: String, with status: PackStatus) throws -> SessionPack {
        let (pack, role) = try party(toPack: id, of: coachID)
        guard role == .coach else { throw AppError.notYourPack }
        if pack.status == status { return viewed(pack) }
        guard pack.status == .pending else { throw AppError.packNotPending }
        let answered = status == .active ? pack.approving(at: now()) : pack.declining(at: now())
        keep(answered)
        logger.info(.coaches, "Mock pack \(id) \(status == .active ? "approved" : "declined")")
        return read(answered)
    }

    /// The caller's own request with the same details is the stored pack again; other details under that id,
    /// and an id another person holds, are `PACK_ID_REUSED` alike, so an id says nothing of whose it is.
    private func replay(of existing: SessionPack, for request: PackRequest) throws -> SessionPack {
        guard existing.bookerId == MockCoachFixtures.callerMarker, request.describes(read(existing)) else {
            throw AppError.packIDReused
        }
        logger.info(.coaches, "Mock pack \(existing.id) request replayed")
        return viewed(existing)
    }

    /// The caller's two caps, over all coaches: the requests that still wait, then the requests made within a
    /// day whatever became of them, so a withdrawal gives none back.
    private func requireRoomForARequest() throws {
        let asked = storedPacks.values.filter { $0.bookerId == MockCoachFixtures.callerMarker }
        guard asked.count(where: { $0.status == .pending }) < AppConfig.Coaches.pendingPacksLimit else {
            throw AppError.tooManyPackRequests
        }
        let cap = AppConfig.Coaches.maxPackRequestsPerDay
        if let wait = Self.waitForADaysCap(of: cap, made: asked.map(\.createdAt), at: now()) {
            throw AppError.rateLimited(retryAfter: wait)
        }
    }
}
#endif
