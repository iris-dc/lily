import Foundation

/// What the room of a tournament past registration answers a departure, the organiser's removal, its undo and a
/// return (`AppError.tournamentRoom`). The backend says them under codes a group uses (`BANNED`, `NOT_A_MEMBER`,
/// `FORBIDDEN`, `OWNER_CANNOT_LEAVE`); the route tells which it is, so the repository restates them.
nonisolated enum TournamentRoomFailure: Equatable, Sendable, CaseIterable {
    /// `BANNED` on a return: the caller was taken out of the chat, by the organiser (who may take that back) or
    /// by an operator (which nothing takes back). The answer does not say by whom.
    case removedFromChat
    /// `NOT_A_MEMBER` on the caller's own departure or return: they hold no place in the room, being no player.
    case notInChat
    /// `NOT_A_MEMBER` on the organiser's removal: the person named holds no place in the room.
    case personNotInChat
    /// `FORBIDDEN`: registration is still open, where the room is left and entered with the entry.
    case followsEntry
    /// `OWNER_CANNOT_LEAVE`: the organiser's own place, which stands for as long as the tournament does.
    case organizerStays
    /// `FORBIDDEN` on the organiser's undo: the removal is not one they made themselves (an operator's), or
    /// registration is open, where nobody is taken out of the chat at all.
    case removalNotOrganizers
}
