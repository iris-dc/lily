import Foundation
import Observation

/// One row of the pre-deletion summary: the kind names the consequence (and picks the view's mark), the text is the
/// localized plural line. The always-true messages sentence is the view's own row of the same kind-driven list.
nonisolated struct DeletionConsequence: Equatable, Identifiable {
    /// What the row touches; `messages` is the unconditional sentence the view appends itself.
    enum Kind: Hashable {
        case groupsTransferring, groupsDeleted, eventsCancelled, entriesWithdrawn, tournamentsCancelled
        case bookingsCancelled, packsClosed, messages
    }

    let kind: Kind
    let text: String
    var id: Kind { kind }
}

/// The delete-account flow behind `DeleteAccountScreen` (the deletion contract): the advisory counts summary, the
/// destructive confirmation's outcome, the locked wait that polls the account read until the deletion landed, and the
/// one-time acknowledgment whose tap alone ends the session (the relocation contract's teardown order). The page
/// says "deleted" only on the backend's word: the caller gate's answer to the request itself, or, once the job is
/// claimed, a 401 or `USER_NOT_FOUND` on the account read (`DeletionSettle`).
@Observable
final class DeleteAccountViewModel {
    /// Where the flow stands, in the order it runs.
    nonisolated enum Stage: Hashable, Sendable {
        case summary, deleting, deleted
    }

    /// The advisory preview; `nil` while it loads or when it failed, which blocks nothing — the backend re-derives
    /// everything on execute, so a failed preview must never stand between the caller and erasure.
    private(set) var plan: DeletionPlan?
    private(set) var isLoadingPlan = false
    /// The request or the poll is out: the page is locked and the way back is gone.
    private(set) var isDeleting = false
    /// The deletion landed: the page shows the one-time acknowledgment; only its tap ends the session.
    private(set) var isDeleted = false

    private let repository: any MeRepository
    private let session: any AccountDeletionSession
    /// The caller's subscription, which Apple goes on billing after the account is gone; `nil` in a build
    /// without Premium.
    private let subscription: (any SubscriptionBillingReading)?
    private let errorCenter: ErrorCenter
    private let logger: any Logging
    private let sleep: Sleep

    init(repository: any MeRepository,
         session: any AccountDeletionSession,
         subscription: (any SubscriptionBillingReading)? = nil,
         errorCenter: ErrorCenter,
         logger: any Logging,
         sleep: @escaping Sleep = systemSleep) {
        self.repository = repository
        self.session = session
        self.subscription = subscription
        self.errorCenter = errorCenter
        self.logger = logger
        self.sleep = sleep
    }

    /// What the page says of a subscription before the confirm. Withheld only from a caller known to have
    /// none: one whose Premium nobody has read yet is told conditionally.
    var subscriptionWarning: SubscriptionBilling { subscription?.billing ?? .none }

    /// The store's subscriptions page; one that cannot open is said, not a tap that did nothing.
    func manageSubscription() async {
        do {
            try await subscription?.manage()
        } catch {
            errorCenter.report(error)
        }
    }

    /// Locked while the deletion runs and on the acknowledgment: past the confirm, the acknowledge tap is the only way out.
    var isLocked: Bool { isDeleting || isDeleted }

    /// What the page draws: the summary until the confirm, the locked wait, then the acknowledgment.
    var stage: Stage {
        if isDeleted { return .deleted }
        return isDeleting ? .deleting : .summary
    }

    /// One consequence row per non-zero count, the zero-count rows dropped (the relocation contract's rendering
    /// rule); the always-true messages sentence is the view's and renders whatever this answers.
    var summaryRows: [DeletionConsequence] { Self.rows(for: plan) }

    nonisolated static func rows(for plan: DeletionPlan?) -> [DeletionConsequence] {
        guard let plan else { return [] }
        typealias Copy = AppBranding.DeleteAccount
        return [row(.groupsTransferring, count: plan.groupsTransferring, line: Copy.groupsTransferring),
                row(.groupsDeleted, count: plan.groupsDeleted, line: Copy.groupsDeleted),
                row(.eventsCancelled, count: plan.eventsCancelled, line: Copy.eventsCancelled),
                row(.entriesWithdrawn, count: plan.entriesWithdrawn, line: Copy.entriesWithdrawn),
                row(.tournamentsCancelled, count: plan.tournamentsCancelled, line: Copy.tournamentsCancelled),
                row(.bookingsCancelled, count: plan.bookingsCancelled, line: Copy.bookingsCancelled),
                row(.packsClosed, count: plan.packsClosed, line: Copy.packsClosed)]
            .compactMap { $0 }
    }

