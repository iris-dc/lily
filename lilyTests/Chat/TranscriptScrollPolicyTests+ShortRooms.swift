import Foundation
import Testing
@testable import lily

/// Rooms whose rows are shorter than the screen, and a ride whose spring has not run out.
extension TranscriptScrollPolicyTests {
    /// 300 pt of rows in the 720 pt the test snapshots show, resting where the scroll view's alignment puts them.
    private func short(contentHeight: CGFloat = 300, bottomInset: CGFloat = 80, offsetY: CGFloat = -420) -> Snapshot {
        snapshot(offsetY: offsetY, contentHeight: contentHeight, bottomInset: bottomInset)
    }

    /// The first rows of an empty room bring the first pin, and the alignment then settles the offset lower with the
    /// content unchanged: no reader scrolled, so the room stays followed and the next row is pinned.
    @Test func theAlignmentSettlingAfterAPinInAShortRoomIsNoScrollUp() {
        var policy = TranscriptScrollPolicy()
        let first = short(contentHeight: 41, offsetY: -433)
        #expect(policy.geometryChanged(from: .empty, to: first, hasRows: true, canLoadOlder: false, oldestID: oldest)
                == .scrollToBottom)
        let landed = short(contentHeight: 41, offsetY: -328)
        #expect(policy.geometryChanged(from: first, to: landed, hasRows: true, canLoadOlder: false, oldestID: oldest)
                == .none)
        let settledLower = short(contentHeight: 41, offsetY: -416)
        #expect(policy.geometryChanged(from: landed, to: settledLower, hasRows: true, canLoadOlder: false, oldestID: oldest)
                == .none)
        #expect(policy.isFollowing, "rows that fit the screen cannot be scrolled up")
    }

    /// Once the first pin has bound the position, rows that fit are the alignment's to keep on the composer: a row
    /// growing in is not pinned frame by frame, and the keyboard starts no ride. The frame in which the rows outgrow
    /// the screen is the first one pinned.
    @Test func rowsThatFitAreLeftToTheAlignmentUntilTheyOutgrowTheScreen() {
        var policy = TranscriptScrollPolicy()
        _ = policy.geometryChanged(from: .empty, to: short(), hasRows: true, canLoadOlder: false, oldestID: oldest)

        let growing = short(contentHeight: 340, offsetY: -380)
        #expect(policy.geometryChanged(from: short(), to: growing, hasRows: true, canLoadOlder: false, oldestID: oldest)
                == .none)
        let keyboardUp = short(contentHeight: 340, bottomInset: 380, offsetY: -80)
        #expect(policy.geometryChanged(from: growing, to: keyboardUp, hasRows: true, canLoadOlder: false, oldestID: oldest)
                == .none, "nothing rides, so nothing waits for a rest")
        let outgrown = short(contentHeight: 460, bottomInset: 380, offsetY: 40)
        #expect(policy.geometryChanged(from: keyboardUp, to: outgrown, hasRows: true, canLoadOlder: false, oldestID: oldest)
                == .scrollToBottom)
        let taller = short(contentHeight: 480, bottomInset: 380, offsetY: 60)
        #expect(policy.geometryChanged(from: outgrown, to: taller, hasRows: true, canLoadOlder: false, oldestID: oldest)
                == .scrollToBottom)
        #expect(policy.isFollowing)
    }

    /// A loaded room with no rows settles on its empty page, out of sight, so the first row to arrive brings no pin.
    @Test func anEmptyLoadedRoomSettlesBeforeItsFirstRow() {
        var policy = TranscriptScrollPolicy()
        let empty = short(contentHeight: 24, offsetY: -433)
        #expect(policy.geometryChanged(from: .empty, to: empty, hasRows: true, canLoadOlder: false, oldestID: nil)
                == .scrollToBottom)
        let firstRow = short(contentHeight: 41, offsetY: -416)
        #expect(policy.geometryChanged(from: empty, to: firstRow, hasRows: true, canLoadOlder: false, oldestID: oldest)
                == .none, "the position is bound already; the alignment places the row")
        #expect(policy.isFollowing)
    }

    /// The keyboard's ride trails on for seconds with no rest reported: a row arriving meanwhile ends it for the
    /// policy, so the row's growth is pinned frame by frame instead of re-aiming the keyboard's spring. The ride is
    /// over for good: the row's last frames, once it no longer counts as arriving, are pinned too.
    @Test func aRowArrivingDuringARideIsPinnedNotRidden() {
        var policy = settled()
        let keyboardUp = snapshot(bottomInset: 380)
        #expect(policy.geometryChanged(from: snapshot(), to: keyboardUp, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .glideToBottom)
        let estimates = snapshot(contentHeight: 2_010, bottomInset: 380)
        #expect(policy.geometryChanged(from: keyboardUp, to: estimates, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .glideToBottom, "the stack re-measuring rows under the ride re-aims it")

        policy.rowArrived(.pending(PendingMessage(draft: MessageDraft(clientMessageID: "c-1"), sentAt: .now)), at: snapshot())
        policy.isRowArriving = true
        let growing = snapshot(contentHeight: 2_030, bottomInset: 380)
        #expect(policy.geometryChanged(from: estimates, to: growing, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .scrollToBottom)
        policy.isRowArriving = false
        let grown = snapshot(contentHeight: 2_031, bottomInset: 380)
        #expect(policy.geometryChanged(from: growing, to: grown, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .scrollToBottom)
        #expect(policy.isFollowing)
    }

    /// The send in which the rows outgrow the screen: the alignment gives way to pins, an estimate is corrected, and
    /// the offset falls a little on the way. A row is arriving, so nobody scrolled: the room stays followed and the
    /// row is pinned all the way in. The same fall with no row arriving is a scroll up.
    @Test func anOffsetThatFallsWhileARowArrivesIsNoScrollUp() {
        var policy = settled()
        policy.isRowArriving = true
        let pinned = snapshot(offsetY: 1_210, contentHeight: 2_010)
        let before = snapshot(offsetY: 1_200)
        #expect(policy.geometryChanged(from: before, to: pinned, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .scrollToBottom)
        let corrected = snapshot(offsetY: 1_208, contentHeight: 2_020, isAtBottom: false)
        #expect(policy.geometryChanged(from: pinned, to: corrected, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .scrollToBottom)
        #expect(policy.isFollowing)

        policy.isRowArriving = false
        let landed = snapshot(offsetY: 1_220, contentHeight: 2_020)
        _ = policy.geometryChanged(from: corrected, to: landed, hasRows: true, canLoadOlder: true, oldestID: oldest)
        let scrolledUp = snapshot(offsetY: 1_100, contentHeight: 2_020, isAtBottom: false)
        _ = policy.geometryChanged(from: landed, to: scrolledUp, hasRows: true, canLoadOlder: true, oldestID: oldest)
        let higher = snapshot(offsetY: 1_000, contentHeight: 2_020, isAtBottom: false)
        #expect(policy.geometryChanged(from: scrolledUp, to: higher, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .none)
        #expect(!policy.isFollowing, "with nothing arriving, a falling offset is a scroll up")
    }
}
