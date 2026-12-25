import Foundation

/// The room's history: the first page or the catch-up on appear, the page before as the reader scrolls up, and the
/// epoch every group-scoped answer carries.
extension ChatViewModel {
    /// The first page for a room not cached yet, else a catch-up from the watermark. A failure that leaves the room
    /// readable sets `historyLoadFailed`, and the empty state's Try again runs this alone: `appear()` started the live
    /// task, the marker and the roster regardless of the failed page.
    func loadHistory() async {
        isLoadingHistory = true
        historyLoadFailed = false
        defer {
            isLoadingHistory = false
            historyLoadsFinished += 1
        }
        do {
            if room.hasHistory {
                logger.debug(.cache, "Room cache hit for group \(group.id); catching up from the watermark")
                try await catchUp.catchUp(groupID: group.id)
            } else {
                logger.debug(.cache, "Room cache miss for group \(group.id); loading the newest page")
                try await catchUp.loadNewest(groupID: group.id, epoch: group.channelEpoch)
            }
            hasLoadedHistory = true
            await adoptEpoch(room.channelEpoch)
        } catch {
            historyLoadFailed = Self.leavesRoomReadable(error)
            report(error, during: "Loading messages")
        }
        // What the page brought may be a message a failed bubble still stands for.
        await retireLandedBubbles()
    }

    /// Try again is worth offering unless the screen left (a cancellation) or the page ended the room's access
    /// (`report` drops that room).
    private static func leavesRoomReadable(_ error: any Error) -> Bool {
        !AppError.isCancellation(error) && !((error as? AppError)?.endsRoomAccess ?? false)
    }

    /// Whether the room's history is still to come, so an empty transcript means nothing yet: a load runs, none has
    /// brought it in (the first frame comes before `appear()`; a load cancelled by leaving runs again on the way back),
    /// and the last did not fail. A room the cache holds has its history, whatever it holds: a catch-up only adds to
    /// it, so a chat made a moment ago opens on its empty state, not on a wait.
    var isAwaitingHistory: Bool {
        guard !room.hasHistory else { return false }
        return isLoadingHistory || (!hasLoadedHistory && !historyLoadFailed)
    }

    /// Whether the history is on hand: the cache held it or a load brought it.
    var holdsHistory: Bool { room.hasHistory || hasLoadedHistory }

    var isLoadingOlder: Bool { olderPageTask != nil }

    /// The oldest message held, which the transcript compares across an older-page request to tell the prepend from
    /// growth at the bottom.
    var oldestID: String? { room.oldestID }

    /// The page before the oldest message held, or before the cursor the last backward page named; answers whether a
    /// message not held before arrived, which tells the transcript a taller layout is coming (the first row is a day
    /// chip, so a same-day prepend keeps the first row's id and cannot be judged from the rows). One page is in flight
    /// at a time: this answers `false` while one is, and a caller that needs that page awaits `olderPageTask` instead.
    /// A caller the screen's leaving cancelled asks for nothing; `cancel()` cancels the page in flight, whose
    /// cancellation stays as quiet as the first page's.
    @discardableResult
    func loadOlder() async -> Bool {
        guard !Task.isCancelled, hasOlder, olderPageTask == nil, let anchor = room.olderPageAnchor else { return false }
        // The slot is let go inside the task, so every waiter resuming on its value already finds it empty.
        let task = Task { [self] in
            defer { olderPageTask = nil }
            return await fetchOlderPage(before: anchor)
        }
        olderPageTask = task
        return await task.value
    }

    /// `false` when the room moved or left the cache meanwhile, nothing new arrived, or the request failed.
    private func fetchOlderPage(before anchor: String) async -> Bool {
        let oldest = room.oldestID
        do {
            let page = try await repository.older(groupID: group.id, before: anchor)
            var applied = false
            guard let updated = mutateRoom({ applied = $0.applyOlder(page, before: anchor) }), applied else {
                logger.debug(.chat, "Older page before \(anchor) dropped in group \(group.id): the room moved meanwhile")
                return false
            }
            await adoptEpoch(page.channelEpoch)
            return updated.oldestID != oldest
        } catch {
            report(error, during: "Loading older messages")
            return false
        }
    }

    /// Any group-scoped answer or event carrying an epoch newer than the one this screen subscribed: the controller
    /// notes it for the cached room, then this resubscribes there and catches up what the gap hid. The open room is
    /// re-registered at the new epoch only while it is still this screen's: on an iPad switch the next room may have
    /// registered before this one's `cancel()`, and taking it back would leave that room closed.
    func adoptEpoch(_ epoch: Int) async {
        guard epoch > subscribedEpoch else { return }
        realtime.moveEpoch(of: group.id, to: epoch)
        subscribedEpoch = epoch
        let subscription = RoomSubscription(groupID: group.id, epoch: epoch)
        if liveTask != nil, realtime.isOpenRoom(group.id, heldBy: openRoomHold) {
            realtime.setOpenRoom(subscription, heldBy: openRoomHold)
        }
        await realtime.ensureSubscribed(subscription)
        do {
            try await catchUp.catchUp(groupID: group.id)
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.warning(.chat, "Catch-up after an epoch change failed for group \(group.id): \(error)")
        }
    }
}
