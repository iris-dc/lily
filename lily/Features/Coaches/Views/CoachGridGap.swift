import SwiftUI

/// The mark of the hours a grid leaves out between two rows: a dashed line across the columns that names them
/// ("13:30 – 16:00"), so a jump in the times at the rows' edge is seen and read. On the coach's own grid it is a
/// button that draws those hours as rows.
struct CoachGridGap: View {
    let range: ClosedRange<ClockTime>
    let format: SessionTimeFormat
    let stepMinutes: Int
    let axisWidth: CGFloat
    /// `nil` on the booking page, where nothing is to be opened.
    let onExpand: (() -> Void)?

    /// The hours left out, from the first skipped time to the end of the last: "06:00 – 16:00".
    private var hours: String {
        format.hours(from: range.lowerBound, to: range.upperBound.adding(minutes: stepMinutes))
    }

    var body: some View {
        if let onExpand {
            Button(action: onExpand) { mark(expands: true) }
                .buttonStyle(.plain)
                .accessibilityLabel(AppBranding.Coaches.Hours.showHours(hours))
                .accessibilityIdentifier(AccessibilityIdentifiers.coachHoursGap(range.lowerBound))
        } else {
            mark(expands: false)
                .accessibilityHidden(true)
        }
    }

    private func mark(expands: Bool) -> some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            Image(systemName: DesignTokens.Symbols.gridGap)
                .frame(width: axisWidth, alignment: .leading)
            line
            HStack(spacing: DesignTokens.Spacing.xs) {
                if expands { Image(systemName: DesignTokens.Symbols.expandRows) }
                Text(hours)
                    .monospacedDigit()
            }
            .lineLimit(1)
            .fixedSize()
            line
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
        .frame(minHeight: expands ? DesignTokens.Layout.controlHeight : DesignTokens.Layout.slotGapMark)
        .contentShape(.rect)
    }

    private var line: some View {
        Line()
            .stroke(Color.lilyInk.opacity(DesignTokens.Opacity.slotGapLine),
                    style: StrokeStyle(lineWidth: DesignTokens.Layout.slotGapLine, dash: DesignTokens.Layout.slotGapDash))
            .frame(height: DesignTokens.Layout.slotGapLine)
            .frame(maxWidth: .infinity)
    }

    private struct Line: Shape {
        func path(in rect: CGRect) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: rect.minX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            return path
        }
    }
}
