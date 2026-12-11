import Foundation

/// Brings cached rooms up to date over REST, anchored to each room's `restWatermark`: the first page for a room seen
/// for the first time, `newer` pages for one already held. Shared by the open chat and the realtime controller, so
/// the resume protocol and the chat screen recover a room the same way, into the same cache. A page naming a later poll
/// revision than the room holds is followed by one refresh of the polls held, the only way others' votes reach them.
/// A `SessionObserver` only for its warm-up bookkeeping; the rooms themselves are the cache's to clear.
final class ChatCatchUp: SessionObserver {
    private let repository: any ChatRepository
    private let cache: any ChatHistoryCache
    private let logger: any Logging
    private let now: () -> Date
    /// The rooms being warmed for the Chats list, so a list that reappears while one runs asks nothing twice.
    private var preloading: Set<String> = []
    /// When each room's last warm-up failed, so a dead backend costs one request per room per
    /// `AppConfig.Chat.preloadRetryInterval`, not one per tab visit.
    private var failedPreloads: [String: Date] = [:]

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
        let page = try await repository.newest(groupID: groupID)
        guard apply(to: groupID, { $0.applyNewest(page) }) != nil else { return nil }
        return await refreshPollsIfBehind(groupID: groupID, revision: page.pollRevision)
    }

    /// Everything after the room's watermark, at most `AppConfig.Chat.maxCatchUpPages` pages (the watermark has advanced
    /// by then, so the next catch-up continues from there); a room without a watermark yet takes the newest page instead.
    /// `nil` when the room is not cached or was dropped meanwhile. Every page is merged into the room as the cache holds
    /// it at that moment, never into a copy taken before the request, so nothing that landed in flight is lost.
    @discardableResult
    func catchUp(groupID: String) async throws -> ChatRoomState? {
        guard let room = cache.room(for: groupID) else { return nil }
        guard var watermark = room.restWatermark else {
            return try await loadNewest(groupID: groupID, epoch: room.channelEpoch)
        }
        for _ in 0..<AppConfig.Chat.maxCatchUpPages {
            let page = try await repository.newer(groupID: groupID, after: watermark)
            guard let updated = apply(to: groupID, { $0.applyNewer(page) }) else { return nil }
            guard page.hasMore, let next = updated.restWatermark, next != watermark else {
                return await refreshPollsIfBehind(groupID: groupID, revision: page.pollRevision)
            }
            watermark = next
        }
        logger.info(.chat,
                    "Catch-up for group \(groupID) stopped after \(AppConfig.Chat.maxCatchUpPages) pages with more pending")
        return cache.room(for: groupID)
    }

    /// Step three of the resume protocol: the open room always, and every other cached room whose `lastMessageId`
    /// moved past its watermark, `maxConcurrent` at a time. Rooms without a cache have nothing to catch up.
    func catchUpMovedRooms(_ groups: [SportGroup], openRoomID: String?, maxConcurrent: Int) async {
        let due = groups.filter { hasMoved($0, isOpen: $0.id == openRoomID) }.map(\.id)
        await catchUpRooms(due, maxConcurrent: maxConcurrent)
    }

    /// The rooms named, whatever their watermarks say, `maxConcurrent` at a time: for a room resubscribed at an epoch
    /// a page revealed, whose watermark the same page moved while the resubscribe reopened the gap behind it.
    func catchUpRooms(_ groupIDs: [String], maxConcurrent: Int) async {
        await withTaskGroup(of: Void.self) { tasks in
            var pending = groupIDs[...]
            for _ in 0..<min(maxConcurrent, pending.count) {
                if let next = pending.popFirst() { tasks.addTask { await self.catchUpQuietly(next) } }
            }
            for await _ in tasks {
                if let next = pending.popFirst() { tasks.addTask { await self.catchUpQuietly(next) } }
            }
        }
    }

    /// Warms the first `limit` of the rooms the Chats list shows (most recently active first, as Mine orders them)
    /// that hold no history yet, `maxConcurrent` at a time, so a room opens on its rows instead of waiting for them. A
    /// room already cached costs nothing, one being warmed is not asked twice, and one whose warm-up failed waits out
    /// `preloadRetryInterval`; at most `limit` requests per call, and never a poll.
    func preloadRooms(_ groups: [SportGroup], limit: Int, maxConcurrent: Int) async {
        let due = groups.filter { isDueForPreload($0.id) }.prefix(limit).map { (id: $0.id, epoch: $0.channelEpoch) }
        guard !due.isEmpty else { return }
        for room in due { preloading.insert(room.id) }
        logger.debug(.cache, "Warming \(due.count) rooms for the Chats list")
        await withTaskGroup(of: Void.self) { tasks in
            var pending = due[...]
            for _ in 0..<min(maxConcurrent, pending.count) {
                if let next = pending.popFirst() { tasks.addTask { await self.preloadQuietly(next.id, epoch: next.epoch) } }
            }
            for await _ in tasks {
                if let next = pending.popFirst() { tasks.addTask { await self.preloadQuietly(next.id, epoch: next.epoch) } }
            }
        }
    }

    /// No history cached, not already being warmed, and no failure within the retry interval.
    private func isDueForPreload(_ groupID: String) -> Bool {
        guard cache.room(for: groupID)?.hasHistory != true, !preloading.contains(groupID) else { return false }
        guard let failedAt = failedPreloads[groupID] else { return true }
        return now().timeIntervalSince(failedAt) >= AppConfig.Chat.preloadRetryInterval
    }

    /// The warm-up bookkeeping is the signed-out user's: a stale failure stamp must not delay the next account's
    /// shared room, and the stamps have no business outliving the session.
    func sessionDidEnd() {
        preloading.removeAll()
        failedPreloads.removeAll()
    }

    /// A cancellation (the list left) stays quiet and costs no retry wait; a failure is a warning, never a popup.
    private func preloadQuietly(_ groupID: String, epoch: Int) async {
        defer { preloading.remove(groupID) }
        do {
            try await loadNewest(groupID: groupID, epoch: epoch)
            failedPreloads[groupID] = nil
            logger.debug(.chat, "Warmed room \(groupID)")
        } catch {
            guard !AppError.isCancellation(error) else { return }
            failedPreloads[groupID] = now()
            logger.warning(.chat, "Warm-up failed for room \(groupID): \(error)")
        }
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

    private func catchUpQuietly(_ groupID: String) async {
        do {
            try await catchUp(groupID: groupID)
            logger.debug(.chat, "Caught up group \(groupID)")
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.warning(.chat, "Catch-up failed for group \(groupID): \(error)")
        }
    }
}
