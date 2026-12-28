import Foundation
import Testing
@testable import lily

/// The mock's room of a tournament past registration, as the backend holds one: a departure leaves a marker and
/// touches nothing of the bracket, the organiser's removal stands until the organiser takes it back
/// (`MockTournamentRoomRemovalsTests`), and a return is the player's own after their own departure. The refusals
/// and their order are in `MockTournamentRoomRefusalsTests`.
@MainActor
struct MockTournamentRoomTests {
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let me = TestFixtures.user.id
    private let caller = MockTournamentFixtures.callerMarker
    private let tableTennis = MockTournamentFixtures.tableTennisID
    private let cup = MockTournamentFixtures.kickersCupID
    private let jonas = MockGroupFixtures.memberID(for: "Jonas")

    private func makeWorld() -> (groups: MockGroupRepository, tournaments: MockTournamentRepository) {
        let groups = MockGroupRepository(identity: identity, logger: logger) { now }
        return (groups, MockTournamentRepository(groups: groups, identity: identity, logger: logger) { now })
    }

    private func mineRooms(_ groups: MockGroupRepository) async throws -> [String] {
        try await groups.groups(in: .mine, cursor: nil, near: nil).items.map(\.id)
    }

    /// The caller plays Tuesday Table Tennis, which Marta runs: leaving its room moves the room and nothing else.
    @Test func aPlayersLeaveKeepsTheirPlaceAndTheBracket() async throws {
        let (groups, tournaments) = makeWorld()
        let before = try await tournaments.tournament(id: tableTennis)
        let roomBefore = try await groups.group(id: tableTennis)

        try await tournaments.leaveRoom(id: tableTennis, userID: me)

        let after = try await tournaments.tournament(id: tableTennis)
        #expect(after.tournament.myEntryId == before.tournament.myEntryId, "the entry stays")
        #expect(after.entries == before.entries && after.matches == before.matches && after.standings == before.standings)
        #expect(after.tournament.channelEpoch == before.tournament.channelEpoch + 1, "a departure moves the epoch")
        #expect(after.tournament.updatedAt == before.tournament.updatedAt, "nothing a reader shows changed")
        let room = try await groups.group(id: tableTennis)
        #expect(!room.isMember && room.memberCount == roomBefore.memberCount - 1)
        #expect(room.channelEpoch == after.tournament.channelEpoch, "the room and the root share the epoch")
        let rooms = try await mineRooms(groups)
        let mine = try await tournaments.tournaments(in: .mine, near: nil).map(\.id)
        #expect(!rooms.contains(tableTennis), "the room drops from groups' Mine")
        #expect(mine.contains(tableTennis), "the tournament stays in tournaments' Mine: they still play in it")
        #expect(!tournaments.isInRoom(after.tournament) && tournaments.isOrganizerOrPlayer(after.tournament))
        #expect(logger.count(in: .tournaments, at: .info, mentioning: tableTennis, "left its room") == 1)
    }

    @Test func aRepeatedLeaveChangesNothing() async throws {
        let (groups, tournaments) = makeWorld()
        try await tournaments.leaveRoom(id: tableTennis, userID: me)
        let once = try await tournaments.tournament(id: tableTennis)
        let roomOnce = try await groups.group(id: tableTennis)

        try await tournaments.leaveRoom(id: tableTennis, userID: me)

        let twice = try await tournaments.tournament(id: tableTennis)
        let roomTwice = try await groups.group(id: tableTennis)
        #expect(twice == once && roomTwice == roomOnce)
        #expect(logger.count(in: .tournaments, at: .info, mentioning: tableTennis, "was out of its room already") == 1)
    }

    /// The return puts the caller back, counts them again and moves no epoch; the bracket was never touched.
    @Test func aPlayerWhoLeftComesBack() async throws {
        let (groups, tournaments) = makeWorld()
        let before = try await tournaments.tournament(id: tableTennis)
        let roomBefore = try await groups.group(id: tableTennis)
        try await tournaments.leaveRoom(id: tableTennis, userID: me)
        let left = try await tournaments.tournament(id: tableTennis)

        try await tournaments.rejoinRoom(id: tableTennis, userID: me)

        let back = try await tournaments.tournament(id: tableTennis)
        let room = try await groups.group(id: tableTennis)
        let rooms = try await mineRooms(groups)
        #expect(room.isMember && room.role == .member && room.memberCount == roomBefore.memberCount)
        #expect(back == left, "a return moves no epoch and nothing of the tournament")
        #expect(back.entries == before.entries && back.matches == before.matches)
        #expect(rooms.contains(tableTennis) && tournaments.isInRoom(back.tournament))
        #expect(tournaments.roomMarkers[tableTennis]?.isEmpty == true)

        try await tournaments.rejoinRoom(id: tableTennis, userID: me)
        let again = try await groups.group(id: tableTennis)
        #expect(again == room, "a caller who is in is answered as done")
        #expect(logger.count(in: .tournaments, at: .info, mentioning: tableTennis, "their return changes nothing") == 1)
    }

