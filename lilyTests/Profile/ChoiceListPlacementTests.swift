import CoreGraphics
import Testing
@testable import lily

/// Where a settings card's list opens and how many whole rows it shows (`ChoiceListPlacement`). The figures are an
/// iPhone 17 Pro's: the window 874 pt tall with a 34 pt foot inset, rows of 44 pt at the default type size.
struct ChoiceListPlacementTests {
    private static let window: CGFloat = 874
    private static let foot: CGFloat = 34

    private func placement(choices: Int, rowHeight: CGFloat = 44, cardTop: CGFloat) -> ChoiceListPlacement {
        ChoiceListPlacement.resolve(choices: choices,
                                    rowHeight: rowHeight,
                                    card: CGRect(x: 16, y: cardTop, width: 370, height: 51),
                                    windowHeight: Self.window,
                                    footInset: Self.foot)
    }

    /// Settings as measured: Language is the first card under the title, 208.5 pt down, Currency the second.
    @Test func aCardAtTheTopOfItsPageOpensDownwardWithEveryRowItShows() {
        #expect(placement(choices: 8, cardTop: 208.5) == ChoiceListPlacement(opensUpward: false, rows: 6))
        #expect(placement(choices: 14, cardTop: 285) == ChoiceListPlacement(opensUpward: false, rows: 6))
    }

    @Test func aCardWithRoomOverItOpensUpward() {
        let needed = 6 * 44 + DesignTokens.Layout.dropdownHeadReserve

        #expect(placement(choices: 8, cardTop: needed) == ChoiceListPlacement(opensUpward: true, rows: 6))
        #expect(placement(choices: 8, cardTop: needed - 1) == ChoiceListPlacement(opensUpward: false, rows: 6))
    }

    @Test func aShortListAsksOnlyForItsOwnRows() {
        let needed = 3 * 44 + DesignTokens.Layout.dropdownHeadReserve

        #expect(placement(choices: 3, cardTop: needed) == ChoiceListPlacement(opensUpward: true, rows: 3))
    }

    /// At the largest type a row is 103 pt: neither side holds six, and the list ends on the last row that fits.
    @Test func whereNeitherSideHoldsTheListItShowsTheWholeRowsOfTheRoomierSide() {
        #expect(placement(choices: 8, rowHeight: 103, cardTop: 208.5) == ChoiceListPlacement(opensUpward: false, rows: 5))
        #expect(placement(choices: 8, rowHeight: 103, cardTop: 600) == ChoiceListPlacement(opensUpward: true, rows: 4))
    }

    @Test func aCardWithNoRoomAtAllStillShowsARow() {
        let squeezed = ChoiceListPlacement.resolve(choices: 8,
                                                   rowHeight: 103,
                                                   card: CGRect(x: 16, y: 100, width: 370, height: 51),
                                                   windowHeight: 200,
                                                   footInset: Self.foot)

        #expect(squeezed.rows == 1)
    }

    @Test func beforeAnythingIsMeasuredTheListOpensUpward() {
        let unmeasured = ChoiceListPlacement.resolve(choices: 8, rowHeight: 44, card: nil, windowHeight: nil, footInset: 0)

        #expect(unmeasured == ChoiceListPlacement(opensUpward: true, rows: 6))
    }
}
