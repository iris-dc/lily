import Foundation
import Testing
@testable import lily

/// The mock contact form keeps the backend's day: five messages, the next refused with the wait until the oldest
/// is a day old.
@MainActor
struct MockFeedbackRepositoryTests {
    private let clock = DateClock()
    private let payload = FeedbackDraft(replyEmail: nil).payload(in: .fixture)

    @Test func fiveMessagesADayAreTakenAndTheSixthNamesItsWait() async throws {
        let mock = MockFeedbackRepository(logger: SpyLogger(), now: { [clock] in clock.now })

        _ = try await mock.send(payload)
        clock.now = clock.now.addingTimeInterval(2 * .hour)
        for _ in 1..<AppConfig.Feedback.maxPerDay { _ = try await mock.send(payload) }

        await #expect(throws: AppError.rateLimited(retryAfter: 22 * .hour)) { try await mock.send(payload) }
        #expect(mock.sent.count == 5 && AppConfig.Feedback.maxPerDay == 5)

        clock.now = clock.now.addingTimeInterval(22 * .hour)
        _ = try await mock.send(payload)
        #expect(mock.sent.count == 6, "the oldest is a day old: one more is taken")
    }
}
