import Foundation
import Testing
@testable import lily

/// An open tournament's stored start through an edit, as the backend judges it: sent back as it is stored, the
/// start is no new instant and is held neither to the window nor to the future; moved, it is one.
@MainActor
struct MockTournamentStoredStartTests {
    private static let clock = Date(timeIntervalSince1970: 1_800_000_000)
    private let identity = FakeIdentityProvider(currentUserID: "mock-apple")
    private let logger = SpyLogger()
    private let repository: MockTournamentRepository

    init() {
        let groups = MockGroupRepository(identity: identity, logger: logger, now: { Self.clock })
        repository = MockTournamentRepository(groups: groups, identity: identity, logger: logger, now: { Self.clock })
    }

    private var now: Date { Self.clock }
    private var latest: Date { now.addingTimeInterval(AppConfig.TimeWindow.backendFuture) }

    /// An open tournament the caller organises, stored as given: what a row written before the rule may hold.
    private func seedOpen(id: String, startsAt: Date, registrationClosesAt: Date?) -> Tournament {
        let tournament = Tournament.fixture(id: id,
                                            entryCount: 0,
                                            startsAt: startsAt,
                                            registrationClosesAt: registrationClosesAt,
                                            organizerUserId: MockTournamentFixtures.callerMarker)
        repository.details[id] = .fixture(tournament: tournament, entries: [])
        return tournament
    }

    /// An open edit keeps the stored start, behind now or past the window alike: the organiser whose players are
    /// arriving, the start ten minutes gone, still corrects the description. A start that moves is a new instant.
    @Test func anOpenEditKeepsTheStoredStartWhereverItLies() async throws {
        let gone = seedOpen(id: "gone", startsAt: now.addingTimeInterval(-10 * .minute), registrationClosesAt: nil)
        var late = TournamentDraft(editing: gone)
        late.description = "Court 3, behind the hall"
        let corrected = try await repository.update(id: gone.id, late).tournament
        #expect(corrected.description == "Court 3, behind the hall" && corrected.startsAt == gone.startsAt)

        late.startsAt = gone.startsAt.addingTimeInterval(.minute)
        await #expect(throws: AppError.tournamentUpdateFailed) { try await repository.update(id: gone.id, late) }

        let far = seedOpen(id: "far", startsAt: latest.addingTimeInterval(30 * .day), registrationClosesAt: nil)
        var edit = TournamentDraft(editing: far)
        edit.name = "Renamed cup"
        #expect(try await repository.update(id: far.id, edit).tournament.name == "Renamed cup")

        edit.startsAt = far.startsAt.addingTimeInterval(.day)
        await #expect(throws: AppError.tournamentUpdateFailed) { try await repository.update(id: far.id, edit) }
    }

    /// A start stored outside 2020 to 2100 is not kept by sending it back: the edit that touches it sends a new one.
    @Test func anOpenEditDoesNotKeepAStartStoredOutsideTheKeptRange() async throws {
        let after = AppConfig.TimeWindow.keptUntil.addingTimeInterval(1)
        let tournament = seedOpen(id: "ancient", startsAt: after, registrationClosesAt: nil)
        var edit = TournamentDraft(editing: tournament)
        edit.name = "Renamed cup"

        await #expect(throws: AppError.tournamentUpdateFailed) { try await repository.update(id: tournament.id, edit) }

        edit.startsAt = latest
        #expect(try await repository.update(id: tournament.id, edit).tournament.name == "Renamed cup")
    }

    /// What the edit form lets through for a tournament whose start has passed, the mock stores.
    @Test func whatTheEditFormTakesTheMockStores() async throws {
        let gone = seedOpen(id: "gone", startsAt: now.addingTimeInterval(-10 * .minute), registrationClosesAt: nil)
        let rules = TournamentDraft.Rules.editing(entryCount: 0, storedStart: gone.startsAt)
        var draft = TournamentDraft(editing: gone)
        draft.name = "Renamed cup"

        #expect(draft.issues(now: now, rules: rules).isEmpty)
        #expect(try await repository.update(id: gone.id, draft).tournament.name == "Renamed cup")
    }
}
