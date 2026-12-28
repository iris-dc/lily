import Foundation

#if DEBUG
/// A new time for a booking and the coach's notes in the mock, by the backend's rules and in its order. A guest
/// is refused first. Then, for a new time: who the caller is to the booking (a stranger, the side the write is
/// not for), how the booking stands (over, started, a proposal waiting already), what makes the start no new
/// time at all (a bare `400`, which reads as the route's fallback), and the coach's calendar last. For the
/// notes, the body is judged before the handler runs, so a draft the validation refuses is that `400` whoever
/// sends it; then the caller, then how the booking stands. A proposal is one at a time and holds its half hours
/// on the coach's calendar while it stands (`calendar(of:leavingOut:)`); an accepted one moves the session and
/// approves a request; a declined or withdrawn one leaves the booking where it was; an answer may name the
/// proposal it is for. One side proposes at most `AppConfig.Coaches.maxProposalsPerDay` new times for one booking
/// within a day, whatever became of them (a withdrawal makes no room): the next is refused as rate limited, with
/// the wait until the oldest counted one is a day old. Blocks are not mirrored.
extension MockCoachRepository {
    static func proposalKey(_ bookingID: String, _ role: BookingRole) -> String {
        "\(bookingID)#\(role.wireName)"
    }

    /// Either side of a confirmed session and the coach of a request, before the start and one at a time. The
    /// start must be one of the coach's for the booking's own length that nobody else holds: it owes no lead,
    /// and a coach who paused still moves the sessions they have.
    func propose(id: String, startsAt: Date) async throws -> Booking {
        let (booking, role) = try party(to: id)
        guard booking.status != .pending || role == .coach else { throw AppError.notYourBooking }
        let moment = now()
        try requireAhead(booking, at: moment)
        guard booking.standingProposal(now: moment) == nil else { throw AppError.proposalExists }
        guard startsAt != booking.startsAt, startsAt > moment,
              startsAt <= moment.addingTimeInterval(AppConfig.Coaches.bookingHorizon) else {
            throw AppError.bookingActionFailed
        }
        // The day's cap is judged before the calendar is read: nothing is held or told to the other side.
        let key = Self.proposalKey(id, role)
        if let wait = Self.waitForADaysCap(of: AppConfig.Coaches.maxProposalsPerDay, made: proposalTimes[key] ?? [], at: moment) {
            throw AppError.rateLimited(retryAfter: wait)
        }
        try requireOpen(startsAt, for: booking)
        proposalTimes[key, default: []].append(moment)
        let length = TimeInterval(booking.offer.minutes) * .minute
        let proposed = booking.proposing(BookingProposal(id: CoachOffer.newID(),
                                                         startsAt: startsAt,
                                                         endsAt: startsAt.addingTimeInterval(length),
                                                         by: role,
                                                         createdAt: moment))
        storedBookings[id] = proposed
        acceptedProposals[id] = nil
        logger.info(.coaches, "Mock booking \(id) has a new time proposed by the \(role.wireName)")
        return read(proposed, as: role)
    }

    /// The side that did not propose, of the proposal the call names when it names one: another one in its
    /// place is not found. With none on the booking, a repeat by the side that took the last one answers the
    /// booking again and anyone else finds nothing to accept. A request is approved by it and counts as a
    /// session of the coach's from then on.
    func acceptProposal(id: String, proposalID: String?) async throws -> Booking {
        let (booking, role) = try party(to: id)
        let moment = now()
        guard let proposal = booking.proposal else {
            return try acceptedBefore(booking, by: role, naming: proposalID, at: moment)
        }
        guard proposal.by != role else { throw AppError.notYourBooking }
        guard proposalID == nil || proposalID == proposal.id else { throw AppError.proposalNotFound }
        try requireAhead(booking, at: moment)
        guard proposal.startsAt > moment else { throw AppError.bookingStarted }
        let moved = booking.acceptingProposal(at: moment)
        storedBookings[id] = moved
        acceptedProposals[id] = AcceptedProposal(id: proposal.id, by: role)
        if requestedStarts[id] == nil { requestedStarts[id] = booking.startsAt }
        endedProposals[id, default: []].append(EndedProposal(proposal: proposal,
                                                             replacedStartsAt: booking.startsAt,
                                                             event: .timeAccepted,
                                                             by: role,
                                                             at: moment,
                                                             confirmedARequest: booking.status == .pending))
        if booking.status == .pending { countSessions(of: booking.coachId, 1) }
        logger.info(.coaches, "Mock booking \(id) moved to its proposed time by the \(role.wireName)")
        return read(moved, as: role)
    }

    func declineProposal(id: String, proposalID: String?) async throws -> Booking {
        try endProposal(of: id, naming: proposalID, byItsProposer: false)
    }

    func withdrawProposal(id: String) async throws -> Booking {
        try endProposal(of: id, naming: nil, byItsProposer: true)
    }

    /// The coach alone, of a confirmed session that ended with someone whose account is still there. The first
    /// save stamps when the notes were written; a later one replaces both parts and says when; a save of the
    /// two texts the booking carries already changes nothing.
    func saveNotes(id: String, _ draft: SessionNotesDraft) async throws -> Booking {
        try requireCaller()
        guard draft.isValid else { throw AppError.bookingActionFailed }
        let booking = try coached(id)
        guard booking.status == .approved, !booking.isBookerDeleted else { throw AppError.bookingNotActive }
        let moment = now()
        guard booking.hasEnded(now: moment) else { throw AppError.bookingNotEnded }
        if let notes = booking.notes, draft.describes(notes) { return read(booking, as: .coach) }
        let noted = booking.writingNotes(draft, at: moment)
        storedBookings[id] = noted
        logger.info(.coaches, "Mock notes of booking \(id) \(booking.notes == nil ? "written" : "edited")")
        return read(noted, as: .coach)
    }

