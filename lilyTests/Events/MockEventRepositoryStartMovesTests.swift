import Foundation
import Testing
@testable import lily

/// The mock counts the moves of an event's start as the backend does: six within a day, the seventh refused with
/// the wait until the oldest is a day old, and an edit that keeps the start never held to it.
@MainActor
struct MockEventRepositoryStartMovesTests {
    private let clock = DateClock()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()

    private func makeRepository() -> MockEventRepository {
        let clock = clock
        return MockEventRepository(now: clock.now, clock: { clock.now }, identity: identity, logger: logger)
    }

    /// A game the caller hosts, a week ahead.
    private func hostedGame(in repository: MockEventRepository) async throws -> SportEvent {
        var draft = EventDraft.fixture(now: clock.now, clientId: UUID().uuidString.lowercased())
        draft.startsAt = clock.now.addingTimeInterval(7 * .day)
        return try await repository.create(draft)
    }

    /// Moves the start by an hour, `count` times, a minute apart; answers the game as it then stands.
    private func moveStart(of event: SportEvent,
                           times count: Int,
                           in repository: MockEventRepository) async throws -> SportEvent {
        var current = event
        for _ in 0..<count {
            var edit = EventDraft(editing: current)
            edit.startsAt = current.startsAt.addingTimeInterval(.hour)
            current = try await repository.update(id: current.id, edit)
            clock.advance(by: .minute)
        }
        return current
    }

    @Test func theSeventhMoveOfADayIsRefusedWithItsWait() async throws {
        let repository = makeRepository()
        let game = try await hostedGame(in: repository)
        let firstMoveAt = clock.now
        let moved = try await moveStart(of: game, times: AppConfig.Events.maxStartMovesPerDay, in: repository)

        var seventh = EventDraft(editing: moved)
        seventh.startsAt = moved.startsAt.addingTimeInterval(.hour)
        let wait = TimeInterval.day - clock.now.timeIntervalSince(firstMoveAt)
        await #expect(throws: AppError.startMovesSpent(retryAfter: wait)) {
            try await repository.update(id: moved.id, seventh)
        }
        #expect(try await repository.event(id: moved.id) == moved, "a refused move changes nothing")
        #expect(logger.count(in: .events, at: .info, mentioning: "moved 6 times within a day") == 1)
    }

    /// The rest of the form still saves: the start sent back as stored is no move.
    @Test func anEditThatKeepsTheStartIsTakenAfterTheMovesAreSpent() async throws {
        let repository = makeRepository()
        let game = try await hostedGame(in: repository)
        let moved = try await moveStart(of: game, times: AppConfig.Events.maxStartMovesPerDay, in: repository)
        var retitled = EventDraft(editing: moved)
        retitled.title = "Retitled"

        let updated = try await repository.update(id: moved.id, retitled)

        #expect(updated.title == "Retitled" && updated.startsAt == moved.startsAt)
    }

    /// The allowance rolls: once the oldest move is a day old, the start moves again.
    @Test func aMoveIsTakenAgainOnceTheOldestIsADayOld() async throws {
        let repository = makeRepository()
        let game = try await hostedGame(in: repository)
        let moved = try await moveStart(of: game, times: AppConfig.Events.maxStartMovesPerDay, in: repository)
        clock.advance(by: .day)
        var again = EventDraft(editing: moved)
        again.startsAt = moved.startsAt.addingTimeInterval(.hour)

        let updated = try await repository.update(id: moved.id, again)

        #expect(updated.startsAt == again.startsAt)
    }

    /// An edit that keeps the start counts for nothing, however many there are.
    @Test func editsThatKeepTheStartAreNotCounted() async throws {
        let repository = makeRepository()
        var game = try await hostedGame(in: repository)
        for index in 0..<(AppConfig.Events.maxStartMovesPerDay + 2) {
            var edit = EventDraft(editing: game)
            edit.title = "Title \(index)"
            game = try await repository.update(id: game.id, edit)
        }
        var move = EventDraft(editing: game)
        move.startsAt = game.startsAt.addingTimeInterval(.hour)

        #expect(try await repository.update(id: game.id, move).startsAt == move.startsAt)
    }
}
