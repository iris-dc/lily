import Foundation
import Observation

/// The invites of one group that nobody answered yet, for its owner and admins: the list, read on appear, and the
/// withdrawal of one person's invite.
@Observable
final class PendingInvitesViewModel {
    /// What the page draws.
    enum Content: Equatable {
        case loading, failed, empty, invites

        /// What the page fades on: the answer arriving, never a row leaving.
        var phase: LoadPhase {
            switch self {
            case .loading: .waiting
            case .failed: .failed
            case .empty, .invites: .arrived
            }
        }
    }

    let group: SportGroup
    /// Newest first, as the backend lists them.
    private(set) var invites: [PendingInvite] = []
    private(set) var hasLoaded = false
    private(set) var loadFailed = false
    private(set) var isBusy = false

    private let repository: any PendingInviteRepository
    private let errorCenter: ErrorCenter
    private let logger: any Logging
    private let gate: WriteGate

    init(group: SportGroup,
         repository: any PendingInviteRepository,
         errorCenter: ErrorCenter,
         logger: any Logging,
         tryAgainDelay: Duration = AppConfig.API.tryAgainDelay) {
        self.group = group
        self.repository = repository
        self.errorCenter = errorCenter
        self.logger = logger
        gate = WriteGate(category: .groups,
                         logger: logger,
                         tryAgainDelay: tryAgainDelay,
                         report: { errorCenter.report($0) },
                         isExpected: { $0 == .insufficientRole || $0 == .groupNotFound || $0 == .notAMember })
    }

    /// Until the list answered the page waits, or offers a retry after a failure; then nothing pending, or the rows.
    var content: Content {
        guard hasLoaded else { return loadFailed ? .failed : .loading }
        return invites.isEmpty ? .empty : .invites
    }

    /// On appear, on Try again and on a pull. A failure reaches the popup and keeps the last list. A backend that
    /// does not serve the list yet has nothing to show.
    func load() async {
        do {
            let pending = try await repository.pendingInvites(groupID: group.id)
            if pending == nil { logger.warning(.groups, "The backend does not list the invites of group \(group.id) yet") }
            invites = pending ?? []
            (hasLoaded, loadFailed) = (true, false)
            logger.debug(.groups, "Loaded \(invites.count) pending invites of group \(group.id)")
        } catch {
            guard !AppError.isCancellation(error) else { return }
            loadFailed = true
            logger.error(.groups, "Loading the pending invites of group \(group.id) failed: \(error)")
            errorCenter.report(error)
        }
    }

    /// One withdrawal at a time, through the shared gate (one `TRY_AGAIN` repeated, a dismissed screen quiet). The
    /// row leaves when the backend answered. An answer that was lost is read back before any popup (`LostAnswer`):
    /// the backend commits before it answers, and a list without the invite means it went.
    func withdraw(_ invite: PendingInvite) async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        let what = "Withdrawing the invite of \(invite.inviteeUserId) into group \(group.id)"
        await gate.run(what,
                       settling: { [self] error in
                           await listReadBack.settle(what, despite: error) { pending in
                               !pending.contains { $0.id == invite.id }
                           }.isLanded
                       },
                       { [self] in
                           try await repository.withdrawInvite(groupID: group.id, userID: invite.inviteeUserId)
                           invites.removeAll { $0.id == invite.id }
                           logger.info(.groups, "\(what) succeeded")
                       })
    }

    private var listReadBack: LostAnswer<[PendingInvite]> {
        LostAnswer(category: .groups,
                   logger: logger,
                   leavesOutcomeUnknown: { $0 == .inviteUnavailable || $0 == .network },
                   refetch: { [self] in try await repository.pendingInvites(groupID: group.id) ?? [] },
                   apply: { [self] in invites = $0 })
    }
}
