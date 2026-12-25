import Foundation

nonisolated extension DesignTokens.Layout {
    /// The padding around the columns of the sign-in sheet's pages. One token, because the sheet's fitted height
    /// counts the email form's padding at the foot as room the half sheet may cut (`SignInFormFit`).
    static let signInColumnPadding: CGFloat = DesignTokens.Spacing.xl
    /// How far under the words' middle the tap room of the action on the password's rule line is centred: the
    /// line stands `Spacing.md` under the field and `Spacing.xl` over the submit, and the room is centred in that
    /// band, clear of both.
    static let signInRuleActionRoomOffset: CGFloat = (DesignTokens.Spacing.xl - DesignTokens.Spacing.md) / 2
    /// How far the password's rule may step down beside the step's action before the action takes a line of its
    /// own, at the type sizes below the accessibility ones: to this share of its size, and never under this many
    /// points, the smallest any text style is set at.
    static let signInRuleMinimumScale: CGFloat = 0.7
    static let signInRuleMinimumPointSize: CGFloat = 11
    /// The band at a sheet's top edge that its grabber stands in, kept clear of scrolled rows, and how far under
    /// it they fade out. Together they are where a sheet's form begins at rest.
    static let sheetGrabberRoom: CGFloat = DesignTokens.Spacing.lg
    static let sheetTopFadeHeight: CGFloat = DesignTokens.Spacing.xl
    /// A regular width at least this wide is `LayoutMode.wide`: room for Explore's content column and a map side by side.
    static let wideMinWidth: CGFloat = 1000
    /// Widest a column of reading text and controls gets on a wide screen; narrower screens are unaffected.
    static let readableWidth: CGFloat = 720
    /// Bounds of one card in an adaptive grid on a regular width; compact widths keep a single column.
    static let cardMinWidth: CGFloat = 340
    static let cardMaxWidth: CGFloat = 520
    /// Narrowest a group tile gets in the regular-width grid that replaces the carousel.
    static let tileMinWidth: CGFloat = 250
    /// Tiles the regular-width group grid shows before "See all".
    static let regularTileCount = 8
    /// Chips the edit form's compact type picker shows before "See all": the head of `EventType.known`.
    static let collapsedTypeChipCount = 3
    /// Share of a wide Explore the content column takes; the map pane takes the rest.
    static let exploreContentFraction: CGFloat = 0.55
    /// Widest the intro's framed miniature gets beside its caption on a regular width.
    static let introScreenWideWidth: CGFloat = 360
    /// Widest the landing's two capsules get on a regular width.
    static let landingButtonMaxWidth: CGFloat = 440
    /// Widest an intro slide's composition (the miniature beside its caption) gets on a regular width.
    static let introCompositionMaxWidth: CGFloat = 960
    /// Tallest the wide miniature gets relative to its width: a phone's proportions, not the whole page's height.
    static let introScreenWideAspect: CGFloat = 2.1
    /// How far a headline line may shrink to stay on one line (the SE's 375 pt needs it).
    static let headlineMinimumScale: CGFloat = 0.8
}

nonisolated extension DesignTokens.Opacity {
    /// A card or bubble dimmed under the finger (`PressFeedbackButtonStyle`).
    static let pressedCard = 0.7

    /// The accent wash behind the conversation row a split view's detail shows.
    static let selectedRow: Double = 0.18
    /// A text-only button's label while pressed (`lilyTextButton`), in place of the system style's dim.
    static let pressedTextButton: Double = 0.6
}

nonisolated extension DesignTokens.Layout {
    /// The conversation list column of the Chats split view: a row's avatar, two lines of text and the dot fit at the
    /// minimum; the maximum keeps the room the wider column on an iPad in portrait.
    static let chatsSidebarMinWidth: CGFloat = 300
    static let chatsSidebarIdealWidth: CGFloat = 360
    static let chatsSidebarMaxWidth: CGFloat = 420
}
