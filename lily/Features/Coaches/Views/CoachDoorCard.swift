import SwiftUI

/// The way into coaching as the card that stands first on Find: the coaches mark, what coaching on iskra is in a
/// line, the start of the flow and "Not now", which puts the card away for the quiet row under the list. The two
/// buttons stand side by side while they fit, one under the other at the largest type sizes.
struct CoachDoorCard: View {
    let onStart: () -> Void
    let onNotNow: () -> Void

    private typealias Copy = AppBranding.Coaches.Door

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                HStack(alignment: .top, spacing: DesignTokens.Spacing.md) {
                    // The accent stays on the mark, beside the ink.
                    Image(systemName: DesignTokens.Symbols.coaches)
                        .font(.title)
                        .foregroundStyle(Color.lilyAccent)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                        Text(Copy.title)
                            .font(LilyTheme.Fonts.cardTitle)
                        Text(Copy.message)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: DesignTokens.Spacing.sm) { buttons }
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) { buttons }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachDoorCard)
    }

    /// The start keeps the door's own identifier, the one the quiet row carries once the card is put away.
    @ViewBuilder private var buttons: some View {
        Button(Copy.start, action: onStart)
            .lilyProminentButton(sizing: .fitted, controlSize: .regular)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachBecome)
        Button(Copy.notNow, action: onNotNow)
            .lilyGlassButton(sizing: .fitted, controlSize: .regular, labelColor: .lilyInk)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachDoorNotNow)
    }
}

#Preview {
    ContentScreen {
        CoachDoorCard(onStart: {}, onNotNow: {})
            .padding()
    }
}
