import SwiftUI

/// What Home says about Premium above its lists: thanks at a milestone, or that a subscription ran out. A glass
/// card with the mark, two short lines and two buttons: one opens the offer, "Not now" closes the card for good.
struct PremiumHomeCardView: View {
    let card: PremiumHomeCard
    let onOpen: () -> Void
    let onClose: () -> Void

    private typealias Copy = AppBranding.Premium

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                HStack(alignment: .top, spacing: DesignTokens.Spacing.md) {
                    PremiumMark()
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                        Text(title)
                            .font(LilyTheme.Fonts.itemTitle)
                        Text(message)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
                CardButtonsRow {
                    Button(openTitle, action: onOpen)
                        .lilyCardButton(.primary)
                        .accessibilityIdentifier(AccessibilityIdentifiers.homePremiumOpen)
                    Button(Copy.notNow, action: onClose)
                        .lilyCardButton()
                        .accessibilityIdentifier(AccessibilityIdentifiers.homePremiumClose)
                }
            }
        }
        // `.contain` first, or the identifier stamps every child and overrides theirs.
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.homePremiumCard)
        .padding(.horizontal, DesignTokens.Layout.screenMargin)
        .readableColumn()
    }

    private var title: String {
        switch card {
        case .milestone(let games): Copy.milestoneTitle(games)
        case .lapsed(let trial): trial ? Copy.trialEndedTitle : Copy.premiumEndedTitle
        }
    }

    private var message: String {
        switch card {
        case .milestone: Copy.milestoneBody
        case .lapsed: Copy.lapsedBody
        }
    }

    private var openTitle: String {
        switch card {
        case .milestone: Copy.seePremium
        case .lapsed: Copy.seePlans
        }
    }
}
