import Foundation

#if DEBUG
/// Fixture tournaments with in-memory entries and matches, for previews, UI tests and `-mock-events` runs. The caller is
/// `MockTournamentFixtures.callerMarker` in every stored row and whoever `identity` names on the way out, so one set of
/// fixtures serves any mock sign-in. The rooms live in the group mock, which this one admits into and leaves.
final class MockTournamentRepository: TournamentRepository {
    /// Stored state is internal, not private, so the `+Entries` and `+Matches` files can reach it.
    var details: [String: TournamentDetail]
    var entrySequence = 0
    /// The people the organiser took out of a tournament, by its id: none of them enters it again until the
    /// organiser invites them back. A captain's removals are kept by entry id and close that team alone.
    var removedFromTournament: [String: Set<String>] = [:]
    var removedFromEntry: [String: Set<String>] = [:]
    /// Who is out of the room of a tournament past registration, by its id, and how: their row stays as a marker
    /// that grants nothing, the entry untouched. Written by the `+Room` file.
    var roomMarkers: [String: [String: RoomMarker]] = [:]
    /// When each of them went out of it, which a later removal or undo leaves as it is.
    var roomDepartures: [String: [String: Date]] = [:]
    /// Private tournaments the caller was invited into: readable before they enter, as the backend's `invitedUserIds`
    /// makes them (`MockInboxRepository` notes the pending invites). Read and emptied by the `+Membership` file.
    var invitedTournamentIDs: Set<String> = []
    /// The draft behind each tournament made here, by client id: Laurel compares a repeated create with what it stored
    /// and refuses other details under the same id.
    private var drafts: [String: TournamentDraft] = [:]
    let groups: MockGroupRepository
    let identity: any IdentityProvider
    let logger: any Logging
    let now: () -> Date

    init(groups: MockGroupRepository,
         identity: any IdentityProvider,
         logger: any Logging,
         deletedFixtures: Bool = false,
         now: @escaping () -> Date = { .now }) {
        let fixtures = MockTournamentFixtures.make(now: now())
            .map { deletedFixtures ? MockTournamentFixtures.stampingDeletedPlayer($0) : $0 }
        details = Dictionary(uniqueKeysWithValues: fixtures.map { ($0.id, $0) })
        self.groups = groups
        self.identity = identity
        self.logger = logger
        self.now = now
        groups.onPrivateDeparture.append { [weak self] groupID in self?.withdrawFromTournaments(ofGroup: groupID) }
    }

    /// Explore's list comes nearest first around a position, like the backend's ranked answer, and by start without one.
    /// Mine holds only what is still there for the caller, the tournament of a player who left its room among
    /// them, and a private group's tournaments are listed for its members alone, as its games are.
    func tournaments(in scope: TournamentScope, near position: Coordinate?) async throws -> [Tournament] {
        logger.debug(.tournaments, "Mock tournaments served for scope \(scope)")
        let all = details.values.map(\.tournament)
        let moment = now()
        switch scope {
        case .upcoming:
            let listed = all.filter { $0.isListed && $0.startsAt >= moment }
            return Self.upcomingOrder(listed, near: position).map(resolved)
        case .mine:
            return all.filter { isOrganizerOrPlayer($0) && isThere($0) }.sorted(by: Self.mineOrder).map(resolved)
        case .group(let id):
            if let group = groups.find(id), !group.isPublic, !group.isMember { throw AppError.groupNotFound }
            return all.filter { $0.group?.id == id && $0.status != .cancelled }.sorted { $0.startsAt < $1.startsAt }.map(resolved)
        }
    }

    private static func upcomingOrder(_ tournaments: [Tournament], near position: Coordinate?) -> [Tournament] {
        guard let position else { return tournaments.sorted { $0.startsAt < $1.startsAt } }
        return tournaments.sorted { lhs, rhs in
            let (left, right) = (lhs.location.coordinate.distance(to: position), rhs.location.coordinate.distance(to: position))
            return left == right ? lhs.startsAt < rhs.startsAt : left < right
        }
    }

    /// A guest reads the root alone, as the backend answers a caller without a token: the roster, the draw and the
    /// table are for members.
    func tournament(id: String) async throws -> TournamentDetail {
        logger.debug(.tournaments, "Mock tournament \(id) served")
        let detail = try readable(id)
        guard identity.currentUserID != nil else { return TournamentDetail(tournament: resolved(detail.tournament)) }
        return resolved(detail)
    }

