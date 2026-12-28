import Foundation
@testable import lily

/// Scriptable `ChatRepository`: pages answer from queues (once a queue runs dry an empty page with the pins and the
/// poll revision of the last page answered, as a room nothing happened in would), sends from `sendErrors`,
/// then `sentMessages`, then a `sent-N` fixture; every call is recorded in order. `holdsRequests` parks page, send, delete,
/// clear and link-refresh requests until released, each recorded before it waits so a test can see it in flight.
@MainActor
final class FakeChatRepository: ChatRepository, HoldsRequests {
    var epoch = 1
    var newestPages: [MessagePage] = []
    var olderPages: [MessagePage] = []
    var newerPages: [MessagePage] = []
    /// Thrown by the next sends, one each, before a send succeeds.
    var sendErrors: [any Error] = []
    /// Answered to the next sends, one each, before the `sent-N` fallback: the message a test will also post as the echo.
    var sentMessages: [ChatMessage] = []
    /// Thrown by every page request when set.
    var pageError: (any Error)?
    var deleteError: (any Error)?
    var readMarkerError: (any Error)?
    var clearError: (any Error)?
    /// Whether a clear answers `hidden`, as the backend does for a conversation.
    var clearAnswersHidden = false
    /// The floor the next clear answers; `nil` answers one that sorts after every fixture id, as the backend's floor
    /// (now) sorts after every stored message.
    var clearFloor: String?
    var uploadError: (any Error)?
    /// Answered to the next link refreshes, one each; `.attachmentUnavailable` once they run dry.
    var refreshLinks: [AttachmentLink] = []
    var refreshError: (any Error)?
    /// The epoch the next send and read marker answers carry; `epoch` otherwise.
    var responseEpoch: Int?
    /// A backend that names its deletes: a `newer` page from a queue run dry says none was deleted, where an
    /// older backend says nothing.
    var namesDeletes = false
    /// A backend whose send moves its sender's read marker: the answer names the stored message as read.
    var sendMovesMarker = false
    /// Runs at the start of every request, so a test can look at other collaborators at that moment.
    var onRequest: () -> Void = {}
    let hold = RequestHold()
    /// Parks ticket requests alone, each recorded before it waits.
    let ticketHold = RequestHold()
    /// Parks read-marker requests alone, each recorded before it waits.
    let markerHold = RequestHold()
    /// The poll and pin routes' answers and calls (`ChatPollDoubles.swift`).
    let polls = FakePollRoutes()
    private(set) var newestGroupIDs: [String] = []
    private(set) var olderRequests: [(groupID: String, before: String)] = []
    private(set) var newerRequests: [(groupID: String, after: String)] = []
    private(set) var sentDrafts: [MessageDraft] = []
    private(set) var deletedMessageIDs: [String] = []
    private(set) var readMarks: [(groupID: String, messageID: String)] = []
    private(set) var clearedGroupIDs: [String] = []
    private(set) var uploadRequests: [(groupID: String, request: UploadRequestPayload)] = []
    private(set) var refreshRequests: [RefreshRequest] = []
    private var sequence = 0
    private var ticketSequence = 0
    /// What the last scripted page said of the room's pins and polls; every page of an unchanged room says the same.
    private var lastPins: [PinnedMessage] = []
    private var lastPollRevision = 0

    struct RefreshRequest: Equatable {
        let groupID: String
        let messageID: String
        let attachmentID: String
    }

    func newest(groupID: String) async throws -> MessagePage {
        newestGroupIDs.append(groupID)
        return try await page(\.newestPages)
    }

    func older(groupID: String, before messageID: String) async throws -> MessagePage {
        olderRequests.append((groupID, messageID))
        return try await page(\.olderPages)
    }

    func newer(groupID: String, after messageID: String) async throws -> MessagePage {
        newerRequests.append((groupID, messageID))
        let page = try await page(\.newerPages)
        guard namesDeletes, page.deletedIds == nil else { return page }
        return MessagePage(items: page.items,
                           hasMore: page.hasMore,
                           channelEpoch: page.channelEpoch,
                           nextAfter: page.nextAfter,
                           pollRevision: page.pollRevision,
                           pins: page.pins,
                           deletedIds: [])
    }

