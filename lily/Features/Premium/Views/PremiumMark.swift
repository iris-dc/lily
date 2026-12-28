import SwiftUI

/// The subscriber's mark: a white spark on the app's maroon-to-accent fill, the fill every mark of the app
/// wears. `size` is its diameter.
struct PremiumMark: View {
    var size: CGFloat = DesignTokens.Layout.premiumCardMark

    var body: some View {
        Image(systemName: DesignTokens.Symbols.premium)
            .font(.system(size: size * DesignTokens.Layout.premiumGlyphScale, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .sportFill(in: .circle)
            .accessibilityHidden(true)
    }
}

/// The chip under a member's name: the spark in the accent, a mark, beside the word in ink.
struct PremiumChip: View {
    var body: some View {
        Label {
            Text(AppBranding.Premium.member)
        } icon: {
            Image(systemName: DesignTokens.Symbols.premium)
                .foregroundStyle(Color.lilyAccent)
        }
        .lilyChip()
        // One element: on a label the identifier would be stamped on the glyph and the word alike.
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(AccessibilityIdentifiers.premiumMemberChip)
    }
}

extension View {
    /// The accent ring a member's avatar wears, a step outside the avatar; nothing for anyone else.
    @ViewBuilder
    func premiumRing(_ isMember: Bool) -> some View {
        if isMember {
            padding(DesignTokens.Layout.premiumRingGap + DesignTokens.Layout.premiumRingWidth)
                .overlay {
                    Circle().strokeBorder(Color.lilyAccent, lineWidth: DesignTokens.Layout.premiumRingWidth)
                }
        } else {
            self
        }
    }
}

#if DEBUG
#Preview {
    ContentScreen {
        VStack(spacing: DesignTokens.Spacing.xl) {
            PremiumMark(size: DesignTokens.Layout.premiumHeroMark)
            AvatarCircle(initials: "MH").premiumRing(true)
            PremiumChip()
        }
    }
}
#endif
