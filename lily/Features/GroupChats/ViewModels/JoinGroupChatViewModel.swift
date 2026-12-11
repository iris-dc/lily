import Foundation
import Observation

/// The sheet an invite link opens: what the link leads to (the chat's name and size), then the join, made by a tap and
/// never by the link alone. The joined chat goes into Mine and to the sheet's caller, who opens it; someone already
/// in the chat is handed it from Mine, with no request. The link's token is a secret: it goes to the repository and
/// into no log line.
@Observable
final class JoinGroupChatViewModel {
    enum State: Equatable {
        case loading
        /// The chat behind the link: joined by a tap, opened by one who is in it, refused while it has no room.
        case ready(GroupChatInvitePreview)
        /// The link was reset, or its chat is gone; the sheet says so and closes.
        case dead
        /// The link could not be read; the sheet offers another try.
        case failed

        /// The state without the chat it carries, for what must change with the state alone: a preview read again
        /// (a chat that filled up) leaves the sheet's content where it is.
        var phase: LoadPhase {
            switch self {
            case .loading: .waiting
            case .ready: .arrived
            case .dead: .gone
            case .failed: .failed
            }
        }
    }

    private(set) var state = State.loading
    private(set) var isJoining = false
    /// Set once the caller is in the chat; the sheet dismisses when it appears.
    private(set) var joinedChat: SportGroup?

    private let link: GroupChatInviteLink
    private let repository: any GroupChatRepository
    private let identity: any IdentityProvider
    private let store: MyGroupsStore
    private let errorCenter: ErrorCenter
    private let logger: any Logging
    private let gate: WriteGate
    /// The session's check against the pool, joined before anything is asked for the cached user.
    private let confirmSession: () async -> Void
    private let onJoined: @MainActor (SportGroup) -> Void
    private var isLoading = false

    init(link: GroupChatInviteLink,
         repository: any GroupChatRepository,
         identity: any IdentityProvider,
         store: MyGroupsStore,
         errorCenter: ErrorCenter,
         logger: any Logging,
         tryAgainDelay: Duration = AppConfig.API.tryAgainDelay,
         confirmSession: @escaping () async -> Void = {},
         onJoined: @escaping @MainActor (SportGroup) -> Void) {
        self.link = link
        self.repository = repository
        self.identity = identity
        self.store = store
        self.errorCenter = errorCenter
        self.logger = logger
        self.confirmSession = confirmSession
        self.onJoined = onJoined
        gate = WriteGate(category: .groups,
                         logger: logger,
                         tryAgainDelay: tryAgainDelay,
                         report: { errorCenter.report($0) },
                         isExpected: { $0 == .groupChatFull })
    }

    /// The chat can be entered: it has room, or the caller is in it already.
    var canJoin: Bool {
        guard case .ready(let preview) = state else { return false }
        return !isJoining && joinedChat == nil && !preview.isClosedToCaller
    }

    /// Reads what the link leads to; a call while one is out is dropped. A dead link is a state of the sheet, not a
    /// popup; any other failure reaches the popup and leaves the sheet on its retry. An answer for a caller who signed
    /// out or changed meanwhile is dropped.
    func load() async {
        guard !isLoading, joinedChat == nil else { return }
        isLoading = true
        defer { isLoading = false }
        await confirmSession()
        guard !Task.isCancelled, let caller = identity.currentUserID else { return }
        if state == .failed { state = .loading }
        do {
            let preview = try await repository.previewInvite(token: link.token)
            guard identity.isStillCaller(caller, orDrop: "Invite link preview", logger: logger) else { return }
            show(preview)
        } catch {
            guard !AppError.isCancellation(error), !markDead(on: error) else { return }
            state = .failed
            logger.error(.groups, "Reading an invite link failed: \(error)")
            errorCenter.report(error)
        }
    }

    /// Joins the chat; a call while one is out is dropped. Someone already in it is offered the chat instead: opened
    /// from Mine with no request when Mine holds it, fetched by the same call otherwise (the backend answers a member
    /// the chat as it is). A link that died meanwhile turns the sheet to its dead state; a chat that filled up reaches
    /// the popup and the sheet catches up; a lost answer is read back before any popup, since the backend commits
    /// before it answers. Nothing enters Mine and nothing opens for a caller who signed out or changed meanwhile.
    func join() async {
        guard canJoin, case .ready(let preview) = state, let caller = identity.currentUserID else { return }
        if preview.isMember, let held = store.groups.first(where: { $0.id == preview.chatId }) {
            logger.info(.groups, "Group chat \(held.id) opened from its invite link; the caller is in it already")
            finish(with: held)
            return
        }
        isJoining = true
        defer { isJoining = false }
        let what = "\(preview.isMember ? "Fetching" : "Joining") group chat \(preview.chatId) by invite link"
        var answered: SportGroup?
        var isStale = false
        await gate.run(what, settling: { await landed(what, wasMember: preview.isMember, despite: $0) }, {
            do {
                answered = try await repository.join(token: link.token)
            } catch let error as AppError where error == .inviteLinkNotFound || error == .groupChatFull {
                isStale = error == .groupChatFull
                guard !markDead(on: error) else { return }
                throw error
            }
        })
        if isStale { await catchUp() }
        guard let chat = answered,
              identity.isStillCaller(caller, orDrop: "Group chat join answer", logger: logger) else { return }
        store.add(chat)
        logger.info(.groups, "Group chat \(chat.id) entered by invite link (\(chat.memberCount) members)")
        finish(with: chat)
    }

    /// The caller is in the chat and Mine holds it: the sheet closes and the chat opens.
    private func finish(with chat: SportGroup) {
        joinedChat = chat
        onJoined(chat)
    }

    private func show(_ preview: GroupChatInvitePreview) {
        state = .ready(preview)
        logger.debug(.groups, "Invite link leads to group chat \(preview.chatId) (\(preview.memberCount) members)")
    }

    /// Turns the sheet to its dead state when `error` says the link no longer works; answers whether it did.
    private func markDead(on error: any Error) -> Bool {
        guard error as? AppError == .inviteLinkNotFound else { return false }
        state = .dead
        logger.warning(.groups, "An invite link no longer works")
        return true
    }

    /// After a join whose answer was lost: the preview says whether the caller is in. It is shown either way, so a
    /// join that landed leaves the sheet offering the chat. For someone who was in the chat before the request the
    /// preview cannot tell: still being in it proves nothing about the request, so the failure stands.
    private func landed(_ what: String, wasMember: Bool, despite error: any Error) async -> Bool {
        let readBack = LostAnswer(category: .groups,
                                  logger: logger,
                                  leavesOutcomeUnknown: { $0 == .network || $0 == .inviteLinkUnavailable },
                                  refetch: { [self] in try await repository.previewInvite(token: link.token) },
                                  apply: { [self] in show($0) })
        return await readBack.settle(what, despite: error) { wasMember ? nil : $0.isMember }.isLanded
    }

    /// After a chat refused the caller for want of room: the preview as it is now, so the sheet says the chat is
    /// full. A failure here stays a warning; the refusal already reached the popup.
    private func catchUp() async {
        do {
            show(try await repository.previewInvite(token: link.token))
        } catch {
            guard !AppError.isCancellation(error), !markDead(on: error) else { return }
            logger.warning(.groups, "Could not refresh an invite link's chat after a refused join: \(error)")
        }
    }
}
