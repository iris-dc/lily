import SwiftUI

/// Which of the coach's offers a session is asked for: the chosen one as a row (its name over its length and price)
/// that opens a menu of all of them. A coach with a single offer has nothing to choose, so it shows as a plain line.
struct CoachOfferControl: View {
    let offers: [CoachOffer]
    let selected: CoachOffer
    /// Told the id of the offer picked in the menu.
    let onChoose: (String) -> Void

    var body: some View {
        if offers.count > 1 {
            Menu {
                ForEach(offers) { offer in
                    // A name over its terms, ticked when chosen: one line would be cut by the menu's width.
                    Toggle(isOn: isChosen(offer)) {
                        Text(offer.name)
                        Text(offer.termsText)
                    }
                    .accessibilityIdentifier(AccessibilityIdentifiers.coachScheduleOffer(offer.id))
                }
            } label: {
                GlassCard {
                    HStack(spacing: DesignTokens.Spacing.md) {
                        terms
                        Spacer(minLength: DesignTokens.Spacing.sm)
                        Image(systemName: DesignTokens.Symbols.chevronDown)
                            .font(LilyTheme.Fonts.caption)
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachScheduleOffer)
        } else {
            terms
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier(AccessibilityIdentifiers.coachScheduleOffer)
        }
    }

    /// Ticking an offer chooses it; the chosen one cannot be unticked.
    private func isChosen(_ offer: CoachOffer) -> Binding<Bool> {
        Binding(get: { offer.id == selected.id },
                set: { isOn in
                    if isOn { onChoose(offer.id) }
                })
    }

    private var terms: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            Text(selected.name)
                .font(LilyTheme.Fonts.itemTitle)
                .foregroundStyle(Color.lilyInk)
            // The length and the price on one line while it fits; under each other otherwise, so a line never
            // begins with the dot that joins them.
            ViewThatFits(in: .horizontal) {
                Text(selected.termsText)
                    .lineLimit(1)
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                    Text(selected.lengthText)
                    Text(selected.priceText)
                }
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.leading)
    }
}

#if DEBUG
#Preview {
    let lesson = CoachOffer(id: "a", name: "Private lesson", minutes: 60, price: nil)
    let extended = CoachOffer(id: "b", name: "Extended session", minutes: 90, price: nil)
    return ContentScreen {
        VStack(spacing: DesignTokens.Spacing.lg) {
            CoachOfferControl(offers: [lesson, extended], selected: lesson, onChoose: { _ in })
            CoachOfferControl(offers: [lesson], selected: lesson, onChoose: { _ in })
        }
        .padding()
    }
}
#endif