    /// The coach alone, however the booking stands; one that carries no notes is answered as it is.
    func removeNotes(id: String) async throws -> Booking {
        let booking = try coached(id)
        guard booking.notes != nil else { return read(booking, as: .coach) }
        let bare = booking.removingNotes()
        storedBookings[id] = bare
        logger.info(.coaches, "Mock notes of booking \(id) removed")
        return read(bare, as: .coach)
    }

    /// The stored booking for its coach: the person who booked is refused, anyone else finds none.
    private func coached(_ id: String) throws -> Booking {
        let (booking, role) = try party(to: id)
        guard role == .coach else { throw AppError.notYourBooking }
        return booking
    }

    /// An accept with no proposal on the booking: a repeat when the session stands confirmed at a time this
    /// side took, the one the call names when it names one; else a booking that is over, or nothing to accept.
    private func acceptedBefore(_ booking: Booking,
                                by role: BookingRole,
                                naming proposalID: String?,
                                at moment: Date) throws -> Booking {
        if booking.status == .approved, let taken = acceptedProposals[booking.id], taken.by == role,
           proposalID == nil || proposalID == taken.id {
            return read(booking, as: role)
        }
        guard isActive(booking, at: moment) else { throw AppError.bookingNotActive }
        throw AppError.proposalNotFound
    }

    /// A decline is the other side's and a withdrawal the proposer's own; either leaves the booking at its time
    /// and frees the proposed half hours. With no proposal standing the booking is answered again, whoever
    /// asks and whichever proposal a decline names; a decline that names one ends that one alone.
    private func endProposal(of id: String, naming proposalID: String?, byItsProposer: Bool) throws -> Booking {
        let (booking, role) = try party(to: id)
        let moment = now()
        guard let proposal = booking.standingProposal(now: moment) else { return read(booking, as: role) }
        guard (proposal.by == role) == byItsProposer else { throw AppError.notYourBooking }
        guard proposalID == nil || proposalID == proposal.id else { throw AppError.proposalNotFound }
        let kept = booking.droppingProposal()
        storedBookings[id] = kept
        endedProposals[id, default: []].append(EndedProposal(proposal: proposal,
                                                             replacedStartsAt: booking.startsAt,
                                                             event: byItsProposer ? .timeWithdrawn : .timeDeclined,
                                                             by: role,
                                                             at: moment,
                                                             confirmedARequest: false))
        let ending = byItsProposer ? "taken back" : "turned down"
        logger.info(.coaches, "Mock booking \(id) keeps its time: the proposed one was \(ending) by the \(role.wireName)")
        return read(kept, as: role)
    }

    /// A booking that was declined, cancelled or left unanswered past its start is not active; a confirmed
    /// session that started is too late.
    private func requireAhead(_ booking: Booking, at moment: Date) throws {
        guard isActive(booking, at: moment) else { throw AppError.bookingNotActive }
        guard !booking.hasStarted(now: moment) else { throw AppError.bookingStarted }
    }

    /// A request that still waits or a confirmed session.
    private func isActive(_ booking: Booking, at moment: Date) -> Bool {
        booking.status(now: moment) == .pending || booking.status == .approved
    }

    /// What the calendar asks of a new time, after the booking's standing: a coach who is gone has no free
    /// start, a start off the grid of the coach's clock is no start of any calendar, and the rest is a start
    /// of the coach's hours that nobody but this booking holds.
    private func requireOpen(_ start: Date, for booking: Booking) throws {
        guard let coach = storedCoaches[key(for: booking.coachId)] else { throw AppError.slotUnavailable }
        guard isOnGrid(start, in: coach.zone) else { throw AppError.bookingActionFailed }
        let calendar = calendar(of: coach, leavingOut: booking.id)
        let minutes = booking.offer.minutes
        guard calendar.isStart(start, minutes: minutes), calendar.isUnheld(start, minutes: minutes) else {
            throw AppError.slotUnavailable
        }
    }

    /// Whether `start` falls on a step of the grid on the coach's clock, to the second.
    private func isOnGrid(_ start: Date, in zone: TimeZone) -> Bool {
        let step = TimeInterval(AppConfig.Coaches.slotStepMinutes) * .minute
        let sinceMidnight = start.timeIntervalSince(CalendarDay(start, in: zone).start(in: zone))
        return sinceMidnight.truncatingRemainder(dividingBy: step) == 0
    }
}

/// A proposed time that was answered or taken back, as the mock world remembers it for the conversation of the
/// two: what was proposed in place of which start, what became of it, by which side and when, and whether taking
/// it was the approval of a request.
nonisolated struct EndedProposal: Hashable, Sendable {
    let proposal: BookingProposal
    let replacedStartsAt: Date
    let event: BookingEvent
    let by: BookingRole
    let at: Date
    let confirmedARequest: Bool
}

/// The new time of a booking that was taken, by its id, and the side that took it: what a repeat of the accept
/// is told by.
nonisolated struct AcceptedProposal: Hashable, Sendable {
    let id: String
    let by: BookingRole
}
#endif
