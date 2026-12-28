import SwiftUI

/// The way into coaching as the card that stands first on Find. It speaks to someone who has not thought of
/// coaching here: a question, what a coach's page does for them in two sentences, the start of the flow and
/// "Not now", which puts the card away for the quiet row under the list. Everything on it is centred: the mark
/// beside the question, so the card stays low over the list it stands on, the words, then the buttons, which are
/// a card's (`CardButtonsRow`): side by side while they fit, one under the other at the largest type sizes.
struct CoachDoorCard: View {
    let onStart: () -> Void
    let onNotNow: () -> Void

    private typealias Copy = AppBranding.Coaches.Door

    var body: some View {
        GlassCard {
            VStack(spacing: DesignTokens.Spacing.md) {
                VStack(spacing: DesignTokens.Spacing.sm) {
                    // The accent stays on the mark, beside the ink.
                    Label {
                        Text(Copy.cardTitle)
                    } icon: {
                        Image(systemName: DesignTokens.Symbols.coaches)
                            .foregroundStyle(Color.lilyAccent)
                            .accessibilityHidden(true)
                    }
                    .font(LilyTheme.Fonts.cardTitle)
                    Text(Copy.cardMessage)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .multilineTextAlignment(.center)
                CardButtonsRow(alignment: .center) { buttons }
            }
            .frame(maxWidth: .infinity)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachDoorCard)
    }

    /// The start keeps the door's own identifier, the one the quiet row carries once the card is put away.
    @ViewBuilder private var buttons: some View {
        Button(Copy.start, action: onStart)
            .lilyCardButton(.primary)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachBecome)
        Button(Copy.notNow, action: onNotNow)
            .lilyCardButton()
            .accessibilityIdentifier(AccessibilityIdentifiers.coachDoorNotNow)
    }
}

#if DEBUG
#Preview {
    ContentScreen {
        CoachDoorCard(onStart: {}, onNotNow: {})
            .padding()
    }
}
#endif