    /// The row of one count, or nothing for zero (the dropped line).
    nonisolated private static func row(_ kind: DeletionConsequence.Kind,
                                        count: Int,
                                        line: (Int) -> String) -> DeletionConsequence? {
        count > 0 ? DeletionConsequence(kind: kind, text: line(count)) : nil
    }

    /// What the page needs before the confirm, read side by side: the preview, and whether a subscription
    /// outlives the account.
    func prepare() async {
        async let billing: Void = readBilling()
        await loadPlan()
        await billing
    }

    private func readBilling() async {
        guard !isLocked else { return }
        await subscription?.readBilling()
    }

    /// Loads the preview once per presentation; a failure reports the popup and leaves the counts out. Locked or
    /// landed it reports nothing: the account-deleted teardown re-instantiates the profile sheet's content, whose fresh
    /// `.task` re-runs this against the dead session, and its 401 must never raise the "Session expired" popup over
    /// the signed-out landing (the design's client end path suppresses it).
    private func loadPlan() async {
        guard plan == nil, !isLoadingPlan, !isLocked else { return }
        isLoadingPlan = true
        defer { isLoadingPlan = false }
        do {
            plan = try await repository.deletionPlan()
        } catch {
            guard !AppError.isCancellation(error) else { return }
            if isLocked || landed(error) {
                logger.debug(.auth, "Deletion plan load found the session ended: \(error)")
                return
            }
            logger.warning(.auth, "Deletion plan load failed: \(error)")
            errorCenter.report(error)
        }
    }

    /// The destructive confirmation's outcome: expired-session reports stand down, the backend claims the job
    /// (a replay lands in the same job), and the poll runs until an account read settles it; the gate's word
    /// that the account is deleted already settles at once. A refusal reports the popup, stands the
    /// expired-session end back up and unlocks the page. A 401 that names no deletion is a session that is over
    /// with the account as it was: the flow backs out and the session ends as any expired one.
    func confirmDeletion() async {
        guard !isLocked else { return }
        isDeleting = true
        session.beginAccountDeletion()
        logger.info(.auth, "Account deletion requested")
        do {
            switch try await claimDeletion() {
            case .claimed: await poll()
            case .alreadyDeleted: markDeleted(afterPolls: 0)
            }
        } catch {
            isDeleting = false
            session.cancelAccountDeletion()
            guard !AppError.isCancellation(error) else { return }
            guard error as? AppError != .sessionExpired else {
                logger.warning(.auth, "Account deletion not asked: the session is over and nothing says the account is deleted")
                return await session.endExpiredSession()
            }
            logger.error(.auth, "Account deletion request failed: \(error)")
            errorCenter.report(error)
        }
    }

    /// The delete request, sent again while its outcome stays unknown: the backend claims the job before it
    /// answers and a replay lands in the same job, so asking again is the read-back of a lost answer. The page
    /// stays locked meanwhile; after `requestAttempts` the last failure stands.
    private func claimDeletion() async throws -> DeletionClaim {
        var attempt = 1
        while true {
            do {
                return try await repository.deleteAccount()
            } catch let error as AppError
                where DeletionSettle.leavesClaimUnknown(error) && attempt < AppConfig.AccountDeletion.requestAttempts {
                logger.warning(.auth, "Account deletion request \(attempt) left its outcome unknown (\(error)); asking again")
                attempt += 1
                try await sleep(AppConfig.AccountDeletion.pollInterval)
            }
        }
    }

    /// The one-time acknowledgment's tap: the only trigger of the account-deleted session end (the pinned teardown
    /// order), which then collapses the whole presentation chain over the signed-out landing.
    func acknowledge() async {
        guard isDeleted else { return }
        await session.endDeletedSession()
    }

    /// The inverted success check: `GET /api/me` is re-read until a 401 or `USER_NOT_FOUND` says the deletion landed;
    /// an answer means the job still runs and any other failure settles on a later read, so the loop never gives up,
    /// but it asks less and less often (`AppConfig.AccountDeletion.pollWait(after:)`).
    private func poll() async {
        var polls = 0
        while true {
            guard (try? await sleep(AppConfig.AccountDeletion.pollWait(after: polls))) != nil else {
                logger.debug(.auth, "Account deletion poll cancelled; a later read settles the outcome")
                return
            }
            polls += 1
            do {
                _ = try await repository.me()
            } catch {
                if landed(error) { return markDeleted(afterPolls: polls) }
                logger.debug(.auth, "Account deletion poll unsettled: \(error)")
            }
        }
    }

    private func markDeleted(afterPolls polls: Int) {
        isDeleting = false
        isDeleted = true
        logger.info(.auth, "Account deletion landed after \(polls) polls")
    }

    nonisolated private func landed(_ error: any Error) -> Bool {
        (error as? AppError).map(DeletionSettle.isLanded) ?? false
    }
}
