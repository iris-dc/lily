import Foundation

/// The arrivals, held by reference and brought up to date while body runs: the first frame that draws an appended row
/// must already know when it arrived, and an `onChange` would run only after that frame, so the row would flash at full
/// strength before its fade. Unchanged rows leave the log as it is, so a second run of body changes nothing.
@MainActor final class ArrivalTracker {
    private var log = TranscriptArrivals()

    func update(to rows: [ChatRow], history: TranscriptArrivals.HistoryLoads) -> TranscriptArrivals {
        log.update(to: rows.map(\.id),
                   at: .now,
                   history: history,
                   lasting: MessageArrivalCurve.standard.settlingDuration)
        return log
    }

    /// When the newest row still on its way arrived.
    var latestStart: Date? { log.starts.values.max() }

    /// Whether a row is growing in right now, for the scroll policy's reading of a report.
    var isArriving: Bool {
        log.isArriving(at: .now, lasting: MessageArrivalCurve.standard.settlingDuration)
    }
}
