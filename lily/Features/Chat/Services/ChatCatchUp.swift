import Foundation

/// Brings cached rooms up to date over REST, anchored to each room's `restWatermark`: the first page for a room seen
/// for the first time, `newer` pages for one already held. Shared by the open chat and the realtime controller, so
/// the resume protocol and the chat screen recover a room the same way, into the same cache. A room is left either
/// read to its end or on its newest page, never on rows with a gap above them; what was deleted while a room was
/// not heard reaches it with the pages after its watermark, which name it (`MessagePage.deletedIds`), and only
/// where they cannot (a backend that names none, a room last read before it did) is the newest page of a room
/// someone is looking at read again; and a room read to its end while its channel was heard follows the feed
/// from then on (`ChatRoomState.isFollowing`). A page naming a later poll revision than the room holds is
/// followed by one refresh of the polls held, the only way others' votes reach them.
/// A `SessionObserver` only for its warm-up bookkeeping; the rooms themselves are the cache's to clear.
final class ChatCatchUp: SessionObserver {
    private let repository: any ChatRepository
    /// Internal, with the logger, the clock and the warm-up's bookkeeping, for the warm-up's file.
    let cache: any ChatHistoryCache
    let logger: any Logging
    let now: () -> Date
    /// The live feed, which takes this place when it is made; without one no room is ever heard.
    weak var feed: (any RoomFeed)?
    /// How many reads of each room are under way, the ones waiting for their turn among them: the feed asks
    /// before it starts one of its own.
    private var running: [String: Int] = [:]
    /// Each room's turn while a read of it is under way: its reads run one at a time, in the order they were
    /// asked for.
    private var turns: [String: SlotGate] = [:]
    /// The rooms being warmed for the Chats list, so a list that reappears while one runs asks nothing twice.
    var preloading: Set<String> = []
    /// When each room's last warm-up failed, so a dead backend costs one request per room per
    /// `AppConfig.Chat.preloadRetryInterval`, not one per tab visit.
    var failedPreloads: [String: Date] = [:]
    /// An `after` page of this backend has named its deletes: a room read from now on hears of every later one.
    private var backendNamesDeletes = false

    init(repository: any ChatRepository,
         cache: any ChatHistoryCache,
         logger: any Logging,
         now: @escaping () -> Date = { .now }) {
        self.repository = repository
        self.cache = cache
        self.logger = logger
        self.now = now
    }

    /// The newest page of a room, merged into the cached room. A room not held yet is cached as a stub before the
    /// request, so a live message arriving meanwhile has somewhere to land; `nil` when the room was dropped while the
    /// page was in flight (the caller lost the group), which the page must not undo.
    @discardableResult
    func loadNewest(groupID: String, epoch: Int) async throws -> ChatRoomState? {
        if cache.room(for: groupID) == nil {
            cache.store(ChatRoomState(groupID: groupID, channelEpoch: epoch), for: groupID)
        }
        return try await read(groupID, reviewing: false, startingAfresh: true)
    }

    /// Everything after the room's watermark, at most `AppConfig.Chat.maxCatchUpPages` pages; a room without a
    /// watermark yet takes the newest page instead, and so does one those pages did not bring to its end, which is
    /// then left on that page (`ChatRoomState.applyLatest`). `reviewing` says someone is looking at the room: unless
    /// it follows the feed or the pages named every delete since its last read, its newest page is read again
    /// after them, for what was deleted while nobody heard.
    /// `nil` when the room is not cached or was dropped meanwhile. Every page is merged into the room as the cache
    /// holds it at that moment, never into a copy taken before the request, so nothing that landed in flight is lost.
    @discardableResult
    func catchUp(groupID: String, reviewing: Bool = true) async throws -> ChatRoomState? {
        guard cache.room(for: groupID) != nil else { return nil }
        return try await read(groupID, reviewing: reviewing, startingAfresh: false)
    }

    /// Whether a read of the room is under way.
    func isCatchingUp(_ groupID: String) -> Bool {
        running[groupID] != nil
    }

