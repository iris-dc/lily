import CoreGraphics

/// The subscriber's mark and the offer's pages.
nonisolated extension DesignTokens.Symbols {
    /// The subscriber's mark: a four-pointed spark, the app's name in a glyph.
    static let premium = "sparkle"
    /// The marks of what Premium adds, beside the spark and filled like it: what is new, and what a subscription
    /// keeps going.
    static let premiumNew = "gift.fill"
    static let premiumSupport = "leaf.fill"
}

nonisolated extension DesignTokens.Opacity {
    /// The second line and the chevron of the offer's card on Profile, white over the mark's fill.
    static let premiumCardNote: Double = 0.85
}

nonisolated extension DesignTokens.Layout {
    /// The mark at the head of the welcome.
    static let premiumHeroMark: CGFloat = 132
    /// The mark over the list of what Premium adds, which leaves the page to the list.
    static let premiumLeadMark: CGFloat = 96
    /// The mark in a card and in the sheet behind another member's chip.
    static let premiumCardMark: CGFloat = 44
    /// The ring a member's avatar wears, and its distance from the avatar.
    static let premiumRingWidth: CGFloat = 2
    static let premiumRingGap: CGFloat = 4
    /// The glyph's share of its mark.
    static let premiumGlyphScale: CGFloat = 0.42
    /// The height the sheet behind a member's chip opens at, until its content has been measured.
    static let memberMarkSheetHeight: CGFloat = 180
    /// How far a member's chip that is a button takes taps above and below itself: a chip is lower than a finger.
    static let premiumChipTapRoom: CGFloat = 9
}
