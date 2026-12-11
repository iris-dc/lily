import CoreGraphics
import Testing
@testable import lily

/// How the map's panel stands the things of one spot side by side, and where a sideways drag lands.
struct MapPanelPagingTests {
    private let width: CGFloat = 400
    private let margin = DesignTokens.Layout.mapPanelMargin
    private let spacing = DesignTokens.Layout.mapPanelPageSpacing
    private let peek = DesignTokens.Layout.mapPanelPagePeek
    private let threshold = DesignTokens.Layout.mapPanelDragThreshold
    private let resistance = DesignTokens.Layout.mapPanelDragResistance

    @Test func aSingleThingTakesTheRoomInsideTheMargins() {
        let paging = MapPanelPaging(count: 1, width: width)
        #expect(paging.pageWidth == width - 2 * margin)
        #expect(paging.origin(of: 0, shown: 0) == margin)
        #expect(MapPanelPaging.window(around: 0, count: 1) == 0...0)
        #expect(MapPanelPaging.edgeWidth(leading: true, shown: 0, count: 1) == 0)
        #expect(MapPanelPaging.edgeWidth(leading: false, shown: 0, count: 1) == 0)
    }

    @Test func withSeveralAPageLeavesTheNeighboursEdgeInView() {
        let paging = MapPanelPaging(count: 3, width: width)
        #expect(paging.pageWidth == width - 2 * margin - spacing - peek)

        // The first rests at the leading margin; the second starts inside the screen, so its edge shows.
        #expect(paging.origin(of: 0, shown: 0) == margin)
        let second = paging.origin(of: 1, shown: 0)
        #expect(second == margin + paging.pageWidth + spacing)
        #expect(width - second == margin + peek, "the neighbour shows by the peek and the margin it stands in")
    }

    @Test func theLastRestsAtTheTrailingMarginAndAMiddleOneInTheMiddle() {
        let paging = MapPanelPaging(count: 3, width: width)
        #expect(paging.origin(of: 2, shown: 2) + paging.pageWidth == width - margin)
        #expect(paging.origin(of: 1, shown: 1) == (width - paging.pageWidth) / 2)
        // Both neighbours of a middle page show an edge.
        #expect(paging.origin(of: 0, shown: 1) + paging.pageWidth > 0)
        #expect(paging.origin(of: 2, shown: 1) < width)
    }

    /// The strips a tap steps from run from the row's side to the shown page, whatever the room: what the layout
    /// leaves of each neighbour and the gap before it, and nothing of the shown page.
    @Test(arguments: [320, 400, 436] as [CGFloat])
    func theEdgeStripsReachFromTheRowsSideToTheShownPage(width: CGFloat) {
        let paging = MapPanelPaging(count: 3, width: width)
        for shown in 0..<3 {
            let leading = MapPanelPaging.edgeWidth(leading: true, shown: shown, count: 3)
            let trailing = MapPanelPaging.edgeWidth(leading: false, shown: shown, count: 3)
            let pageStart = paging.origin(of: shown, shown: shown)
            let pageEnd = pageStart + paging.pageWidth
            #expect(leading == (shown > 0 ? pageStart : 0), "leading of page \(shown) at \(width)")
            #expect(trailing == (shown < 2 ? width - pageEnd : 0), "trailing of page \(shown) at \(width)")
            let previousEnd = paging.origin(of: shown - 1, shown: shown) + paging.pageWidth
            #expect(shown == 0 || leading == previousEnd + spacing, "the neighbour's edge and the gap")
        }
    }

    @Test func theRowGoesWithTheFingerTowardsANeighbourAndLeansWhereThereIsNone() {
        #expect(MapPanelPaging.offset(pull: -30, shown: 0, count: 2) == -30, "towards the second page")
        #expect(MapPanelPaging.offset(pull: 30, shown: 0, count: 2) == 30 * resistance, "nothing before the first")
        #expect(MapPanelPaging.offset(pull: -30, shown: 1, count: 2) == -30 * resistance, "nothing after the last")
        #expect(MapPanelPaging(count: 2, width: width).origin(of: 0, shown: 0, pull: -30) == margin - 30)
    }

    @Test func aDragPastTheThresholdLandsOnTheNeighbourAndNeverFurther() {
        func target(from shown: Int, pull: CGFloat, predicted: CGFloat) -> Int {
            MapPanelPaging.target(from: shown, count: 3, pull: pull, predicted: predicted)
        }
        #expect(target(from: 0, pull: -threshold, predicted: -threshold) == 1)
        #expect(target(from: 1, pull: threshold, predicted: threshold) == 0)
        #expect(target(from: 0, pull: -(threshold - 1), predicted: -(threshold - 1)) == 0, "short of it, the page stays")
        #expect(target(from: 0, pull: -10, predicted: -300) == 1, "a flick counts for where it was headed")
        #expect(target(from: 0, pull: -900, predicted: -2_000) == 1, "one page at a time")
        #expect(target(from: 0, pull: threshold, predicted: threshold) == 0, "nothing before the first")
        #expect(target(from: 2, pull: -threshold, predicted: -threshold) == 2, "nothing after the last")
    }

    @Test func onlyThePagesAroundTheShownOneAreDrawn() {
        let reach = AppConfig.Events.mapPanelPagesDrawnAround
        #expect(MapPanelPaging.window(around: 0, count: 20) == 0...reach)
        #expect(MapPanelPaging.window(around: 10, count: 20) == (10 - reach)...(10 + reach))
        #expect(MapPanelPaging.window(around: 19, count: 20) == (19 - reach)...19)
    }
}
