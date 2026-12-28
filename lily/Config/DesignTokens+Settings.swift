import Foundation

/// The settings cards on Profile (the language and the currency), the dropdown of choices they open, and the glyphs of
/// the Settings screen's rows.
nonisolated extension DesignTokens.Symbols {
    /// The currency card: the price glyph.
    static let currency = DesignTokens.Symbols.price
    /// The up-and-down chevrons at a settings card's value, as a picker's button carries.
    static let menuChevron = "chevron.up.chevron.down"
    /// The current choice in a settings dropdown.
    static let chosen = "checkmark"
    /// The Settings link row on the profile root.
    static let settings = "gearshape"
    /// The Notifications row's mark on Settings.
    static let notifications = "bell.badge"
    /// The "Activity" row's mark on Profile.
    static let activity = "clock.arrow.circlepath"
    /// The privacy policy link on the Settings screen.
    static let privacy = "lock.shield"
    /// The terms link on the Settings screen.
    static let terms = "doc.text"
}

nonisolated extension DesignTokens.Layout {
    /// How far a settings card's one-line value may shrink before it would wrap ("Systemowa (EUR)" next to "Waluta").
    static let menuLabelMinimumScale: CGFloat = 0.8
    /// A settings dropdown shows at most this many whole rows before it scrolls (fourteen currencies would reach past
    /// the screen), so it ends on a row's edge rather than mid-glyph.
    static let dropdownRows = 6
    /// A settings dropdown is as wide as its card, up to this, so it lines up with the card on a phone and stays a list
    /// on an iPad's readable column.
    static let dropdownMaxWidth: CGFloat = 400
    /// What a settings dropdown that opens upward cannot have of the window's head: the status bar or a sheet's
    /// top edge, the gap the system keeps under it and the popover's arrow (87.5 pt measured in the profile sheet).
    static let dropdownHeadReserve: CGFloat = 96
    /// What one that opens downward cannot have over the window's own foot inset: the system's gap and the arrow.
    static let dropdownFootReserve: CGFloat = 32
}

nonisolated extension DesignTokens.Spacing {
    /// Sign out and Delete account stack flush at the settings list's end: each label already carries the 44 pt
    /// hit area, whose slack holds the pair visually apart while they read as one group.
    static let accountActions: CGFloat = 0
    /// Two text actions stacked as one group (the code step's Resend code over Back to sign in): flush, for the
    /// same reason.
    static let stackedTextActions: CGFloat = 0
    /// Regular layouts only: the iPad's fixed-height form sheet folds ~6 pt into the red Delete account label at
    /// rest, cutting it mid-glyph. This clearance above the group moves the label wholly below the fold (Sign out
    /// keeps ~12 pt above it), so the fold cuts blank hit-area slack and a scroll reveals the pair. Compact layouts
    /// take none and stay pixel-identical.
    static let accountActionsFoldClearance: CGFloat = 16
}
