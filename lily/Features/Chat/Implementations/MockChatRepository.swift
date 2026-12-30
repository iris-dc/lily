import Foundation

#if DEBUG
/// Chat without a backend: fixture rooms for the caller's groups, sends that echo back over the mock realtime bus
/// after `AppConfig.Chat.mockEchoDelay`, and, when asked (`-mock-chat-replies`), rooms of `mockLongRoomMessages`
/// rows and a fixture member who answers after `mockAutoReplyDelay`. A clear moves the caller's floor past every
/// stored row (`floors`), and hides a conversation from Mine until any new line, the caller's included, brings it back.
/// Every id minted here (a send, a reply, a floor) comes from `MockChatFixtures.sentMessageID`, so it sorts after the
/// room's fixture rows and after every earlier id of the run, as the backend's ULIDs do: pages, floors and the stores
/// compare ids as strings. Attachments live in `MockAttachmentStore` (`MockChatRepository+Attachments.swift`); polls
/// and pins follow the backend's rules in `MockChatRepository+Polls.swift`. Like the backend, a catch-up page names
/// what was deleted since its watermark, and a send moves its sender's read marker when nothing was unread.
final class MockChatRepository: ChatRepository {
    /// Stored state is internal, not private, so `MockChatRepository+Polls.swift` can reach it.
    var rooms: [String: [ChatMessage]] = [:]
    /// The caller's history floor per room: pages show only the ids above it.
    private var floors: [String: String] = [:]
    /// Per room: its pins, oldest first, its poll revision, and the voters of its public polls by option id.
    var pins: [String: [PinnedMessage]] = [:]
    var pollRevisions: [String: Int] = [:]
    var pollVoters: [String: [String: [PollVoters.Voter]]] = [:]
    /// The once keys of the booking and pack rows added to the conversations: one per booking and event, one per
    /// proposal for a row about a new time, and one per pack and event, as the backend keeps them
    /// (`MockChatRepository+Bookings.swift`).
    var postedBookingRows: Set<String> = []
    /// Per room, in the order they were made: each delete beside the newest row the room held then, which is how
    /// a catch-up page tells the deletes made since its watermark.
    private var deletions: [String: [(messageID: String, newestID: String)]] = [:]
    private var replyIndex = 0
    private var sequence = 0
    /// Internal, not private, where the `+Polls` file asks who a voter is.
    let groups: MockGroupRepository
    private let transport: MockRealtimeTransport
    let identity: any IdentityProvider
    let logger: any Logging
    /// The bucket's stand-in, shared with the mock uploader and the loader's URL protocol.
    let attachments: MockAttachmentStore
    /// Whether a fixture member answers every send (`-mock-chat-replies`).
    let autoReplies: Bool
    /// Whether the Kickers room carries a line whose sender deleted their account (`-mock-deleted-user`).
    let deletedSender: Bool
    /// The coaches world, when the run has one: a conversation with a coach or a client carries a card for every
    /// session asked between the two and for what became of it, the invitation a coach sent with an approval,
    /// and a card for what became of every pack of sessions between the two.
    let bookings: MockCoachRepository?
    let now: () -> Date
    private let sleep: Sleep

    init(groups: MockGroupRepository,
         transport: MockRealtimeTransport,
         identity: any IdentityProvider,
         logger: any Logging,
         attachments: MockAttachmentStore,
         autoReplies: Bool,
         deletedSender: Bool = false,
         bookings: MockCoachRepository? = nil,
         now: @escaping () -> Date = { .now },
         sleep: @escaping Sleep = systemSleep) {
        self.groups = groups
        self.transport = transport
        self.identity = identity
        self.logger = logger
        self.attachments = attachments
        self.autoReplies = autoReplies
        self.deletedSender = deletedSender
        self.bookings = bookings
        self.now = now
        self.sleep = sleep
    }

    /// The caller as the fixtures and the backend's stamps name them; computed, so the name follows a language change.
    var callerID: String { identity.currentUserID ?? "" }
    var callerName: String { AppBranding.Groups.Create.mockOwnerName }

    func newest(groupID: String) async throws -> MessagePage {
        let (group, messages) = try await visibleRoom(groupID)
        let size = AppConfig.Chat.historyPageSize
        return page(Array(messages.suffix(size)), hasMore: messages.count > size, in: group)
    }

    func older(groupID: String, before messageID: String) async throws -> MessagePage {
        let (group, messages) = try await visibleRoom(groupID)
        let earlier = messages.filter { $0.id < messageID }
        let size = AppConfig.Chat.historyPageSize
        return page(Array(earlier.suffix(size)), hasMore: earlier.count > size, in: group)
    }

    func newer(groupID: String, after messageID: String) async throws -> MessagePage {
        let (group, messages) = try await visibleRoom(groupID)
        let later = messages.filter { $0.id > messageID }
        let size = AppConfig.Chat.catchUpPageSize
        return page(Array(later.prefix(size)), hasMore: later.count > size, in: group, deletedSince: messageID)
    }

