import CoreGraphics

/// The member's mark and the offer's pages.
nonisolated extension DesignTokens.Symbols {
    /// The founding member's mark: a four-pointed spark, the app's name in a glyph.
    static let premium = "sparkle"
}

nonisolated extension DesignTokens.Opacity {
    /// The story's dots other than the page in view.
    static let premiumDotRest: Double = 0.3
    /// The second line and the chevron of the offer's card on Profile, white over the mark's fill.
    static let premiumCardNote: Double = 0.85
}

nonisolated extension DesignTokens.Layout {
    /// The mark at the head of the offer's story and of the welcome.
    static let premiumHeroMark: CGFloat = 132
    /// The mark in a card and in the sheet behind another member's chip.
    static let premiumCardMark: CGFloat = 44
    /// The ring a member's avatar wears, and its distance from the avatar.
    static let premiumRingWidth: CGFloat = 2
    static let premiumRingGap: CGFloat = 4
    /// The glyph's share of its mark.
    static let premiumGlyphScale: CGFloat = 0.42
    /// The dots under the story: a dot, and the long one of the page in view.
    static let premiumDot: CGFloat = 7
    static let premiumDotCurrent: CGFloat = 20
    /// The height the sheet behind a member's chip opens at, until its content has been measured.
    static let memberMarkSheetHeight: CGFloat = 180
    /// How far a member's chip that is a button takes taps above and below itself: a chip is lower than a finger.
    static let premiumChipTapRoom: CGFloat = 9
}
