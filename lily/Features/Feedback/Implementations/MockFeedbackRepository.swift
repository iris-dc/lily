import Foundation

#if DEBUG
/// Accepts messages like the backend, so previews, UI tests and `-mock-events` runs never need one: up to
/// `AppConfig.Feedback.maxPerDay` within any 24 hours, the next refused as rate limited until the oldest is a day
/// old. `sent` is kept so `AppDependenciesFeedbackTests` can prove the view model is wired to the dependencies'
/// own repository.
final class MockFeedbackRepository: FeedbackRepository {
    private(set) var sent: [FeedbackPayload] = []
    private var sentAt: [Date] = []
    private let logger: any Logging
    private let now: () -> Date

    init(logger: any Logging, now: @escaping () -> Date = { .now }) {
        self.logger = logger
        self.now = now
    }

    func send(_ feedback: FeedbackPayload) async throws -> FeedbackReceipt {
        let moment = now()
        sentAt.removeAll { moment.timeIntervalSince($0) >= .day }
        if sentAt.count >= AppConfig.Feedback.maxPerDay, let oldest = sentAt.first {
            throw AppError.rateLimited(retryAfter: .day - moment.timeIntervalSince(oldest))
        }
        sentAt.append(moment)
        sent.append(feedback)
        logger.info(.feedback, "Mock feedback accepted (\(feedback.kind.rawValue))")
        return FeedbackReceipt(id: UUID().uuidString.lowercased(), createdAt: now())
    }
}
#endif
