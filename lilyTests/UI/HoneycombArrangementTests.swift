import CoreGraphics
import Testing
@testable import lily

/// The packing rules of `HoneycombLayout`, judged on numbers alone.
struct HoneycombArrangementTests {
    private typealias Metrics = HoneycombArrangement.Metrics

    @Test func asManyColumnsAsTheTargetDiameterFitsAndTheDiameterFillsTheWidth() {
        let phone = HoneycombArrangement.metrics(width: 370, targetDiameter: 80, gap: 8, columns: .init(fewest: 3))
        #expect(phone == Metrics(columns: 4, diameter: 86.5))
        let pad = HoneycombArrangement.metrics(width: 600, targetDiameter: 80, gap: 8, columns: .init(fewest: 3))
        #expect(pad.columns == 6)
        #expect(abs(HoneycombArrangement.width(of: pad, gap: 8) - 600) < 0.001)
    }

    @Test func aWidthThatExactlyFitsAnotherColumnTakesIt() {
        #expect(HoneycombArrangement.metrics(width: 432, targetDiameter: 80, gap: 8, columns: .init(fewest: 3)).columns == 5)
        #expect(HoneycombArrangement.metrics(width: 431, targetDiameter: 80, gap: 8, columns: .init(fewest: 3)).columns == 4)
    }

    @Test func aNarrowWidthKeepsTheFewestColumnsAndShrinksTheCircles() {
        let narrow = HoneycombArrangement.metrics(width: 200, targetDiameter: 120, gap: 8, columns: .init(fewest: 3))
        #expect(narrow == Metrics(columns: 3, diameter: 184.0 / 3))
        #expect(HoneycombArrangement.metrics(width: 0, targetDiameter: 80, gap: 8, columns: .init(fewest: 3)).diameter == 0)
        #expect(HoneycombArrangement.metrics(width: 300, targetDiameter: 80, gap: 8, columns: .init(fewest: 0)).columns == 3)
        #expect(HoneycombArrangement.metrics(width: 100, targetDiameter: 80, gap: 8, columns: .init(fewest: 0)).columns == 2)
    }

    @Test(arguments: [CGFloat.infinity, -.infinity, .nan])
    func aWidthThatIsNotFiniteGivesTheFewestColumnsAtTheTargetDiameter(width: CGFloat) {
        let metrics = HoneycombArrangement.metrics(width: width, targetDiameter: 80, gap: 8, columns: .init(fewest: 3))
        #expect(metrics == Metrics(columns: 3, diameter: 80))
        #expect(HoneycombArrangement.width(of: metrics, gap: 8) == 256)
    }

    @Test func aHugeOrNegativeWidthAndNothingToCountByStayInRange() {
        let widest = CGFloat.greatestFiniteMagnitude
        let huge = HoneycombArrangement.metrics(width: widest, targetDiameter: 80, gap: 8, columns: .init(fewest: 3))
        #expect(huge.columns == 1_000)
        let negative = HoneycombArrangement.metrics(width: -50, targetDiameter: 80, gap: 8, columns: .init(fewest: 3))
        #expect(negative == Metrics(columns: 3, diameter: 0))
        let stepless = HoneycombArrangement.metrics(width: 300, targetDiameter: 0, gap: 0, columns: .init(fewest: 3))
        #expect(stepless == Metrics(columns: 3, diameter: 0))
    }

    @Test func fewerThanTwoColumnsArePackedAsTwo() {
        #expect(HoneycombArrangement.rowLengths(count: 4, columns: 0) == [2, 1, 1])
        #expect(HoneycombArrangement.rowLengths(count: 4, columns: 1) == [2, 1, 1])
        let origins = HoneycombArrangement.origins(count: 3, metrics: Metrics(columns: 0, diameter: 80), gap: 8)
        #expect(origins.map(\.x) == [0, 88, 44])
    }

    @Test func circlesOfNoSizeTakeNoHeight() {
        let metrics = HoneycombArrangement.metrics(width: 0, targetDiameter: 80, gap: 8, columns: .init(fewest: 3))
        #expect(HoneycombArrangement.height(count: 33, metrics: metrics, gap: 8) == 0)
    }

