import Testing
@testable import lily

/// How much of a long list a folded section shows, and what it offers under the rows.
struct ListFoldTests {
    private let rows = Array(1...8)

    @Test func aSectionOpensOnItsFirstBatchAndGrowsABatchAtATime() {
        var fold = ListFold(batch: 3)
        #expect(fold.visible(of: rows) == [1, 2, 3] && fold.hasMore(of: rows.count) && !fold.canShowLess)

        fold.showMore()
        #expect(fold.visible(of: rows) == [1, 2, 3, 4, 5, 6] && fold.hasMore(of: rows.count) && fold.canShowLess)

        fold.showMore()
        #expect(fold.visible(of: rows) == rows && !fold.hasMore(of: rows.count), "the last batch may be a short one")
        #expect(fold.canShowLess)
    }

    @Test func showLessFoldsBackToTheFirstBatch() {
        var fold = ListFold(batch: 3)
        fold.showMore()
        fold.showMore()

        fold.showLess()

        #expect(fold == ListFold(batch: 3) && fold.visible(of: rows) == [1, 2, 3])
    }

    /// A section that starts closed shows no row and offers no "Show more" until its heading opens it on its
    /// first batch; from there it grows and folds back as any other, and the heading closes it again.
    @Test func aSectionThatStartsClosedShowsNothingUntilItIsOpened() {
        var fold = ListFold(batch: 3, startsClosed: true)
        #expect(!fold.isOpen && fold.visible(of: rows).isEmpty)
        #expect(!fold.hasMore(of: rows.count) && !fold.canShowLess, "a closed section offers its heading alone")

        fold.toggle()
        #expect(fold.isOpen && fold.visible(of: rows) == [1, 2, 3] && fold.hasMore(of: rows.count) && !fold.canShowLess)
        #expect(fold == ListFold(batch: 3), "open, it is the fold of a section that never closes")

        fold.showMore()
        #expect(fold.visible(of: rows) == [1, 2, 3, 4, 5, 6] && fold.canShowLess)
        fold.toggle()
        #expect(!fold.isOpen && fold.visible(of: rows).isEmpty && !fold.canShowLess, "folded again")
        fold.toggle()
        #expect(fold.visible(of: rows) == [1, 2, 3], "and opened on its first batch, not where it was left")
    }

    /// Two taps on a heading, the second before the section has come to rest, leave it as two taps always do:
    /// a folded one folded again, showing nothing, and an open one open on its first batch, whatever it had
    /// grown to.
    @Test func twoTapsInARowEndWhereTwoTapsAlwaysEnd() {
        var folded = ListFold(batch: 3, startsClosed: true)
        folded.toggle()
        folded.toggle()
        #expect(folded == ListFold(batch: 3, startsClosed: true) && folded.visible(of: rows).isEmpty)

        var grown = ListFold(batch: 3)
        grown.showMore()
        grown.toggle()
        grown.toggle()
        #expect(grown == ListFold(batch: 3) && grown.visible(of: rows) == [1, 2, 3] && !grown.canShowLess)
    }

    @Test func aSectionThatNeverClosesIsOpenFromTheStart() {
        #expect(ListFold(batch: 3).isOpen)
    }

    @Test func aListNoLongerThanABatchOffersNothing() {
        let fold = ListFold(batch: 3)
        #expect(fold.visible(of: [1, 2, 3]) == [1, 2, 3] && !fold.hasMore(of: 3) && !fold.canShowLess)
        #expect(fold.visible(of: [Int]()).isEmpty && !fold.hasMore(of: 0))
    }
}
