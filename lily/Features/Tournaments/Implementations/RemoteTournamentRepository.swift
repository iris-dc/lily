import Foundation

/// Tournaments from the Laurel backend. Failures arrive as `AppError`, ready for the popup.
final class RemoteTournamentRepository: TournamentRepository {
    private let client: any APIClient

    init(client: any APIClient) {
        self.client = client
    }

    /// Every list comes as `{items: [Tournament]}` without a cursor.
    func tournaments(in scope: TournamentScope, near position: Coordinate?) async throws -> [Tournament] {
        let request = Self.listRequest(for: scope, near: position)
        let page: Page<Tournament> = try await send(request, failingWith: .tournamentsUnavailable)
        return page.items
    }

    func tournament(id: String) async throws -> TournamentDetail {
        try await send(.get(AppConfig.API.Paths.tournament(id: id)), failingWith: .tournamentsUnavailable)
    }

    func create(_ draft: TournamentDraft) async throws -> TournamentDetail {
        guard let payload = CreateTournamentPayload(draft: draft) else { throw AppError.tournamentCreationFailed }
        let request = APIRequest<TournamentDetail>.post(AppConfig.API.Paths.tournaments, body: payload)
        return try await send(request, failingWith: .tournamentCreationFailed)
    }

    func update(id: String, _ draft: TournamentDraft) async throws -> TournamentDetail {
        guard let payload = UpdateTournamentPayload(draft: draft) else { throw AppError.tournamentUpdateFailed }
        let request = APIRequest<TournamentDetail>.put(AppConfig.API.Paths.tournament(id: id), body: payload)
        return try await send(request, failingWith: .tournamentUpdateFailed)
    }

    func join(id: String, teamName: String?) async throws -> TournamentEntry {
        let request = APIRequest<TournamentEntry>.post(AppConfig.API.Paths.tournamentEntries(id: id),
                                                       body: CreateEntryPayload(name: teamName))
        do {
            return try await send(request, failingWith: .tournamentActionFailed)
        } catch AppError.bannedFromGroup {
            // An entry of one's own is refused under a group's code only for whom the organiser took out.
            throw AppError.tournamentRemoval(.byOrganizer)
        }
    }

    func joinTeam(id: String, entryID: String) async throws -> TournamentEntry {
        let path = AppConfig.API.Paths.tournamentEntryMembers(id: id, entryID: entryID)
        do {
            return try await send(.post(path), failingWith: .tournamentActionFailed)
        } catch AppError.bannedFromGroup {
            // The team's captain or the organiser: the code is the same for both.
            throw AppError.tournamentRemoval(.fromTeam)
        }
    }

    func addMember(id: String, entryID: String, name: String, clientMemberID: String) async throws -> TournamentEntry {
        let path = AppConfig.API.Paths.tournamentEntryManualMembers(id: id, entryID: entryID)
        let payload = ManualMemberPayload(name: name, clientMemberId: clientMemberID)
        return try await managingTeam { try await send(.post(path, body: payload), failingWith: .tournamentActionFailed) }
    }

    /// A `204` (the entry emptied) decodes as no entry.
    func leave(id: String, entryID: String, userID: String) async throws -> TournamentEntry? {
        let path = AppConfig.API.Paths.tournamentEntryMember(id: id, entryID: entryID, userID: userID)
        let answer: OptionalBody<TournamentEntry> = try await managingTeam {
            try await send(.delete(path), failingWith: .tournamentActionFailed)
        }
        return answer.value
    }

    func removeEntry(id: String, entryID: String) async throws {
        let request = APIRequest<NoContent>.delete(AppConfig.API.Paths.tournamentEntry(id: id, entryID: entryID))
        _ = try await send(request, failingWith: .tournamentActionFailed)
    }

    func start(id: String) async throws -> TournamentDetail {
        try await send(.post(AppConfig.API.Paths.tournamentStart(id: id)), failingWith: .tournamentActionFailed)
    }

    func report(id: String, matchID: String, scoreA: Int, scoreB: Int) async throws -> TournamentDetail {
        let request = APIRequest<TournamentDetail>.put(AppConfig.API.Paths.matchResult(id: id, matchID: matchID),
                                                       body: MatchResultPayload(scoreA: scoreA, scoreB: scoreB))
        return try await send(request, failingWith: .tournamentActionFailed)
    }

    /// A confirmation that names its score is refused with `TRY_AGAIN` when the report standing says something
    /// else: restated, so no caller repeats it as the race that code means elsewhere.
    func confirm(id: String, matchID: String, scoreA: Int, scoreB: Int) async throws -> TournamentDetail {
        let request = APIRequest<TournamentDetail>.post(AppConfig.API.Paths.matchConfirm(id: id, matchID: matchID),
                                                        body: MatchResultPayload(scoreA: scoreA, scoreB: scoreB))
        do {
            return try await send(request, failingWith: .tournamentActionFailed)
        } catch AppError.tryAgain {
            throw AppError.overtaken(.reportChanged)
        }
    }

    func dispute(id: String, matchID: String) async throws -> TournamentDetail {
        let path = AppConfig.API.Paths.matchDispute(id: id, matchID: matchID)
        return try await send(.post(path), failingWith: .tournamentActionFailed)
    }

    func walkover(id: String, matchID: String, winnerEntryID: String) async throws -> TournamentDetail {
        let request = APIRequest<TournamentDetail>.post(AppConfig.API.Paths.matchWalkover(id: id, matchID: matchID),
                                                        body: WalkoverPayload(winnerEntryId: winnerEntryID))
        return try await send(request, failingWith: .tournamentActionFailed)
    }

