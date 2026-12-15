import CoreGraphics
import Testing
@testable import lily

/// A column of a scrolling page that grows shorter: it keeps the height that keeps the page where it stands, no
/// more than the page needs, and gives it up along the settle, so the page never rests on empty room.
struct FootHoldTests {
    /// The page stands at its end, the column's foot over the room the page keeps under it: a card leaves, and
    /// the column stands as tall as it stood, so the scroll view has nothing to pull down.
    @Test func atThePagesEndTheColumnKeepsItsHeight() {
        #expect(FootHold.height(natural: 1_300, stood: 1_472, reach: 1_504, under: 32) == 1_472)
    }

    /// Mid-page the column reaches under the screen: it gives up what is out of sight and keeps what the page
    /// needs to stay where it is, which is less than the screen's foot by what the page keeps under the column.
    @Test func midPageTheColumnKeepsNoMoreThanThePageNeeds() {
        #expect(FootHold.height(natural: 600, stood: 1_472, reach: 900, under: 32) == 868)
        #expect(FootHold.height(natural: 600, stood: 1_472, reach: 900, under: 0) == 900)
    }

    /// A page whose column fits the screen once a section is folded, seen from its top: what the column keeps
    /// and what the page keeps under it together end where the screen does, so the page is not left longer
    /// than the screen by the room under the column.
    @Test func theRoomUnderTheColumnIsNeverKeptTwice() {
        let screen: CGFloat = 700
        let kept = FootHold.height(natural: 300, stood: 900, reach: screen, under: 32)
        #expect(kept == 668)
        #expect(kept + 32 == screen, "the page ends where the screen does")
    }

    /// What the column holds still reaches where the page needs it: nothing is kept.
    @Test func aColumnThatStillReachesIsAsTallAsWhatItHolds() {
        #expect(FootHold.height(natural: 1_000, stood: 1_472, reach: 900, under: 32) == 1_000)
    }

    /// A column that grows stands as tall as what it holds, and one that keeps nothing (its place on the page
    /// is not known yet, or nothing may move) is as tall as what it holds at once.
    @Test func aGrowingColumnAndOneThatKeepsNothingHoldNothing() {
        #expect(FootHold.height(natural: 1_600, stood: 1_472, reach: 1_504, under: 32) == 1_600)
        #expect(FootHold.height(natural: 1_300, stood: 1_472, reach: nil, under: 32) == 1_300)
    }

    /// While its cards settle the column gives the held height up along their motion: half way through it
    /// holds half of it, and at the end none. Where the page stands is not asked meanwhile: the page moves as
    /// the column shortens, and a height that followed it would run ahead of the cards.
    @Test func whileCardsSettleTheHeldHeightIsGivenUpAlongTheMotion() {
        #expect(FootHold.height(natural: 1_300, held: 1_472, given: 0) == 1_472)
        #expect(FootHold.height(natural: 1_300, held: 1_472, given: 0.5) == 1_386)
        #expect(FootHold.height(natural: 1_300, held: 1_472, given: 1) == 1_300)
        #expect(FootHold.height(natural: 1_300, held: 1_472, given: 1.2) == 1_300, "an overshoot gives no less")
        #expect(FootHold.height(natural: 1_600, held: 1_472, given: 0.5) == 1_600, "nothing held, nothing given")
    }

    /// A list is shown shorter at the page's end. The column keeps its height for that layout, then gives it up
    /// from the height it rested at, however it was laid out on the way, and ends as tall as the list: the page
    /// rests on no empty room, and the next change finds nothing kept.
    @Test func aShorterListIsKeptThenGivenUpFromWhereTheColumnRested() {
        var column = HeldFoot()
        column.placed(at: 1_472, given: 0)

        let kept = column.height(natural: 1_300, reach: 1_504, under: 32, given: 0)
        #expect(kept == 1_472, "kept for the layout in which the list grew shorter")
        column.placed(at: kept, given: 0)

        var heights: [CGFloat] = []
        for given: CGFloat in [0.25, 0.5, 0.75, 1] {
            let height = column.height(natural: 1_300, reach: 1_400, under: 32, given: given)
            heights.append(height)
            column.placed(at: height, given: given)
        }
        #expect(heights == [1_429, 1_386, 1_343, 1_300], "given up evenly from the height it rested at")

        #expect(column.height(natural: 1_300, reach: 1_332, under: 32, given: 0) == 1_300, "at rest: nothing kept")
        column.placed(at: 1_300, given: 0)
        #expect(column.rested == 1_300)
    }

    /// The cards change again while a release runs: the second one ends at once, since the height is already
    /// on its way, and must not hand the column back before the first has run out.
    @Test func aSecondChangeWithinTheSettleDoesNotEndTheReleaseEarly() {
        var releases = FootReleases()
        releases.begin()
        releases.begin()
        let secondWasLast = releases.end()
        #expect(!secondWasLast, "the second ends at once: the first is still under way")
        let firstWasLast = releases.end()
        #expect(firstWasLast, "the first runs out: the column is its list's again")
        #expect(releases.underWay == 0)
        let spareWasLast = releases.end()
        #expect(spareWasLast && releases.underWay == 0, "an end with none under way leaves none")
    }
}
