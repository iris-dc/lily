import Foundation

/// The live feed as the REST catch-up needs it: whether a room is heard while it is read, and someone to tell
/// that a read ended, so the screen showing the room learns of rows no event announced.
protocol RoomFeed: AnyObject {
    func hearing(of groupID: String) -> RoomHearing
    func roomCaughtUp(_ groupID: String)
}
