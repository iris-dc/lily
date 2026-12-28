import Foundation

/// The read marker of one room: what the caller has seen reaches the badge at once and the backend at a pace. The shown
/// id is the cache's `displayMaxID`, the dot goes through `UnreadCenter` the moment a line is read, and `PUT .../read`
/// goes out at once on opening, leaving or backgrounding, and at most once per `interval` while the room is open. A
/// refused flush is a warning, never the popup: the id is given back so the next attempt carries it, and the interval
/// keeps its pace so a refusing backend is not asked again at once. The caller's own message stored after the screen
/// left is followed at once (`ownMessageStored`): nobody is left to flush it at a pace. A send that moved the
/// marker itself is taken as flushed (`sendMovedMarker`): the backend has nothing left to hear for that message.
final class ReadMarkerFlusher {
    /// The newest id the backend was told of; given back to the previous value when the request fails.
    private(set) var lastFlushedID: String?
    /// When the last request went out, failed or not: the interval is measured from here.
    private(set) var lastFlushAt: Date?
    /// The epoch the backend's answer carried; the room adopts a newer one (resubscribe, catch up).
    var onEpoch: ((Int) async -> Void)?

    private var task: Task<Void, Never>?
    private let groupID: String
    private let repository: any ChatRepository
    private let cache: any ChatHistoryCache
    private let unread: UnreadCenter
    private let logger: any Logging
    private let interval: TimeInterval
    private let now: () -> Date
    private let sleep: Sleep

    init(groupID: String,
         repository: any ChatRepository,
         cache: any ChatHistoryCache,
         unread: UnreadCenter,
         logger: any Logging,
         interval: TimeInterval = AppConfig.Chat.readMarkFlushInterval,
         now: @escaping () -> Date = { .now },
         sleep: @escaping Sleep = systemSleep) {
        self.groupID = groupID
        self.repository = repository
        self.cache = cache
        self.unread = unread
        self.logger = logger
        self.interval = interval
        self.now = now
        self.sleep = sleep
    }

    /// The room is on screen: the dot goes and the backend hears at once.
    func opened() async {
        unread.markRead(groupID: groupID, upTo: shownID)
        await flush()
    }

    /// A line was read in the open room: the dot goes at once, the backend hears within `interval` of the last request,
    /// in one flush that carries whatever is newest by then.
    func noteRead() {
        unread.markRead(groupID: groupID, upTo: shownID)
        guard task == nil, shownID != lastFlushedID else { return }
        let elapsed = lastFlushAt.map { now().timeIntervalSince($0) } ?? .infinity
        let wait = max(interval - elapsed, 0)
        // The task lets go of its slot first, or the flush would cancel the very task running it before the request.
        task = Task { [weak self, sleep] in
            if wait > 0 { guard (try? await sleep(.seconds(wait))) != nil else { return } }
            // A flush that cancelled this timer as its sleep ended has sent what there was; the slot is not ours.
            guard !Task.isCancelled, let self else { return }
            task = nil
            await flush()
        }
    }

    /// The backend moved the caller's marker onto their own message in the send's transaction: that id counts as
    /// told, so no flush goes out for it, paced or not. The marker only moves forward.
    func sendMovedMarker(to messageID: String) {
        guard messageID > (lastFlushedID ?? "") else { return }
        lastFlushedID = messageID
        logger.debug(.chat, "Read marker of group \(groupID) moved with the send of message \(messageID)")
    }

    /// The caller's own message was stored. With the room on screen it is read like any row. Once the screen left
    /// (or the app went to the background) no paced flush will ever run, and the backend flags a room for its
    /// sender's own line, so it hears at once; unless a line the caller has not seen arrived meanwhile, which
    /// keeps the room unread and the marker where it is.
    func ownMessageStored(_ messageID: String, onScreen: Bool) async {
        guard !onScreen else { return noteRead() }
        guard !unread.hasUnread(groupID: groupID), unread.followOwnMessage(groupID: groupID, messageID: messageID) else {
            logger.debug(.chat, "Read marker kept for group \(groupID): a line arrived before message \(messageID) was stored")
            return
        }
        await flush()
    }

    /// Leaving or backgrounding: the backend hears at once, and a flush waiting out the interval goes with it. What
    /// is sent was on screen, however it got there, so the dot goes for it too.
    func flush() async {
        task?.cancel()
        task = nil
        guard let id = shownID, id != lastFlushedID else { return }
        unread.markRead(groupID: groupID, upTo: id)
        let previous = lastFlushedID
        lastFlushedID = id
        lastFlushAt = now()
        do {
            let marker = try await repository.markRead(groupID: groupID, messageID: id)
            logger.debug(.chat, "Read marker flushed for group \(groupID)")
            await onEpoch?(marker.channelEpoch)
        } catch {
            // A send's answer may have moved the marker past this id meanwhile: that one stands.
            if lastFlushedID == id { lastFlushedID = previous }
            guard !AppError.isCancellation(error) else { return }
            logger.warning(.chat, "Read marker failed for group \(groupID): \(error)")
        }
    }

    /// The newest row on screen, as the cache holds it; `nil` for a room not cached or without a line.
    private var shownID: String? { cache.room(for: groupID)?.displayMaxID }
}
