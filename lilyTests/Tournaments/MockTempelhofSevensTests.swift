import Foundation
import Testing
@testable import lily

/// The mock's Tempelhof Sevens: the tournament in which the caller captains a team, so team management has a
/// fixture to stand on; and the mock's rule that a hand-added player has no place in the room.
@MainActor
struct MockTempelhofSevensTests {
    private static let clock = Date(timeIntervalSince1970: 1_800_000_000)
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let groups: MockGroupRepository
    private let repository: MockTournamentRepository
    private let id = MockTournamentFixtures.tempelhofSevensID

    init() {
        let now = Self.clock
        groups = MockGroupRepository(identity: identity, logger: logger, now: { now })
        repository = MockTournamentRepository(groups: groups, identity: identity, logger: logger, now: { now })
    }

    /// Six of seven in, the caller their captain, one of them added by hand; registration is open, so the team is
    /// the caller's to manage.
    @Test func theCallerCaptainsATeamOfSixWithOneHandAddedPlayer() async throws {
        let detail = try await repository.tournament(id: id)
        let team = try #require(detail.entry(id: detail.tournament.myEntryId ?? ""))

        #expect(detail.tournament.teamSize == 7 && detail.tournament.status == .registration)
        #expect(team.name == MockTournamentFixtures.callerTeamName && team.memberCount == 6)
        #expect(team.isCaptain(TestFixtures.user.id) && !team.isFull(teamSize: 7))
        #expect(team.members.filter(\.isManual).map(\.displayName) == [MockTournamentFixtures.callerHandAddedTeammate])
        #expect(detail.registeredEntries.count == 3 && detail.tournament.organizerName == "Aiko")
    }

    /// The room lists the players with accounts and the organiser; the hand-added player has no row in it, and
    /// removing them moves nothing in the room.
    @Test func aHandAddedPlayerIsNoRoomMember() async throws {
        let room = try #require(groups.find(id))
        let rosterBefore = try await groups.members(id: id)
        #expect(room.memberCount == 10, "nine players with accounts and the organiser")
        #expect(!rosterBefore.contains { $0.displayName == MockTournamentFixtures.callerHandAddedTeammate })

        let detail = try await repository.tournament(id: id)
        let team = try #require(detail.entry(id: detail.tournament.myEntryId ?? ""))
        let handAdded = try #require(team.members.first(where: { $0.isManual }))
        let remaining = try await repository.leave(id: id, entryID: team.id, userID: handAdded.userId)

        #expect(remaining?.memberCount == 5)
        #expect(groups.find(id)?.memberCount == 10, "nobody left the room")
        #expect(try await repository.tournament(id: id).tournament.channelEpoch == detail.tournament.channelEpoch)
    }
}