    @Test func rowsTakeTurnsBeingWideAndNarrowAndTheLastOneIsShort() {
        #expect(HoneycombArrangement.rowLengths(count: 33, columns: 4) == [4, 3, 4, 3, 4, 3, 4, 3, 4, 1])
        #expect(HoneycombArrangement.rowLengths(count: 7, columns: 4) == [4, 3])
        #expect(HoneycombArrangement.rowLengths(count: 1, columns: 4) == [1])
        #expect(HoneycombArrangement.rowLengths(count: 0, columns: 4).isEmpty)
    }

    @Test func aNarrowRowSitsHalfAStepIntoTheRowAbove() {
        let origins = HoneycombArrangement.origins(count: 7, metrics: Metrics(columns: 4, diameter: 80), gap: 8)
        #expect(origins.prefix(4).map(\.x) == [0, 88, 176, 264])
        #expect(origins.suffix(3).map(\.x) == [44, 132, 220])
        #expect(origins.prefix(4).allSatisfy { $0.y == 0 })
        #expect(origins.suffix(3).allSatisfy { abs($0.y - 88 * 0.75.squareRoot()) < 0.001 })
    }

    /// An even number of free places leaves the middle on the honeycomb: the row moves in by whole steps and keeps
    /// its row pitch (the interests page's last bubble).
    @Test func aShortLastRowWithAnEvenNumberOfFreePlacesIsCentredOnTheHoneycomb() {
        let metrics = Metrics(columns: 4, diameter: 80)
        let pitch = 88 * 0.75.squareRoot()
        let centred = HoneycombArrangement.origins(count: 5, metrics: metrics, gap: 8)
        #expect(centred.suffix(1).map(\.x) == [132])
        #expect(abs((centred.last?.y ?? 0) - pitch) < 0.001)
        let centredWide = HoneycombArrangement.origins(count: 9, metrics: metrics, gap: 8)
        #expect(centredWide.suffix(2).map(\.x) == [88, 176])
        #expect(abs((centredWide.last?.y ?? 0) - 2 * pitch) < 0.001)
        let interests = HoneycombArrangement.origins(count: 33, metrics: metrics, gap: 8)
        #expect(interests.last?.x == 132)
        #expect(abs((interests.last?.y ?? 0) - 9 * pitch) < 0.001)
    }

    /// An odd number puts the middle half a step off the honeycomb, straight under the circles of the row above:
    /// the row is centred all the same and stands a full step under that row (the wizards' last two bubbles).
    @Test func aShortLastRowWithAnOddNumberOfFreePlacesIsCentredAFullStepLower() {
        let metrics = Metrics(columns: 4, diameter: 80)
        let pitch = 88 * 0.75.squareRoot()
        let one = HoneycombArrangement.origins(count: 8, metrics: metrics, gap: 8)
        #expect(one.suffix(1).map(\.x) == [132])
        #expect(abs((one.last?.y ?? 0) - (pitch + 88)) < 0.001)
        let two = HoneycombArrangement.origins(count: 6, metrics: metrics, gap: 8)
        #expect(two.suffix(2).map(\.x) == [88, 176])
        #expect(two.suffix(2).allSatisfy { abs($0.y - 88) < 0.001 })
        let wizard = HoneycombArrangement.origins(count: 34, metrics: metrics, gap: 8)
        #expect(wizard.suffix(2).map(\.x) == [88, 176], "Hockey and Other stand in the middle")
        #expect(wizard.suffix(2).allSatisfy { abs($0.y - (8 * pitch + 88)) < 0.001 })
        let height = HoneycombArrangement.height(count: 34, metrics: metrics, gap: 8)
        #expect(abs(height - (80 + 8 * pitch + 88)) < 0.001, "the list is as tall as its lowered last row")
        let leading = HoneycombArrangement.height(count: 34, metrics: metrics, gap: 8, shortRow: .leading)
        #expect(abs(leading - (80 + 9 * pitch)) < 0.001, "a list that unfolds keeps the row pitch")
    }

