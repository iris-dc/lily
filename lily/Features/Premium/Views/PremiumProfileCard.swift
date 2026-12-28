import SwiftUI

/// Premium's card on Profile, under the name, laid out like the cards below it so their words share an edge. For
/// someone who is no member it is the door to the offer, drawn on the mark's own fill so it is the one coloured
/// card of the sheet; for a member it is glass like its neighbours and leads to the store's page, where the
/// subscription is changed or cancelled.
struct PremiumProfileCard: View {
    let isMember: Bool
    let action: () -> Void

    private typealias Copy = AppBranding.Premium

    var body: some View {
        Button(action: action) {
            HStack(spacing: DesignTokens.Spacing.md) {
                Label {
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                        Text(Copy.name)
                        Text(isMember ? Copy.manage : Copy.seePlans)
                            .font(.subheadline)
                            .foregroundStyle(quiet)
                    }
                } icon: {
                    Image(systemName: DesignTokens.Symbols.premium)
                        .foregroundStyle(isMember ? Color.lilyAccent : Color.white)
                }
                Spacer()
                Image(systemName: DesignTokens.Symbols.chevron)
                    .font(.subheadline)
                    .foregroundStyle(quiet)
            }
            .foregroundStyle(isMember ? Color.lilyInk : Color.white)
            .padding(DesignTokens.Layout.cardInset)
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(Surface(isMember: isMember))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .lilyHoverable()
        .accessibilityIdentifier(AccessibilityIdentifiers.profilePremium)
    }

    /// The second line's and the chevron's ink: secondary on glass, a softened white on the fill.
    private var quiet: AnyShapeStyle {
        isMember ? AnyShapeStyle(.secondary) : AnyShapeStyle(.white.opacity(DesignTokens.Opacity.premiumCardNote))
    }

    /// Glass like its neighbours for a member; the mark's fill for the offer.
    private struct Surface: ViewModifier {
        let isMember: Bool

        func body(content: Content) -> some View {
            let shape = RoundedRectangle(cornerRadius: DesignTokens.Radius.card)
            if isMember {
                content.lilyGlass(in: shape)
            } else {
                content.sportFill(in: shape)
            }
        }
    }
}

#if DEBUG
#Preview {
    ContentScreen {
        VStack(spacing: DesignTokens.Spacing.xl) {
            PremiumProfileCard(isMember: false) {}
            PremiumProfileCard(isMember: true) {}
        }
        .padding(DesignTokens.Layout.screenMargin)
    }
}
#endif
