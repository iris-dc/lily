import SwiftUI

/// What a purchase ends on: the mark, the welcome, and the member's number once the backend gave one. "See my
/// profile" leads to where the mark now shows; "Done" closes.
struct PaywallWelcomeView: View {
    let memberNumber: String?
    let onSeeProfile: () -> Void
    let onDone: () -> Void

    private typealias Copy = AppBranding.Premium

    var body: some View {
        // Whole on the page while it fits, scrolling at the type sizes where it does not.
        ViewThatFits(in: .vertical) {
            page
            ScrollView { page }
        }
    }

    private var page: some View {
        VStack(spacing: DesignTokens.Spacing.xl) {
            Spacer(minLength: 0)
            PremiumMark(size: DesignTokens.Layout.premiumHeroMark)
            VStack(spacing: DesignTokens.Spacing.sm) {
                Text(Copy.welcomeTitle)
                    .font(LilyTheme.Fonts.sectionTitle)
                    .tracking(DesignTokens.Typography.titleTracking)
                if let memberNumber {
                    Text(Copy.memberNumber(memberNumber))
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
            }
            .multilineTextAlignment(.center)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(AccessibilityIdentifiers.premiumWelcome)
            Spacer(minLength: 0)
            VStack(spacing: DesignTokens.Spacing.md) {
                Button(Copy.seeProfile, action: onSeeProfile)
                    .lilyProminentButton()
                    .accessibilityIdentifier(AccessibilityIdentifiers.premiumSeeProfile)
                Button(Copy.done, action: onDone)
                    .lilyTextButton()
                    .accessibilityIdentifier(AccessibilityIdentifiers.premiumDone)
            }
        }
        .padding(.horizontal, DesignTokens.Layout.detailMargin)
        .padding(.bottom, DesignTokens.Spacing.md)
    }
}

#if DEBUG
#Preview {
    ContentScreen {
        PaywallWelcomeView(memberNumber: "0042", onSeeProfile: {}, onDone: {})
    }
}
#endif
