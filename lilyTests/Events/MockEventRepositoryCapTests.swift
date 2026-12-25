import Foundation
import Testing
@testable import lily

/// The mock holds a host to the backend's cap on upcoming events (`EVENT_LIMIT`): the games the caller hosts that
/// start after now are counted, a new one over the cap is refused, a replay never is, and a game that has started
/// gives its place back. A game starts as it does on the backend, by the clock passing its start: no edit can move
/// a start behind now.
@MainActor
struct MockEventRepositoryCapTests {
    private let clock = DateClock()
    private let repository: MockEventRepository

    init() {
        let clock = clock
        repository = MockEventRepository(now: clock.now,
                                         clock: { clock.now },
                                         identity: FakeIdentityProvider(currentUserID: TestFixtures.user.id),
                                         logger: SpyLogger())
    }

    /// A draft starting `lead` from now, under an id of its own.
    private func newDraft(startingIn lead: TimeInterval = 2 * .day) -> EventDraft {
        var draft = EventDraft.fixture(now: clock.now, clientId: UUID().uuidString.lowercased())
        draft.startsAt = clock.now.addingTimeInterval(lead)
        return draft
    }

    /// As many upcoming games as one account may host, each under an id of its own; the drafts they were made from.
    /// The first starts in an hour, the others in two days.
    private func hostTheMost() async throws -> [EventDraft] {
        var drafts: [EventDraft] = []
        for index in 0..<AppConfig.Events.maxHostedUpcoming {
            let draft = newDraft(startingIn: index == 0 ? .hour : 2 * .day)
            _ = try await repository.create(draft)
            drafts.append(draft)
        }
        return drafts
    }

    /// The feed's games are other hosts' and take none of the caller's places: all thirty are made, and the next
    /// is refused with nothing stored.
    @Test func oneMoreThanTheMostIsRefusedAndNothingIsStored() async throws {
        let drafts = try await hostTheMost()
        let extra = newDraft()

        #expect(drafts.count == 30)
        await #expect(throws: AppError.eventLimit) { try await repository.create(extra) }
        await #expect(throws: AppError.eventNotFound) { try await repository.event(id: extra.clientId) }
    }

    /// A create that landed and is sent again is answered with the stored game, at the cap as below it.
    @Test func aReplayAtTheCapAnswersTheStoredGame() async throws {
        let drafts = try await hostTheMost()
        let first = try #require(drafts.first)

        let replayed = try await repository.create(first)

        #expect(replayed.id == first.clientId)
    }

    /// A game that has started is no longer upcoming, so the place it held is free for another, and for one alone.
    @Test func aGameThatHasStartedGivesItsPlaceBack() async throws {
        _ = try await hostTheMost()
        await #expect(throws: AppError.eventLimit) { try await repository.create(newDraft()) }

        clock.advance(by: 2 * .hour)
        let created = try await repository.create(newDraft())

        #expect(created.hostUserId == TestFixtures.user.id)
        await #expect(throws: AppError.eventLimit) { try await repository.create(newDraft()) }
    }

    /// An edit that moves a started game ahead of now takes a place: at the cap it is refused and the game stays as
    /// it was; an edit that leaves a game upcoming takes none and goes through.
    @Test func movingAStartedGameAheadOfNowIsRefusedAtTheCap() async throws {
        let drafts = try await hostTheMost()
        let first = try await repository.event(id: try #require(drafts.first).clientId)
        clock.advance(by: 2 * .hour)
        _ = try await repository.create(newDraft())
        var ahead = EventDraft(editing: first)
        ahead.startsAt = clock.now.addingTimeInterval(.day)

        await #expect(throws: AppError.eventLimit) { try await repository.update(id: first.id, ahead) }
        #expect(try await repository.event(id: first.id).startsAt == first.startsAt)

        let upcoming = try await repository.event(id: try #require(drafts.last).clientId)
        var retitled = EventDraft(editing: upcoming)
        retitled.title = "Retitled"
        #expect(try await repository.update(id: upcoming.id, retitled).title == "Retitled")
    }

    /// Below the cap the same edit goes through: the started game is upcoming again and counts.
    @Test func belowTheCapAStartedGameMovesAheadAndCountsAgain() async throws {
        let drafts = try await hostTheMost()
        let first = try await repository.event(id: try #require(drafts.first).clientId)
        clock.advance(by: 2 * .hour)
        var ahead = EventDraft(editing: first)
        ahead.startsAt = clock.now.addingTimeInterval(.day)

        #expect(try await repository.update(id: first.id, ahead).startsAt == ahead.startsAt)
        await #expect(throws: AppError.eventLimit) { try await repository.create(newDraft()) }
    }
}
