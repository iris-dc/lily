import Foundation
import Testing
@testable import lily

/// The newest page read for a room that already holds rows: merged where it reaches them, taking their place
/// where it does not, so the room never holds rows with a gap above them.
struct ChatRoomStateLatestPageTests {
    private func room(_ ids: String...) -> ChatRoomState {
        .fixture(messages: ids.map { ChatMessage.fixture(id: $0) })
    }

    @Test func aRowDeletedSinceTakesItsTombstoneFromThePage() {
        var room = room("m1", "m2", "m3")

        let kept = room.applyLatest(.fixture([ChatMessage.fixture(id: "m2").markingDeleted(), .fixture(id: "m3")], hasMore: true))

        #expect(kept, "the page starts inside the rows held")
        #expect(room.messages.map(\.id) == ["m1", "m2", "m3"] && room.isDeleted(id: "m2"))
        #expect(!room.hasOlder, "the page says nothing about what lies before rows older than itself")
        #expect(room.restWatermark == "m3")
    }

    @Test func aPageThatDoesNotReachTheRowsHeldTakesTheirPlace() {
        var room = room("m1", "m2")

        let kept = room.applyLatest(.fixture([.fixture(id: "m7"), .fixture(id: "m8")], hasMore: true))

        #expect(!kept)
        #expect(room.messages.map(\.id) == ["m7", "m8"], "no rows stay under a gap")
        #expect(room.hasOlder && room.olderPageAnchor == "m7", "what lies between is paged back into like any history")
        #expect(room.restWatermark == "m8")
    }

    @Test func aLiveRowAboveThePageStaysWhenThePageTakesTheRoom() {
        var room = room("m1", "m2")
        room.insert(.fixture(id: "m9"))

        room.applyLatest(.fixture([.fixture(id: "m7"), .fixture(id: "m8")], hasMore: true, nextBefore: "m6"))

        #expect(room.messages.map(\.id) == ["m7", "m8", "m9"] && room.olderPageAnchor == "m6")
        #expect(room.restWatermark == "m8", "a live row never moves the watermark")
    }

    /// The page's cursor may name a row the caller cannot see: the page still holds everything after it.
    @Test func thePagesCursorSaysHowFarBackItReaches() {
        var room = room("m1", "m2", "m3")

        let kept = room.applyLatest(.fixture([.fixture(id: "m5")], hasMore: true, nextBefore: "m3"))

        #expect(kept && room.messages.map(\.id) == ["m1", "m2", "m3", "m5"] && room.restWatermark == "m5")
    }

    @Test func aPageOfTheWholeRoomKeepsWhatIsHeld() {
        var room = room("m1", "m2")

        let kept = room.applyLatest(.fixture([.fixture(id: "m7"), .fixture(id: "m8")], hasMore: false))

        #expect(kept && room.messages.map(\.id) == ["m1", "m2", "m7", "m8"])
    }

    /// A page shorter than the rows held says what lies before it only where it is the room's oldest row.
    @Test func aPageLongerThanTheRowsHeldSaysWhatLiesBefore() {
        var room = room("m5")

        room.applyLatest(.fixture([.fixture(id: "m3"), .fixture(id: "m5")], hasMore: true, nextBefore: "m2"))

        #expect(room.messages.map(\.id) == ["m3", "m5"] && room.hasOlder && room.olderPageAnchor == "m2")
    }

    @Test func anEmptyPageChangesNoRow() {
        var room = room("m1", "m2")

        let kept = room.applyLatest(.fixture([], hasMore: false))

        #expect(kept && room.messages.map(\.id) == ["m1", "m2"] && room.restWatermark == "m2" && !room.hasOlder)
    }

    @Test func followingIsSaidAndTakenBack() {
        var room = room("m1")
        #expect(!room.isFollowing, "a room follows nothing until a read says so")

        room.noteFollowing(true)
        #expect(room.isFollowing && room.trimmed(toNewest: 1).isFollowing)

        room.noteFollowing(false)
        #expect(!room.isFollowing)
    }
}
