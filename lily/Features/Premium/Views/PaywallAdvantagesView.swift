import SwiftUI

/// What Premium adds, for a caller the app approached or who asked what the mark is: the mark and the name over
/// the advantages, a card each, and one button under them that leads to the plans. A short list stands in the
/// middle of the page; one that outgrows the page scrolls. Someone who asked to subscribe never sees it.
struct PaywallAdvantagesView: View {
    let viewModel: PaywallViewModel
    /// The height the list has to stand in, so a short one is centred in it.
    @State private var room: CGFloat = 0
    @Environment(\.motion) private var motion

    private typealias Copy = AppBranding.Premium

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: DesignTokens.Spacing.xl) {
                    header
                    VStack(spacing: DesignTokens.Spacing.md) {
                        ForEach(viewModel.advantages) { advantage in
                            StatementCard(symbol: advantage.symbol, title: advantage.title, message: advantage.body)
                        }
                    }
                    // `.contain` first, or the identifier is stamped on every card.
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier(AccessibilityIdentifiers.premiumAdvantages)
                }
                .padding(.horizontal, DesignTokens.Layout.detailMargin)
                .padding(.vertical, DesignTokens.Spacing.xl)
                .frame(maxWidth: .infinity, minHeight: room)
            }
            .onGeometryChange(for: CGFloat.self, of: \.size.height) { room = $0 }
            .scrollBounceBehavior(.basedOnSize)
            Button(Copy.seePlans) {
                withAnimation(motion.allowsMovement ? .smooth(duration: DesignTokens.Duration.normal) : nil) {
                    viewModel.proceed()
                }
            }
            .lilyProminentButton()
            .accessibilityIdentifier(AccessibilityIdentifiers.premiumContinue)
            .padding(.horizontal, DesignTokens.Layout.detailMargin)
            .padding(.vertical, DesignTokens.Spacing.md)
        }
    }

    /// The mark over the product's name; the offer made to a new account greets them first.
    private var header: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            if viewModel.offer == .welcome {
                Text(Copy.welcomeKicker)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            PremiumMark(size: DesignTokens.Layout.premiumLeadMark)
            Text(Copy.name)
                .font(LilyTheme.Fonts.sectionTitle)
                .tracking(DesignTokens.Typography.titleTracking)
        }
        .multilineTextAlignment(.center)
        .accessibilityElement(children: .combine)
    }
}
