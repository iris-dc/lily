import Foundation
import Observation

/// The contact form: a kind, the message, an optional reply email, one send. The backend keeps the item and mails the
/// owner; the page thanks the caller. A failure reaches the popup and Send stays available for the caller to repeat.
/// Nothing is sent a second time by itself, because a second send would be a second item, but for the backend's
/// `TRY_AGAIN`, which says nothing was stored (two messages of the account met): that one is repeated once. The
/// day's allowance used up (`429`) is a state the popup names with its wait, logged at warning.
@Observable
final class FeedbackViewModel {
    var draft: FeedbackDraft
    /// What goes out with the words; the form's footer shows it before the send.
    let environment: FeedbackEnvironment
    private(set) var isSubmitting = false
    private(set) var isSubmitted = false

    private let repository: any FeedbackRepository
    private let errorCenter: ErrorCenter
    private let logger: any Logging
    private let tryAgainDelay: Duration
    private let sleep: Sleep

    init(repository: any FeedbackRepository,
         environment: FeedbackEnvironment,
         replyEmail: String?,
         errorCenter: ErrorCenter,
         logger: any Logging,
         tryAgainDelay: Duration = AppConfig.API.tryAgainDelay,
         sleep: @escaping Sleep = systemSleep) {
        self.repository = repository
        self.environment = environment
        self.draft = FeedbackDraft(replyEmail: replyEmail)
        self.errorCenter = errorCenter
        self.logger = logger
        self.tryAgainDelay = tryAgainDelay
        self.sleep = sleep
    }

    var canSubmit: Bool {
        draft.isValid && !isSubmitting
    }

    func submit() async {
        guard canSubmit else { return }
        isSubmitting = true
        defer { isSubmitting = false }
        do {
            let payload = draft.payload(in: environment)
            let receipt = try await LostRace.attemptTwice(delay: tryAgainDelay,
                                                          sleep: sleep,
                                                          logger: logger,
                                                          category: .feedback,
                                                          retrying: "Feedback send") { [repository] in
                try await repository.send(payload)
            }
            isSubmitted = true
            logger.info(.feedback, "Feedback \(receipt.id) sent (\(draft.kind.rawValue))")
        } catch {
            guard !AppError.isCancellation(error) else { return }
            let level: LogLevel = (error as? AppError)?.isRefusalOfAnyWrite == true ? .warning : .error
            logger.log(level, .feedback, "Feedback send failed (\(draft.kind.rawValue)): \(error)")
            errorCenter.report(error)
        }
    }
}
