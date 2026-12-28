import Foundation

#if DEBUG
/// What the mock's pack rows read as and what they hold, by the backend's rules. A pack's count is taken from
/// its bookings on every read: confirmed ones, whenever they are, and requests not yet started, so a session
/// cancelled before its start is back at once. A pack whose every session is a confirmed booking that has
/// started is finished: the read that meets it closes it, by nobody and telling nobody. A request declined or
/// taken back keeps its row `requestRetention`, a closed pack `bookingsLookback`, and reads as gone from then
/// on. A booking request takes its session from a pack in the backend's order of refusals, and an offer stays
/// while a pack holds it.
extension MockCoachRepository {
    /// The pack as its parties read it now: what it has used counted from its bookings, the marker swapped for
    /// the caller. Nothing is written.
    func read(_ pack: SessionPack) -> SessionPack {
        pack.counting(used: usedSessions(of: pack.id))
            .replacingUser(MockCoachFixtures.callerMarker, with: identity.currentUserID)
    }

    /// The pack as a list, the single read and a repeated write answer it: one that finished is closed first,
    /// there and then, and read as closed.
    func viewed(_ pack: SessionPack) -> SessionPack {
        guard pack.status == .active, spentSessions(of: pack.id) >= pack.sessions else { return read(pack) }
        let finished = pack.finishing(at: now())
        keep(finished)
        logger.info(.coaches, "Mock pack \(pack.id) closed: every session of it took place")
        return read(finished)
    }

    /// The stored pack, unless its row has lapsed: such a pack is none, and its id is free again.
    func unlapsedPack(_ id: String) -> SessionPack? {
        storedPacks[id].flatMap { isLapsed($0, at: now()) ? nil : $0 }
    }

    /// Whether the pack's row is past its keeping at `moment`: a request that waits and a pack that runs
    /// never are.
    func isLapsed(_ pack: SessionPack, at moment: Date) -> Bool {
        guard let ended = pack.endedAt else { return false }
        let kept = pack.status == .closed ? AppConfig.Coaches.bookingsLookback : AppConfig.Coaches.requestRetention
        return moment >= ended.addingTimeInterval(kept)
    }

    /// Stores the pack's row as a write left it; a booking request that read it before lost the race.
    func keep(_ pack: SessionPack) {
        storedPacks[pack.id] = pack
        packVersions[pack.id, default: 0] += 1
    }

    /// The version of the pack a booking request names, as the request finds it; nothing for a request that
    /// names none. The backend reads the pack and then writes the booking against the version it read: the
    /// pause stands for the time between the two, in which another request may take the session.
    func packVersionRead(for request: BookingRequest) async -> Int? {
        guard let packID = request.packID else { return nil }
        let version = packVersions[packID, default: 0]
        await Task.yield()
        return version
    }

    /// The pack a booking request takes its session from, `nil` for a request that names none. In the
    /// backend's order: the pack is the caller's with this coach, or there is none; it runs; it is of the
    /// offer asked for, or there is none for it; its sessions are of the length asked for; nobody took a
    /// session from it since the request read it, which is a lost race to send again; and a session is left.
    /// What the row itself refuses is answered before the lost race, as the backend judges the row its
    /// refused write met.
    func claimedPack(for request: BookingRequest, of coach: Coach, readAt version: Int?) throws -> SessionPack? {
        guard let packID = request.packID else { return nil }
        guard let pack = unlapsedPack(packID), pack.bookerId == MockCoachFixtures.callerMarker, pack.coachId == coach.id else {
            throw AppError.packNotFound
        }
        guard pack.status == .active else { throw AppError.packNotActive }
        guard pack.offer.id == request.offerID else { throw AppError.packNotFound }
        guard pack.offer.minutes == request.minutes else { throw AppError.offerChanged }
        guard packVersions[packID, default: 0] == version else { throw AppError.tryAgain }
        guard usedSessions(of: packID) < pack.sessions else { throw AppError.packExhausted }
        return pack
    }

    /// A session was booked from the pack: whoever read it before now lost the race.
    func noteSessionTaken(from pack: SessionPack) {
        packVersions[pack.id, default: 0] += 1
    }

    /// An offer that a pack of the caller's coach holds can be neither taken off the coach nor given another
    /// length; its name, its price and its packs may change.
    func requireHeldOffersStay(in offers: [CoachOffer]) throws {
        let holding = storedPacks.values.filter { $0.coachId == MockCoachFixtures.callerMarker && holdsItsOffer($0) }
        for pack in holding {
            guard let offer = offers.first(where: { $0.id == pack.offer.id }), offer.minutes == pack.offer.minutes else {
                throw AppError.offerHasPacks
            }
        }
    }

    /// A request that waits holds its offer, and an approved pack does while a session of it can still be
    /// booked or come back: until every one of its sessions is a confirmed booking that has started. A session
    /// booked ahead can still be cancelled back into the pack, so a pack with none left may hold its offer too.
    private func holdsItsOffer(_ pack: SessionPack) -> Bool {
        switch pack.status {
        case .pending: true
        case .active: spentSessions(of: pack.id) < pack.sessions
        default: false
        }
    }

    /// The pack's sessions that count: confirmed, whenever they are, or asked for and not yet started.
    private func usedSessions(of packID: String) -> Int {
        let moment = now()
        return storedBookings.values.count { $0.packId == packID && $0.holdsTime(now: moment) }
    }

    /// The pack's sessions that can never come back to it: confirmed, and started.
    private func spentSessions(of packID: String) -> Int {
        let moment = now()
        return storedBookings.values.count { $0.packId == packID && $0.status == .approved && $0.hasStarted(now: moment) }
    }
}
#endif
