import Foundation

/// The clock one transcript row is drawn from: its own arrival (`arrivedAt`) and the arrival of the row that took its
/// run over (`timeRetiresAt`), which is never the earlier of the two. Pure, so the overlap of the two (a second
/// message sent while the first is still growing in) is tested without a view.
nonisolated struct RowClock: Equatable, Sendable {
    let arrivedAt: Date?
    let timeRetiresAt: Date?
    let curve: MessageArrivalCurve

    /// The row at `date`: growing in while its arrival lasts, at rest otherwise.
    func frame(at date: Date) -> MessageArrivalCurve.Frame {
        arrivedAt.map { curve.frame(elapsed: date.timeIntervalSince($0)) } ?? .resting
    }

    /// How much of the time line is still there at `date` while the next row takes it over: all of it as that row
    /// arrives, `nil` once it is gone. It is gone after the spring's own duration, when under a fiftieth of it is
    /// left (a third of a point); the rest of the settling would redraw the bubble every frame for nothing.
    func retiringTime(at date: Date) -> Double? {
        guard let timeRetiresAt else { return nil }
        let elapsed = date.timeIntervalSince(timeRetiresAt)
        guard elapsed < curve.duration else { return nil }
        return 1 - curve.frame(elapsed: elapsed).reveal
    }

    /// When the row is at rest, its arrival settled and the time it gives up gone; `nil` with nothing under way.
    var restsAt: Date? {
        let arrival = arrivedAt?.addingTimeInterval(curve.settlingDuration)
        let retirement = timeRetiresAt?.addingTimeInterval(curve.duration)
        return [arrival, retirement].compactMap { $0 }.max()
    }

    func isMoving(at date: Date) -> Bool {
        restsAt.map { date < $0 } ?? false
    }
}