    /// A list that may stand no more than so many across takes larger circles where another would fit; the
    /// fewest still wins over the most.
    @Test func aCapOnTheColumnsGivesLargerCirclesOnAWiderRow() {
        func metrics(_ width: CGFloat, fewest: Int = 3, most: Int?) -> Metrics {
            HoneycombArrangement.metrics(width: width, targetDiameter: 66, gap: 8, columns: .init(fewest: fewest, most: most))
        }
        #expect(metrics(370, most: nil).columns == 5)
        #expect(metrics(370, most: 4) == Metrics(columns: 4, diameter: 86.5))
        #expect(metrics(250, most: 4).columns == 3)
        #expect(metrics(600, most: 2).columns == 3)
        #expect(metrics(.infinity, most: 4) == Metrics(columns: 3, diameter: 66))
    }

    /// With no row above, nothing forbids the half step: a lone match of a search stands in the middle.
    @Test func aRowThatStandsAloneIsCentredExactly() {
        let metrics = Metrics(columns: 4, diameter: 80)
        let one = HoneycombArrangement.origins(count: 1, metrics: metrics, gap: 8).map { $0.x }
        #expect(one == [132])
        let three = HoneycombArrangement.origins(count: 3, metrics: metrics, gap: 8).map { $0.x }
        #expect(three == [44, 132, 220])
        let full = HoneycombArrangement.origins(count: 4, metrics: metrics, gap: 8).map { $0.x }
        #expect(full == [0, 88, 176, 264])
    }

    @Test func aLeadingShortRowStandsWhereAFullOneStarts() {
        let metrics = Metrics(columns: 4, diameter: 80)
        let alone = HoneycombArrangement.origins(count: 3, metrics: metrics, gap: 8, shortRow: .leading).map { $0.x }
        #expect(alone == [0, 88, 176])
        let underAWideRow = HoneycombArrangement.origins(count: 5, metrics: metrics, gap: 8, shortRow: .leading)
        #expect(underAWideRow.last?.x == 44)
        let underANarrowRow = HoneycombArrangement.origins(count: 8, metrics: metrics, gap: 8, shortRow: .leading)
        #expect(underANarrowRow.last?.x == 0)
    }

    /// The head of a folded list stands exactly where it does in the whole one, so unfolding moves no circle.
    @Test(arguments: [1, 3, 4, 5, 9, 12], [3, 4, 6])
    func unfoldingALeadingListMovesNoCircle(head: Int, columns: Int) {
        let metrics = Metrics(columns: columns, diameter: 80)
        let folded = HoneycombArrangement.origins(count: head, metrics: metrics, gap: 8, shortRow: .leading)
        let whole = HoneycombArrangement.origins(count: 35, metrics: metrics, gap: 8, shortRow: .leading)
        #expect(folded == Array(whole.prefix(head)))
    }

    @Test func theHeightIsOneCircleAndARowPitchPerFurtherRow() {
        let metrics = Metrics(columns: 4, diameter: 80)
        #expect(HoneycombArrangement.height(count: 0, metrics: metrics, gap: 8) == 0)
        #expect(HoneycombArrangement.height(count: 4, metrics: metrics, gap: 8) == 80)
        let three = HoneycombArrangement.height(count: 9, metrics: metrics, gap: 8)
        #expect(abs(three - (80 + 2 * 88 * 0.75.squareRoot())) < 0.001)
    }

    @Test(arguments: [200, 320, 370, 430, 600, 744] as [CGFloat], [1, 2, 5, 9, 12, 33, 34])
    func noTwoCirclesComeCloserThanTheGapAndNoneLeavesTheWidth(width: CGFloat, count: Int) {
        let metrics = HoneycombArrangement.metrics(width: width, targetDiameter: 80, gap: 8, columns: .init(fewest: 2))
        for shortRow in [HoneycombArrangement.ShortRow.centred, .leading] {
            let origins = HoneycombArrangement.origins(count: count, metrics: metrics, gap: 8, shortRow: shortRow)
            #expect(origins.count == count)
            for (index, first) in origins.enumerated() {
                #expect(first.x >= 0)
                #expect(first.x + metrics.diameter <= width + 0.001)
                for second in origins.dropFirst(index + 1) {
                    #expect(hypot(first.x - second.x, first.y - second.y) >= metrics.diameter + 8 - 0.001)
                }
            }
            let lowest = origins.map { $0.y }.max() ?? 0
            let height = HoneycombArrangement.height(count: count, metrics: metrics, gap: 8, shortRow: shortRow)
            #expect(abs(lowest + metrics.diameter - height) < 0.001)
        }
    }
}
