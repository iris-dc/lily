import Foundation
import Testing
@testable import lily

/// The mock's refusals on the room's two routes, in the order the backend reads them
/// (`DynamoTournamentRoomService`): the read rule, who acts, the organiser's own place, the registration window,
/// the row; and for a return the path, the window, a caller already in, the row, and how they came to be out.
@MainActor
struct MockTournamentRoomRefusalsTests {
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let me = TestFixtures.user.id
    private let tableTennis = MockTournamentFixtures.tableTennisID
    private let cup = MockTournamentFixtures.kickersCupID
    private let sevens = MockTournamentFixtures.tempelhofSevensID
    private let padelOpen = MockTournamentFixtures.padelOpenID
    private let jonas = MockGroupFixtures.memberID(for: "Jonas")
    private let marta = MockGroupFixtures.memberID(for: "Marta")
    /// A started public tournament the caller neither organises nor plays in.
    private let foreign = "t-foreign"

    private func makeWorld() -> MockTournamentRepository {
        let groups = MockGroupRepository(identity: identity, logger: logger) { now }
        let tournaments = MockTournamentRepository(groups: groups, identity: identity, logger: logger) { now }
        let tournament = Tournament.fixture(id: foreign, status: .inProgress, organizerUserId: marta)
        tournaments.details[foreign] = .fixture(tournament: tournament, entries: [.fixture(tournamentId: foreign)])
        return tournaments
    }

    @Test func aGuestIsRefusedFirstAndATournamentThatIsNotThereNext() async {
        let tournaments = makeWorld()

        await #expect(throws: AppError.tournamentNotFound) { try await tournaments.leaveRoom(id: "nope", userID: me) }
        await #expect(throws: AppError.tournamentNotFound, "a private one, to somebody it is not there for") {
            try await tournaments.leaveRoom(id: padelOpen, userID: me)
        }
        await #expect(throws: AppError.tournamentNotFound) { try await tournaments.rejoinRoom(id: padelOpen, userID: me) }

        identity.currentUserID = nil
        await #expect(throws: AppError.sessionExpired) { try await tournaments.leaveRoom(id: "nope", userID: me) }
        await #expect(throws: AppError.sessionExpired) { try await tournaments.rejoinRoom(id: tableTennis, userID: me) }
    }

    /// Nobody but the player and the organiser: judged before the organiser's own place, the window and the row.
    @Test func somebodyElsesPlaceIsTheOrganisersAloneToTake() async {
        let tournaments = makeWorld()

        await #expect(throws: AppError.notOrganizer) { try await tournaments.removeFromRoom(id: tableTennis, userID: jonas) }
        await #expect(throws: AppError.notOrganizer, "also when the organiser is who was named") {
            try await tournaments.removeFromRoom(id: tableTennis, userID: marta)
        }
        await #expect(throws: AppError.notOrganizer, "also while registration is open") {
            try await tournaments.removeFromRoom(id: sevens, userID: jonas)
        }
        await #expect(throws: AppError.notOrganizer, "also for somebody without a row") {
            try await tournaments.leaveRoom(id: tableTennis, userID: "u-stranger")
        }
    }

    /// The caller organises the Kickers Cup, still in registration: their own place is refused before the window.
    @Test func theOrganisersOwnPlaceStandsBeforeTheWindowIsAsked() async throws {
        let tournaments = makeWorld()

        await #expect(throws: AppError.tournamentRoom(.organizerStays)) { try await tournaments.leaveRoom(id: cup, userID: me) }

        _ = try await tournaments.start(id: cup)
        await #expect(throws: AppError.tournamentRoom(.organizerStays)) { try await tournaments.leaveRoom(id: cup, userID: me) }
    }

    /// While registration is open the room goes with the entry, for the player and the organiser alike, and
    /// before anybody's row is looked at.
    @Test func whileRegistrationIsOpenTheRoomGoesWithTheEntry() async {
        let tournaments = makeWorld()

        await #expect(throws: AppError.tournamentRoom(.followsEntry), "the caller captains a team of the Sevens") {
            try await tournaments.leaveRoom(id: sevens, userID: me)
        }
        await #expect(throws: AppError.tournamentRoom(.followsEntry)) {
            try await tournaments.removeFromRoom(id: cup, userID: jonas)
        }
        await #expect(throws: AppError.tournamentRoom(.followsEntry), "somebody without a row is not got to") {
            try await tournaments.removeFromRoom(id: cup, userID: "u-stranger")
        }
        await #expect(throws: AppError.tournamentRoom(.followsEntry)) { try await tournaments.rejoinRoom(id: sevens, userID: me) }
        #expect(tournaments.roomMarkers.isEmpty)
    }

    /// No row: the caller is no player, the person named is none, or was added by hand and has no account.
    @Test func whoHoldsNoRowIsNotInTheChat() async throws {
        let tournaments = makeWorld()
        let teams = try await tournaments.tournament(id: cup).entries
        let short = try #require(teams.first { !$0.isFull(teamSize: 5) })
        _ = try await tournaments.addMember(id: cup, entryID: short.id, name: "Kuba", clientMemberID: "c1")
        _ = try await tournaments.start(id: cup)

        await #expect(throws: AppError.tournamentRoom(.notInChat)) { try await tournaments.leaveRoom(id: foreign, userID: me) }
        await #expect(throws: AppError.tournamentRoom(.personNotInChat)) {
            try await tournaments.removeFromRoom(id: cup, userID: "u-stranger")
        }
        await #expect(throws: AppError.tournamentRoom(.personNotInChat), "a hand-added player has no room row") {
            try await tournaments.removeFromRoom(id: cup, userID: EntryMember.manualID(forClientMemberID: "c1"))
        }
        #expect(tournaments.roomMarkers.isEmpty)
    }

    /// A return: the path names the caller alone, a caller already in is answered as done, a caller who is no
    /// player holds no row, and the organiser's removal is the last word.
    @Test func theReturnsRefusalsComeInTheBackendsOrder() async throws {
        let tournaments = makeWorld()

        await #expect(throws: AppError.tournamentRoom(.followsEntry), "nobody is put back by another") {
            try await tournaments.rejoinRoom(id: tableTennis, userID: jonas)
        }
        try await tournaments.rejoinRoom(id: tableTennis, userID: me)
        #expect(logger.count(in: .tournaments, at: .info, mentioning: tableTennis, "their return changes nothing") == 1)
        await #expect(throws: AppError.tournamentRoom(.notInChat)) { try await tournaments.rejoinRoom(id: foreign, userID: me) }

        tournaments.markRoom(.removed, for: MockTournamentFixtures.callerMarker, in: tableTennis)
        await #expect(throws: AppError.tournamentRoom(.removedFromChat)) {
            try await tournaments.rejoinRoom(id: tableTennis, userID: me)
        }
    }
}
