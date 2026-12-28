import Foundation
import Testing
@testable import lily

/// A removal from a tournament as the backend remembers one: the organiser's bars the whole tournament until
/// their own invite lets the person back, a captain's bars that team alone, and a player who leaves by themselves
/// is barred from nothing. The backend says it under a group's codes; the routes restate them, and the mock
/// refuses the same way.
@MainActor
struct TournamentRemovalTests {
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let cup = MockTournamentFixtures.kickersCupID
    private let sevens = MockTournamentFixtures.tempelhofSevensID
    private let padelOpen = MockTournamentFixtures.padelOpenID
    private let caller = MockTournamentFixtures.callerMarker

    private func makeWorld() -> (tournaments: MockTournamentRepository, invites: MockTournamentInviteRepository) {
        let groups = MockGroupRepository(identity: identity, logger: logger) { now }
        let tournaments = MockTournamentRepository(groups: groups, identity: identity, logger: logger) { now }
        let invites = MockTournamentInviteRepository(groups: groups,
                                                     tournaments: tournaments,
                                                     identity: identity,
                                                     logger: logger) { now }
        return (tournaments, invites)
    }

    // MARK: The routes

    private func banned() -> APIError {
        APIError.http(status: 403, body: APIErrorBody(code: "BANNED", message: "The organiser removed you from this tournament"))
    }

