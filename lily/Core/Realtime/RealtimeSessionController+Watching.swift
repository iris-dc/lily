import Foundation

/// The rooms screens watch, and the set of rooms the connection keeps subscribed.
extension RealtimeSessionController: RoomWatching {
    func watchRoom(_ groupID: String, heldBy holder: UUID) {
        guard watchedRoomIDs[holder] != groupID else { return }
        watchedRoomIDs[holder] = groupID
        logger.debug(.chat, "Group \(groupID) is watched by a screen")
        reconcileSubscriptions()
    }

    func unwatchRoom(heldBy holder: UUID) {
        guard watchedRoomIDs.removeValue(forKey: holder) != nil else { return }
        reconcileSubscriptions()
    }

    /// The desired set, each room at the newest epoch known: the open room, then the rooms of Mine that screens
    /// watch, then Mine's most recently active rows, `maxRoomSubscriptions` of Mine in all. A watched room that is
    /// not among those rows takes the place of the last of them, so watching never raises the number of rooms
    /// subscribed: the least recently active of the ten goes unheard while the watch is held.
    func desiredRooms() -> [String: Int] {
        var desired: [String: Int] = [:]
        if let openRoom {
            desired[openRoom.groupID] = knownEpochs[openRoom.groupID] ?? openRoom.epoch
        }
        let limit = AppConfig.Realtime.maxRoomSubscriptions
        let top = wantedRooms.prefix(limit)
        let watchedIDs = Set(watchedRoomIDs.values)
        let watched = wantedRooms.filter { watchedIDs.contains($0.groupID) }.prefix(limit)
        let displaced = watched.filter { room in !top.contains { $0.groupID == room.groupID } }.count
        for room in watched + top.dropLast(displaced) where desired[room.groupID] == nil {
            desired[room.groupID] = knownEpochs[room.groupID] ?? room.epoch
        }
        return desired
    }
}
