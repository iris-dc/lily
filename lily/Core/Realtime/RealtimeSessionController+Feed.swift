import Foundation

/// Which rooms are heard live, for the REST catch-up that must know whether anything could be missed while it
/// reads, and what follows the moment a room's subscription is confirmed.
extension RealtimeSessionController: RoomFeed {
    /// Heard under the subscription the API confirmed; awaited while a subscribe is out, or while the connection
    /// is opening for a room it will subscribe; unheard otherwise.
    func hearing(of groupID: String) -> RoomHearing {
        switch state {
        case .connected:
            if let id = heardRooms[groupID] { return .heard(id) }
            return subscribedRooms[groupID] != nil || pendingResubscribes[groupID] != nil ? .awaited : .unheard
        case .connecting:
            return desiredRooms()[groupID] != nil ? .awaited : .unheard
        case .disconnected, .unavailable:
            return .unheard
        }
    }

    /// Whoever shows the room is told, so rows no event announced are read and settled like those an event brought.
    func roomCaughtUp(_ groupID: String) {
        consumers.values.filter { $0.groupID == groupID }.forEach { $0.continuation.yield(.caughtUp) }
    }

    /// The API confirmed the room's subscription: from now on what is published there arrives. What was published
    /// between the open room's last read and this moment reached nobody, so that room is read once more, unless a
    /// read still under way will see the confirmation itself. While a connect is in flight its resume protocol
    /// may still read the room, heard this time: the read made here waits for the connect to end and is made
    /// only for a room no read has heard since, be it one the protocol read before the confirmation came or one
    /// it does not read at all.
    func subscriptionConfirmed(_ channel: RealtimeChannel, id: UUID) {
        guard subscriptions[channel]?.id == id, case .room(let groupID, let epoch) = channel,
              subscribedRooms[groupID] == epoch else { return }
        heardRooms[groupID] = id
        guard isBehindTheFeed(groupID) else { return }
        let connect = connectionTask
        Task { [weak self] in
            _ = await connect?.value
            await self?.catchUpOpenRoom(groupID, heardAs: id)
        }
    }

    /// The open room holds rows, no read of it has ended while it was heard, and none is under way.
    private func isBehindTheFeed(_ groupID: String) -> Bool {
        guard openRoom?.groupID == groupID, let room = cache.room(for: groupID) else { return false }
        return room.hasHistory && !room.isFollowing && !catchUp.isCatchingUp(groupID)
    }

    /// The room's channel is no longer heard: what its cached rows say is true as of now and no longer.
    func stopHearing(_ groupID: String) {
        heardRooms[groupID] = nil
        guard cache.room(for: groupID)?.isFollowing == true else { return }
        cache.update(groupID: groupID) { $0.noteFollowing(false) }
    }

    /// The read a confirmation asked for, made if the room is still heard under that subscription and still
    /// behind the feed.
    private func catchUpOpenRoom(_ groupID: String, heardAs id: UUID) async {
        guard heardRooms[groupID] == id, isBehindTheFeed(groupID) else { return }
        logger.debug(.chat, "Subscription confirmed for the open room \(groupID); reading what it missed")
        await catchUp.catchUpRooms([groupID], openRoomID: groupID, maxConcurrent: 1)
        _ = adoptCachedEpochs()
    }
}
