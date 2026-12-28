import Foundation
import Testing
@testable import lily

/// The mock judges an edit's times against the stored ones, as the backend does: a start sent back as stored stands
/// whatever the hour, the start of a game that began moves no more, and a finish is kept as stored or lies in the
/// window. The launch's begun game (`-mock-begun-game`) is such a game from the first read. A game that began is
/// listed where the backend lists it: in the history, not on Home or Explore.
@MainActor
struct MockEventRepositoryBegunGameTests {
    private let clock = DateClock()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()

    private func makeRepository(hostedGame: MockHostedGame? = nil) -> MockEventRepository {
        let clock = clock
        return MockEventRepository(now: clock.now,
                                   clock: { clock.now },
                                   identity: identity,
                                   logger: logger,
                                   hostedGame: hostedGame)
    }

    /// A game made an hour ahead, then left behind by the clock.
    private func begunGame(in repository: MockEventRepository) async throws -> SportEvent {
        var draft = EventDraft.fixture(now: clock.now, clientId: UUID().uuidString.lowercased())
        draft.startsAt = clock.now.addingTimeInterval(.hour)
        let created = try await repository.create(draft)
        clock.advance(by: 2 * .hour)
        return created
    }

    @Test func aBegunGameTakesANewTitlePlaceAndSpotsWithItsStartSentBack() async throws {
        let repository = makeRepository()
        let begun = try await begunGame(in: repository)
        var edit = EventDraft(editing: begun)
        edit.title = "Retitled"
        edit.capacity = 12

        let updated = try await repository.update(id: begun.id, edit)

        #expect(updated.title == "Retitled" && updated.capacity == 12 && updated.startsAt == begun.startsAt)
    }

    /// Ahead of now or behind it, by a day or by a second: another start is refused and the game stays as it was.
    @Test func theStartOfABegunGameMovesNoMore() async throws {
        let repository = makeRepository()
        let begun = try await begunGame(in: repository)
        for offset in [TimeInterval.day + 2 * .hour, 1, -60] {
            let moved = begun.startsAt.addingTimeInterval(offset)
            var edit = EventDraft(editing: begun)
            edit.startsAt = moved
            edit.title = "Moved"
            await #expect(throws: AppError.overtaken(.eventBegan)) { try await repository.update(id: begun.id, edit) }
        }
        #expect(try await repository.event(id: begun.id) == begun)
    }

    /// The stored start is compared at the second, as the backend stores it.
    @Test func theSameSecondIsTheSameStart() async throws {
        let repository = makeRepository()
        let begun = try await begunGame(in: repository)
        var edit = EventDraft(editing: begun)
        edit.startsAt = begun.startsAt.addingTimeInterval(0.4)
        edit.title = "Retitled"

        #expect(try await repository.update(id: begun.id, edit).title == "Retitled")
    }

    /// Before the game begins its start moves, to a moment ahead of now.
    @Test func anUpcomingGamesStartStillMoves() async throws {
        let repository = makeRepository()
        var draft = EventDraft.fixture(now: clock.now, clientId: UUID().uuidString.lowercased())
        draft.startsAt = clock.now.addingTimeInterval(.hour)
        let created = try await repository.create(draft)
        var edit = EventDraft(editing: created)
        edit.startsAt = clock.now.addingTimeInterval(.day)

        #expect(try await repository.update(id: created.id, edit).startsAt == edit.startsAt)
    }