    /// Like the backend: the format's floor and the times are judged before anything is read, a replay included;
    /// the draft's client id is the tournament id, so a repeated create answers the same tournament and the same id
    /// with other details is `TOURNAMENT_ID_REUSED` (a repeat is never refused by the cap, which is judged after the
    /// group is read and before the caller's role in it, as Laurel judges the role inside the write); the room is
    /// registered with the caller as its owner.
    func create(_ draft: TournamentDraft) async throws -> TournamentDetail {
        guard let coordinate = draft.coordinate, meetsFormatFloor(draft), hasTimesInWindow(draft) else {
            throw AppError.tournamentCreationFailed
        }
        if let existing = details[draft.clientId] {
            guard drafts[draft.clientId] == draft else { throw AppError.createIdReused }
            logger.info(.tournaments, "Mock create replayed for tournament \(existing.id)")
            return resolved(existing)
        }
        let group = try hostingGroup(for: draft)
        guard openOrganizedCount < AppConfig.Tournaments.maxOrganizedOpen else { throw AppError.tournamentLimit }
        if let group, !GroupAccess(group: group, userID: identity.currentUserID).canCreateEvents(in: group) {
            throw AppError.insufficientRole
        }
        let tournament = draft.makeTournament(organizerUserId: MockTournamentFixtures.callerMarker,
                                              organizerName: AppBranding.Tournaments.Create.mockOrganizerName,
                                              coordinate: coordinate,
                                              now: now())
        let detail = TournamentDetail(tournament: tournament)
        details[tournament.id] = detail
        drafts[tournament.id] = draft
        groups.registerRoom(for: tournament, memberCount: MockTournamentFixtures.playerCount(of: detail))
        logger.info(.tournaments, "Mock tournament \(tournament.id) created (\(tournament.entriesDescription))")
        return resolved(detail)
    }

    /// Like the backend: the organiser alone; once registration is over (started, completed or cancelled alike) only
    /// the name, description and place may differ from what is stored, and nothing is asked of the stored times;
    /// while it is open a new start or deadline lies in the backend's window, and the stored ones are kept.
    func update(id: String, _ draft: TournamentDraft) async throws -> TournamentDetail {
        let detail = try organized(id)
        let tournament = detail.tournament
        if tournament.status != .registration {
            guard draft.startsAt == tournament.startsAt, draft.registrationClosesAt == tournament.registrationClosesAt,
                  draft.resolvedAllowsDraws == tournament.allowsDraws, draft.maxEntries == tournament.maxEntries else {
                throw AppError.tournamentLocked
            }
        } else if !hasTimesInWindow(draft, keeping: tournament) {
            throw AppError.tournamentUpdateFailed
        }
        guard meetsFormatFloor(draft) else { throw AppError.tournamentUpdateFailed }
        guard draft.maxEntries >= tournament.entryCount else { throw AppError.capacityTooLow }
        let updated = store(detail.replacing(tournament: tournament.updating(with: draft, at: now())))
        drafts[id] = draft
        groups.syncRoom(for: updated.tournament, memberCount: roomSize(of: updated))
        logger.info(.tournaments, "Mock tournament \(id) updated (\(updated.tournament.entriesDescription))")
        return resolved(updated)
    }

    /// Whether the cap reaches the format's minimum. The backend refuses less with a bare `VALIDATION_FAILED`, so each
    /// route answers its own fallback.
    private func meetsFormatFloor(_ draft: TournamentDraft) -> Bool {
        draft.maxEntries >= AppConfig.Tournaments.minEntries(for: draft.format)
    }

    /// Whether the backend takes the draft's times, a create's and an open edit's alike: a start ahead of now, a
    /// deadline before the start, and both in its window around now; a start or a deadline an edit sends as it is
    /// stored is no new instant and is kept wherever it lies (`InstantWindow.isKept`). Anything else it answers
    /// with a bare `VALIDATION_FAILED` too.
    private func hasTimesInWindow(_ draft: TournamentDraft, keeping stored: Tournament? = nil) -> Bool {
        let (window, now) = (InstantWindow.backend, now())
        guard draft.registrationClosesAt.map({ $0 < draft.startsAt }) ?? true else { return false }
        let keepsStart = InstantWindow.isKept(draft.startsAt, stored: stored?.startsAt)
        guard keepsStart || (draft.startsAt > now && window.admits(draft.startsAt, now: now)) else { return false }
        return window.admits(draft.registrationClosesAt, keeping: stored?.registrationClosesAt, now: now)
    }

    /// The group to host in, read before the cap as Laurel's `groupFor` reads it: unknown, or neither public nor
    /// joined, is `.groupNotFound`; whether the caller may create there is judged after the cap.
    private func hostingGroup(for draft: TournamentDraft) throws -> SportGroup? {
        guard let groupID = draft.group?.id else { return nil }
        guard let group = groups.find(groupID), group.isPublic || group.isMember else { throw AppError.groupNotFound }
        return group
    }

