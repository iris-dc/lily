import Foundation

/// A new time that waits for an answer, as one side of the booking reads it on the session's page: the proposed
/// time beside the one the session has, who proposed, and what the reader does about it.
nonisolated struct ProposedTime: Equatable, Sendable {
    /// What the reader does about the proposal.
    nonisolated enum Part: Equatable, Sendable {
        /// The other side proposed: the reader accepts or declines.
        case answers
        /// The reader proposed: they wait for the other side's answer and may take the proposal back.
        case waits
        /// A side this build cannot name is in it: the reader is told and offered nothing.
        case reads
    }

    let proposal: BookingProposal
    /// The time the session has, which an accepted proposal replaces.
    let currentStart: Date
    let currentEnd: Date
    /// The other person of the booking, by the name a line calls them by; an account that is gone keeps its
    /// whole placeholder.
    let otherName: String
    let part: Part
}

nonisolated extension ProposedTime {
    private typealias Copy = AppBranding.Coaches.NewTime

    /// Who proposes, as the reader is told.
    var title: String {
        switch part {
        case .answers: Copy.proposes(otherName)
        case .waits: Copy.youProposed
        case .reads: Copy.proposed
        }
    }

    /// Whose answer the proposer waits for; `nil` for anyone else.
    var waitingLine: String? {
        part == .waits ? Copy.waiting(for: otherName) : nil
    }

    /// The proposed time in full, its day by its date.
    func proposedLine(_ format: SessionTimeFormat) -> String {
        format.session(from: proposal.startsAt, to: proposal.endsAt)
    }

    /// The time the session has, named as what the proposed one would replace. Its day is named by its date
    /// too: the two lines read alike, and the sentence takes a date in every language, never "Tomorrow".
    func replacedLine(_ format: SessionTimeFormat) -> String {
        Copy.instead(of: format.session(from: currentStart, to: currentEnd))
    }
}

nonisolated extension Booking {
    /// The proposal that stands at `now` as the side `role` is on reads it; `nil` while none stands.
    func proposedTime(for role: BookingRole, now: Date) -> ProposedTime? {
        guard let proposal = standingProposal(now: now) else { return nil }
        let part: ProposedTime.Part
        if mustAnswerProposal(as: role, now: now) {
            part = .answers
        } else {
            part = canWithdrawProposal(as: role, now: now) ? .waits : .reads
        }
        let other = counterpart(for: role)
        return ProposedTime(proposal: proposal,
                            currentStart: startsAt,
                            currentEnd: endsAt,
                            otherName: other.isDeleted ? other.name : other.name.calledName,
                            part: part)
    }
}
