import SwiftUI

/// The pages of the map's panel in one row (`MapPanelPagesLayout`) and what moves between them: a sideways drag,
/// and a tap on the edge a neighbour shows. The drag reads alongside the page's own (`PullUpPanel`), which is
/// the one that takes the touch from a button the drag set off on. The pages come built, so a drag re-runs this
/// view alone and never the pages. Only the shown page takes touches (the caller's part); the edges are strips
/// of the row itself, so nothing that lies outside the row, where a wide map cuts it, is a target.
struct MapPanelPagesRow<Pages: View>: View {
    let count: Int
    let shown: Int
    /// The index of the first page drawn.
    let first: Int
    /// Shared with the pages' own up-and-down drag, so one drag is read by one of the two.
    let axisLock: DragAxisLock
    let onShow: (Int) -> Void
    let pages: Pages
    @GestureState private var drag = Drag()
    @Environment(\.motion) private var motion
    @Environment(\.layoutMode) private var layoutMode

    /// The finger's sideways travel while it pages, and whether any drag is under way on the row.
    private struct Drag: Equatable {
        var pull: CGFloat = 0
        var isLive = false
    }

    init(count: Int,
         shown: Int,
         first: Int,
         axisLock: DragAxisLock,
         onShow: @escaping (Int) -> Void,
         @ViewBuilder pages: () -> Pages) {
        self.count = count
        self.shown = shown
        self.first = first
        self.axisLock = axisLock
        self.onShow = onShow
        self.pages = pages()
    }

    private var pagingAnimation: Animation? {
        motion.allowsMovement ? .snappy(duration: DesignTokens.Duration.normal) : nil
    }

    var body: some View {
        MapPanelPagesLayout(count: count, shown: shown, first: first, pull: drag.pull) {
            pages
        }
        .clipShape(ColumnSides(isCut: layoutMode.isRegular && count > 1))
        .overlay(alignment: .leading) { edge(leading: true) }
        .overlay(alignment: .trailing) { edge(leading: false) }
        .simultaneousGesture(pagingDrag, isEnabled: count > 1)
        .animation(pagingAnimation, value: shown)
        .animation(pagingAnimation, value: count)
        .animation(pagingAnimation, value: drag.pull == 0)
        // The row sees every drag on it, whichever way it went, so it is the one to say the drag is over.
        .onChange(of: drag.isLive) { _, isLive in
            if !isLive { axisLock.forget() }
        }
    }

    /// The strip over a neighbour's edge and the gap before it: a tap there brings the neighbour over. VoiceOver
    /// steps through the shown page's heading instead.
    @ViewBuilder
    private func edge(leading: Bool) -> some View {
        let width = MapPanelPaging.edgeWidth(leading: leading, shown: shown, count: count)
        if width > 0 {
            Color.clear
                .frame(width: width)
                .contentShape(.rect)
                .onTapGesture { onShow(shown + (leading ? -1 : 1)) }
                .accessibilityHidden(true)
        }
    }

    /// Measured on the screen, like the panel's own drag: the row moves with the finger.
    private var pagingDrag: some Gesture {
        DragGesture(minimumDistance: DesignTokens.Layout.mapPanelDragSlop, coordinateSpace: .global)
            .updating($drag) { value, drag, _ in
                // A drag that began and ended within one frame was never seen to end.
                if !drag.isLive { axisLock.forget() }
                drag.isLive = true
                drag.pull = axisLock.axis(of: value) == .horizontal ? value.translation.width : 0
            }
            .onEnded { value in
                guard axisLock.axis(of: value) == .horizontal else { return }
                onShow(MapPanelPaging.target(from: shown,
                                             count: count,
                                             pull: value.translation.width,
                                             predicted: value.predictedEndTranslation.width))
            }
    }
}

/// What the row of pages is cut by: on a wide map the panel is a column, and a neighbour shows only as far as the
/// column goes; on a phone the screen's own edge does that. Never the top or the bottom: a page dragged down
/// leaves whole.
private struct ColumnSides: Shape {
    let isCut: Bool

    func path(in rect: CGRect) -> Path {
        let overdraw = DesignTokens.Layout.mapPanelOverdraw
        return Path(rect.insetBy(dx: isCut ? 0 : -overdraw, dy: -overdraw))
    }
}
