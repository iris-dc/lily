import Foundation
import Testing
@testable import lily

/// The mock's list of the organiser's removals from a started tournament's room and the undo of one, as the
/// backend holds them (`DynamoTournamentRoomService.removals`, `.allowBack`): the list is the organiser's own
/// removals that stand; the undo puts nobody back and leaves the marker of a departure of the player's own; an
/// operator's removal is neither listed nor taken back; and the refusals come in the backend's order.
@MainActor
struct MockTournamentRoomRemovalsTests {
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

    /// The caller organises the Kickers Cup; started, with Jonas taken out of its room.
    private func cupWithJonasOut() async throws -> (groups: MockGroupRepository, tournaments: MockTournamentRepository) {
        let world = makeWorld()
        _ = try await world.tournaments.start(id: cup)
        try await world.tournaments.removeFromRoom(id: cup, userID: jonas)
        return world
    }

    @Test func theOrganisersRemovalIsListedUnderTheRostersNameWithItsMoment() async throws {
        let (_, tournaments) = try await cupWithJonasOut()

        let removals = try await tournaments.roomRemovals(id: cup)

        #expect(removals == [RoomRemoval(userId: jonas, displayName: "Jonas", leftAt: now)])
    }

    /// The row stays a marker: the room counts as before, its epoch stands, the bracket is untouched, and the
    /// player is out by a departure of their own from then on.
    @Test func theUndoPutsNobodyBackAndLeavesAnOwnDeparture() async throws {
        let (groups, tournaments) = try await cupWithJonasOut()
        let before = try await tournaments.tournament(id: cup)
        let roomBefore = try await groups.group(id: cup)

        try await tournaments.allowBackIntoRoom(id: cup, userID: jonas)

        let after = try await tournaments.tournament(id: cup)
        let room = try await groups.group(id: cup)
        #expect(after == before, "neither the bracket nor the epoch moved")
        #expect(room.memberCount == roomBefore.memberCount && !groups.roster(of: cup).contains { $0.userId == jonas })
        #expect(tournaments.roomMarkers[cup]?[jonas] == .left)
        let standing = try await tournaments.roomRemovals(id: cup)
        #expect(standing.isEmpty, "an undone removal is gone from the list")
        #expect(logger.count(in: .tournaments, at: .info, mentioning: cup, jonas, "may come back into its room") == 1)

        try await tournaments.allowBackIntoRoom(id: cup, userID: jonas)
        #expect(tournaments.roomMarkers[cup]?[jonas] == .left, "a repeat changes nothing")
    }

    /// Somebody in the room, and somebody who left by themselves, are answered as done: the undo is of a removal.
    @Test func theUndoOfNoRemovalChangesNothing() async throws {
        let (_, tournaments) = makeWorld()
        _ = try await tournaments.start(id: cup)

        try await tournaments.allowBackIntoRoom(id: cup, userID: jonas)
        #expect(tournaments.roomMarkers[cup]?[jonas] == nil, "they were in the room")

        tournaments.markRoom(.left, for: jonas, in: cup)
        try await tournaments.allowBackIntoRoom(id: cup, userID: jonas)
        #expect(tournaments.roomMarkers[cup]?[jonas] == .left)
        let standing = try await tournaments.roomRemovals(id: cup)
        #expect(standing.isEmpty, "an own departure is no removal")
    }

    /// An operator's removal is out of the organiser's hands: not listed, and the undo is refused.
    @Test func anOperatorsRemovalIsNeitherListedNorTakenBack() async throws {
        let (_, tournaments) = try await cupWithJonasOut()
        tournaments.markRoom(.removedByOperator, for: jonas, in: cup)

        let standing = try await tournaments.roomRemovals(id: cup)
        #expect(standing.isEmpty)
        await #expect(throws: AppError.tournamentRoom(.removalNotOrganizers)) {
            try await tournaments.allowBackIntoRoom(id: cup, userID: jonas)
        }
        #expect(tournaments.roomMarkers[cup]?[jonas] == .removedByOperator)
    }

    /// The read rule, the organiser, the window, the row: in that order, for the list and for the undo.
    @Test func theRefusalsComeInTheBackendsOrder() async throws {
        let (_, tournaments) = makeWorld()

        await #expect(throws: AppError.tournamentNotFound) { try await tournaments.roomRemovals(id: "nope") }
        await #expect(throws: AppError.tournamentNotFound) { try await tournaments.allowBackIntoRoom(id: "nope", userID: jonas) }
        await #expect(throws: AppError.notOrganizer, "Marta organises it") { try await tournaments.roomRemovals(id: tableTennis) }
        await #expect(throws: AppError.notOrganizer, "before the row is looked at") {
            try await tournaments.allowBackIntoRoom(id: tableTennis, userID: "u-stranger")
        }
        await #expect(throws: AppError.tournamentRoom(.removalNotOrganizers), "registration is open: nobody is taken out") {
            try await tournaments.allowBackIntoRoom(id: cup, userID: jonas)
        }
        let whileOpen = try await tournaments.roomRemovals(id: cup)
        #expect(whileOpen.isEmpty, "the list is a read: the window refuses nothing")

        _ = try await tournaments.start(id: cup)
        await #expect(throws: AppError.tournamentRoom(.personNotInChat)) {
            try await tournaments.allowBackIntoRoom(id: cup, userID: "u-stranger")
        }

        identity.currentUserID = nil
        await #expect(throws: AppError.sessionExpired) { try await tournaments.roomRemovals(id: cup) }
        await #expect(throws: AppError.sessionExpired) { try await tournaments.allowBackIntoRoom(id: cup, userID: jonas) }
    }

    /// The other side of the undo, on the removed player's device: the return is refused while the removal
    /// stands, and theirs to make once the organiser took it back.
    @Test func aPlayerTheOrganiserLetBackComesBackByThemselves() async throws {
        let (groups, tournaments) = makeWorld()
        tournaments.markRoom(.removed, for: caller, in: tableTennis)
        await #expect(throws: AppError.tournamentRoom(.removedFromChat)) {
            try await tournaments.rejoinRoom(id: tableTennis, userID: me)
        }

        tournaments.markRoom(.left, for: caller, in: tableTennis)
        let roomAfterTheUndo = try await groups.group(id: tableTennis)
        #expect(!roomAfterTheUndo.isMember, "the undo put nobody back")

        try await tournaments.rejoinRoom(id: tableTennis, userID: me)
        let roomAfterTheReturn = try await groups.group(id: tableTennis)
        #expect(roomAfterTheReturn.isMember)
        #expect(tournaments.roomMarkers[tableTennis]?[caller] == nil)
    }
}