    /// The caller organises the Kickers Cup: once it started, a player they take out is off the room's roster for
    /// good and still in every entry and match.
    @Test func theOrganisersRemovalIsFinalAndTheBracketStands() async throws {
        let (groups, tournaments) = makeWorld()
        let started = try await tournaments.start(id: cup)
        let roomBefore = try await groups.group(id: cup)
        #expect(groups.roster(of: cup).contains { $0.userId == jonas }, "the premise: Jonas is in the room")

        try await tournaments.removeFromRoom(id: cup, userID: jonas)

        let after = try await tournaments.tournament(id: cup)
        let room = try await groups.group(id: cup)
        #expect(after.entries == started.entries && after.matches == started.matches)
        #expect(after.tournament.channelEpoch == started.tournament.channelEpoch + 1)
        #expect(!groups.roster(of: cup).contains { $0.userId == jonas })
        #expect(room.memberCount == roomBefore.memberCount - 1 && room.role == .owner, "the organiser's own place stands")
        #expect(tournaments.roomMarkers[cup]?[jonas] == .removed)
        #expect(logger.count(in: .tournaments, at: .info, mentioning: cup, jonas, "was taken out of its room") == 1)

        try await tournaments.removeFromRoom(id: cup, userID: jonas)
        let repeated = try await tournaments.tournament(id: cup)
        #expect(repeated == after, "a repeat changes nothing")
    }

    /// Somebody who left by themselves could come back; the organiser's word on them closes that, and moves
    /// nothing else, since nobody's place in the room changed.
    @Test func theOrganiserClosesTheWayBackOfSomebodyWhoLeftByThemselves() async throws {
        let (_, tournaments) = makeWorld()
        _ = try await tournaments.start(id: cup)
        tournaments.markRoom(.left, for: jonas, in: cup)
        let left = try await tournaments.tournament(id: cup)
        #expect(tournaments.roomMarkers[cup]?[jonas] == .left)

        try await tournaments.removeFromRoom(id: cup, userID: jonas)

        let sealed = try await tournaments.tournament(id: cup)
        #expect(tournaments.roomMarkers[cup]?[jonas] == .removed && sealed == left)
        #expect(logger.count(in: .tournaments, at: .info, mentioning: cup, "closed the way back") == 1)
    }

    /// Marta takes the caller out of her tournament's room: the way back is closed, and their own leave after it
    /// is answered as done.
    @Test func whomTheOrganiserTookOutDoesNotComeBack() async throws {
        let (groups, tournaments) = makeWorld()
        tournaments.markRoom(.removed, for: caller, in: tableTennis)
        let room = try await groups.group(id: tableTennis)
        #expect(!room.isMember)

        await #expect(throws: AppError.tournamentRoom(.removedFromChat)) {
            try await tournaments.rejoinRoom(id: tableTennis, userID: me)
        }
        try await tournaments.leaveRoom(id: tableTennis, userID: me)

        #expect(tournaments.roomMarkers[tableTennis]?[caller] == .removed, "their own leave does not reopen it")
        let entered = try await tournaments.tournament(id: tableTennis).tournament.hasEntered
        #expect(entered, "they still play")
    }

    /// A room the caller left holds no place of theirs under the cap on open tournaments, though they still play.
    @Test func leavingTheRoomFreesThePlaceUnderTheCap() async throws {
        let (_, tournaments) = makeWorld()
        let before = tournaments.openInRoomsCount

        try await tournaments.leaveRoom(id: tableTennis, userID: me)
        #expect(tournaments.openInRoomsCount == before - 1)

        try await tournaments.rejoinRoom(id: tableTennis, userID: me)
        #expect(tournaments.openInRoomsCount == before)
    }

    /// The room's size is the entries' players less the markers, also after an edit, which names the room afresh.
    @Test func anEditAfterTheStartKeepsTheRoomsSize() async throws {
        let (groups, tournaments) = makeWorld()
        let started = try await tournaments.start(id: cup)
        try await tournaments.removeFromRoom(id: cup, userID: jonas)
        let sizeAfterRemoval = try await groups.group(id: cup).memberCount

        _ = try await tournaments.update(id: cup, TournamentDraft(editing: started.tournament))

        let size = try await groups.group(id: cup).memberCount
        #expect(size == sizeAfterRemoval)
    }
}
