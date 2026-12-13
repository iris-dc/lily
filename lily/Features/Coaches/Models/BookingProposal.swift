import Foundation

/// A new time one side of a booking proposed and the other has yet to answer, decoded as the backend sends it. The
/// session would keep its length. `by` says who proposed: that side may withdraw it, the other answers it. `id` is
/// the backend's and tells one proposal of a booking from the next.
nonisolated struct BookingProposal: Hashable, Codable, Sendable {
    let id: String
    let startsAt: Date
    let endsAt: Date
    let by: BookingRole
    let createdAt: Date
}

/// What the coach wrote after a session, for both sides to read: what was worked on, and what to do before the
/// next one when there is something. `updatedAt` is absent until the notes are edited.
nonisolated struct BookingNotes: Hashable, Codable, Sendable {
    let summary: String
    let homework: String?
    let writtenAt: Date
    let updatedAt: Date?

    init(summary: String, homework: String? = nil, writtenAt: Date, updatedAt: Date? = nil) {
        self.summary = summary
        self.homework = homework
        self.writtenAt = writtenAt
        self.updatedAt = updatedAt
    }
}

/// Who may do what about a new time and the notes, judged at `now` as the backend judges a write: a list loaded a
/// while ago may hold a proposal whose time has passed or a booking that has started since.
nonisolated extension Booking {
    /// The proposal while it can still be answered: none once its start or the booking's own has passed, nor
    /// once the booking is no longer a request or a confirmed session.
    func standingProposal(now: Date) -> BookingProposal? {
        guard let proposal, proposal.startsAt > now, canCancel(now: now) else { return nil }
        return proposal
    }

    /// Either side of a confirmed session, and the coach of a request, may propose another time before the
    /// start, one at a time.
    func canPropose(as role: BookingRole, now: Date) -> Bool {
        guard standingProposal(now: now) == nil, !hasStarted(now: now) else { return false }
        switch status {
        case .approved: return role == .booker || role == .coach
        case .pending: return role == .coach
        default: return false
        }
    }

    /// The side that did not propose accepts or declines. A proposal by a side this build cannot name is nobody's
    /// to answer here.
    func mustAnswerProposal(as role: BookingRole, now: Date) -> Bool {
        guard let proposal = standingProposal(now: now), !role.isUnknown, !proposal.by.isUnknown else { return false }
        return proposal.by != role
    }

    /// The side that proposed may take its proposal back while it stands.
    func canWithdrawProposal(as role: BookingRole, now: Date) -> Bool {
        guard let proposal = standingProposal(now: now), !role.isUnknown else { return false }
        return proposal.by == role
    }

    /// The coach writes, and later edits, the notes of a confirmed session once it has ended, while the account
    /// of the person who booked is still there: the backend takes nothing more about someone who left.
    func canWriteNotes(as role: BookingRole, now: Date) -> Bool {
        role == .coach && status == .approved && !isBookerDeleted && hasEnded(now: now)
    }

    /// The half hours the booking keeps from other people at `now`, each by the instant it begins: its own while
    /// it holds its time, and the proposed ones while the proposal stands.
    func heldHalfHours(now: Date) -> [Date] {
        let own = holdsTime(now: now) ? SlotCalendar.halfHours(from: startsAt, minutes: offer.minutes) : []
        return own + proposedHalfHours(now: now)
    }

    /// The half hours the standing proposal keeps from other people at `now`; none without one.
    func proposedHalfHours(now: Date) -> [Date] {
        standingProposal(now: now).map { SlotCalendar.halfHours(from: $0.startsAt, minutes: offer.minutes) } ?? []
    }

    /// Whether the booking keeps time inside `range` at `now`, at its own start or at the proposed one: what a
    /// coach's schedule lists for those dates.
    func holdsTime(in range: Range<Date>, now: Date) -> Bool {
        let proposed = standingProposal(now: now).map { range.contains($0.startsAt) } ?? false
        return holdsTime(now: now) && (range.contains(startsAt) || proposed)
    }
}
