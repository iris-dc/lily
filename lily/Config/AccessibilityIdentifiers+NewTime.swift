import Foundation

/// Identifiers of a session's new time; a UI test that reads one mirrors the literal by hand.
nonisolated extension AccessibilityIdentifiers {
    /// The page where the new start is picked: the session with the time it has now, over the grid, and the
    /// pinned bar's chosen session and its button. The week's header and the grid's cells carry the identifiers
    /// they have on the schedule behind "Book a session" (`coachWeekNext`, `coachSlot(day:time:isFree:)`).
    static let newTimeCurrent = "new-time-current"
    static let newTimeSelection = "new-time-selection"
    static let newTimePropose = "new-time-propose"

    /// The card of a proposed time on a session's page: the card, who proposes, the proposed time, the time it
    /// would replace, whose answer the proposer waits for, and the three answers.
    static let sessionProposal = "session-proposal"
    static let sessionProposalTitle = "session-proposal-title"
    static let sessionProposalTime = "session-proposal-time"
    static let sessionProposalInstead = "session-proposal-instead"
    static let sessionProposalWaiting = "session-proposal-waiting"
    static let sessionProposalAccept = "session-proposal-accept"
    static let sessionProposalDecline = "session-proposal-decline"
    static let sessionProposalWithdraw = "session-proposal-withdraw"
    /// The line in the card's place once the other side took the caller's proposed time before its withdrawal.
    static let sessionProposalTakenFirst = "session-proposal-taken-first"
}