    func cancel(id: String) async throws -> TournamentDetail {
        let detail = try organized(id)
        guard detail.tournament.status != .completed else { throw AppError.tournamentLocked }
        if detail.tournament.status == .cancelled { return resolved(detail) }
        logger.info(.tournaments, "Mock tournament \(id) cancelled")
        return resolved(store(detail.replacing(tournament: detail.tournament.cancelling(at: now()))))
    }

    /// The detail as a reader may see it: a public tournament is there for everybody, a private one for whom
    /// `isThere` admits; nobody else.
    func readable(_ id: String) throws -> TournamentDetail {
        guard let detail = details[id], isThere(detail.tournament) else { throw AppError.tournamentNotFound }
        return detail
    }

    /// The caller holds an invite into the tournament: a private one opens to them from now on.
    func noteInvitee(of id: String) {
        invitedTournamentIDs.insert(id)
    }

    /// The tournament as an accepted invite answers it, whoever may read it: the invitee was let in a moment ago.
    func invited(_ id: String) throws -> Tournament {
        guard let detail = details[id] else { throw AppError.tournamentNotFound }
        return resolved(detail).tournament
    }

    /// The backend's 401 on every write; reads stay anonymous.
    func requireCaller() throws {
        guard identity.currentUserID != nil else { throw AppError.sessionExpired }
    }

    /// The detail for a write only the organiser may make; a guest is refused first.
    func organized(_ id: String) throws -> TournamentDetail {
        try requireCaller()
        let detail = try readable(id)
        guard detail.tournament.isOrganized(by: MockTournamentFixtures.callerMarker) else { throw AppError.notOrganizer }
        return detail
    }

    @discardableResult
    func store(_ detail: TournamentDetail) -> TournamentDetail {
        details[detail.id] = detail
        return detail
    }

    /// The stored rows with `callerMarker` swapped for the caller of the moment (the entries' members, a match's reporter
    /// and confirmer), and `myEntryId` set from the roster.
    func resolved(_ detail: TournamentDetail) -> TournamentDetail {
        let caller = identity.currentUserID
        let marker = MockTournamentFixtures.callerMarker
        let entries = detail.entries.map { $0.replacingUser(marker, with: caller) }
        let matches = detail.matches.map { $0.replacingUser(marker, with: caller) }
        let tournament = resolved(detail.tournament, myEntryId: detail.entry(containing: marker)?.id)
        return TournamentDetail(tournament: tournament, entries: entries, matches: matches, standings: detail.standings)
    }

    func resolved(_ tournament: Tournament) -> Tournament {
        resolved(tournament, myEntryId: details[tournament.id]?.entry(containing: MockTournamentFixtures.callerMarker)?.id)
    }

    private func resolved(_ tournament: Tournament, myEntryId: String?) -> Tournament {
        let caller = identity.currentUserID
        return tournament.replacingOrganizer(MockTournamentFixtures.callerMarker,
                                             with: caller,
                                             myEntryId: caller == nil ? nil : myEntryId)
    }

    /// Open as the backend counts for its caps: in registration or in progress. A finished or cancelled tournament
    /// never counts, nor does a status this build does not know.
    static func isOpen(_ tournament: Tournament) -> Bool {
        tournament.status == .registration || tournament.status == .inProgress
    }

    /// The open tournaments the caller organises, against `AppConfig.Tournaments.maxOrganizedOpen`.
    var openOrganizedCount: Int {
        let marker = MockTournamentFixtures.callerMarker
        return details.values.filter { Self.isOpen($0.tournament) && $0.tournament.isOrganized(by: marker) }.count
    }

    /// Whether the caller organises the tournament or plays in it, by the root: who it is listed and readable
    /// for. Past registration it no longer says who is in the room (`isInRoom`, in the `+Room` file).
    func isOrganizerOrPlayer(_ tournament: Tournament) -> Bool {
        guard identity.currentUserID != nil, let detail = details[tournament.id] else { return false }
        return tournament.isOrganized(by: MockTournamentFixtures.callerMarker)
            || detail.entry(containing: MockTournamentFixtures.callerMarker) != nil
    }

    /// In progress first, then registration by start, then the finished ones most recently changed first, as the
    /// backend orders Mine.
    private static func mineOrder(_ lhs: Tournament, _ rhs: Tournament) -> Bool {
        let rank: (TournamentStatus) -> Int = { $0 == .inProgress ? 0 : $0 == .registration ? 1 : 2 }
        if rank(lhs.status) != rank(rhs.status) { return rank(lhs.status) < rank(rhs.status) }
        return lhs.status.isOver ? lhs.lastChange > rhs.lastChange : lhs.startsAt < rhs.startsAt
    }
}

private extension Tournament {
    /// When a finished tournament last moved: its completion, else its last edit, else its creation.
    var lastChange: Date { completedAt ?? updatedAt ?? createdAt }
}
#endif
