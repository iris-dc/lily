import Foundation

/// How much of a long list a section shows: the first `batch` rows at first, a batch more for every "Show more",
/// and the first batch again on "Show less". A section that starts closed shows none until its heading opens it
/// on its first batch, and none again once the heading folds it.
nonisolated struct ListFold: Equatable, Sendable {
    /// How many rows the section shows at first, and how many each "Show more" reveals.
    let batch: Int
    private(set) var visibleCount: Int

    init(batch: Int, startsClosed: Bool = false) {
        self.batch = batch
        visibleCount = startsClosed ? 0 : batch
    }

    /// Whether the section shows its rows; only one that started closed, or was folded, does not.
    var isOpen: Bool { visibleCount > 0 }

    /// The rows of `all` that are shown, from its first.
    func visible<Row>(of all: [Row]) -> [Row] {
        Array(all.prefix(visibleCount))
    }

    /// Whether a list of `total` rows holds more than are shown; a closed section offers its heading alone.
    func hasMore(of total: Int) -> Bool { isOpen && total > visibleCount }

    /// A section grown past its first batch offers the way back.
    var canShowLess: Bool { visibleCount > batch }

    mutating func showMore() { visibleCount += batch }
    mutating func showLess() { visibleCount = batch }

    /// The heading's tap: a closed section opens on its first batch, an open one folds to its heading.
    mutating func toggle() { visibleCount = isOpen ? 0 : batch }
}
