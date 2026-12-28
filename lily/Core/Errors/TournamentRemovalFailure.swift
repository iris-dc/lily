import Foundation

/// What a removal from a tournament answers to whoever comes back to it, and to who would bring them back, and
/// what a team answers to who no longer manages it (`AppError.tournamentRemoval`). The backend says them under
/// codes a group uses for a ban and a role (`BANNED`, `CANNOT_INVITE`, `FORBIDDEN`); the route tells which it is,
/// so the repositories restate them.
nonisolated enum TournamentRemovalFailure: Equatable, Sendable, CaseIterable {
    /// The organiser took the caller out of the tournament: `BANNED` on an entry of their own and on the accept
    /// of an older invite, until the organiser invites them back.
    case byOrganizer
    /// `BANNED` on joining a team: its captain took the caller out of it, or the organiser out of the tournament;
    /// the answer does not say which.
    case fromTeam
    /// `CANNOT_INVITE` on an invite: a player's, of somebody the organiser took out, whom only the organiser's
    /// own invite brings back; or anyone's, of somebody banned from the private group the tournament is held in.
    case inviteeOut
    /// `FORBIDDEN` on adding a player to a team or taking one out of it: the caller is neither its captain nor
    /// the organiser, whatever a detail read earlier still offers.
    case notTheirTeam
}
