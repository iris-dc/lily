import Foundation

#if DEBUG
/// The organiser's own removals from the room of a tournament past registration and the undo of one, by the
/// backend's rules and in the order it reads its refusals: the read rule, the organiser, the registration window,
/// the row, then how the person came to be out. The undo puts nobody back: the row stays a marker and becomes the
/// marker of a departure of the player's own, so the room's count and its epoch stand and the player comes back by
/// themselves. An operator's removal is neither listed nor taken back.
extension MockTournamentRepository {
    /// The markers the caller made as the organiser, the latest first; the name is the one the roster carries.
    func roomRemovals(id: String) async throws -> [RoomRemoval] {
        let detail = try organized(id)
        let departures = roomDepartures[id] ?? [:]
        let removed = (roomMarkers[id] ?? [:]).filter { $0.value == .removed }.keys
        return removed.compactMap { userID in
            guard let name = playerName(userID, in: detail) else { return nil }
            return RoomRemoval(userId: userID, displayName: name, leftAt: departures[userID] ?? now())
        }.latestFirst
    }

    func allowBackIntoRoom(id: String, userID: String) async throws {
        let detail = try organized(id)
        guard detail.tournament.status != .registration else { throw AppError.tournamentRoom(.removalNotOrganizers) }
        guard holdsRoomRow(userID, in: detail) else { throw AppError.tournamentRoom(.personNotInChat) }
        switch roomMarkers[id]?[userID] {
        case .removed?:
            roomMarkers[id]?[userID] = .left
            logger.info(.tournaments, "Mock tournament \(id): \(userID) may come back into its room; nobody was put back")
        case .removedByOperator?:
            throw AppError.tournamentRoom(.removalNotOrganizers)
        case .left?, nil:
            logger.info(.tournaments, "Mock tournament \(id): \(userID) is not out of its room by a removal; nothing changes")
        }
    }

    private func playerName(_ userID: String, in detail: TournamentDetail) -> String? {
        detail.entries.lazy.flatMap(\.members).first { $0.userId == userID && !$0.isManual }?.displayName
    }
}
#endif