    func correct(id: String, matchID: String, _ correction: MatchCorrection) async throws -> TournamentDetail {
        let request = APIRequest<TournamentDetail>.put(AppConfig.API.Paths.matchCorrection(id: id, matchID: matchID),
                                                       body: MatchCorrectionPayload(correction))
        return try await send(request, failingWith: .tournamentActionFailed)
    }

    func schedule(id: String, matchID: String, _ schedule: MatchSchedule) async throws -> TournamentMatch {
        let request = APIRequest<TournamentMatch>.put(AppConfig.API.Paths.matchSchedule(id: id, matchID: matchID),
                                                      body: MatchSchedulePayload(schedule: schedule))
        return try await send(request, failingWith: .tournamentActionFailed)
    }

    func cancel(id: String) async throws -> TournamentDetail {
        try await send(.post(AppConfig.API.Paths.tournamentCancel(id: id)), failingWith: .tournamentActionFailed)
    }

    func leaveRoom(id: String, userID: String) async throws {
        try await writeRoom(.delete(AppConfig.API.Paths.tournamentRoomMember(id: id, userID: userID)), absentAs: .notInChat)
    }

    /// The same route as a player's own leave; who is named decides what a missing place means.
    func removeFromRoom(id: String, userID: String) async throws {
        let path = AppConfig.API.Paths.tournamentRoomMember(id: id, userID: userID)
        try await writeRoom(.delete(path), absentAs: .personNotInChat)
    }

    func rejoinRoom(id: String, userID: String) async throws {
        try await writeRoom(.post(AppConfig.API.Paths.tournamentRoomMember(id: id, userID: userID)), absentAs: .notInChat)
    }

    /// Whole, never paged: a room holds no more people than its bracket. Read row by row like every list.
    func roomRemovals(id: String) async throws -> [RoomRemoval] {
        let request = APIRequest<Page<RoomRemoval>>.get(AppConfig.API.Paths.tournamentRoomRemovals(id: id))
        return try await send(request, failingWith: .tournamentsUnavailable).items
    }

    /// `FORBIDDEN` on this route is the removal itself, which is not the organiser's to take back; the other
    /// routes' reading of it (the registration window) would send the organiser to an entry that is not theirs.
    func allowBackIntoRoom(id: String, userID: String) async throws {
        let path = AppConfig.API.Paths.tournamentRoomRemoval(id: id, userID: userID)
        do {
            try await writeRoom(.delete(path), absentAs: .personNotInChat)
        } catch AppError.tournamentRoom(.followsEntry) {
            throw AppError.tournamentRoom(.removalNotOrganizers)
        }
    }
}

private extension RemoteTournamentRepository {
    /// The shared mapping reads `MEMBERSHIP_LIMIT` as the groups cap; on a tournament route it is the cap on the
    /// tournaments one may be in.
    func send<Response: Decodable>(_ request: APIRequest<Response>, failingWith fallback: AppError) async throws -> Response {
        do {
            return try await client.send(request, failingWith: fallback)
        } catch AppError.membershipLimitReached {
            throw AppError.tournamentMembershipLimit
        }
    }

    /// The backend refuses a team's management by anyone but its captain and the organiser under the code a
    /// group uses for a role; on these routes it is the team's rule, said in its own words.
    func managingTeam<Response>(_ write: () async throws -> Response) async throws -> Response {
        do {
            return try await write()
        } catch AppError.insufficientRole {
            throw AppError.tournamentRemoval(.notTheirTeam)
        }
    }

    /// The room's routes answer `204` and refuse under the codes a group uses; on them each is the room's own
    /// rule, said of the tournament's chat. `absent` is what `NOT_A_MEMBER` says of whoever the route named.
    func writeRoom(_ request: APIRequest<NoContent>, absentAs absent: TournamentRoomFailure) async throws {
        do {
            _ = try await send(request, failingWith: .tournamentActionFailed)
        } catch let error as AppError {
            throw error.restatedForRoom(absentAs: absent)
        }
    }

    /// A group's tournaments have a resource of their own; the other scopes are a query on `/api/tournaments`, with the
    /// position only on Explore, where the backend records it for the statistics.
    static func listRequest(for scope: TournamentScope, near position: Coordinate?) -> APIRequest<Page<Tournament>> {
        switch scope {
        case .group(let id):
            .get(AppConfig.API.Paths.groupTournaments(id: id))
        case .upcoming:
            .get(AppConfig.API.Paths.tournaments, query: scopeItems(for: scope) + (position?.queryItems ?? []))
        case .mine:
            .get(AppConfig.API.Paths.tournaments, query: scopeItems(for: scope))
        }
    }

    /// The `scope` item, or none for a scope that is a resource of its own.
    private static func scopeItems(for scope: TournamentScope) -> [URLQueryItem] {
        guard let name = scope.wireName else { return [] }
        return [URLQueryItem(name: AppConfig.API.Query.scope, value: name)]
    }
}

private extension AppError {
    /// A group's refusal as the room of a tournament past registration means it; anything else stays what it is.
    func restatedForRoom(absentAs absent: TournamentRoomFailure) -> AppError {
        switch self {
        case .bannedFromGroup: .tournamentRoom(.removedFromChat)
        case .notAMember: .tournamentRoom(absent)
        case .insufficientRole: .tournamentRoom(.followsEntry)
        case .ownerCannotLeave: .tournamentRoom(.organizerStays)
        default: self
        }
    }
}
