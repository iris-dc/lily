import Foundation

/// `RoomMessageSending` by the rules a chat on screen sends by, without the screen: a `TRY_AGAIN` is repeated once,
/// the stored message goes into the cached room and moves the room up Mine, an epoch newer than the one known is
/// followed, an answer that never came is settled by a read of the room before anything is reported, and a room the
/// caller turns out to have lost is dropped everywhere. It carries those rules for a sender that has no transcript
/// on screen, so no bubble stands for the message meanwhile; a chat keeps its own send, built around its bubble.
/// Two of the chat's rules are left to the screen that sends through here: the pause after a message refused as
/// one too many (the outcome names the failure and the screen keeps its controls off for it), and the read marker, which
/// stays where it is, because the caller has not seen the room.
final class RoomMessageSender: RoomMessageSending {
    private let repository: any ChatRepository
    private let cache: any ChatHistoryCache
    private let activity: any RoomActivityRecorder
    private let catchUp: ChatCatchUp
    private let realtime: RealtimeSessionController
    private let errorCenter: ErrorCenter
    private let logger: any Logging
    private let tryAgainDelay: Duration

    init(repository: any ChatRepository,
         cache: any ChatHistoryCache,
         activity: any RoomActivityRecorder,
         catchUp: ChatCatchUp,
         realtime: RealtimeSessionController,
         errorCenter: ErrorCenter,
         logger: any Logging,
         tryAgainDelay: Duration = AppConfig.API.tryAgainDelay) {
        self.repository = repository
        self.cache = cache
        self.activity = activity
        self.catchUp = catchUp
        self.realtime = realtime
        self.errorCenter = errorCenter
        self.logger = logger
        self.tryAgainDelay = tryAgainDelay
    }

    func send(_ draft: MessageDraft, to group: SportGroup) async -> MessageSendOutcome {
        var failure: AppError?
        let what = "Sending message \(draft.clientMessageID) in group \(group.id)"
        let gate = WriteGate(category: .chat,
                             logger: logger,
                             tryAgainDelay: tryAgainDelay,
                             report: { [self] error in
                                 failure = AppError.wrapping(error)
                                 report(error, in: group.id)
                             },
                             isExpected: { $0.isChatRefusal })
        let went = await gate.run(what, settling: { error in await landed(draft, in: group, what: what, despite: error) }, {
            let sent = try await repository.send(groupID: group.id, draft)
            store(sent, in: group.id)
        })
        if went { return .sent }
        return failure.map(MessageSendOutcome.failed) ?? .dropped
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

    /// The backend commits before it answers: after an answer that never came the room is read, and a message
    /// there under the draft's id is the one this send stored.
    private func landed(_ draft: MessageDraft, in group: SportGroup, what: String, despite error: any Error) async -> Bool {
        let readBack = LostAnswer<ChatRoomState?>(category: .chat,
                                                  logger: logger,
                                                  leavesOutcomeUnknown: { $0.leavesSendOutcomeUnknown },
                                                  refetch: { [self] in try await read(group) },
                                                  // The read wrote the cache itself.
                                                  apply: { _ in })
        let id = draft.clientMessageID
        return await readBack.settle(what, despite: error) { $0?.message(clientMessageID: id) != nil }.isLanded
    }

    /// The room as the cache holds it after a read: its first page for a room never read, else what came since.
    private func read(_ group: SportGroup) async throws -> ChatRoomState? {
        guard cache.room(for: group.id) != nil else {
            return try await catchUp.loadNewest(groupID: group.id, epoch: group.channelEpoch)
        }
        return try await catchUp.catchUp(groupID: group.id)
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
