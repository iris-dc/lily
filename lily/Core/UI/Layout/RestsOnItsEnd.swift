import SwiftUI

/// Where a scroll view's content ends against what is visible of it; pure, so the rule can be checked without a view.
nonisolated struct ScrollEnd: Equatable, Sendable {
    var contentHeight: CGFloat
    /// The height the content is seen through, the bars' insets taken off.
    var visibleHeight: CGFloat
    /// The bars' insets, top and bottom together.
    var insets: CGFloat
    /// How far the content's end lies below the visible part's: nothing, or less, where the end is in view.
    var shortfall: CGFloat

    /// Whether the list counts as standing on its end.
    var isAtEnd: Bool { shortfall <= DesignTokens.Layout.atBottomThreshold }

    /// Whether the content, or the room for it, has another size than in `previous`: cards arriving, the bars
    /// settling after a push. A scroll changes none of them.
    func isResized(since previous: ScrollEnd) -> Bool {
        contentHeight != previous.contentHeight || visibleHeight != previous.visibleHeight || insets != previous.insets
    }

    /// Whether a list that `followed` its end before this report follows it after: a scroll, the reader's or the
    /// system's to the top, decides by where it leaves the list; a change of size decides nothing, since it is
    /// what the list is brought back to its end after.
    func follows(after previous: ScrollEnd, followed: Bool) -> Bool {
        isResized(since: previous) ? followed : isAtEnd
    }
}

extension ScrollEnd {
    /// The container's size is the visible part's, its insets already taken off; the offset counts from under the
    /// top inset.
    nonisolated init(_ geometry: ScrollGeometry) {
        let insets = geometry.contentInsets
        let visibleEnd = geometry.contentOffset.y + insets.top + geometry.containerSize.height
        self.init(contentHeight: geometry.contentSize.height,
                  visibleHeight: geometry.containerSize.height,
                  insets: insets.top + insets.bottom,
                  shortfall: geometry.contentSize.height - visibleEnd)
    }
}

/// Opens a scroll view on its end and keeps it there while the content or the room around it changes size, until
/// a scroll takes it away. The default anchor alone places the end once, against the first layout: the bars'
/// insets, which arrive after it on a push, then leave the list short of its end by the top bar's height.
private struct RestsOnItsEnd<Marker: Hashable & Sendable>: ViewModifier {
    let marker: Marker
    /// Bound to the bottom edge until the first change of size, which binds it to the end marker.
    @State private var position = ScrollPosition(edge: .bottom)
    @State private var follows = true

    func body(content: Content) -> some View {
        content
            .defaultScrollAnchor(.bottom)
            .scrollPosition($position)
            .onScrollGeometryChange(for: ScrollEnd.self, of: ScrollEnd.init) { previous, current in
                follows = current.follows(after: previous, followed: follows)
            }
            // One observer a size: of two changes of one observed value in the same update only the first is
            // reported, and the bars' insets come right behind the room's own height.
            .onScrollGeometryChange(for: CGFloat.self, of: { $0.contentSize.height }, action: { _, _ in pin() })
            .onScrollGeometryChange(for: CGFloat.self, of: { $0.containerSize.height }, action: { _, _ in pin() })
            .onScrollGeometryChange(for: CGFloat.self,
                                    of: { $0.contentInsets.top + $0.contentInsets.bottom },
                                    action: { _, _ in pin() })
    }

    private func pin() {
        if follows { position.scrollTo(id: marker, anchor: .bottom) }
    }
}

extension View {
    /// Goes on a `ScrollView` whose content ends in a zero-height view with the id `marker`, outside any lazy
    /// stack so the scroll view always knows where it is.
    func restsOnItsEnd(marker: some Hashable & Sendable) -> some View {
        modifier(RestsOnItsEnd(marker: marker))
    }
}
