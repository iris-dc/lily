import Foundation
import Testing
@testable import lily

/// `POST /api/conversations` has a bucket of its own on the backend (a `429` with `Retry-After`): the start shows
/// the throttle's copy once and is never repeated by itself, since a repeat would draw one more token.
@MainActor
struct ConversationStartThrottleTests {
    private let harness = GroupHarness()
    private let users = FakeUserRepository()

    @Test func aThrottledStartReachesThePopupOnceAndIsNotRepeated() async {
        users.conversationResult = .failure(.rateLimited(retryAfter: 3))
        let starter = ConversationStarter(repository: users,
                                          myGroups: harness.store,
                                          places: harness.places,
                                          errorCenter: harness.errorCenter,
                                          logger: harness.logger,
                                          tryAgainDelay: .zero)

        let started = await starter.start(with: "u-2")

        #expect(started == nil && users.conversationRequests == ["u-2"] && harness.store.groups.isEmpty)
        #expect(harness.presentedError == .rateLimited(retryAfter: 3))
        #expect(ErrorMessageMapper.message(for: .rateLimited(retryAfter: 3)).title == "Slow down a moment")
    }

    @Test func theRouteReadsItsWaitOffTheHeader() async {
        let client = FakeAPIClient()
        client.error = APIError.http(status: 429, body: APIErrorBody(code: "RATE_LIMITED", message: "m"), retryAfter: 3)

        await #expect(throws: AppError.rateLimited(retryAfter: 3)) {
            try await RemoteUserRepository(client: client).startConversation(with: "u-2")
        }
        #expect(client.requests.count == 1)
    }
}
