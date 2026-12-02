import Foundation

/// One geometry report of the transcript's scroll view, as the policy reads it.
extension TranscriptScrollPolicy {
    nonisolated struct Snapshot: Equatable, Sendable {
        var offsetY: CGFloat
        /// The content's height as SwiftUI reports it: in a lazy stack it includes estimates of rows not measured yet,
        /// so it tells that the content changed, not where its end is.
        var contentHeight: CGFloat
        var bottomInset: CGFloat
        /// The scroll view's height less its insets.
        var visibleHeight: CGFloat
        /// Whether the content's end is on the composer, within `atBottomThreshold`, as the transcript reads it from
        /// where the end actually is on screen.
        var isAtBottom: Bool
        var isNearTop: Bool

        static let empty = Snapshot(offsetY: 0,
                                    contentHeight: 0,
                                    bottomInset: 0,
                                    visibleHeight: 0,
                                    isAtBottom: true,
                                    isNearTop: false)

        /// Whether everything laid out is shorter than the visible area: nothing can be scrolled then, by the reader
        /// or by UIKit, and the offset is the scroll view's own bottom alignment at work.
        var fitsTheScreen: Bool { contentHeight <= visibleHeight }

        /// Whether the layout moved the bottom: the content, the inset or the visible height changed.
        func movesTheBottom(from previous: Snapshot) -> Bool {
            contentHeight != previous.contentHeight || bottomInset != previous.bottomInset
                || visibleHeight != previous.visibleHeight
        }

        /// Whether the bottom of the visible area went down: the inset shrank or the visible height grew (the two
        /// may come a report apart).
        func bottomFell(from previous: Snapshot) -> Bool {
            bottomInset < previous.bottomInset || visibleHeight > previous.visibleHeight
        }

        /// Whether the scroll view moved up, read against the report before: the offset fell while the content did not
        /// shrink and neither the inset nor the visible height changed. A pin lowers the offset only after a shrink, and
        /// its landing is the report after it, which the policy exempts; UIKit's scroll to the top on a tap of the
        /// status bar is the one scroll that fits, and a lazy stack measuring rows on the way only grows.
        func wasScrolledUp(from previous: Snapshot) -> Bool {
            offsetY < previous.offsetY && contentHeight >= previous.contentHeight
                && bottomInset == previous.bottomInset && visibleHeight == previous.visibleHeight
        }
    }
}
