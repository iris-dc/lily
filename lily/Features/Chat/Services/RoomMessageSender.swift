import Foundation

/// `RoomMessageSending` by the rules a chat on screen sends by, without the screen: a `TRY_AGAIN` is repeated once,
/// the stored message goes into the cached room and moves the room up Mine, an epoch newer than the one known is
/// followed, an answer that never came is settled by a read of the room before anything is reported, and a room the
/// caller turns out to have lost is dropped everywhere. It carries those rules for a sender that has no transcript
/// on screen, so no bubble stands for the message meanwhile; a chat keeps its own send, built around its bubble.
/// One of the chat's rules is left to the screen that sends through here: the pause after a message refused as
/// one too many (the outcome names the failure and the screen keeps its controls off for it). The read marker
/// follows the message only where it is the room's one piece of news: a room that held nothing unread when the
/// message was sent reads as read up to it, here at once and on the backend with the send itself; a backend
/// that moved no marker with the send (its answer names none) hears in one request, since it would flag the room
/// for its sender's own line. A room with a line the caller has not seen keeps its marker: they have not seen
/// the room.
final class RoomMessageSender: RoomMessageSending {
    private let repository: any ChatRepository
    /// Who sends: a message in the room is this send's only under the draft's id and the sender's own.
    private let identity: any IdentityProvider
    private let cache: any ChatHistoryCache
    private let activity: any RoomActivityRecorder
    private let catchUp: ChatCatchUp
    private let realtime: RealtimeSessionController
    private let unread: UnreadCenter
    private let errorCenter: ErrorCenter
    private let logger: any Logging
    private let tryAgainDelay: Duration

    init(repository: any ChatRepository,
         identity: any IdentityProvider,
         cache: any ChatHistoryCache,
         activity: any RoomActivityRecorder,
         catchUp: ChatCatchUp,
         realtime: RealtimeSessionController,
         unread: UnreadCenter,
         errorCenter: ErrorCenter,
         logger: any Logging,
         tryAgainDelay: Duration = AppConfig.API.tryAgainDelay) {
        self.repository = repository
        self.identity = identity
        self.cache = cache
        self.activity = activity
        self.catchUp = catchUp
        self.realtime = realtime
        self.unread = unread
        self.errorCenter = errorCenter
        self.logger = logger
        self.tryAgainDelay = tryAgainDelay
    }

    func send(_ draft: MessageDraft, to group: SportGroup) async -> MessageSendOutcome {
        var failure: AppError?
        var storedID: String?
        var markerMoved = false
        let senderUserID = identity.currentUserID
        // Asked before the send: once the message is stored, a list read meanwhile flags the room for it.
        let hadNothingUnread = !group.hasUnread && !unread.hasUnread(groupID: group.id)
        let what = "Sending message \(draft.clientMessageID) in group \(group.id)"
        let gate = WriteGate(category: .chat,
                             logger: logger,
                             tryAgainDelay: tryAgainDelay,
                             report: { [self] error in
                                 failure = AppError.wrapping(error)
                                 report(error, in: group.id)
                             },
                             isExpected: { $0.isChatRefusal })
        func settle(_ error: any Error) async -> Bool {
            await landed(draft, from: senderUserID, in: group, what: what, despite: error)
        }
        let went = await gate.run(what, settling: settle, {
            let sent = try await repository.send(groupID: group.id, draft)
            store(sent, in: group.id)
            storedID = sent.message.id
            markerMoved = sent.movedReadMarker
        })
        guard went else { return failure.map(MessageSendOutcome.failed) ?? .dropped }
        // A message settled by a read of the room stands in the cached room under the draft's id, as the sender's.
        let settled = cache.room(for: group.id)?.message(clientMessageID: draft.clientMessageID, from: senderUserID)
        let messageID = storedID ?? settled?.id
        if hadNothingUnread, let messageID { followWithReadMarker(messageID, in: group.id, toldBackend: markerMoved) }
        return .sent
    }

    /// The caller's own message is no news to them: the room reads as read up to it at once, and a backend whose
    /// send did not move the marker (`toldBackend` false) hears in one request of its own, which the send does
    /// not wait for, so the screen that sent is held no longer than its message. A line that reached the room
    /// live meanwhile keeps the room unread and the marker where it is. A refused request is a warning, never
    /// the popup: the room still reads as read here, by what the unread set noted, and only a later launch's
    /// list flags it for the caller's own line.
    private func followWithReadMarker(_ messageID: String, in groupID: String, toldBackend: Bool) {
        guard unread.followOwnMessage(groupID: groupID, messageID: messageID) else {
            logger.debug(.chat, "Read marker kept for group \(groupID): a line arrived while message \(messageID) was sent")
            return
        }
        guard !toldBackend else {
            logger.debug(.chat, "Read marker of group \(groupID) moved with the send of message \(messageID)")
            return
        }
        Task { [repository, logger] in
            do {
                _ = try await repository.markRead(groupID: groupID, messageID: messageID)
                logger.debug(.chat, "Read marker of group \(groupID) follows the caller's own message \(messageID)")
            } catch {
                guard !AppError.isCancellation(error) else { return }
                logger.warning(.chat, "Read marker failed for group \(groupID): \(error)")
            }
        }
    }

    /// The stored message goes where a chat's own send puts it. A room that is not cached has no rows to add to
    /// and tells Mine nothing by itself, so Mine hears of the message here; the room's first open reads it with
    /// its first page.
    private func store(_ sent: SentMessage, in groupID: String) {
        cache.update(groupID: groupID) { $0.insert(sent.message) }
        activity.noteMessage(sent.message, in: groupID)
        logger.info(.chat, "Message sent \(sent.message.id) in group \(groupID)")
        if realtime.moveEpoch(of: groupID, to: sent.channelEpoch) { realtime.reconcileSubscriptions() }
    }

    /// The backend commits before it answers: after an answer that never came the room is read, and the sender's
    /// message there under the draft's id is the one this send stored. Another member's row under the same id is
    /// theirs: a client id is deduplicated per sender.
    private func landed(_ draft: MessageDraft,
                        from senderUserID: String?,
                        in group: SportGroup,
                        what: String,
                        despite error: any Error) async -> Bool {
        let readBack = LostAnswer<ChatRoomState?>(category: .chat,
                                                  logger: logger,
                                                  leavesOutcomeUnknown: { $0.leavesSendOutcomeUnknown },
                                                  refetch: { [self] in try await read(group) },
                                                  // The read wrote the cache itself.
                                                  apply: { _ in })
        let id = draft.clientMessageID
        return await readBack.settle(what, despite: error) { room in
            room?.message(clientMessageID: id, from: senderUserID) != nil
        }.isLanded
    }

    /// The room as the cache holds it after a read: its first page for a room never read, else what came since.
    private func read(_ group: SportGroup) async throws -> ChatRoomState? {
        guard cache.room(for: group.id) != nil else {
            return try await catchUp.loadNewest(groupID: group.id, epoch: group.channelEpoch)
        }
        // No transcript is on screen here: the read looks for the message, not for what was deleted meanwhile.
        return try await catchUp.catchUp(groupID: group.id, reviewing: false)
    }

    /// Every failure reaches the popup; one that says the room is no longer the caller's drops it everywhere
    /// first, as an open chat does.
    private func report(_ error: any Error, in groupID: String) {
        if let refusal = error as? AppError, refusal.endsRoomAccess {
            realtime.removeGroupLocally(groupID, reason: "\(refusal)")
        }
        errorCenter.report(error)
    }
}
