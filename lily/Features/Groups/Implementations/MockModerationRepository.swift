import Foundation

#if DEBUG
/// Reports are accepted like the backend accepts them and their targets remembered for the run, so a repeat
/// counts none and the day's cap (`AppConfig.Moderation.maxReportsPerDay`) can be met; blocks are kept in memory
/// for the run.
final class MockModerationRepository: ModerationRepository {
    private(set) var blocked: Set<String> = []
    /// The targets reported in this run, each with when; a repeat answers the receipt it got.
    private var filed: [String: ReportReceipt] = [:]
    private let logger: any Logging
    /// The coaches world a reported review is looked up in; without one every review is taken as there.
    private let reviews: MockCoachRepository?
    /// The world whose people show profile photos and share rooms with the caller, and whose caller is asking;
    /// without one every profile photo is taken as there and every person as met.
    private let people: MockGroupRepository?
    /// The games whose people the caller met; a world built without them meets people in its rooms alone.
    private let events: MockEventRepository?
    private let now: () -> Date

    init(logger: any Logging,
         reviews: MockCoachRepository? = nil,
         people: MockGroupRepository? = nil,
         events: MockEventRepository? = nil,
         now: @escaping () -> Date = { .now }) {
        self.logger = logger
        self.reviews = reviews
        self.people = people
        self.events = events
        self.now = now
    }

    /// Like the backend: a review is named `<coachId>/<reviewId>`; a coach who is not there is `COACH_NOT_FOUND`,
    /// a review that is not `REVIEW_NOT_FOUND`. A profile photo is named by its person: nobody reports their own,
    /// and one that is not shown is `PHOTO_NOT_FOUND`, which a report reads as a photo that is gone. A person is
    /// reportable by somebody who met them and is `USER_NOT_FOUND` to anybody else, which a report reads as a
    /// person out of reach. Nobody reports themselves or a photo of their own coach either (a bare `400`). A
    /// report already filed answers its receipt again and counts nothing; a new one past the day's cap is refused
    /// with the wait until the oldest counted one is a day old.
    func report(_ report: ReportPayload) async throws -> ReportReceipt {
        let caller = people?.identity.currentUserID
        try await requireReportablePerson(report, by: caller)
        try requireReportableOfACoach(report, by: caller)
        return try file(report)
    }

    /// A person or their profile photo: never the caller's own; a photo must be one that is shown, and a person
    /// one the caller met.
    private func requireReportablePerson(_ report: ReportPayload, by caller: String?) async throws {
        guard report.targetType == .avatar || report.targetType == .user else { return }
        guard caller == nil || report.targetId != caller else { throw AppError.reportFailed }
        guard let people else { return }
        if report.targetType == .avatar {
            guard people.photos.avatar(of: report.targetId, caller: caller) != nil else { throw AppError.photo(.gone) }
        } else {
            guard try await hasMet(report.targetId, in: people) else { throw AppError.overtaken(.personOutOfReach) }
        }
    }

    /// The backend's "we met": a live roster in common among the caller's groups, chats and tournament rooms, the
    /// conversation with the person, or a game of the caller's. The conversation counts here alone: nobody is
    /// invited through one, and it stands while the person is blocked, so one blocked can still be reported.
    private func hasMet(_ userID: String, in people: MockGroupRepository) async throws -> Bool {
        if people.groups.contains(where: { $0.isMember && !$0.isDeleted && $0.counterpart?.userId == userID }) { return true }
        return try await MockInviteCandidatePool(groups: people, events: events, now: now).knows(userID)
    }

    /// A coach's review or photo, named `<coachId>/<id>`: what the coach does not hold is gone, and a photo of
    /// the caller's own coach is not theirs to report.
    private func requireReportableOfACoach(_ report: ReportPayload, by caller: String?) throws {
        guard report.targetType == .review || report.targetType == .coachPhoto, let reviews else { return }
        let parts = report.targetId.split(separator: "/", maxSplits: 1).map(String.init)
        guard parts.count == 2 else { throw AppError.reportFailed }
        if report.targetType == .review {
            guard try reviews.holdsReview(parts[1], ofCoach: parts[0]) else { throw AppError.reviewNotFound }
        } else {
            guard caller == nil || parts[0] != caller else { throw AppError.reportFailed }
            guard try reviews.holdsPhoto(parts[1], ofCoach: parts[0]) else { throw AppError.photo(.gone) }
        }
    }

    private func file(_ report: ReportPayload) throws -> ReportReceipt {
        let key = "\(report.targetType.rawValue)#\(report.targetId)"
        if let receipt = filed[key] { return receipt }
        let moment = now()
        let counted = filed.values.map(\.createdAt).filter { moment.timeIntervalSince($0) < .day }.sorted()
        if counted.count >= AppConfig.Moderation.maxReportsPerDay, let oldest = counted.first {
            throw AppError.rateLimited(retryAfter: .day - moment.timeIntervalSince(oldest))
        }
        let receipt = ReportReceipt(id: UUID().uuidString.lowercased(), createdAt: moment)
        filed[key] = receipt
        logger.info(.groups, "Mock report filed on \(report.targetType.rawValue) \(report.targetId)")
        return receipt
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
#endif
