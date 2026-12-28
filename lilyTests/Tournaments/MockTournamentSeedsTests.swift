import Foundation
import Testing
@testable import lily

/// A seed is an entry's place in registration order, numbered by the backend on every read: an entry that goes
/// renumbers the ones behind it, and the next one takes the place after the last. The mock numbers the same way.
@MainActor
struct MockTournamentSeedsTests {
    private static let clock = Date(timeIntervalSince1970: 1_800_000_000)
    private let identity = FakeIdentityProvider(currentUserID: "mock-apple")
    private let logger = SpyLogger()
    private let repository: MockTournamentRepository

    init() {
        let groups = MockGroupRepository(identity: identity, logger: logger, now: { Self.clock })
        repository = MockTournamentRepository(groups: groups, identity: identity, logger: logger, now: { Self.clock })
    }

    /// An open tournament of four players that the caller organises and has not entered.
    private func seedOpen(id: String) {
        let entries = (1...4).map { seed in
            TournamentEntry.fixture(id: "p\(seed)", name: "P\(seed)", captainUserId: "seed-\(seed)", seed: seed)
        }
        let tournament = Tournament.fixture(id: id,
                                            entryCount: entries.count,
                                            startsAt: Self.clock.addingTimeInterval(.day),
                                            organizerUserId: MockTournamentFixtures.callerMarker)
        repository.details[id] = .fixture(tournament: tournament, entries: entries)
    }

    @Test func aRemovedEntryRenumbersTheOnesBehindIt() async throws {
        seedOpen(id: "open")

        try await repository.removeEntry(id: "open", entryID: "p2")

        let after = try await repository.tournament(id: "open")
        #expect(after.entries.map(\.id) == ["p1", "p3", "p4"] && after.entries.map(\.seed) == [1, 2, 3])
    }

    @Test func aPlayerWhoLeavesRenumbersAndTheNextEntryTakesTheLastPlace() async throws {
        seedOpen(id: "open")

        _ = try await repository.leave(id: "open", entryID: "p1", userID: "seed-1")
        let entered = try await repository.join(id: "open", teamName: nil)

        let after = try await repository.tournament(id: "open")
        #expect(entered.seed == 4, "three stand, so the caller is the fourth")
        #expect(after.entries.map(\.seed) == [1, 2, 3, 4] && after.entries.last?.id == entered.id)
        #expect(after.entries.first?.id == "p2")
    }
}
