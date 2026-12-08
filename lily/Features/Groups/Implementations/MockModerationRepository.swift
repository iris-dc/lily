import Foundation

/// Reports are accepted and forgotten; blocks are kept in memory for the run.
final class MockModerationRepository: ModerationRepository {
    private var blocked: Set<String> = []
    private let logger: any Logging
    /// The coaches world a reported review is looked up in; without one every review is taken as there.
    private let reviews: MockCoachRepository?
    private let now: () -> Date

    init(logger: any Logging, reviews: MockCoachRepository? = nil, now: @escaping () -> Date = { .now }) {
        self.logger = logger
        self.reviews = reviews
        self.now = now
    }

    /// Like the backend: a review is named `<coachId>/<reviewId>`; a coach who is not there is `COACH_NOT_FOUND`,
    /// a review that is not `REVIEW_NOT_FOUND`.
    func report(_ report: ReportPayload) async throws -> ReportReceipt {
        if report.targetType == .review, let reviews {
            let parts = report.targetId.split(separator: "/", maxSplits: 1).map(String.init)
            guard parts.count == 2 else { throw AppError.reportFailed }
            guard try reviews.holdsReview(parts[1], ofCoach: parts[0]) else { throw AppError.reviewNotFound }
        }
        logger.info(.groups, "Mock report filed on \(report.targetType.rawValue) \(report.targetId)")
        return ReportReceipt(id: UUID().uuidString.lowercased(), createdAt: now())
    }

    func blocks() async throws -> Set<String> {
        blocked
    }

    func block(userID: String) async throws -> Set<String> {
        guard blocked.contains(userID) || blocked.count < AppConfig.Moderation.maxBlocks else { throw AppError.blockLimitReached }
        blocked.insert(userID)
        return blocked
    }
}