    @Test func anEntryOfOnesOwnRefusedAsBannedIsTheOrganisersRemoval() async {
        let client = FakeAPIClient()
        client.error = banned()

        await #expect(throws: AppError.tournamentRemoval(.byOrganizer)) {
            try await RemoteTournamentRepository(client: client).join(id: "t", teamName: nil)
        }
    }

    @Test func aTeamRefusedAsBannedNamesBothWhoMayHaveRemovedTheCaller() async {
        let client = FakeAPIClient()
        client.error = banned()

        await #expect(throws: AppError.tournamentRemoval(.fromTeam)) {
            try await RemoteTournamentRepository(client: client).joinTeam(id: "t", entryID: "e")
        }
        let message = ErrorMessageMapper.message(for: .tournamentRemoval(.fromTeam))
        #expect(message.title == "You can't join this team" && message.body == "Its captain or the organiser removed you.")
    }

    @Test func anInviteRefusedAsCannotInviteIsWordedForATournament() async {
        let client = FakeAPIClient()
        client.error = APIError.http(status: 409, body: APIErrorBody(code: "CANNOT_INVITE", message: "m"))

        await #expect(throws: AppError.tournamentRemoval(.inviteeOut)) {
            try await RemoteTournamentInviteRepository(client: client).invite(groupID: "t", userID: "u-2")
        }
        let message = ErrorMessageMapper.message(for: .tournamentRemoval(.inviteeOut))
        #expect(message.title == "This person can't be invited")
        #expect(message.body == "They were removed from this tournament or banned from its group.")
        #expect(ErrorMessageMapper.message(for: .tournamentRemoval(.byOrganizer)).body
            == "The organiser removed you from this tournament.")
    }

    /// A captain who is one no longer, on a detail read before that: the backend's `FORBIDDEN` on a team's
    /// routes is the team's rule, said in its words and not as a group's admins.
    @Test func managingATeamThatIsNotOnesOwnIsSaidInTheTeamsWords() async {
        let client = FakeAPIClient()
        client.error = APIError.http(status: 403, body: APIErrorBody(code: "FORBIDDEN", message: "m"))
        let repository = RemoteTournamentRepository(client: client)

        await #expect(throws: AppError.tournamentRemoval(.notTheirTeam)) {
            try await repository.leave(id: "t", entryID: "e", userID: "u-2")
        }
        await #expect(throws: AppError.tournamentRemoval(.notTheirTeam)) {
            try await repository.addMember(id: "t", entryID: "e", name: "Sam", clientMemberID: "c1")
        }
        await #expect(throws: AppError.insufficientRole, "a hosting group's role stays a group's") {
            try await repository.create(.fixture())
        }
        let message = ErrorMessageMapper.message(for: .tournamentRemoval(.notTheirTeam))
        #expect(message.title == "You can't change this team")
        #expect(message.body == "Only its captain or the organiser can add or remove players.")
        #expect(AppError.tournamentRemoval(.notTheirTeam).isWorthAFreshDetail, "the stale card is read again")
    }

    /// The other routes keep the group's reading: only an entering route means a removal.
    @Test func aBanOnAnyOtherRouteStaysWhatItWas() async {
        let client = FakeAPIClient()
        client.error = banned()

        await #expect(throws: AppError.bannedFromGroup) { try await RemoteTournamentRepository(client: client).start(id: "t") }
    }

    // MARK: The mock

    @Test func whomTheOrganiserTookOutEntersNowhereInTheTournament() async throws {
        let (tournaments, _) = makeWorld()
        tournaments.noteInvitee(of: padelOpen)
        tournaments.removeAsOrganizer(caller, from: padelOpen)

        await #expect(throws: AppError.tournamentRemoval(.byOrganizer)) {
            try await tournaments.join(id: padelOpen, teamName: nil)
        }

        tournaments.removeAsOrganizer(caller, from: cup)
        let team = try #require(try await tournaments.tournament(id: cup).entries.first)
        await #expect(throws: AppError.tournamentRemoval(.fromTeam)) { try await tournaments.joinTeam(id: cup, entryID: team.id) }
        await #expect(throws: AppError.tournamentRemoval(.byOrganizer)) {
            try await tournaments.join(id: cup, teamName: "Returners")
        }
    }

    /// The caller organises the Kickers Cup: a player they take out is remembered on the tournament, a whole
    /// entry they drop too, and their own invite lets a person back.
    @Test func theOrganisersRemovalIsRememberedUntilTheirOwnInvite() async throws {
        let (tournaments, invites) = makeWorld()
        let teams = try await tournaments.tournament(id: cup).entries
        let (first, second) = (try #require(teams.first), try #require(teams.last))
        let taken = try #require(first.members.first { $0.userId != first.captainUserId })

        _ = try await tournaments.leave(id: cup, entryID: first.id, userID: taken.userId)
        try await tournaments.removeEntry(id: cup, entryID: second.id)

        #expect(tournaments.isRemoved(taken.userId, from: cup))
        #expect(second.members.allSatisfy { $0.isManual || tournaments.isRemoved($0.userId, from: cup) })

        _ = try await invites.invite(groupID: cup, userID: taken.userId)
        #expect(!tournaments.isRemoved(taken.userId, from: cup), "the organiser's invite lets them back")
        #expect(logger.count(in: .tournaments, at: .info, mentioning: "the organiser's invite lets") == 1)
    }

    /// The caller plays in the Tempelhof Sevens, which somebody else organises: their invite of a person the
    /// organiser took out is refused, and the mark stands.
    @Test func aPlayersInviteOfSomebodyTheOrganiserTookOutIsRefused() async throws {
        let (tournaments, invites) = makeWorld()
        let candidate = try #require(try await invites.candidates(groupID: sevens).first)
        tournaments.removeAsOrganizer(candidate.userId, from: sevens)

        await #expect(throws: AppError.tournamentRemoval(.inviteeOut)) {
            try await invites.invite(groupID: sevens, userID: candidate.userId)
        }
        #expect(tournaments.isRemoved(candidate.userId, from: sevens))
    }

    /// The caller captains a team of the Sevens: a team-mate they take out is barred from that team, not from
    /// the tournament.
    @Test func aCaptainsRemovalClosesThatTeamAlone() async throws {
        let (tournaments, _) = makeWorld()
        let detail = try await tournaments.tournament(id: sevens)
        let mine = try #require(detail.entries.first { $0.captainUserId == TestFixtures.user.id })
        let mate = try #require(mine.members.first { $0.userId != TestFixtures.user.id && !$0.isManual })

        _ = try await tournaments.leave(id: sevens, entryID: mine.id, userID: mate.userId)

        #expect(tournaments.removedFromEntry[mine.id] == [mate.userId])
        #expect(!tournaments.isRemoved(mate.userId, from: sevens))
    }

    @Test func aPlayerWhoLeavesByThemselvesMayComeBack() async throws {
        let (tournaments, _) = makeWorld()
        tournaments.noteInvitee(of: padelOpen)
        let entry = try await tournaments.join(id: padelOpen, teamName: nil)

        _ = try await tournaments.leave(id: padelOpen, entryID: entry.id, userID: TestFixtures.user.id)

        #expect(tournaments.removedFromTournament.isEmpty && tournaments.removedFromEntry.isEmpty)
        _ = try await tournaments.join(id: padelOpen, teamName: nil)
    }
}
