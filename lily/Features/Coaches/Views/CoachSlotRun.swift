import SwiftUI

/// Where a half hour stands in the booking it belongs to on the coach's own grid, so a session of several half
/// hours is drawn as one block: its first cell draws the whole block down over the cells after it, and those draw
/// nothing of their own.
nonisolated enum CoachSlotRun: Hashable, Sendable {
    /// The booking's first half hour, drawing a block `span` half hours tall.
    case first(span: Int)
    /// A later half hour: the first one's block already covers it.
    case rest

    /// The half hour that begins at `start`, in a booking from `first` to `end` on a grid of `step` minutes; a
    /// session that ends inside a half hour takes it whole, as its hold does.
    init(start: Date, from first: Date, to end: Date, step: Int = AppConfig.Coaches.slotStepMinutes) {
        guard start <= first else {
            self = .rest
            return
        }
        let halfHours = end.timeIntervalSince(first) / (TimeInterval(step) * .minute)
        self = .first(span: max(1, Int(halfHours.rounded(.up))))
    }

    /// How tall the block stands in a cell of `cellHeight`: its cells and the gaps between them.
    func blockHeight(cellHeight: CGFloat) -> CGFloat {
        guard case .first(let span) = self else { return 0 }
        return cellHeight * CGFloat(span) + DesignTokens.Layout.slotGap * CGFloat(span - 1)
    }
}

/// A booking's block on the coach's own grid, drawn from its first cell: the ground the caller gives it at the
/// block's whole height, the client's initials in its middle. A later cell of the booking draws nothing.
struct CoachSlotBlock<Ground: View>: View {
    let run: CoachSlotRun
    let label: String
    let labelColor: Color
    @ViewBuilder let ground: (RoundedRectangle) -> Ground

    var body: some View {
        GeometryReader { proxy in
            if case .first = run {
                ground(.rect(cornerRadius: DesignTokens.Layout.slotCornerRadius))
                    .overlay {
                        Text(label)
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(labelColor)
                            .lineLimit(1)
                            .minimumScaleFactor(DesignTokens.Layout.slotLabelMinimumScale)
                            .padding(.horizontal, DesignTokens.Layout.slotLabelInset)
                    }
                    .frame(width: proxy.size.width, height: run.blockHeight(cellHeight: proxy.size.height))
            }
        }
        // The whole cell takes the touch, also where the block is another cell's.
        .contentShape(.rect)
    }
}
