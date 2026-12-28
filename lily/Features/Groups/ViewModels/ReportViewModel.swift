import Foundation
import Observation

/// The report sheet: a reason, an optional comment, one send. What is reported is fixed when the sheet opens (a
/// tournament, a group, a person, a review or a photo); the backend keeps the report and answers a receipt, and the
/// sheet thanks the caller. Failures reach the popup through the errorCenter; nothing is retried, a repeat on the same target answers the
/// same report.
@Observable
final class ReportViewModel {
    let target: ReportTarget
    /// The sheet's title, naming what is reported ("Report tournament").
    let title: String
    var reason: ReportReason?
    var comment = ""
    private(set) var isSubmitting = false
    private(set) var isSubmitted = false

    private let repository: any ModerationRepository
    private let errorCenter: ErrorCenter
    private let logger: any Logging

    init(target: ReportTarget,
         title: String,
         repository: any ModerationRepository,
         errorCenter: ErrorCenter,
         logger: any Logging) {
        self.target = target
        self.title = title
        self.repository = repository
        self.errorCenter = errorCenter
        self.logger = logger
    }

    /// The comment as it is sent. The vertical-axis field inserts newlines, so a comment of exactly the limit followed
    /// by Return must still pass.
    var trimmedComment: String { comment.trimmed }

    /// A reason picked, the sent comment within the backend's limit, nothing in flight.
    var canSubmit: Bool {
        reason != nil && !isSubmitting && trimmedComment.wireLength <= AppConfig.Moderation.commentMaxLength
    }

    func submit() async {
        guard let reason, canSubmit else { return }
        isSubmitting = true
        defer { isSubmitting = false }
        do {
            let payload = ReportPayload(target: target, reason: reason, comment: trimmedComment)
            let receipt = try await repository.report(payload)
            isSubmitted = true
            logger.info(target.logCategory, "Report \(receipt.id) filed on \(target.kind.rawValue) \(target.id)")
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.log(Self.isExpected(error) ? .warning : .error,
                       target.logCategory,
                       "Report on \(target.kind.rawValue) \(target.id) failed: \(error)")
            errorCenter.report(error)
        }
    }

    /// A refusal the sheet expects: a photo's own, or a person the reporter shares nothing with any more.
    private static func isExpected(_ error: any Error) -> Bool {
        PhotoFailure.isExpected(error) || (error as? AppError) == .overtaken(.personOutOfReach)
    }
}
