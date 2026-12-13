import Foundation

/// A new time that stands for a booking, as the lists tell the side that reads them: the one line the session's
/// card says, and, where the reader is the one to answer, the row under "To answer". The days are named by their
/// date, never as "Tomorrow": the line sets a proposed time beside the session's own, and a relative day inside a
/// sentence reads wrong in most of the app's languages.
nonisolated struct ListedProposal: Equatable, Sendable {
    let booking: Booking
    let proposal: BookingProposal
    /// The side the reader is on.
    let role: BookingRole

    /// `nil` while no proposal stands for `booking` at `now`.
    init?(booking: Booking, role: BookingRole, now: Date) {
        guard let proposal = booking.standingProposal(now: now) else { return nil }
        self.booking = booking
        self.proposal = proposal
        self.role = role
    }

    /// The reader made the proposal, which waits for the other side.
    var isReadersOwn: Bool { !role.isUnknown && proposal.by == role }

    /// The other side of the booking: who proposed, or who is waited for.
    var counterpart: SessionCounterpart { booking.counterpart(for: role) }

    /// "Marta Kowalska proposes a new time": the heading of the row under "To answer", where the other side
    /// proposed.
    var title: String {
        AppBranding.Coaches.SessionProposals.proposes(counterpart.name)
    }

    /// "Sat 19 Dec, 13:00 – 14:00": the session as it would be.
    func newTime(_ format: SessionTimeFormat) -> String {
        format.session(from: proposal.startsAt, to: proposal.endsAt)
    }

    /// "Instead of Sat 19 Dec, 12:00 – 13:00": the time the session has now.
    func currentTime(_ format: SessionTimeFormat) -> String {
        AppBranding.Coaches.SessionProposals.insteadOf(format.session(from: booking.startsAt, to: booking.endsAt))
    }

    /// "Instead of Sat 19 Dec, 12:00 – 13:00 · Lesson": the row's last line, the session the new time is for. A
    /// whole sentence, which the row draws on as many lines as it takes.
    func sessionLine(_ format: SessionTimeFormat) -> String {
        AppBranding.Groups.caption([currentTime(format), booking.offer.name])
    }

    /// The one line a card of the session says: "New time proposed: Sat 19 Dec, 13:00 – 14:00", and to the side
    /// that proposed "You proposed Sat 19 Dec, 13:00 – 14:00, waiting for Marta", the other side by the name
    /// they are called by. A proposal by a side this build cannot name reads as somebody else's.
    func cardLine(_ format: SessionTimeFormat) -> String {
        let copy = AppBranding.Coaches.SessionProposals.self
        guard isReadersOwn else { return copy.proposed(newTime(format)) }
        let other = counterpart
        return copy.waiting(newTime(format), for: other.isDeleted ? other.name : other.name.calledName, as: role)
    }
}
