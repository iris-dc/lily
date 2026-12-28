import Foundation
import Testing
@testable import lily

/// A player added by hand, on the mock and on the wire. The mock judges an add in the backend's order: the name, the
/// entry, who may act, the add's own id, the team's room, the registration window; and no room moves, since a
/// hand-added player has no account. The fixtures: the Kickers Cup (the caller organises it, five a side, "Görli
/// Giants" full, "Canal Side FC" three of five) and the Tempelhof Sevens (the caller captains "Night Owls", six of
/// seven; the other teams are not theirs).
@MainActor
struct MockTournamentManualMemberTests {
    private let identity = FakeIdentityProvider(currentUserID: "mock-apple")
    private let logger = SpyLogger()
    private let clock: DateClock
    private let groups: MockGroupRepository
    private let repository: MockTournamentRepository
    private let cup = MockTournamentFixtures.kickersCupID
    private let sevens = MockTournamentFixtures.tempelhofSevensID
    private let addID = "3F2504E0-4F89-11D3-9A0C-0305E82C3301"

    init() {
        let clock = DateClock()
        self.clock = clock
        groups = MockGroupRepository(identity: identity, logger: logger, now: { clock.now })
        repository = MockTournamentRepository(groups: groups, identity: identity, logger: logger, now: { clock.now })
    }

    private var giants: String { MockTournamentFixtures.entryID(tournamentID: cup, index: 0) }
    private var canalSide: String { MockTournamentFixtures.entryID(tournamentID: cup, index: 1) }
    private var rovers: String { MockTournamentFixtures.entryID(tournamentID: sevens, index: 0) }
    private var nightOwls: String {
        MockTournamentFixtures.entryID(tournamentID: sevens, index: MockTournamentFixtures.sevensTeams.count)
    }

    private func add(_ name: String = "Ola Zimna", to entryID: String, of id: String) async throws -> TournamentEntry {
        try await repository.addMember(id: id, entryID: entryID, name: name, clientMemberID: addID)
    }

    @Test func theOrganiserAddsAPlayerByNameAndNoRoomMoves() async throws {
        let before = try #require(repository.details[cup])
        let room = try #require(groups.find(cup)).memberCount

        let entry = try await add("  Ola Zimna ", to: canalSide, of: cup)

        let added = try #require(entry.members.last)
        #expect(added == EntryMember(userId: EntryMember.manualID(forClientMemberID: addID),
                                     displayName: "Ola Zimna",
                                     manual: true))
        #expect(entry.memberCount == 4 && entry.captainUserId == MockGroupFixtures.memberID(for: "Aiko"))
        let stored = try #require(repository.details[cup])
        #expect(stored.entries.first { $0.id == canalSide }?.members.last == added, "the stored detail lists the player")
        #expect(stored.tournament.entryCount == before.tournament.entryCount, "a player is no entry")
        #expect(groups.find(cup)?.memberCount == room, "no account, so no room row")
        #expect(logger.count(in: .tournaments, at: .info, mentioning: "by hand", canalSide) == 1)
    }

    /// The add's own id names one player however often it is sent, also once the team is full by now.
    @Test func aRepeatedAddAnswersTheEntryAsItStands() async throws {
        let first = try await add(to: nightOwls, of: sevens)
        #expect(first.memberCount == 7, "the last seat")

        let repeated = try await add(to: nightOwls, of: sevens)

        #expect(repeated == first)
        #expect(repository.details[sevens]?.entries.first { $0.id == nightOwls }?.memberCount == 7)
        #expect(logger.count(in: .tournaments, at: .info, mentioning: "already", nightOwls) == 1)
    }

    @Test func aCaptainAddsToTheirOwnTeamAndReadsThemselvesInTheAnswer() async throws {
        let entry = try await add(to: nightOwls, of: sevens)

        #expect(entry.isCaptain("mock-apple") && entry.contains(userID: "mock-apple"), "the marker never leaves the mock")
        #expect(entry.members.count { $0.isManual } == 2, "Kuba and the new player")
    }

    @Test func aNameTheBackendWouldRefuseIsJudgedFirst() async {
        let tooLong = String(repeating: "a", count: AppConfig.Tournaments.teamNameLength.upperBound + 1)
        for name in ["", "   ", "A", tooLong] {
            await #expect(throws: AppError.tournamentActionFailed, "\(name.count) characters") {
                try await add(name, to: "no-such-entry", of: cup)
            }
        }
        #expect(repository.details[cup]?.entries.map(\.memberCount) == [5, 3, 2, 1], "nothing was added")
    }

    @Test func anAddIsRefusedForAnEntryThatIsNotThereOrNotTheirsAndForAFullTeam() async {
        await #expect(throws: AppError.entryNotFound) { try await add(to: "no-such-entry", of: cup) }
        await #expect(throws: AppError.tournamentRemoval(.notTheirTeam), "neither its captain nor the organiser") {
            try await add(to: rovers, of: sevens)
        }
        await #expect(throws: AppError.teamFull) { try await add(to: giants, of: cup) }
        await #expect(throws: AppError.tournamentNotFound) { try await add(to: canalSide, of: "no-such-tournament") }
        #expect(logger.count(in: .tournaments, at: .info, mentioning: "by hand") == 0)
    }

    /// Who may act is judged before the team's room, the room before the window.
    @Test func anAddAfterTheDeadlineIsRefusedAsClosed() async {
        clock.advance(by: 8 * .day)

        await #expect(throws: AppError.registrationClosed, "the cup's deadline is seven days ahead") {
            try await add(to: canalSide, of: cup)
        }
        await #expect(throws: AppError.teamFull, "a full team is refused as full, open or not") {
            try await add(to: giants, of: cup)
        }
        #expect(repository.details[cup]?.entries.map(\.memberCount) == [5, 3, 2, 1])
    }

    @Test func aGuestIsRefusedBeforeAnythingIsRead() async {
        identity.currentUserID = nil

        await #expect(throws: AppError.sessionExpired) { try await add(to: canalSide, of: cup) }
    }

    /// Laurel's `EntryMemberResponse`: `manual` is present, true, only for a hand-added player, under a `manual#` id.
    @Test func anEntryWithAHandAddedPlayerDecodes() throws {
        let json = """
        {"id":"01K6QZ3F8X2M4N6P8R0T2V4W6Y","tournamentId":"7c9e6679-7425-40de-944b-e07fc1f90ae7",
         "name":"Kreuzberg FC","captainUserId":"sub-1",
         "members":[{"userId":"sub-1","displayName":"Marta"},
                    {"userId":"manual#01k6qz3f8x2m4n6p8r0t2v4w6z","displayName":"Ola Zimna","manual":true}],
         "seed":1,"status":"registered","createdAt":"2026-10-04T12:00:00Z"}
        """

        let entry = try ContractSamples.decode(TournamentEntry.self, from: json)

        #expect(entry.members.map(\.isManual) == [false, true])
        #expect(entry.members.last == EntryMember(userId: "manual#01k6qz3f8x2m4n6p8r0t2v4w6z",
                                                  displayName: "Ola Zimna",
                                                  manual: true))
        #expect(entry.isCaptain("sub-1") && entry.memberCount == 2)
    }
}
