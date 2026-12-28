import Foundation
import Observation

/// The invite link sheet of a group chat: the chat's one link, read once when the sheet opens, copied or shared from
/// there, and reset by the owner, after which the old link is dead. The link is a secret (whoever holds it may join),
/// so every log line here names the chat and never the link.
@Observable
final class GroupChatInviteLinkViewModel {
    /// The chat's link as the backend last answered it; `nil` until the first read lands.
    private(set) var link: URL?
    private(set) var isLoading = false
    /// The read failed and no link is held; the sheet offers another try.
    private(set) var loadFailed = false
    private(set) var isResetting = false
    /// Only the owner ends the link.
    let canReset: Bool

    /// True for a moment after a copy, while the button says so.
    var justCopied: Bool { copied.isRaised }

    /// What the sheet shows, without the link itself, so a reset swaps the link in place: the link once one is
    /// held, the retry after a read that failed, else the wait for the read.
    var phase: LoadPhase {
        if link != nil { return .arrived }
        return loadFailed ? .failed : .waiting
    }

    /// The link for the system's share once one is held. The log names it by the chat alone: the link is a secret.
    var shareRequest: ShareRequest? {
        link.map { ShareRequest(link: $0, subject: "the invite link of group chat \(chatID)") }
    }

    private let chatID: String
    private let repository: any GroupChatRepository
    private let pasteboard: any Pasteboard
    private let logger: any Logging
    private let gate: WriteGate
    private let copied: MomentaryFlag

    init(chat: SportGroup,
         repository: any GroupChatRepository,
         pasteboard: any Pasteboard,
         errorCenter: ErrorCenter,
         logger: any Logging,
         tryAgainDelay: Duration = AppConfig.API.tryAgainDelay,
         sleep: @escaping Sleep = systemSleep) {
        chatID = chat.id
        canReset = chat.role == .owner
        self.repository = repository
        self.pasteboard = pasteboard
        self.logger = logger
        copied = MomentaryFlag(lasting: AppConfig.AssociatedLinks.copiedDuration, sleep: sleep)
        gate = WriteGate(category: .groups, logger: logger, tryAgainDelay: tryAgainDelay, report: { errorCenter.report($0) })
    }

    /// Reads the link once: a call while one is out, or once a link is held, is dropped. The read makes the link when
    /// the chat has none, so it goes through the gate like a write (one `TRY_AGAIN` repeat, a dismissed sheet quiet);
    /// a failure reaches the popup and leaves the sheet on its retry.
    func load() async {
        guard !isLoading, link == nil else { return }
        isLoading = true
        defer { isLoading = false }
        loadFailed = false
        let what = "Reading the invite link of group chat \(chatID)"
        await gate.run(what, settling: { _ in noteLoadFailure() }, {
            link = try await repository.inviteLink(chatID: chatID)
            logger.debug(.groups, "Invite link of group chat \(chatID) loaded")
        })
    }

    /// The gate asks its `settling` about a real failure alone, never about a cancellation, so the failure is noted
    /// there; `false` leaves it to the popup.
    private func noteLoadFailure() -> Bool {
        loadFailed = true
        return false
    }

    /// Ends the link and shows the new one; a call while one is out is dropped. An answer that was lost says nothing
    /// about the old link, so the link is read back before any popup: another one means the reset landed. A reset that
    /// did not land keeps the link on screen.
    func reset() async {
        guard canReset, !isResetting, let old = link else { return }
        isResetting = true
        defer { isResetting = false }
        let what = "Resetting the invite link of group chat \(chatID)"
        await gate.run(what, settling: { await landed(what, replacing: old, despite: $0) }, {
            link = try await repository.resetInviteLink(chatID: chatID)
            logger.info(.groups, "Invite link of group chat \(chatID) reset")
        })
    }

    /// Puts the link on the pasteboard and says so on the button for `AppConfig.AssociatedLinks.copiedDuration`.
    /// The link lets its holder into the chat, so it is copied for this device alone and for a while.
    func copy() async {
        guard let link else { return }
        pasteboard.copy(secret: link.absoluteString, for: AppConfig.InviteLinks.copyLifetime)
        logger.debug(.groups, "Invite link of group chat \(chatID) copied")
        await copied.raise()
    }

    private func landed(_ what: String, replacing old: URL, despite error: any Error) async -> Bool {
        let readBack = LostAnswer<URL>(category: .groups,
                                       logger: logger,
                                       leavesOutcomeUnknown: { $0.leavesInviteLinkOutcomeUnknown },
                                       refetch: { [self] in try await repository.inviteLink(chatID: chatID) },
                                       apply: { [self] in link = $0 })
        return await readBack.settle(what, despite: error) { $0 != old }.isLanded
    }
}

extension AppError {
    /// A lost connection, or the invite link routes' fallback for an answer without a known code: the backend may
    /// have joined the caller or replaced the link before either. Read by both link view models.
    var leavesInviteLinkOutcomeUnknown: Bool {
        self == .network || self == .inviteLinkUnavailable
    }
}
