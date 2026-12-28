import SwiftUI

/// Keeps a room subscribed while the view is on screen, so what the view shows of the room hears its live events.
private struct RoomWatch: ViewModifier {
    let groupID: String
    let rooms: any RoomWatching
    @State private var holder = UUID()

    func body(content: Content) -> some View {
        content
            .onAppear { rooms.watchRoom(groupID, heldBy: holder) }
            .onDisappear { rooms.unwatchRoom(heldBy: holder) }
    }
}

extension View {
    func watchesRoom(_ groupID: String, through rooms: any RoomWatching) -> some View {
        modifier(RoomWatch(groupID: groupID, rooms: rooms))
    }
}
