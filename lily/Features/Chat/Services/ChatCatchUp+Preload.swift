import Foundation

/// The warm-up for the Chats list: the first page of the rooms it shows that hold no history yet.
extension ChatCatchUp {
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
}
