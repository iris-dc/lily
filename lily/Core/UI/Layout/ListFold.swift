import Foundation

/// How much of a long list a section shows: the first `batch` rows at first, a batch more for every "Show more",
/// and the first batch again on "Show less".
nonisolated struct ListFold: Equatable, Sendable {
    /// How many rows the section shows at first, and how many each "Show more" reveals.
    let batch: Int
    private(set) var visibleCount: Int

    init(batch: Int) {
        self.batch = batch
        visibleCount = batch
    }

    /// The rows of `all` that are shown, from its first.
    func visible<Row>(of all: [Row]) -> [Row] {
        Array(all.prefix(visibleCount))
    }

    /// Whether a list of `total` rows holds more than are shown.
    func hasMore(of total: Int) -> Bool { total > visibleCount }

    /// A section grown past its first batch offers the way back.
    var canShowLess: Bool { visibleCount > batch }

    mutating func showMore() { visibleCount += batch }
    mutating func showLess() { visibleCount = batch }
}