    func send(groupID: String, _ draft: MessageDraft) async throws -> SentMessage {
        onRequest()
        sentDrafts.append(draft)
        try await hold.waitOrThrow()
        if !sendErrors.isEmpty { throw sendErrors.removeFirst() }
        if !sentMessages.isEmpty { return answer(sentMessages.removeFirst()) }
        sequence += 1
        let message = ChatMessage.fixture(id: "sent-\(sequence)",
                                          groupID: groupID,
                                          senderUserID: TestFixtures.user.id,
                                          text: draft.payload.text,
                                          clientMessageID: draft.clientMessageID,
                                          replyTo: draft.replyTo,
                                          attachments: (draft.payload.attachments ?? []).map(Attachment.fixture(from:)))
        return answer(message)
    }

    private func answer(_ message: ChatMessage) -> SentMessage {
        SentMessage(message: message,
                    channelEpoch: responseEpoch ?? epoch,
                    lastReadMessageId: sendMovesMarker ? message.id : nil)
    }

    func requestUpload(groupID: String, _ request: UploadRequestPayload) async throws -> UploadTicket {
        uploadRequests.append((groupID, request))
        try await ticketHold.waitOrThrow()
        if let uploadError { throw uploadError }
        ticketSequence += 1
        return .fixture(attachmentID: "att-\(ticketSequence)", thumbnail: request.thumbnail != nil)
    }

    func refreshAttachment(groupID: String, messageID: String, attachmentID: String) async throws -> AttachmentLink {
        refreshRequests.append(RefreshRequest(groupID: groupID, messageID: messageID, attachmentID: attachmentID))
        try await hold.waitOrThrow()
        if let refreshError { throw refreshError }
        guard !refreshLinks.isEmpty else { throw AppError.attachmentUnavailable }
        return refreshLinks.removeFirst()
    }

    func delete(groupID: String, messageID: String) async throws -> ChatMessage {
        deletedMessageIDs.append(messageID)
        try await hold.waitOrThrow()
        if let deleteError { throw deleteError }
        return ChatMessage.fixture(id: messageID, groupID: groupID).markingDeleted()
    }

    func markRead(groupID: String, messageID: String) async throws -> ReadMarker {
        readMarks.append((groupID, messageID))
        await markerHold.wait()
        if let readMarkerError { throw readMarkerError }
        return ReadMarker(lastReadMessageId: messageID, channelEpoch: responseEpoch ?? epoch)
    }

    func clearHistory(groupID: String) async throws -> ClearedHistory {
        onRequest()
        clearedGroupIDs.append(groupID)
        try await hold.waitOrThrow()
        if let clearError { throw clearError }
        sequence += 1
        return ClearedHistory(historyFloor: clearFloor ?? "~floor-\(sequence)",
                              hidden: clearAnswersHidden,
                              channelEpoch: responseEpoch ?? epoch)
    }

    private func page(_ queue: ReferenceWritableKeyPath<FakeChatRepository, [MessagePage]>) async throws -> MessagePage {
        onRequest()
        try await hold.waitOrThrow()
        if let pageError { throw pageError }
        guard !self[keyPath: queue].isEmpty else {
            return MessagePage(items: [], hasMore: false, channelEpoch: epoch, pollRevision: lastPollRevision, pins: lastPins)
        }
        let page = self[keyPath: queue].removeFirst()
        (lastPins, lastPollRevision) = (page.pins, page.pollRevision)
        return page
    }
}

/// A transport that records what the controller does and lets a test feed envelopes or end streams. Every
/// subscription is confirmed as it is made, unless `holdsConfirmations` leaves that to `confirm(_:)`.
@MainActor
final class FakeRealtimeTransport: RealtimeTransport {
    private struct Subscription {
        let channel: RealtimeChannel
        let continuation: AsyncThrowingStream<RealtimeDelivery, any Error>.Continuation
    }

    /// While true a subscription stays unconfirmed, as one whose `subscribe_success` is still on its way.
    var holdsConfirmations = false

