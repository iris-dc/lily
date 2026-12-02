import Foundation

/// The interests page and its card on Profile.
nonisolated extension DesignTokens.Symbols {
    /// The "Interests" card's mark on Profile.
    static let interests = "heart"
}

nonisolated extension DesignTokens.Layout {
    /// How far above the page's pinned button the picker fades out.
    static let pinnedBarFadeHeight: CGFloat = 32
    /// The bubble the picker aims for at the default text size; the columns that fit decide the real diameter.
    static let interestBubbleDiameter: CGFloat = 80
    /// A sport's glyph over its name in a bubble, at the default text size.
    static let interestBubbleGlyphSize: CGFloat = 22
    /// The room between a bubble's rim and its name's line, where the circle is at its widest.
    static let interestBubbleLabelInset: CGFloat = 6
    /// Fewer columns than this and the honeycomb reads as a zigzag.
    static let interestBubbleMinimumColumns = 3
    /// How much a chosen bubble grows; small enough to stay inside the gap to its neighbours.
    static let interestBubbleSelectedScale: CGFloat = 1.04
    /// How far a long sport name may shrink to stay inside its bubble.
    static let interestBubbleLabelMinimumScale: CGFloat = 0.7
}
