import Foundation
import Testing
@testable import lily

/// The mock's rule of who a private tournament is there for, and what a leave of the private group that hosts it
/// settles, as the backend's read rule and departure pass have them.
@MainActor
struct MockTournamentMembershipTests {
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let padel = MockGroupFixtures.padelID
    private let priya = MockGroupFixtures.memberID(for: "Priya")
    private let marker = MockTournamentFixtures.callerMarker

    private func makeWorld() -> (groups: MockGroupRepository, tournaments: MockTournamentRepository) {
        let groups = MockGroupRepository(identity: identity, logger: logger) { now }
        return (groups, MockTournamentRepository(groups: groups, identity: identity, logger: logger) { now })
    }

    /// A private tournament of the private Padel crew, stored as the mock holds one, with its room.
    private func seed(_ id: String,
                      in world: (groups: MockGroupRepository, tournaments: MockTournamentRepository),
                      status: TournamentStatus = .registration,
                      organizer: String = "seed-marta",
                      entered: Bool = false) {
        let entry = TournamentEntry.fixture(id: "\(id)-e1", tournamentId: id, name: "You", captainUserId: marker)
        let entries = entered ? [entry] : []
        let tournament = Tournament.fixture(id: id,
                                            status: status,
                                            visibility: .private,
                                            entryCount: entries.count,
                                            startsAt: now.addingTimeInterval(.day),
                                            organizerUserId: organizer,
                                            group: MockGroupFixtures.ref(for: padel))
        world.tournaments.details[id] = .fixture(tournament: tournament, entries: entries)
        world.groups.registerRoom(for: tournament, memberCount: entries.count + 1)
    }

    /// The caller out of the crew, as a leave settles it (the fixture makes them its owner, who cannot leave).
    private func leaveCrew(_ world: (groups: MockGroupRepository, tournaments: MockTournamentRepository)) throws {
        let crew = try #require(world.groups.find(padel))
        world.groups.store(crew.dropping())
        world.groups.onPrivateDeparture.forEach { $0(padel) }
    }

    @Test func aPrivateGroupsTournamentIsThereForItsMembersAlone() async throws {
        let world = makeWorld()
        seed("t-open", in: world, entered: true)
        seed("t-run", in: world, status: .inProgress, entered: true)
        #expect(try await world.tournaments.tournament(id: "t-open").id == "t-open")
        #expect(try await world.tournaments.tournaments(in: .mine, near: nil).map(\.id).contains("t-run"))

        try leaveCrew(world)

        await #expect(throws: AppError.tournamentNotFound) { try await world.tournaments.tournament(id: "t-open") }
        await #expect(throws: AppError.tournamentNotFound) { try await world.tournaments.tournament(id: "t-run") }
        await #expect(throws: AppError.tournamentNotFound) { try await world.tournaments.join(id: "t-open", teamName: nil) }
        let mine = try await world.tournaments.tournaments(in: .mine, near: nil).map(\.id)
        #expect(!mine.contains("t-open") && !mine.contains("t-run"), "having entered is no grant once the group is left")
        await #expect(throws: AppError.groupNotFound) {
            try await world.tournaments.tournaments(in: .group(id: padel), near: nil)
        }
    }

    /// The departure pass: an open tournament the leaver organises is cancelled, their entry in one still in
    /// registration is withdrawn, an entry in one that started stays as history, and the rooms close to them.
    @Test func leavingSettlesTheGroupsTournaments() async throws {
        let world = makeWorld()
        seed("t-mine", in: world, organizer: marker)
        seed("t-open", in: world, entered: true)
        seed("t-run", in: world, status: .inProgress, entered: true)
        seed("t-done", in: world, status: .completed, organizer: marker)
        world.groups.admitToRoom(id: "t-open")
        world.groups.admitToRoom(id: "t-run")

        try leaveCrew(world)

        let details = world.tournaments.details
        #expect(details["t-mine"]?.tournament.status == .cancelled, "nobody else can run it")
        #expect(details["t-done"]?.tournament.status == .completed, "a finished one is history")
        #expect(details["t-open"]?.entries.isEmpty == true && details["t-open"]?.tournament.entryCount == 0)
        #expect(details["t-run"]?.entries.count == 1, "a started tournament keeps its roster")
        let rooms = try await world.groups.groups(in: .mine, cursor: nil, near: nil).items.map(\.id)
        #expect(Set(rooms).isDisjoint(with: ["t-mine", "t-open", "t-run", "t-done"]), "no room of theirs is listed")
        #expect(logger.messages(in: .tournaments, at: .info).count { $0.contains("cancelled: its organiser left group") } == 1)
    }

    /// A guest (somebody outside the group an invite names) reads it; the group's departure takes the invite back.
    @Test func aGuestIsAdmittedByAnInviteUntilTheGroupIsLeft() async throws {
        let world = makeWorld()
        seed("t-open", in: world)
        let crew = try #require(world.groups.find(padel))
        world.groups.store(crew.dropping())
        await #expect(throws: AppError.tournamentNotFound) { try await world.tournaments.tournament(id: "t-open") }

        world.tournaments.noteInvitee(of: "t-open")
        #expect(try await world.tournaments.tournament(id: "t-open").id == "t-open")

        world.groups.onPrivateDeparture.forEach { $0(padel) }
        await #expect(throws: AppError.tournamentNotFound) { try await world.tournaments.tournament(id: "t-open") }
    }

    /// A private tournament that stands alone, and a public one in a group, are as they were.
    @Test func otherTournamentsAreUntouched() async throws {
        let world = makeWorld()
        let padelOpen = MockTournamentFixtures.padelOpenID
        await #expect(throws: AppError.tournamentNotFound) { try await world.tournaments.tournament(id: padelOpen) }
        world.tournaments.noteInvitee(of: padelOpen)
        #expect(try await world.tournaments.tournament(id: padelOpen).id == padelOpen)
        #expect(try await world.tournaments.tournament(id: MockTournamentFixtures.kickersCupID).tournament.isPublic)
    }

    /// Somebody the hosting private group banned is invited into none of its private tournaments, as long as the
    /// caller can reach them at all; a stranger is told nothing.
    @Test func theInviteRefusesWhoTheHostingGroupBanned() async throws {
        let world = makeWorld()
        seed("t-open", in: world, organizer: marker)
        let invites = MockTournamentInviteRepository(groups: world.groups,
                                                     tournaments: world.tournaments,
                                                     identity: identity,
                                                     logger: logger) { now }

        await #expect(throws: AppError.tournamentRemoval(.inviteeOut)) {
            try await invites.invite(groupID: "t-open", userID: priya)
        }
        let marta = MockGroupFixtures.memberID(for: "Marta")
        #expect(try await invites.invite(groupID: "t-open", userID: marta).inviteeUserId == marta)

        world.groups.leaveRoom(id: MockTournamentFixtures.kickersCupID, userID: priya)
        await #expect(throws: AppError.overtaken(.personOutOfReach)) {
            try await invites.invite(groupID: "t-open", userID: priya)
        }
    }
}
