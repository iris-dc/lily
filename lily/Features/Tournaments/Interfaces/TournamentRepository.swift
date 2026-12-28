import Foundation

/// Tournaments boundary. Reads answer the detail (entries, matches, standings) or the list items; every write answers
/// what the backend now holds. Failures arrive as `AppError`, ready for the popup.
protocol TournamentRepository {
    /// `.upcoming` is public tournaments in registration, ranked around the position (or a signed-in caller's home
    /// area), by start without one; `.mine` every tournament whose room the caller is in; `.group` a group's, all
    /// statuses but cancelled.
    func tournaments(in scope: TournamentScope, near position: Coordinate?) async throws -> [Tournament]
    /// Throws `AppError.tournamentNotFound` when it is gone, and for a private tournament the caller may not see.
    func tournament(id: String) async throws -> TournamentDetail
    /// Creates the tournament for the caller, who organises it; repeating a create with the same
    /// `TournamentDraft.clientId` answers the same tournament instead of a second one.
    func create(_ draft: TournamentDraft) async throws -> TournamentDetail
    /// The organiser's edit; after the start only the name, description and place may change.
    func update(id: String, _ draft: TournamentDraft) async throws -> TournamentDetail
    /// Enters the caller: alone (`teamName` ignored), or as the captain of a team with that name.
    func join(id: String, teamName: String?) async throws -> TournamentEntry
    func joinTeam(id: String, entryID: String) async throws -> TournamentEntry
    /// The captain or the organiser adds a player by name alone: no account behind them, the team's count grows.
    /// `clientMemberID` is the id the add chose for the player (a UUID): sent again with the same one, the add
    /// answers the team as it stands and adds nobody twice.
    func addMember(id: String, entryID: String, name: String, clientMemberID: String) async throws -> TournamentEntry
    /// The player leaves, or their captain or the organiser removes them; `nil` when the entry emptied and is gone.
    func leave(id: String, entryID: String, userID: String) async throws -> TournamentEntry?
    /// The organiser removes a whole entry while registration is open.
    func removeEntry(id: String, entryID: String) async throws
    /// The organiser draws the matches; a replay on a started tournament answers its current detail.
    func start(id: String) async throws -> TournamentDetail
    func report(id: String, matchID: String, scoreA: Int, scoreB: Int) async throws -> TournamentDetail
    /// The other side, or the organiser, stands behind the reported score they saw, which the call names. A report
    /// that says something else by now is refused as `AppError.overtaken(.reportChanged)`, never confirmed unseen.
    func confirm(id: String, matchID: String, scoreA: Int, scoreB: Int) async throws -> TournamentDetail
    func dispute(id: String, matchID: String) async throws -> TournamentDetail
    func walkover(id: String, matchID: String, winnerEntryID: String) async throws -> TournamentDetail
    /// The organiser replaces a confirmed score or a walkover, while the tournament runs and for a week after its
    /// end. Another winner moves on in a bracket only while the next match is untouched:
    /// `AppError.overtaken(.laterMatchPlayed)` otherwise. The same result again answers the detail as it stands.
    func correct(id: String, matchID: String, _ correction: MatchCorrection) async throws -> TournamentDetail
    func schedule(id: String, matchID: String, _ schedule: MatchSchedule) async throws -> TournamentMatch
    func cancel(id: String) async throws -> TournamentDetail
    /// The caller (`userID`, their own id) leaves the room of a tournament past registration: its chat and its
    /// notifications. Their entry and matches stand, and they may come back. A repeat changes nothing. The room's
    /// refusals arrive as `AppError.tournamentRoom`.
    func leaveRoom(id: String, userID: String) async throws
    /// The organiser takes a player out of that room until they take it back (`allowBackIntoRoom`); the player's
    /// entry and matches stand. A repeat changes nothing, and somebody who had left by themselves loses their
    /// way back.
    func removeFromRoom(id: String, userID: String) async throws
    /// The caller (`userID`, their own id) comes back into a room they left by themselves, or were let back
    /// into; `AppError.tournamentRoom(.removedFromChat)` for one whose removal stands.
    func rejoinRoom(id: String, userID: String) async throws
    /// The organiser's own removals from that room that still stand, the latest first: whom they may let back.
    /// Nobody else is answered them (`AppError.notOrganizer`), and an operator's removal is not among them.
    func roomRemovals(id: String) async throws -> [RoomRemoval]
    /// The organiser takes back their removal of `userID`, who may then come back by themselves: nobody is put
    /// back into the room and nobody is told. A repeat, somebody who is in the room and somebody who left by
    /// themselves change nothing; a removal that is not the organiser's own is
    /// `AppError.tournamentRoom(.removalNotOrganizers)`.
    func allowBackIntoRoom(id: String, userID: String) async throws
}
