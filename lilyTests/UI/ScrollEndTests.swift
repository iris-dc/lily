import SwiftUI
import Testing
@testable import lily

/// A list that opens on its end follows it through every change of size until a scroll takes it away, and again
/// once a scroll brings it back.
struct ScrollEndTests {
    /// A list of 1,400 pt seen through 700 pt.
    private static func list(content: CGFloat = 1_400,
                             visible: CGFloat = 700,
                             insets: CGFloat = 0,
                             shortfall: CGFloat = 0) -> ScrollEnd {
        ScrollEnd(contentHeight: content, visibleHeight: visible, insets: insets, shortfall: shortfall)
    }

    /// The push as the simulator reports it: the room's height first, the bars' insets behind it, which leave
    /// the list short of its end by the top bar's height.
    @Test func theBarsSettlingAfterAPushDoNotEndTheFollowing() {
        let first = Self.list(visible: 840)
        let room = Self.list(visible: 724)
        let bars = Self.list(visible: 724, insets: 150, shortfall: 116)
        #expect(room.follows(after: first, followed: true))
        #expect(bars.follows(after: room, followed: true), "short of its end, and still to be brought back to it")
        #expect(bars.isResized(since: room) && !bars.isAtEnd)
    }

    @Test func cardsArrivingDoNotEndTheFollowing() {
        let empty = Self.list(content: 24, shortfall: -676)
        let filled = Self.list(shortfall: 700)
        #expect(empty.isAtEnd, "content that fits stands on its end")
        #expect(filled.follows(after: empty, followed: true))
    }

    @Test func aScrollAwayFromTheEndEndsTheFollowingAndOneBackToItResumesIt() {
        let onItsEnd = Self.list()
        let away = Self.list(shortfall: 300)
        #expect(!away.follows(after: onItsEnd, followed: true), "the reader's scroll, or the system's to the top")
        #expect(onItsEnd.follows(after: away, followed: false))
    }

    @Test func aReaderOfEarlierCardsIsLeftWhereTheyAre() {
        let reading = Self.list(shortfall: 300)
        let grown = Self.list(content: 1_540, shortfall: 440)
        #expect(!grown.follows(after: reading, followed: false), "a card that lands does not fetch them")
        let rotated = Self.list(visible: 380, shortfall: 620)
        #expect(!rotated.follows(after: reading, followed: false))
    }

    @Test func withinTheThresholdTheListCountsAsOnItsEnd() {
        let threshold = DesignTokens.Layout.atBottomThreshold
        let near = Self.list(shortfall: threshold)
        let past = Self.list(shortfall: threshold + 1)
        #expect(near.isAtEnd && !past.isAtEnd)
        #expect(near.follows(after: Self.list(), followed: true) && !past.follows(after: Self.list(), followed: true))
    }

    /// The container's size is the visible part's; the offset counts from under the top inset.
    @Test func theGeometryIsReadAgainstTheVisiblePart() {
        let insets = EdgeInsets(top: 116, leading: 0, bottom: 34, trailing: 0)
        let size = CGSize(width: 402, height: 724)
        let content = CGSize(width: 402, height: 1_400)
        let atEnd = ScrollGeometry(contentOffset: CGPoint(x: 0, y: 1_400 - 724 - 116),
                                   contentSize: content,
                                   contentInsets: insets,
                                   containerSize: size)
        #expect(ScrollEnd(atEnd) == Self.list(visible: 724, insets: 150))

        let atTop = ScrollGeometry(contentOffset: CGPoint(x: 0, y: -116),
                                   contentSize: content,
                                   contentInsets: insets,
                                   containerSize: size)
        #expect(ScrollEnd(atTop).shortfall == 676)
    }
}