    /// One read of a room: a pass, and a second one when the room's subscription was confirmed while the first
    /// ran, since what was published before the confirmation reached nobody. The room follows the feed afterwards
    /// when it was heard under one subscription through the whole last pass and its rows are as the backend holds
    /// them: it followed already, or a pass here left them so (`Pass.isCurrent`). A read asked for while another
    /// of the room is out waits for it and then starts from the room as that one left it: a page answered after
    /// another read put the room on its newest page would bring rows back under that page, with a gap above.
    private func read(_ groupID: String, reviewing: Bool, startingAfresh: Bool) async throws -> ChatRoomState? {
        running[groupID, default: 0] += 1
        defer { running[groupID] = running[groupID].flatMap { $0 > 1 ? $0 - 1 : nil } }
        let turn = turns[groupID] ?? SlotGate(limit: 1)
        turns[groupID] = turn
        try await turn.acquire()
        defer {
            turn.release()
            if turn.active == 0, turns[groupID] === turn { turns[groupID] = nil }
        }
        var hearing = hearing(of: groupID)
        var isCurrent = false
        var pollRevision = 0
        var afresh = startingAfresh
        for _ in 0..<AppConfig.Chat.maxCatchUpPasses {
            let wasFollowing = cache.room(for: groupID)?.isFollowing ?? false
            let reviews = reviewing && hearing != .awaited && !wasFollowing && !isCurrent
            guard let pass = try await pass(over: groupID, reviewing: reviews, afresh: afresh) else { return nil }
            isCurrent = isCurrent || pass.isCurrent
            pollRevision = max(pollRevision, pass.pollRevision)
            afresh = false
            let heardNow = self.hearing(of: groupID)
            if heardNow == hearing {
                if hearing.isHeard, !wasFollowing, isCurrent { _ = apply(to: groupID) { $0.noteFollowing(true) } }
                break
            }
            hearing = heardNow
            guard hearing.isHeard else { break }
            logger.debug(.chat, "Subscription confirmed while group \(groupID) was read; reading what it missed")
        }
        let room = await refreshPollsIfBehind(groupID: groupID, revision: pollRevision)
        if room != nil { feed?.roomCaughtUp(groupID) }
        return room
    }

    private func hearing(of groupID: String) -> RoomHearing {
        feed?.hearing(of: groupID) ?? .unheard
    }

    /// The pages after the watermark, then the newest page when they did not reach the room's end, when more
    /// was deleted than they could name, or when `reviewing` asks for it and they did not name every delete since
    /// the room's last read; the newest page alone for a room without a watermark, or one read `afresh`. `nil`
    /// when the room left the cache meanwhile.
    private func pass(over groupID: String, reviewing: Bool, afresh: Bool) async throws -> Pass? {
        guard let room = cache.room(for: groupID) else { return nil }
        guard !afresh, let watermark = room.restWatermark else {
            let page = try await repository.newest(groupID: groupID)
            let named = backendNamesDeletes
            guard apply(to: groupID, { $0.applyNewest(page); $0.noteDeletesNamed(named) }) != nil else { return nil }
            return Pass(isCurrent: true, pollRevision: page.pollRevision)
        }
        guard let forward = try await pageForward(groupID, from: watermark) else { return nil }
        backendNamesDeletes = backendNamesDeletes || forward.namesDeletes
        guard apply(to: groupID, { $0.noteDeletesNamed(forward.namesDeletes) }) != nil else { return nil }
        // Only a room whose last read was already answered by a backend that names deletes has heard of all of them.
        let knowsDeletes = room.deletesNamedSinceRead && forward.namesDeletes && !forward.deletesTruncated
        guard !forward.reachedEnd || forward.deletesTruncated || (reviewing && !knowsDeletes) else {
            return Pass(isCurrent: knowsDeletes, pollRevision: forward.pollRevision)
        }
        return try await latestPage(of: groupID, after: forward)
    }

    /// The newest page, read after the pages forward: merged into the rows held where it reaches them, taking
    /// their place where it does not, or where more was deleted among them than the backend could name.
    private func latestPage(of groupID: String, after forward: Forward) async throws -> Pass? {
        let page = try await repository.newest(groupID: groupID)
        var kept = true
        let replaces = forward.deletesTruncated
        guard apply(to: groupID, { kept = $0.applyLatest(page, replacingRowsBefore: replaces) }) != nil else { return nil }
        if replaces {
            logger.info(.chat, "More was deleted in group \(groupID) than a page names; its room holds the newest page now")
        } else if !kept {
            logger.info(.chat, "Group \(groupID) was too far behind; its room holds the newest page now")
        }
        return Pass(isCurrent: true, pollRevision: max(forward.pollRevision, page.pollRevision))
    }

    /// The `newer` pages from `watermark`, at most `maxCatchUpPages`: whether they reached the room's end, the
    /// last page's poll revision, and what they said of deletes. `nil` when the room left the cache meanwhile.
    private func pageForward(_ groupID: String, from watermark: String) async throws -> Forward? {
        var watermark = watermark
        var forward = Forward()
        for _ in 0..<AppConfig.Chat.maxCatchUpPages {
            let page = try await repository.newer(groupID: groupID, after: watermark)
            guard let updated = apply(to: groupID, { $0.applyNewer(page) }) else { return nil }
            forward.pollRevision = page.pollRevision
            forward.namesDeletes = forward.namesDeletes && page.deletedIds != nil
            forward.deletesTruncated = forward.deletesTruncated || page.deletesTruncated
            guard page.hasMore, let next = updated.restWatermark, next != watermark else {
                forward.reachedEnd = true
                return forward
            }
            watermark = next
        }
        logger.info(.chat,
                    "Catch-up for group \(groupID) stopped after \(AppConfig.Chat.maxCatchUpPages) pages with more pending")
        return forward
    }

