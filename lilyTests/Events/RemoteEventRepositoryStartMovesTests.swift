import Foundation
import Testing
@testable import lily

/// The backend takes six moves of a game's start in a day and answers the seventh with a 429 whose wait runs to
/// the day's end; the repository says that as the start's allowance, not as the transport's throttle.
@MainActor
struct RemoteEventRepositoryStartMovesTests {
    private let client = FakeAPIClient()
    private let event = MockEventFixtures.make(now: .now, count: 1)[0]

    private var repository: RemoteEventRepository { RemoteEventRepository(client: client) }

    /// A 429 on an edit that names a long wait is the day's moves of the start used up: said as that, with the
    /// wait. A moment's throttle, or one that names no wait, stays the transport's.
    @Test func aLongWaitOnAnEditIsTheStartsAllowance() async {
        let body = APIErrorBody(code: "RATE_LIMITED", message: "m")
        client.error = APIError.http(status: 429, body: body, retryAfter: 18 * .hour)
        await #expect(throws: AppError.startMovesSpent(retryAfter: 18 * .hour)) {
            try await repository.update(id: event.id, EventDraft(editing: event))
        }
        client.error = APIError.http(status: 429, body: body, retryAfter: 2)
        await #expect(throws: AppError.rateLimited(retryAfter: 2)) {
            try await repository.update(id: event.id, EventDraft(editing: event))
        }
        client.error = APIError.http(status: 429, body: nil)
        await #expect(throws: AppError.rateLimited(retryAfter: nil)) {
            try await repository.update(id: event.id, EventDraft(editing: event))
        }
    }

    /// The restatement is the edit's alone: the same answer on a join stays the throttle.
    @Test func aLongWaitOnAnotherRouteStaysTheThrottle() async {
        let body = APIErrorBody(code: "RATE_LIMITED", message: "m")
        client.error = APIError.http(status: 429, body: body, retryAfter: 18 * .hour)
        await #expect(throws: AppError.rateLimited(retryAfter: 18 * .hour)) { try await repository.join(eventId: event.id) }
    }
}