    /// A begun game's finish may be set while it runs: a new finish only has to lie in the window.
    @Test func aBegunGameTakesAFinish() async throws {
        let repository = makeRepository()
        let begun = try await begunGame(in: repository)
        var edit = EventDraft(editing: begun)
        edit.endsAt = clock.now.addingTimeInterval(.hour)

        #expect(try await repository.update(id: begun.id, edit).endsAt == edit.endsAt)
        edit.endsAt = begun.startsAt
        await #expect(throws: AppError.eventUpdateFailed, "a finish at the start") {
            try await repository.update(id: begun.id, edit)
        }
    }

    /// Somebody else's begun game is refused for who asks, before its times are judged.
    @Test func theHostIsAskedBeforeTheTimes() async throws {
        let repository = makeRepository()
        let begun = try await begunGame(in: repository)
        identity.currentUserID = "someone-else"
        var edit = EventDraft(editing: begun)
        edit.startsAt = clock.now.addingTimeInterval(.day)

        await #expect(throws: AppError.notHost) { try await repository.update(id: begun.id, edit) }
    }

    /// The backend lists the games that have not started on Explore and among the caller's own, and the ones that
    /// have in the history: a game the clock left behind moves from the first two to the third.
    @Test func aGameThatBeganIsListedInTheHistoryAlone() async throws {
        let repository = makeRepository()
        var draft = EventDraft.fixture(now: clock.now, clientId: UUID().uuidString.lowercased())
        draft.startsAt = clock.now.addingTimeInterval(.hour)
        let created = try await repository.create(draft)
        #expect(try await repository.events(in: .joined, near: nil).contains { $0.id == created.id })
        #expect(try await repository.events(in: .upcoming, near: nil).contains { $0.id == created.id })
        #expect(try await repository.events(in: .past, near: nil).contains { $0.id == created.id } == false)

        clock.advance(by: .hour)
        #expect(try await repository.events(in: .joined, near: nil).contains { $0.id == created.id }, "at its start")
        clock.advance(by: 1)

        #expect(try await repository.events(in: .joined, near: nil).contains { $0.id == created.id } == false)
        #expect(try await repository.events(in: .upcoming, near: nil).contains { $0.id == created.id } == false)
        #expect(try await repository.page(of: .joined, after: nil).items.contains { $0.id == created.id } == false)
        #expect(try await repository.events(in: .past, near: nil).first?.id == created.id, "the latest begun leads")
    }

    /// `-mock-begun-game`: the game the caller hosts began an hour before the launch: in the history, where its
    /// host finds it, and editable.
    @Test func theLaunchesBegunGameIsTheCallersAndBegan() async throws {
        let repository = makeRepository(hostedGame: .begun)

        let game = try await repository.event(id: MockEventFixtures.hostedGameID)
        #expect(game.isHosted(by: TestFixtures.user.id) && game.startsAt == clock.now.addingTimeInterval(-.hour))
        #expect(try await repository.events(in: .joined, near: nil).contains { $0.id == game.id } == false)
        #expect(try await repository.events(in: .upcoming, near: nil).contains { $0.id == game.id } == false)
        #expect(try await repository.events(in: .past, near: nil).first?.id == game.id)
        var edit = EventDraft(editing: game)
        edit.title = "Thursday futsal, hall two"
        #expect(try await repository.update(id: game.id, edit).title == "Thursday futsal, hall two")
        edit.startsAt = clock.now.addingTimeInterval(.day)
        await #expect(throws: AppError.overtaken(.eventBegan)) { try await repository.update(id: game.id, edit) }
    }

    @Test func theArgumentsNameTheHostedGame() {
        #expect(MockHostedGame(arguments: ["-mock-events"]) == nil)
        #expect(MockHostedGame(arguments: ["-mock-events", "-mock-hosted-game"]) == .upcoming)
        #expect(MockHostedGame(arguments: ["-mock-begun-game"]) == .begun)
        #expect(MockHostedGame(arguments: ["-mock-hosted-game", "-mock-begun-game"]) == .begun)
        let ahead = MockEventFixtures.hostedGame(now: clock.now, hostUserId: "u")
        #expect(ahead.startsAt > clock.now && ahead.id == MockEventFixtures.hostedGameID)
    }

    /// `-mock-hosted-game`: the game stands among the caller's own by its start, as the backend lists them.
    @Test func theLaunchesHostedGameStandsByItsStart() async throws {
        let repository = makeRepository(hostedGame: .upcoming)

        let joined = try await repository.events(in: .joined, near: nil)

        #expect(joined.contains { $0.id == MockEventFixtures.hostedGameID })
        #expect(joined.map(\.startsAt) == joined.map(\.startsAt).sorted())
    }
}