    /// Step three of the resume protocol: the open room always, and every other cached room whose `lastMessageId`
    /// moved past its watermark, `maxConcurrent` at a time. Rooms without a cache have nothing to catch up.
    func catchUpMovedRooms(_ groups: [SportGroup], openRoomID: String?, maxConcurrent: Int) async {
        let due = groups.filter { hasMoved($0, isOpen: $0.id == openRoomID) }.map(\.id)
        await catchUpRooms(due, openRoomID: openRoomID, maxConcurrent: maxConcurrent)
    }

    /// The rooms named, whatever their watermarks say, `maxConcurrent` at a time: for a room resubscribed at an epoch
    /// a page revealed, whose watermark the same page moved while the resubscribe reopened the gap behind it. Only
    /// the open room is looked at, so only its newest page is read again; another room's waits until it is opened.
    func catchUpRooms(_ groupIDs: [String], openRoomID: String?, maxConcurrent: Int) async {
        await withTaskGroup(of: Void.self) { tasks in
            var pending = groupIDs[...]
            func startNext() {
                guard let next = pending.popFirst() else { return }
                tasks.addTask { await self.catchUpQuietly(next, reviewing: next == openRoomID) }
            }
            for _ in 0..<min(maxConcurrent, pending.count) { startNext() }
            for await _ in tasks { startNext() }
        }
    }

    /// The warm-up bookkeeping is the signed-out user's: a stale failure stamp must not delay the next account's
    /// shared room, and the stamps have no business outliving the session.
    func sessionDidEnd() {
        preloading.removeAll()
        failedPreloads.removeAll()
        running.removeAll()
    }

    /// Brings the polls held up to `revision` when the room holds an earlier one; the room as it then is. Quiet on a
    /// failure: the room's revision stays behind, so the next catch-up asks again.
    private func refreshPollsIfBehind(groupID: String, revision: Int) async -> ChatRoomState? {
        guard let room = cache.room(for: groupID) else { return nil }
        guard revision > room.pollRevision else { return room }
        let ids = room.pollIDs(limit: AppConfig.Chat.Polls.refreshMaxIDs)
        guard !ids.isEmpty else { return apply(to: groupID) { $0.applyPolls([], revision: revision) } }
        do {
            let states = try await repository.polls(groupID: groupID, messageIDs: ids)
            let count = "\(states.items.count) of \(ids.count)"
            logger.debug(.chat, "Polls refreshed in group \(groupID): \(count), revision \(states.pollRevision)")
            return apply(to: groupID) { $0.applyPolls(states.items, revision: states.pollRevision) }
        } catch {
            if !AppError.isCancellation(error) { logger.warning(.chat, "Poll refresh failed in group \(groupID): \(error)") }
            return cache.room(for: groupID)
        }
    }

    /// The room after `change`, or `nil` when it is no longer cached.
    private func apply(to groupID: String, _ change: (inout ChatRoomState) -> Void) -> ChatRoomState? {
        cache.update(groupID: groupID, change)
        return cache.room(for: groupID)
    }

    private func hasMoved(_ group: SportGroup, isOpen: Bool) -> Bool {
        guard let room = cache.room(for: group.id) else { return false }
        if isOpen { return true }
        if let newest = group.lastMessageId, newest > (room.restWatermark ?? "") { return true }
        logger.debug(.cache, "Catch-up skipped for group \(group.id) (nothing new)")
        return false
    }

    private func catchUpQuietly(_ groupID: String, reviewing: Bool) async {
        do {
            try await catchUp(groupID: groupID, reviewing: reviewing)
            logger.debug(.chat, "Caught up group \(groupID)")
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.warning(.chat, "Catch-up failed for group \(groupID): \(error)")
        }
    }
}

/// What one pass of a catch-up over a room read.
private struct Pass {
    /// The rows held are as the backend holds them now: the newest page was read, or the pages after the
    /// watermark reached the room's end and named everything deleted since the read before.
    let isCurrent: Bool
    let pollRevision: Int
}

/// What the pages after a watermark answered.
private struct Forward {
    var reachedEnd = false
    var pollRevision = 0
    /// Every page named what was deleted since its watermark.
    var namesDeletes = true
    /// More was deleted than a page could name.
    var deletesTruncated = false
}
