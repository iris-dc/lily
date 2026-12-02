import Foundation

/// Which rows of a transcript are arriving, and since when. Every row after the last one the transcript already held
/// arrives; an older page prepended above, a row changed in place (the unsent bubble turning into the stored message
/// keeps its id) and a removal never do. The first rows the transcript sees, and those a history load brings, appear as
/// they are. Pure, so the rules are tested without a view.
nonisolated struct TranscriptArrivals: Equatable, Sendable {
    /// The room's history loads as the transcript sees them: whether one is in flight, and how many have finished.
    struct HistoryLoads: Equatable, Sendable {
        var isInFlight: Bool
        var finished: Int

        static let idle = HistoryLoads(isInFlight: false, finished: 0)
    }

    private(set) var starts: [String: Date] = [:]
    /// The rows as the transcript drew them last; `nil` before the first update.
    private var heldIDs: [String]?
    /// The finished loads at the last update.
    private var seenLoads = 0

    func start(of id: String) -> Date? {
        starts[id]
    }

    /// Whether a row is still growing in at `now`: one arrived less than `lasting` ago.
    func isArriving(at now: Date, lasting: TimeInterval) -> Bool {
        starts.values.contains { now.timeIntervalSince($0) < lasting }
    }

    /// When the time under a row starts to leave, by row id: a bubble, stored or unsent, that runs on into a row
    /// arriving after it was the last of its run until that row came, so its time line goes on that arrival's clock
    /// rather than in one frame, and the rows above never step down while the new row comes in. Rows that arrived
    /// together (one page, one catch-up) never showed a time between them.
    func retiringTimes(in rows: [ChatRow]) -> [String: Date] {
        guard !starts.isEmpty else { return [:] }
        var retiring: [String: Date] = [:]
        for (row, next) in zip(rows, rows.dropFirst()) {
            guard row.runsOn, let start = starts[next.id], starts[row.id] != start else { continue }
            retiring[row.id] = start
        }
        return retiring
    }

    /// Brings the log up to `ids`, the rows as the transcript now draws them, at `now`. Arrivals older than `lasting`
    /// are over and forgotten.
    mutating func update(to ids: [String], at now: Date, history: HistoryLoads, lasting: TimeInterval) {
        // A load that ends without suspending after its last page writes those rows and clears its flag in one turn, so
        // the update that sees them may already see it idle; the finished count still tells.
        let isQuiet = !history.isInFlight && history.finished == seenLoads
        seenLoads = history.finished
        guard ids != heldIDs else { return }
        defer { heldIDs = ids }
        starts = starts.filter { now.timeIntervalSince($0.value) < lasting }
        guard let heldIDs, isQuiet else { return }
        let held = Set(heldIDs)
        let firstNew = ids.lastIndex(where: held.contains).map { $0 + 1 } ?? ids.startIndex
        for id in ids[firstNew...] {
            starts[id] = now
        }
    }
}
