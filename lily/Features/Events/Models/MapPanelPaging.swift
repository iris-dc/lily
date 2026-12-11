import CoreGraphics

/// How the map's panel stands the things of one spot side by side and reads a sideways drag. Each is a page; with
/// several, a page is a little narrower than the panel's room, so the edge of its neighbour shows and says there
/// is more: the first rests at the leading margin, the last at the trailing one, any other in the middle.
nonisolated struct MapPanelPaging: Equatable, Sendable {
    let count: Int
    /// The room the pages stand in, margins included.
    let width: CGFloat

    private static var margin: CGFloat { DesignTokens.Layout.mapPanelMargin }
    private static var spacing: CGFloat { DesignTokens.Layout.mapPanelPageSpacing }
    private static var peek: CGFloat { DesignTokens.Layout.mapPanelPagePeek }
    private var stride: CGFloat { pageWidth + Self.spacing }

    /// One page: the room inside the margins, less the gap and the neighbour's edge when there are several.
    var pageWidth: CGFloat {
        let room = max(width - 2 * Self.margin, 0)
        return count > 1 ? max(room - Self.spacing - Self.peek, 0) : room
    }

    /// Where the leading edge of the shown page rests.
    func restingOrigin(shown: Int) -> CGFloat {
        if shown <= 0 { return Self.margin }
        if shown >= count - 1 { return width - Self.margin - pageWidth }
        return (width - pageWidth) / 2
    }

    /// The leading edge of the page at `index` while `shown` is the page at rest and the finger has pulled the row
    /// by `pull`.
    func origin(of index: Int, shown: Int, pull: CGFloat = 0) -> CGFloat {
        restingOrigin(shown: shown) + CGFloat(index - shown) * stride + Self.offset(pull: pull, shown: shown, count: count)
    }

    /// The row goes with the finger towards a neighbour and only leans where there is none.
    static func offset(pull: CGFloat, shown: Int, count: Int) -> CGFloat {
        let leadsNowhere = (pull > 0 && shown <= 0) || (pull < 0 && shown >= count - 1)
        return leadsNowhere ? pull * DesignTokens.Layout.mapPanelDragResistance : pull
    }

    /// The page a finished sideways drag lands on: the neighbour, once the finger or where its flick was headed
    /// passed the threshold; a drag never skips a page.
    static func target(from shown: Int, count: Int, pull: CGFloat, predicted: CGFloat) -> Int {
        let settled = PullUpPanelDrag.settledTravel(travel: pull, predicted: predicted)
        let threshold = DesignTokens.Layout.mapPanelDragThreshold
        let step = settled <= -threshold ? 1 : (settled >= threshold ? -1 : 0)
        return min(max(shown + step, 0), max(count - 1, 0))
    }

    /// The pages worth drawing: the shown one and those a drag or a step can bring on screen, so one that comes
    /// or goes does so out of sight.
    static func window(around shown: Int, count: Int) -> ClosedRange<Int> {
        let reach = AppConfig.Events.mapPanelPagesDrawnAround
        return max(shown - reach, 0)...max(min(shown + reach, count - 1), 0)
    }

    /// How much of the row's side lies beside the shown page where a neighbour shows its edge: the strip a tap
    /// steps from, the neighbour's edge and the gap before it, so a tap between the two pages is not the map's.
    /// Nothing on a side with no neighbour; the room is not needed to say it, the pages being cut to leave it.
    static func edgeWidth(leading: Bool, shown: Int, count: Int) -> CGFloat {
        let hasNeighbour = leading ? shown > 0 : shown < count - 1
        guard count > 1, hasNeighbour else { return 0 }
        let restsAtASide = shown <= 0 || shown >= count - 1
        return restsAtASide ? margin + peek + spacing : margin + (peek + spacing) / 2
    }
}