    /// Thrown by the next connects, one each, once any hold lifts.
    var connectErrors: [any Error] = []
    /// While true, `connect(endpoint:)` suspends until `releaseConnects()`. A connect held through a `close()` still
    /// completes when released, as a handshake the cancellation reached too late does.
    var holdsConnects: Bool {
        get { connects.isEnabled }
        set { connects.isEnabled = newValue }
    }
    /// While true, `disconnect()` suspends until `releaseDisconnects()`.
    var holdsDisconnects: Bool {
        get { disconnects.isEnabled }
        set { disconnects.isEnabled = newValue }
    }
    private let connects = RequestHold()
    private let disconnects = RequestHold()
    private(set) var connectedEndpoints: [URL] = []
    /// Disconnects that ran to completion; one cancelled while held leaves the socket as it was.
    private(set) var disconnectCount = 0
    /// Every channel ever subscribed, in order.
    private(set) var subscriptionLog: [RealtimeChannel] = []
    private var subscriptions: [UUID: Subscription] = [:]

    var connectCount: Int { connectedEndpoints.count }
    /// The channels with a live stream right now.
    var subscribedChannels: [RealtimeChannel] { subscriptions.values.map(\.channel) }

    /// A connect held right now.
    var isConnecting: Bool { connects.isHolding }
    /// A disconnect held right now.
    var isDisconnecting: Bool { disconnects.isHolding }

    func connect(endpoint: URL) async throws {
        await connects.wait()
        if !connectErrors.isEmpty { throw connectErrors.removeFirst() }
        connectedEndpoints.append(endpoint)
    }

    func subscribe(to channel: RealtimeChannel) -> AsyncThrowingStream<RealtimeDelivery, any Error> {
        let id = UUID()
        let (stream, continuation) = AsyncThrowingStream<RealtimeDelivery, any Error>.makeStream()
        subscriptions[id] = Subscription(channel: channel, continuation: continuation)
        subscriptionLog.append(channel)
        if !holdsConfirmations { continuation.yield(.subscribed) }
        continuation.onTermination = { [weak self] _ in
            Task { @MainActor [weak self] in self?.subscriptions[id] = nil }
        }
        return stream
    }

    func disconnect() async {
        await disconnects.wait()
        guard !Task.isCancelled else { return }
        disconnectCount += 1
        let open = subscriptions.values
        subscriptions.removeAll()
        open.forEach { $0.continuation.finish() }
    }

    /// Lets every held connect through and stops holding new ones.
    func releaseConnects() {
        connects.release()
    }

    /// Lets every held disconnect through and stops holding new ones.
    func releaseDisconnects() {
        disconnects.release()
    }

    func post(_ envelope: RealtimeEnvelope, to channel: RealtimeChannel) {
        subscriptions.values.filter { $0.channel == channel }.forEach { $0.continuation.yield(.envelope(envelope)) }
    }

    /// The API confirms the live subscription of `channel`.
    func confirm(_ channel: RealtimeChannel) {
        subscriptions.values.filter { $0.channel == channel }.forEach { $0.continuation.yield(.subscribed) }
    }

    /// Ends the stream of `channel` the way the library would: refused, or with the connection.
    func finish(_ channel: RealtimeChannel, throwing error: RealtimeTransportError?) {
        for (id, subscription) in subscriptions where subscription.channel == channel {
            subscriptions[id] = nil
            subscription.continuation.finish(throwing: error)
        }
    }
}

/// Answers a fixed endpoint; `holdsRequests` parks every request until `releaseRequests()`.
@MainActor
final class FakeRealtimeEndpointProvider: RealtimeEndpointProvider, HoldsRequests {
    var url: URL?
    /// Whether no endpoint means only that it is not known yet.
    var mayLearnEndpoint = false
    let hold = RequestHold()
    private(set) var requestCount = 0

    init(url: URL? = URL(string: "https://realtime.test/event")) {
        self.url = url
    }

    func endpoint() async -> URL? {
        requestCount += 1
        await hold.wait()
        return url
    }
}

/// A clock a test moves by hand.
@MainActor
final class DateClock {
    var now: Date

    init(_ now: Date = Date(timeIntervalSince1970: 1_800_000_000)) {
        self.now = now
    }

    func advance(by seconds: TimeInterval) {
        now = now.addingTimeInterval(seconds)
    }
}
