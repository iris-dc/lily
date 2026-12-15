import Foundation

/// The section that says a filter is on (`ActiveFilterSection`).
nonisolated extension DesignTokens.Layout {
    /// A card's padding at the sides, so the section's words start where the words of the cards under it do.
    static let activeFilterSidePadding: CGFloat = DesignTokens.Spacing.lg
    /// Less above and under the words than a card keeps, so the section stays small over the first carousel.
    static let activeFilterVerticalPadding: CGFloat = DesignTokens.Spacing.md
    /// Between the words and Reset's capsule beside them: Reset's room, like the rest around the capsule.
    static let activeFilterResetGap: CGFloat = DesignTokens.Spacing.md
    /// The criteria wrap to this many lines before they are cut, where they stand beside Reset.
    static let activeFilterLines = 2
    /// Widest the section gets where it floats over a map: the map panel's own measure.
    static let activeFilterFloatingMaxWidth: CGFloat = mapPanelMaxWidth
}

nonisolated extension DesignTokens.Duration {
    /// The section's fade on Reset, before the filter is lifted and the screen closes over its place.
    static let activeFilterFade: TimeInterval = 0.15
}
