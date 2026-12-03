import SwiftUI

extension View {
    /// Caption-sized capsule of the app's glass, or of a tinted one. `EventTypeChip` (a badge) and the price chip on cards share these metrics so they line
    /// up in one row.
    func lilyChip(_ glass: Glass = LilyTheme.glass) -> some View {
        font(LilyTheme.Fonts.caption)
            .padding(.horizontal, DesignTokens.Spacing.md)
            .padding(.vertical, DesignTokens.Layout.chipVerticalPadding)
            .glassEffect(glass, in: .capsule)
    }

    /// The chip a size up, for a screen that is all chips (the interests picker at the accessibility text sizes).
    func lilyLargeChip(_ glass: Glass) -> some View {
        font(.system(.subheadline, weight: .medium))
            .padding(.horizontal, DesignTokens.Layout.largeChipHorizontalPadding)
            .padding(.vertical, DesignTokens.Layout.largeChipVerticalPadding)
            .glassEffect(glass, in: .capsule)
    }

    /// Gives a text-only button a finger-sized hit area without changing how it looks.
    func tappableLabel(minHeight: CGFloat = DesignTokens.Layout.controlHeight) -> some View {
        frame(minHeight: minHeight)
            .contentShape(.rect)
    }
}
