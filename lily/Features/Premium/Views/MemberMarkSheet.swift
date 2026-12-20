import SwiftUI

/// The small sheet behind another member's chip: who is a founding member, one line of why, and the way to the
/// offer. It is as tall as what it says, measured, so no empty glass hangs under the button. Closing it by the
/// button leads on; a swipe just closes it.
struct MemberMarkSheet: View {
    let name: String
    let onOpen: () -> Void
    /// The content's own height, once laid out; the estimate holds the first frame.
    @State private var height = DesignTokens.Layout.memberMarkSheetHeight

    private typealias Copy = AppBranding.Premium

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
            HStack(spacing: DesignTokens.Spacing.md) {
                PremiumMark()
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                    Text(Copy.isMember(name))
                        .font(LilyTheme.Fonts.cardTitle)
                    Text(Copy.membersKeepGrowing)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .combine)
            Button(Copy.seePremium, action: onOpen)
                .lilyProminentButton()
                .accessibilityIdentifier(AccessibilityIdentifiers.memberMarkOpen)
        }
        .padding(.horizontal, DesignTokens.Layout.detailMargin)
        .padding(.top, DesignTokens.Spacing.xxl)
        .padding(.bottom, DesignTokens.Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { height = $0 }
        // `.contain` first, or the identifier stamps every child and overrides theirs.
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.memberMarkSheet)
        .presentationDetents([.height(height)])
        .presentationDragIndicator(.visible)
    }
}
