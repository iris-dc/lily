import Foundation
import Testing
@testable import lily

/// The mock holds a game's times to the backend's rules: a start ahead of now, a set finish after it, and both no
/// further than the window reaches (731 days ahead, its end in). Anything else is refused as the backend's bare
/// `VALIDATION_FAILED` reaches the app, each route's own fallback, with nothing stored. An edit's new times are
/// judged like a create's; the times it sends back as stored stand (`MockEventRepositoryBegunGameTests`).
@MainActor
struct MockEventRepositoryWindowTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let repository: MockEventRepository

    init() {
        repository = MockEventRepository(now: now,
                                         identity: FakeIdentityProvider(currentUserID: TestFixtures.user.id),
                                         logger: SpyLogger())
    }

    private var latest: Date { now.addingTimeInterval(AppConfig.TimeWindow.backendFuture) }

    private func newDraft() -> EventDraft {
        .fixture(now: now, clientId: UUID().uuidString.lowercased())
    }

    @Test func aCreateAtTheWindowsEndIsStoredAndASecondPastItRefused() async throws {
        var atTheEnd = newDraft()
        atTheEnd.startsAt = latest
        #expect(try await repository.create(atTheEnd).startsAt == latest)

        var past = newDraft()
        past.startsAt = latest.addingTimeInterval(1)
        await #expect(throws: AppError.eventCreationFailed) { try await repository.create(past) }
        await #expect(throws: AppError.eventNotFound) { try await repository.event(id: past.clientId) }
    }

    @Test func aFinishPastTheWindowRefusesTheCreate() async throws {
        var draft = newDraft()
        draft.endsAt = latest.addingTimeInterval(1)
        await #expect(throws: AppError.eventCreationFailed) { try await repository.create(draft) }

        draft.endsAt = latest
        #expect(try await repository.create(draft).endsAt == latest)
    }

    /// The lower end is the backend's `@Future` on the start, a create's and an edit's alike: a start at now or
    /// before it is refused, a second ahead is taken.
    @Test func aStartNotAheadOfNowIsRefused() async throws {
        var draft = newDraft()
        for start in [now, now.addingTimeInterval(-.hour), now.addingTimeInterval(-AppConfig.TimeWindow.backendPast - 1)] {
            draft.startsAt = start
            await #expect(throws: AppError.eventCreationFailed) { try await repository.create(draft) }
        }
        draft.startsAt = now.addingTimeInterval(1)
        let created = try await repository.create(draft)

        var edit = EventDraft(editing: created, currencyCode: EventDraft.testCurrencyCode)
        edit.startsAt = now.addingTimeInterval(-.hour)
        await #expect(throws: AppError.eventUpdateFailed) { try await repository.update(id: created.id, edit) }
        #expect(try await repository.event(id: created.id).startsAt == created.startsAt)
    }

    /// A set finish lies after the start at the second the backend stores, or the game is refused.
    @Test func aFinishNotAfterTheStartIsRefused() async throws {
        var draft = newDraft()
        for finish in [draft.startsAt, draft.startsAt.addingTimeInterval(0.5), draft.startsAt.addingTimeInterval(-60)] {
            draft.endsAt = finish
            await #expect(throws: AppError.eventCreationFailed) { try await repository.create(draft) }
        }
        draft.endsAt = draft.startsAt.addingTimeInterval(1)
        #expect(try await repository.create(draft).endsAt == draft.endsAt)
    }

    /// What the form accepts, the mock stores: the form's latest time lies inside the backend's window.
    @Test func whatTheFormTakesTheMockStores() async throws {
        var draft = newDraft()
        draft.startsAt = EventDraft.latestTime(now: now)
        draft.endsAt = draft.startsAt
        #expect(draft.issues(now: now) == [.endsBeforeStart])
        draft.endsAt = nil
        #expect(draft.issues(now: now).isEmpty)

        #expect(try await repository.create(draft).id == draft.clientId)
    }

    /// An edit moves the start or the finish only inside the window, and a refused one leaves the game as it was.
    @Test func anEditIsHeldToTheWindowAndARefusedOneChangesNothing() async throws {
        let created = try await repository.create(newDraft())
        var edit = EventDraft(editing: created, currencyCode: EventDraft.testCurrencyCode)

        edit.startsAt = latest.addingTimeInterval(60)
        await #expect(throws: AppError.eventUpdateFailed) { try await repository.update(id: created.id, edit) }
        #expect(try await repository.event(id: created.id).startsAt == created.startsAt)

        edit.startsAt = created.startsAt
        edit.endsAt = latest.addingTimeInterval(60)
        await #expect(throws: AppError.eventUpdateFailed) { try await repository.update(id: created.id, edit) }

        edit.endsAt = latest
        #expect(try await repository.update(id: created.id, edit).endsAt == latest)
    }

    /// A finish that is not after the start is judged before the event is read, as the backend judges it before
    /// any read; the window is judged against the stored times, so an edit of no game is not found first.
    @Test func theFinishIsJudgedBeforeTheEventIsReadAndTheWindowAfter() async throws {
        var draft = newDraft()
        draft.endsAt = draft.startsAt
        await #expect(throws: AppError.eventUpdateFailed) { try await repository.update(id: "no-such-event", draft) }

        draft.endsAt = nil
        draft.startsAt = latest.addingTimeInterval(60)
        await #expect(throws: AppError.eventNotFound) { try await repository.update(id: "no-such-event", draft) }
    }
}
