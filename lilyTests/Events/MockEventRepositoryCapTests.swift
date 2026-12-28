import Foundation
import Testing
@testable import lily

/// The mock holds a host to the backend's cap on upcoming events (`EVENT_LIMIT`): the games the caller hosts that
/// start after now are counted, a new one over the cap is refused, a replay never is, and a game that has started
/// gives its place back for good. A game starts as it does on the backend, by the clock passing its start: no edit
/// can move a start behind now, and none moves the start of a game that began.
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

    /// A game that began keeps its start: no edit brings it back among the upcoming, so it never takes a place
    /// again, at the cap or below it. An edit that leaves a game upcoming takes none and goes through.
    @Test func aStartedGameNeverComesBackToTakeAPlace() async throws {
        let drafts = try await hostTheMost()
        let first = try await repository.event(id: try #require(drafts.first).clientId)
        clock.advance(by: 2 * .hour)
        var ahead = EventDraft(editing: first)
        ahead.startsAt = clock.now.addingTimeInterval(.day)

        await #expect(throws: AppError.overtaken(.eventBegan)) { try await repository.update(id: first.id, ahead) }
        #expect(try await repository.event(id: first.id).startsAt == first.startsAt)
        _ = try await repository.create(newDraft())
        await #expect(throws: AppError.eventLimit, "the place it gave back is taken once") {
            try await repository.create(newDraft())
        }

        let upcoming = try await repository.event(id: try #require(drafts.last).clientId)
        var retitled = EventDraft(editing: upcoming)
        retitled.title = "Retitled"
        #expect(try await repository.update(id: upcoming.id, retitled).title == "Retitled")
    }
}
