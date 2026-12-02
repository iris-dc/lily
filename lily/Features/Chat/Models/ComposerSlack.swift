import Foundation

/// The room the bottom gave back under a row that is still growing in. Sending a message of several lines takes its
/// lines out of the composer in one frame, and a scroll view cannot rest past the end of its content: every row
/// dropped by those lines before the new row had grown into them, then rose again. Kept as content under the rows
/// instead, the room goes on the arriving row's clock, so the rows only ever move up. Pure, so the clock is tested
/// without a view.
nonisolated struct ComposerSlack: Equatable, Sendable {
    /// How far the bottom fell.
    let height: CGFloat
    /// When it fell.
    let since: Date
    /// When the row growing in arrived: the room goes as that row comes.
    let rowArrivedAt: Date
    let curve: MessageArrivalCurve

    /// What is left of the room at `date`: all of it when it opened, none once the row is in. Measured against how far
    /// the row had come when the room opened, so it starts whole a frame or two into the arrival.
    func height(at date: Date) -> CGFloat {
        let opened = curve.frame(elapsed: since.timeIntervalSince(rowArrivedAt)).reveal
        guard opened < 1 else { return 0 }
        let reveal = curve.frame(elapsed: date.timeIntervalSince(rowArrivedAt)).reveal
        return height * CGFloat(min(max((1 - reveal) / (1 - opened), 0), 1))
    }

    /// When nothing is left: the row has settled.
    var endsAt: Date { rowArrivedAt.addingTimeInterval(curve.settlingDuration) }

    /// The room after the bottom fell by `fall` more at `date` under a later row: what was left then and the new
    /// fall, on that row's clock, since a send gives back once and a second fall is the next send's.
    func widened(by fall: CGFloat, at date: Date, underRowArrivedAt later: Date) -> ComposerSlack {
        ComposerSlack(height: height(at: date) + fall, since: date, rowArrivedAt: later, curve: curve)
    }
}