    /// Every page carries the room's pins and poll revision, as the backend's do; a catch-up page (`watermark`)
    /// also names the visible messages deleted since, oldest delete first, at most
    /// `AppConfig.Chat.mockDeletedIDsPerPage` of them, and says when it left some out.
    private func page(_ items: [ChatMessage],
                      hasMore: Bool,
                      in group: SportGroup,
                      deletedSince watermark: String? = nil) -> MessagePage {
        let floor = floors[group.id] ?? ""
        let deleted = watermark.map { watermark in
            (deletions[group.id] ?? []).filter { $0.newestID >= watermark && $0.messageID > floor }.map(\.messageID)
        }
        let cap = AppConfig.Chat.mockDeletedIDsPerPage
        return MessagePage(items: quotesAsTheyStand(items, in: group.id),
                           hasMore: hasMore,
                           channelEpoch: group.channelEpoch,
                           pollRevision: pollRevisions[group.id] ?? 0,
                           pins: standingPins(in: group.id),
                           deletedIds: deleted.map { Array($0.prefix(cap)) },
                           deletesTruncated: (deleted?.count ?? 0) > cap)
    }

    /// Like the backend: the same client id from the same sender answers the stored message, and one another
    /// sender used is the caller's to use, storing a row of their own (a client id is deduplicated per sender); a
    /// reply carries the quote of its target as stored here, and every attachment named must have been uploaded
    /// by the caller into this room (a blank text is fine with one, refused without). A text starting with
    /// `AppConfig.Chat.mockFailingPrefix` is never stored and fails like a lost connection.
    func send(groupID: String, _ draft: MessageDraft) async throws -> SentMessage {
        let (group, messages) = try await room(groupID)
        guard !draft.trimmedText.hasPrefix(AppConfig.Chat.mockFailingPrefix) else { throw AppError.network }
        if let stored = messages.first(where: { $0.clientMessageId == draft.clientMessageID && $0.senderUserId == callerID }) {
            logger.debug(.chat, "Mock send replayed for message \(stored.id)")
            return SentMessage(message: stored, channelEpoch: group.channelEpoch)
        }
        let payload = draft.payload
        guard payload.text != nil || payload.attachments != nil || payload.poll != nil else { throw AppError.messageSendFailed }
        if payload.poll != nil, group.isDirect { throw AppError.pollsNotAllowed }
        let message = ChatMessage(id: nextID(in: groupID),
                                  groupId: groupID,
                                  senderUserId: callerID,
                                  senderName: callerName,
                                  kind: draft.poll == nil ? .text : .poll,
                                  text: payload.text,
                                  clientMessageId: draft.clientMessageID,
                                  sentAt: now(),
                                  replyTo: try replyQuote(for: draft, in: groupID, messages),
                                  attachments: try storedAttachments(payload.attachments ?? [], in: groupID, by: callerID),
                                  poll: draft.poll?.preview)
        // Asked before the message is stored: afterwards the room's newest line is the caller's own.
        let hadNothingUnread = !group.hasUnread
        post(message, in: group, echoAfter: AppConfig.Chat.mockEchoDelay)
        if autoReplies { scheduleReply(in: group) }
        var marker: String?
        if hadNothingUnread { marker = try? groups.markRead(id: groupID, messageID: message.id) }
        return SentMessage(message: message, channelEpoch: group.channelEpoch, lastReadMessageId: marker)
    }

    func delete(groupID: String, messageID: String) async throws -> ChatMessage {
        let (group, messages) = try await room(groupID)
        guard let index = messages.firstIndex(where: { $0.id == messageID }) else { throw AppError.messageNotFound }
        let message = messages[index]
        guard message.isSent(by: identity.currentUserID) || group.role?.isAdmin == true else { throw AppError.insufficientRole }
        if message.isDeleted { return message }
        let deleted = message.markingDeleted()
        rooms[groupID]?[index] = deleted
        deletions[groupID, default: []].append((messageID, messages.last?.id ?? messageID))
        pins[groupID]?.removeAll { $0.messageId == messageID }
        publish(.messageDeleted(groupID: groupID, id: messageID), to: group, after: AppConfig.Chat.mockEchoDelay)
        return deleted
    }

    /// The marker lives on the group mock's membership, so Mine reflects it on the next load.
    func markRead(groupID: String, messageID: String) async throws -> ReadMarker {
        let (group, _) = try await room(groupID)
        let marker = try groups.markRead(id: groupID, messageID: messageID)
        return ReadMarker(lastReadMessageId: marker, channelEpoch: group.channelEpoch)
    }

    /// Like the backend: the caller's floor moves to now, so every row stored so far drops out of their pages while
    /// everyone else keeps it; the read marker is parked at the floor (the backend judges unread against the later of
    /// the two), so a room cleared from the Chats row's menu reads as read on the next Mine load even if it was never
    /// opened; a conversation also leaves Mine until a new line from either side brings it back.
    func clearHistory(groupID: String) async throws -> ClearedHistory {
        let (group, _) = try await room(groupID)
        let floor = nextID(in: groupID)
        floors[groupID] = floor
        _ = try groups.markRead(id: groupID, messageID: floor)
        if group.isDirect { groups.hideConversation(id: groupID) }
        logger.info(.chat, "Mock chat history cleared for group \(groupID)")
        return ClearedHistory(historyFloor: floor, hidden: group.isDirect, channelEpoch: group.channelEpoch)
    }

