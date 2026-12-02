import Foundation

/// Told that the caller left or deleted a room on this device, so the room goes everywhere at once (Mine, the cache,
/// the unread dot, the subscription, an open chat) without waiting for the backend's echo; and asked about it by a
/// screen that was covered meanwhile and heard nothing.
protocol RoomEnding: AnyObject {
    func endRoomLocally(_ groupID: String, reason: String)
    /// Whether the caller ended the room on this device and has not been put back in since.
    func hasEndedLocally(_ groupID: String) -> Bool
}
