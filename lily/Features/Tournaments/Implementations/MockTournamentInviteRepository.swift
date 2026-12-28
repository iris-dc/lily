import Foundation

#if DEBUG
/// Invites into a tournament without a backend, behind the same seam as the group invites: the candidates are the
/// people of the caller's groups and rooms and of the caller's games minus everyone already in the tournament
/// (`MockInviteCandidatePool`); sent invites are remembered per tournament for the run (`MockInviteLedger`). The
/// refusals follow the backend's: only entrants and the organiser invite, somebody the caller can reach, never
/// someone who is in already, while registration is open, nobody the private group that hosts it banned, and
/// somebody the organiser took out only by the organiser's own invite, which lets them back. The organiser's
/// candidates carry the players they took out, as met in the tournament itself, and the organiser reaches them
/// whatever else the two share, so a removal is theirs to undo.
/// Nothing lands in an inbox: the mock user's inbox is the only one there is.
final class MockTournamentInviteRepository: InviteRepository {
    private let ledger = MockInviteLedger()
    private let pool: MockInviteCandidatePool
    private let tournaments: MockTournamentRepository
    private let identity: any IdentityProvider
    private let logger: any Logging
    private let now: () -> Date

    init(groups: MockGroupRepository,
         tournaments: MockTournamentRepository,
         events: MockEventRepository? = nil,
         identity: any IdentityProvider,
         logger: any Logging,
         now: @escaping () -> Date = { .now }) {
        self.tournaments = tournaments
        self.identity = identity
        self.logger = logger
        self.now = now
        pool = MockInviteCandidatePool(groups: groups, events: events, now: now)
    }

    /// The list has no window of its own, as the backend's has none: the invite is what registration closes.
    func candidates(groupID tournamentID: String) async throws -> [InviteCandidate] {
        let detail = try requireInviteRights(in: tournamentID)
        let candidates = try await self.candidates(for: detail, in: tournamentID)
        logger.debug(.tournaments, "Mock invite candidates served for tournament \(tournamentID) (\(candidates.count))")
        return candidates
    }

    /// The backend's refusals in its order: nobody invites themselves (its `400` before any read, which the app
    /// reads as the route's fallback), the tournament and the caller's right, whether the caller can reach the
    /// invitee, the invitee's entry, the registration window, then whether the tournament takes an invite of
    /// this person at all (`admitsInvite`: the hosting group's ban, the organiser's removal); a pending invite is
    /// replayed. The backend's cap on invited people is not mirrored: no mock world holds that many.
    func invite(groupID tournamentID: String, userID: String) async throws -> SentInvite {
        guard userID != identity.currentUserID else { throw AppError.inviteUnavailable }
        let detail = try requireInviteRights(in: tournamentID)
        let people = peopleIn(detail)
        let isKnown = try await pool.knows(userID)
        let isLetBack = letBack(userID, into: detail) != nil
        guard people.contains(userID) || isKnown || isLetBack else { throw AppError.overtaken(.personOutOfReach) }
        guard !people.contains(userID) else { throw AppError.inviteeAlreadyEntered }
        guard detail.tournament.isRegistrationOpen(now: now()) else { throw AppError.registrationClosed }
        // Read before the invite lets a removed player back, who is then no longer offered as one.
        let listed = try await candidates(for: detail, in: tournamentID).first { $0.userId == userID }
        try tournaments.admitsInvite(of: userID, into: detail)
        guard let candidate = listed else { throw AppError.overtaken(.personOutOfReach) }
        return ledger.send(to: candidate, into: .tournament(id: tournamentID), now: now(), logger: logger)
    }

    /// The pool minus everyone in the tournament, for a caller whose right was checked; for the organiser, with
    /// the players they took out of it, by name among the rest.
    private func candidates(for detail: TournamentDetail, in tournamentID: String) async throws -> [InviteCandidate] {
        let inTournament = peopleIn(detail)
        var seen = inTournament
        // The tournament's own room (under its id) is left out, as the backend leaves the target room out.
        let pooled = try await pool.candidates(excludingGroup: tournamentID, seen: &seen) {
            ledger.isInvited($0, into: tournamentID)
        }
        let assured = tournaments.removedUserIDs(from: tournamentID)
            .filter { !inTournament.contains($0) }
            .compactMap { letBack($0, into: detail) }
        return pooled.withAssured(assured)
    }

    /// The organiser inviting back a player they took out of this very tournament: the two met in it, whatever
    /// else they share. `nil` for anybody else, and for an id no roster names.
    private func letBack(_ userID: String, into detail: TournamentDetail) -> InviteCandidate? {
        guard detail.tournament.isOrganized(by: MockTournamentFixtures.callerMarker),
              tournaments.isRemoved(userID, from: detail.id),
              let name = pool.groups.displayName(ofUser: userID) else { return nil }
        return InviteCandidate(userId: userID,
                               displayName: name,
                               via: .tournament,
                               viaName: detail.tournament.name,
                               isInvited: ledger.isInvited(userID, into: detail.id))
    }

    /// Like the backend: a signed-in entrant or the organiser of a tournament that is there for them.
    private func requireInviteRights(in tournamentID: String) throws -> TournamentDetail {
        guard identity.currentUserID != nil else { throw AppError.sessionExpired }
        let detail = try tournaments.readable(tournamentID)
        guard tournaments.isOrganizerOrPlayer(detail.tournament) else { throw AppError.cannotInviteToTournament }
        return detail
    }

    /// Everyone in the tournament as the roster knows them, the organiser and the caller (under both their id and the
    /// fixture's marker) included; none of them is a candidate.
    private func peopleIn(_ detail: TournamentDetail) -> Set<String> {
        var people = Set(detail.entries.flatMap { $0.members.map(\.userId) })
        people.insert(detail.tournament.organizerUserId)
        people.insert(MockTournamentFixtures.callerMarker)
        if let callerID = identity.currentUserID { people.insert(callerID) }
        return people
    }
}
#endif
