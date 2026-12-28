import Foundation
import Testing
@testable import lily

/// The room keeps the floor a clear set: a page asked for before the clear and answered after it brings nothing
/// back, and a line stored after the clear lands as ever.
struct ChatRoomStateFloorTests {
    private func cleared(at floor: String) -> ChatRoomState {
        var room = ChatRoomState.fixture(messages: [.fixture(id: "m1"), .fixture(id: "m2"), .fixture(id: "m3")])
        room.applyCleared(floor: floor, epoch: 1)
        return room
    }

    @Test func aPageAnsweredAfterAClearAddsNothingBelowTheFloor() {
        var room = cleared(at: "m3")
        #expect(room.messages.isEmpty && room.historyFloor == "m3")

        room.applyNewest(.fixture([.fixture(id: "m1"), .fixture(id: "m2"), .fixture(id: "m3")]))
        #expect(room.messages.isEmpty, "the newest page a warm-up asked for before the clear")

        room.applyNewer(.fixture([.fixture(id: "m2"), .fixture(id: "m3"), .fixture(id: "m4")]))
        #expect(room.messages.map(\.id) == ["m4"], "a catch-up from an older watermark keeps what is above the floor")

        room.applyLatest(.fixture([.fixture(id: "m3"), .fixture(id: "m4")], hasMore: true))
        #expect(room.messages.map(\.id) == ["m4"])
    }

    @Test func aLiveLineAtOrBelowTheFloorIsRefusedAndOneAboveItLands() {
        var room = cleared(at: "m3")

        #expect(!room.insert(.fixture(id: "m3")) && !room.insert(.fixture(id: "m2")))
        #expect(room.insert(.fixture(id: "m5")) && room.messages.map(\.id) == ["m5"])
    }

    /// A late page still names the pins of what was cleared away; the bar shows none of them.
    @Test func aPinOfAClearedMessageDoesNotComeBackWithALatePage() {
        var room = cleared(at: "m3")

        let pins: [PinnedMessage] = [.fixture(messageId: "m2"), .fixture(messageId: "m7")]
        room.applyNewer(MessagePage(items: [], hasMore: false, channelEpoch: 1, pins: pins))
        #expect(room.pins.map(\.messageId) == ["m7"])

        room.applyPins([.fixture(messageId: "m1")])
        #expect(room.pins.isEmpty)
    }

    @Test func aSecondClearNeverLowersTheFloor() {
        var room = cleared(at: "m3")

        room.applyCleared(floor: "m2", epoch: 1)

        #expect(room.historyFloor == "m3")
    }
}
