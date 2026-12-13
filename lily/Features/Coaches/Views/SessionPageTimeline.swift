import SwiftUI

/// "Where it stands": what has happened to the booking, each step with its moment, and what is still to come,
/// drawn quietly. The accent is on the mark of a step that is done, never on its words. A finished session the
/// person who booked may still review ends on the way to rate it.
struct SessionPageTimeline: View {
    let booking: Booking
    let steps: [SessionStep]
    let role: BookingRole
    let moment: Date
    let onRate: () -> Void

    private typealias Copy = AppBranding.Coaches.SessionPage

    var body: some View {
        let format = SessionTimeFormat()
        DetailSection(title: Copy.standing) {
            GlassCard {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                    ForEach(steps) { step in
                        if step.kind == .review {
                            rate
                        } else {
                            line(step, format)
                        }
                    }
                }
                .labelStyle(.iconColumn)
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.sessionPageTimeline)
        }
    }

    private func line(_ step: SessionStep, _ format: SessionTimeFormat) -> some View {
        Label {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                Text(step.title(for: booking, role: role))
                    .font(.subheadline)
                    .foregroundStyle(step.isDone ? AnyShapeStyle(Color.lilyInk) : AnyShapeStyle(.secondary))
                if let date = step.date {
                    Text(format.moment(date, relativeTo: moment))
                        .font(LilyTheme.Fonts.caption)
                        .foregroundStyle(.secondary)
                }
            }
        } icon: {
            Image(systemName: step.isDone ? DesignTokens.Symbols.stepDone : DesignTokens.Symbols.stepAhead)
                .font(.caption2)
                .foregroundStyle(step.isDone ? AnyShapeStyle(Color.lilyAccent) : AnyShapeStyle(.secondary))
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(AccessibilityIdentifiers.sessionPageStep(step.kind))
    }

    /// The review of the session, on the shell's one review sheet.
    private var rate: some View {
        Button(action: onRate) {
            Label(Copy.rate, systemImage: DesignTokens.Symbols.starEmpty)
        }
        .labelStyle(.titleAndIcon)
        .lilyGlassButton(sizing: .fitted, controlSize: .regular, labelColor: .lilyInk)
        .accessibilityIdentifier(AccessibilityIdentifiers.sessionPageRate)
    }
}
