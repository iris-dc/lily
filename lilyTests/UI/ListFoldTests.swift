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

    @Test func aListNoLongerThanABatchOffersNothing() {
        let fold = ListFold(batch: 3)
        #expect(fold.visible(of: [1, 2, 3]) == [1, 2, 3] && !fold.hasMore(of: 3) && !fold.canShowLess)
        #expect(fold.visible(of: [Int]()).isEmpty && !fold.hasMore(of: 0))
    }
}