    /// The group as the caller may see it, and its rows, built on first access for the caller of that moment. Under
    /// `autoReplies` (the demo flag) rooms are deep enough to page.
    func room(_ groupID: String) async throws -> (SportGroup, [ChatMessage]) {
        let group = try await groups.group(id: groupID)
        guard group.isMember else { throw AppError.notAMember }
        if rooms[groupID] == nil {
            rooms[groupID] = MockChatFixtures.messages(in: group,
                                                       callerID: callerID,
                                                       callerName: callerName,
                                                       now: now(),
                                                       count: autoReplies ? AppConfig.Chat.mockLongRoomMessages : nil)
            if deletedSender, groupID == MockGroupFixtures.kickersID {
                let after = group.lastMessageAt ?? group.createdAt
                rooms[groupID]?.append(MockChatFixtures.deletedSenderMessage(groupID: groupID, after: after))
            }
            pins[groupID] = MockChatFixtures.pins(in: rooms[groupID] ?? [])
            pollVoters = pollVoters.merging(MockChatFixtures.pollVoters(in: rooms[groupID] ?? [])) { $1 }
        }
        addBookingRows(to: group)
        return (group, rooms[groupID] ?? [])
    }

    /// The quote a reply carries, snapshotted like the backend does: the target must be a row above the caller's floor
    /// that is not deleted (`REPLY_TARGET_NOT_FOUND` otherwise); a system row is refused as the validation failure it is.
    private func replyQuote(for draft: MessageDraft, in groupID: String, _ messages: [ChatMessage]) throws -> ReplyQuote? {
        guard let targetID = draft.replyTo?.messageId else { return nil }
        let target = messages.first { $0.id == targetID && $0.id > floors[groupID] ?? "" && !$0.isDeleted }
        guard let target else { throw AppError.replyTargetNotFound }
        guard !target.isSystem else { throw AppError.messageSendFailed }
        return ReplyQuote(quoting: target, senderName: target.senderName)
    }

    /// The room's rows above the caller's floor: what every page is cut from.
    func visibleRoom(_ groupID: String) async throws -> (SportGroup, [ChatMessage]) {
        let (group, messages) = try await room(groupID)
        let floor = floors[groupID] ?? ""
        return (group, messages.filter { $0.id > floor })
    }

    /// A new line in the room, echoed over the bus after `delay` as the backend publishes after its commit; a hidden
    /// conversation is back in Mine with it, as the backend's floor rule implies.
    func post(_ message: ChatMessage, in group: SportGroup, echoAfter delay: Duration) {
        rooms[group.id, default: []].append(message)
        groups.noteMessage(message, in: group.id)
        if group.isDirect { groups.unhideConversation(id: group.id) }
        publish(.message(message), to: group, after: delay)
    }

    /// Per room: after every fixture row of the room and after every earlier send, reply or floor of this run.
    func nextID(in groupID: String) -> String {
        sequence += 1
        return MockChatFixtures.sentMessageID(groupID: groupID, sequence: sequence)
    }

    private func scheduleReply(in group: SportGroup) {
        let reply = MockChatFixtures.replies[replyIndex % MockChatFixtures.replies.count]
        replyIndex += 1
        let sender = MockChatFixtures.senders[0]
        let delay = AppConfig.Chat.mockAutoReplyDelay
        Task { [weak self, sleep] in
            guard (try? await sleep(delay)) != nil, let self else { return }
            let message = ChatMessage(id: nextID(in: group.id),
                                      groupId: group.id,
                                      senderUserId: MockGroupFixtures.memberID(for: sender),
                                      senderName: sender,
                                      text: reply,
                                      sentAt: now())
            post(message, in: group, echoAfter: .zero)
        }
    }

    /// What the backend would publish after the commit, to the room's current channel.
    private func publish(_ envelope: RealtimeEnvelope, to group: SportGroup, after delay: Duration) {
        Task { [weak self, sleep] in
            guard (try? await sleep(delay)) != nil, let self else { return }
            transport.post(envelope, to: .room(groupID: group.id, epoch: group.channelEpoch))
        }
    }
}

extension MockChatRepository {
    /// Like the backend, which judges a quote at every read: it keeps its words only while its original is stored
    /// and not deleted, on a reply and on a pin's note alike.
    func quotesAsTheyStand(_ items: [ChatMessage], in groupID: String) -> [ChatMessage] {
        let live = Set((rooms[groupID] ?? []).filter { !$0.isDeleted }.map(\.id))
        return items.map { message in
            guard let quote = message.replyTo, !live.contains(quote.messageId) else { return message }
            return message.withholdingQuotedWords()
        }
    }
}
#endif
