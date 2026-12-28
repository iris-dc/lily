import Foundation

#if DEBUG
/// The room of a tournament past registration, by the backend's rules and in the order it reads its refusals: the
/// read rule, who acts, the organiser's own place, the registration window, the row. A departure leaves the row as
/// a marker that grants nothing and says how the person came to be out; the organiser's removal stands until the
/// organiser takes it back (the `+RoomRemovals` file), also of somebody who had left by themselves, and a return
/// is the player's own, after a departure of their own or a removal taken back. Nothing here reads or writes an
/// entry or a match. The arrival limit of the backend's return (a `429`) is not mirrored.
extension MockTournamentRepository {
    /// How somebody came to be out of a room: by themselves, with a way back; by the organiser, who may give it
    /// back; or by an operator, which nothing takes back.
    nonisolated enum RoomMarker: Equatable, Sendable {
        case left
        case removed
        case removedByOperator
    }

    func leaveRoom(id: String, userID: String) async throws {
        try takeOut(userID, ofRoom: id)
    }

    /// One route on the backend, whoever is named: who acts is judged there, not by which call was made.
    func removeFromRoom(id: String, userID: String) async throws {
        try takeOut(userID, ofRoom: id)
    }

    /// The path names nobody but the caller; then the window, a caller already in (answered as done), the row and
    /// the entry behind it, and how they came to be out.
    func rejoinRoom(id: String, userID: String) async throws {
        try requireCaller()
        let detail = try readable(id)
        let caller = MockTournamentFixtures.callerMarker
        guard userID == identity.currentUserID, detail.tournament.status != .registration else {
            throw AppError.tournamentRoom(.followsEntry)
        }
        guard !isInRoom(caller, in: detail) else {
            logger.info(.tournaments, "Mock tournament \(id): the caller is in its room; their return changes nothing")
            return
        }
        guard holdsRoomRow(caller, in: detail) else { throw AppError.tournamentRoom(.notInChat) }
        guard roomMarkers[id]?[caller] == .left else { throw AppError.tournamentRoom(.removedFromChat) }
        roomMarkers[id]?[caller] = nil
        roomDepartures[id]?[caller] = nil
        groups.admitToRoom(id: id)
        groups.syncRoom(for: detail.tournament, memberCount: roomSize(of: detail))
        logger.info(.tournaments, "Mock tournament \(id): the caller came back into its room")
    }

    /// Whether a row puts `userID` in the room: the organiser's own, or a player's that is no marker.
    func isInRoom(_ userID: String, in detail: TournamentDetail) -> Bool {
        let holdsRow = detail.tournament.isOrganized(by: userID) || holdsRoomRow(userID, in: detail)
        return holdsRow && roomMarkers[detail.id]?[userID] == nil
    }

    /// Whether the caller is in the tournament's room: what the cap on open tournaments counts and what two people
    /// have in common. A player who left the room of a started tournament still plays and is listed, but is not in.
    func isInRoom(_ tournament: Tournament) -> Bool {
        guard identity.currentUserID != nil, let detail = details[tournament.id] else { return false }
        return isInRoom(MockTournamentFixtures.callerMarker, in: detail)
    }

    /// The room's size: everybody the entries put in it, less those whose row is a marker.
    func roomSize(of detail: TournamentDetail) -> Int {
        MockTournamentFixtures.playerCount(of: detail) - (roomMarkers[detail.id]?.count ?? 0)
    }

    /// The room as somebody else's write leaves it (a player's own departure on their device, the organiser's
    /// removal of the caller, an operator's of anybody): the mock has one actor, so this is how its world comes
    /// to hold any of them. For somebody who is out already the marker alone changes, as on the backend: an
    /// operator takes a removal over, the organiser closes the way back of an own departure, or takes their
    /// removal back, which leaves the marker of a departure of the player's own.
    func markRoom(_ marker: RoomMarker, for userID: String, in tournamentID: String) {
        guard let detail = details[tournamentID] else { return }
        if isInRoom(userID, in: detail) {
            depart(userID, from: detail, as: marker)
        } else if roomMarkers[tournamentID]?[userID] != nil {
            roomMarkers[tournamentID]?[userID] = marker
        }
    }

    private func takeOut(_ userID: String, ofRoom id: String) throws {
        try requireCaller()
        let detail = try readable(id)
        let caller = MockTournamentFixtures.callerMarker
        let target = userID == identity.currentUserID ? caller : userID
        let isSelf = target == caller
        guard isSelf || detail.tournament.isOrganized(by: caller) else { throw AppError.notOrganizer }
        guard !detail.tournament.isOrganized(by: target) else { throw AppError.tournamentRoom(.organizerStays) }
        guard detail.tournament.status != .registration else { throw AppError.tournamentRoom(.followsEntry) }
        guard holdsRoomRow(target, in: detail) else {
            throw AppError.tournamentRoom(isSelf ? .notInChat : .personNotInChat)
        }
        switch roomMarkers[id]?[target] {
        case nil:
            depart(target, from: detail, as: isSelf ? .left : .removed)
        case .left? where !isSelf:
            roomMarkers[id]?[target] = .removed
            logger.info(.tournaments, "Mock tournament \(id): \(userID) had left its room; the organiser closed the way back")
        default:
            logger.info(.tournaments, "Mock tournament \(id): \(userID) was out of its room already; nothing changes")
        }
    }

    /// A player's row in the room, marker or not: everybody an entry names who has an account. Read by the
    /// `+RoomRemovals` file too.
    func holdsRoomRow(_ userID: String, in detail: TournamentDetail) -> Bool {
        detail.entries.contains { entry in entry.members.contains { $0.userId == userID && !$0.isManual } }
    }

    /// The row becomes the marker, the room counts one fewer and the epoch the room and the root share moves, as
    /// every departure moves it; the entries and the matches are stored as they were.
    private func depart(_ target: String, from detail: TournamentDetail, as marker: RoomMarker) {
        roomMarkers[detail.id, default: [:]][target] = marker
        roomDepartures[detail.id, default: [:]][target] = now()
        let updated = store(detail.replacing(tournament: detail.tournament.rotatingRoomEpoch()))
        groups.leaveRoom(id: detail.id, userID: target == MockTournamentFixtures.callerMarker ? nil : target)
        groups.syncRoom(for: updated.tournament, memberCount: roomSize(of: updated))
        let how = marker == .left ? "left" : "was taken out of"
        logger.info(.tournaments, "Mock tournament \(detail.id): \(target) \(how) its room; the entry and the matches stand")
    }
}
#endif
