import CoreGraphics
import Testing
@testable import lily

/// The packing rules of `HoneycombLayout`, judged on numbers alone.
struct HoneycombArrangementTests {
    private typealias Metrics = HoneycombArrangement.Metrics

    @Test func asManyColumnsAsTheTargetDiameterFitsAndTheDiameterFillsTheWidth() {
        let phone = HoneycombArrangement.metrics(width: 370, targetDiameter: 80, gap: 8, minimumColumns: 3)
        #expect(phone == Metrics(columns: 4, diameter: 86.5))
        let pad = HoneycombArrangement.metrics(width: 600, targetDiameter: 80, gap: 8, minimumColumns: 3)
        #expect(pad.columns == 6)
        #expect(abs(HoneycombArrangement.width(of: pad, gap: 8) - 600) < 0.001)
    }

    @Test func aWidthThatExactlyFitsAnotherColumnTakesIt() {
        #expect(HoneycombArrangement.metrics(width: 432, targetDiameter: 80, gap: 8, minimumColumns: 3).columns == 5)
        #expect(HoneycombArrangement.metrics(width: 431, targetDiameter: 80, gap: 8, minimumColumns: 3).columns == 4)
    }

    @Test func aNarrowWidthKeepsTheFewestColumnsAndShrinksTheCircles() {
        let narrow = HoneycombArrangement.metrics(width: 200, targetDiameter: 120, gap: 8, minimumColumns: 3)
        #expect(narrow == Metrics(columns: 3, diameter: 184.0 / 3))
        #expect(HoneycombArrangement.metrics(width: 0, targetDiameter: 80, gap: 8, minimumColumns: 3).diameter == 0)
        #expect(HoneycombArrangement.metrics(width: 300, targetDiameter: 80, gap: 8, minimumColumns: 0).columns == 3)
        #expect(HoneycombArrangement.metrics(width: 100, targetDiameter: 80, gap: 8, minimumColumns: 0).columns == 2)
    }

    @Test(arguments: [CGFloat.infinity, -.infinity, .nan])
    func aWidthThatIsNotFiniteGivesTheFewestColumnsAtTheTargetDiameter(width: CGFloat) {
        let metrics = HoneycombArrangement.metrics(width: width, targetDiameter: 80, gap: 8, minimumColumns: 3)
        #expect(metrics == Metrics(columns: 3, diameter: 80))
        #expect(HoneycombArrangement.width(of: metrics, gap: 8) == 256)
    }

    @Test func aHugeOrNegativeWidthAndNothingToCountByStayInRange() {
        let widest = CGFloat.greatestFiniteMagnitude
        let huge = HoneycombArrangement.metrics(width: widest, targetDiameter: 80, gap: 8, minimumColumns: 3)
        #expect(huge.columns == 1_000)
        let negative = HoneycombArrangement.metrics(width: -50, targetDiameter: 80, gap: 8, minimumColumns: 3)
        #expect(negative == Metrics(columns: 3, diameter: 0))
        let stepless = HoneycombArrangement.metrics(width: 300, targetDiameter: 0, gap: 0, minimumColumns: 3)
        #expect(stepless == Metrics(columns: 3, diameter: 0))
    }

    @Test func fewerThanTwoColumnsArePackedAsTwo() {
        #expect(HoneycombArrangement.rowLengths(count: 4, columns: 0) == [2, 1, 1])
        #expect(HoneycombArrangement.rowLengths(count: 4, columns: 1) == [2, 1, 1])
        let origins = HoneycombArrangement.origins(count: 3, metrics: Metrics(columns: 0, diameter: 80), gap: 8)
        #expect(origins.map(\.x) == [0, 88, 44])
    }

    @Test func circlesOfNoSizeTakeNoHeight() {
        let metrics = HoneycombArrangement.metrics(width: 0, targetDiameter: 80, gap: 8, minimumColumns: 3)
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

    @Test func aShortLastRowMovesInByWholeStepsTowardsTheCentre() {
        let metrics = Metrics(columns: 4, diameter: 80)
        let centred = HoneycombArrangement.origins(count: 5, metrics: metrics, gap: 8)
        #expect(centred.suffix(1).map(\.x) == [132])
        let centredWide = HoneycombArrangement.origins(count: 9, metrics: metrics, gap: 8)
        #expect(centredWide.suffix(2).map(\.x) == [88, 176])
        let leftOfCentre = HoneycombArrangement.origins(count: 8, metrics: metrics, gap: 8)
        #expect(leftOfCentre.suffix(1).map(\.x) == [88])
        let leading = HoneycombArrangement.origins(count: 6, metrics: metrics, gap: 8)
        #expect(leading.suffix(2).map(\.x) == [44, 132])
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
        let metrics = HoneycombArrangement.metrics(width: width, targetDiameter: 80, gap: 8, minimumColumns: 2)
        let origins = HoneycombArrangement.origins(count: count, metrics: metrics, gap: 8)
        #expect(origins.count == count)
        for (index, first) in origins.enumerated() {
            #expect(first.x >= 0)
            #expect(first.x + metrics.diameter <= width + 0.001)
            for second in origins.dropFirst(index + 1) {
                #expect(hypot(first.x - second.x, first.y - second.y) >= metrics.diameter + 8 - 0.001)
            }
        }
        let lowest = origins.map(\.y).max() ?? 0
        #expect(abs(lowest + metrics.diameter - HoneycombArrangement.height(count: count, metrics: metrics, gap: 8)) < 0.001)
    }
}
