import Foundation

/// How the tournament detail reads a write's failure: what a stale screen earned, what a fresh detail explains, and
/// what leaves the outcome unknown. Shared by the view model's files, which each gate their writes with them.
nonisolated extension AppError {
    /// The 403, 404 and 409 answers a stale detail earns (registration closed meanwhile, the entry gone, a match not
    /// ready, the chat left or closed to the caller): expected product states, not failures, like
    /// `EventDetailViewModel`'s `isParticipationConflict` and `GroupDetailViewModel`'s `isGroupConflict`.
    var isTournamentRefusal: Bool {
        switch self {
        case .tournamentNotFound, .registrationClosed, .tournamentFull, .alreadyEntered, .teamFull, .entryNotFound,
             .notOrganizer, .tournamentLocked, .notEnoughEntries, .notInMatch, .matchNotReady, .matchNotFound,
             .drawNotAllowed, .tournamentLimit, .tournamentMembershipLimit, .tryAgain, .tryAgainLater,
             .overtaken(.reportChanged), .overtaken(.laterMatchPlayed), .tournamentRemoval, .tournamentRoom:
            true
        default:
            false
        }
    }

    /// A refusal a fresh detail explains: one a stale detail earned. Not the one no detail explains: the backend
    /// asked for another try.
    var isWorthAFreshDetail: Bool { isTournamentRefusal && !asksForAnotherTry }

    /// A lost connection, or the route's fallback for a 5xx (`tournamentActionFailed`, the entry, match and room
    /// routes' answer without a known code): the backend may have committed before either, so the write is read
    /// back. A refusal never is; it is the backend's word that nothing changed.
    var leavesTournamentWriteOutcomeUnknown: Bool { self == .network || self == .tournamentActionFailed }
}
