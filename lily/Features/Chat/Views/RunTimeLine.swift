import SwiftUI

/// The time under the last bubble of a run, stored or unsent. A bubble that ran on into the row arriving after it gives
/// the line up on that row's clock, its room and its strength together, so the rows above never step down as the new
/// row comes in; the arriving bubble covers what is left of it.
struct RunTimeLine: View {
    let date: Date
    let isLastInRun: Bool
    /// How much of the line is still there (1 to 0) while the row arriving after this one takes the run over; `nil`
    /// when nothing is leaving.
    let retiringTime: Double?
    let side: Alignment

    var body: some View {
        if isLastInRun {
            time
        } else if let retiringTime, retiringTime > 0 {
            RowReveal(fraction: retiringTime) {
                time.frame(maxWidth: .infinity, alignment: side)
            }
            // Faster than its room goes, so little of it is left where the arriving bubble crosses it.
            .opacity(retiringTime * retiringTime)
        }
    }

    private var time: some View {
        MessageTimestamp(date: date)
            .padding(.top, DesignTokens.Spacing.xs)
    }
}
