import Foundation

/// Asked by a screen that shows a room's live state without being its chat (a tournament's detail) to keep that
/// room subscribed while the screen is shown. Only a room Mine lists is subscribed: the watch of any other is
/// kept and does nothing until Mine lists it.
protocol RoomWatching: AnyObject {
    func watchRoom(_ groupID: String, heldBy holder: UUID)
    func unwatchRoom(heldBy holder: UUID)
}
