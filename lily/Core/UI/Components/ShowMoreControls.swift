import SwiftUI

/// "Show more" and "Show less" under a folded section, at the rows' margin; both change the rows and themselves in
/// one frame (`withoutAnimation`), or the revealed rows land at once while the buttons drift after them. Nothing
/// at all under a section that is neither folded nor grown.
struct ShowMoreControls: View {
    let hasMore: Bool
    let canShowLess: Bool
    let moreIdentifier: String
    let lessIdentifier: String
    let onMore: () -> Void
    let onLess: () -> Void

    var body: some View {
        if hasMore || canShowLess {
            HStack(spacing: DesignTokens.Spacing.xl) {
                if hasMore {
                    Button(AppBranding.Activity.showMore) { withoutAnimation(onMore) }
                        .lilyTextButton()
                        .accessibilityIdentifier(moreIdentifier)
                }
                if canShowLess {
                    Button(AppBranding.Groups.showLess) { withoutAnimation(onLess) }
                        .lilyTextButton()
                        .accessibilityIdentifier(lessIdentifier)
                }
            }
            .padding(.horizontal, DesignTokens.Layout.screenMargin)
        }
    }
}
