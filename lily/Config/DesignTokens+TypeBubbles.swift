import Foundation

/// The type bubbles: a sport's glyph over its name on a glass circle, the one look of every type picker.
nonisolated extension DesignTokens.Symbols {
    /// The "any" bubble of a choice that may be left open (a group's type, a filter's).
    static let anyType = "asterisk"
}

nonisolated extension DesignTokens.Layout {
    /// The bubble a picker aims for on a screen that is all bubbles, at the default text size; the columns that fit
    /// decide the real diameter.
    static let typeBubbleDiameter: CGFloat = 80
    /// The smaller aim inside a form's row or a panel, so that the narrower column still holds four across on a phone.
    static let typeBubbleFormDiameter: CGFloat = 66
    /// A sport's glyph over its name in a bubble, at the default text size.
    static let typeBubbleGlyphSize: CGFloat = 22
    /// The room between a bubble's rim and its name's line, where the circle is at its widest.
    static let typeBubbleLabelInset: CGFloat = 6
    /// Fewer columns than this and the honeycomb reads as a zigzag.
    static let typeBubbleMinimumColumns = 3
    /// How much a chosen bubble grows; small enough to stay inside the gap to its neighbours.
    static let typeBubbleSelectedScale: CGFloat = 1.04
    /// How far a long sport name may shrink to stay inside its bubble: enough for the longest one-word name of
    /// any language in the smallest bubble a phone draws (four across the narrowest form row), with a step to
    /// spare, since a text is shrunk in steps.
    static let typeBubbleLabelMinimumScale: CGFloat = 0.6
    /// The most a form's bubbles stand across on a phone, in a card's row or on a page of fields.
    static let typeBubbleFormColumns = 4
    /// The hairline round a bubble that stands on glass, where it draws its own surface.
    static let typeBubbleRimWidth: CGFloat = 1
    /// A line of a caption-sized chip's title and of the larger chip's, at the default text size: the room a
    /// chip's glyph takes in its height, so a tall glyph makes no chip taller than its neighbours.
    static let chipGlyphLine: CGFloat = 16
    static let largeChipGlyphLine: CGFloat = 18
    /// Where a dropdown panel's top stands under the top of the toolbar button it drops from, as the system lays
    /// it, and the gap it keeps over the screen's foot.
    static let filterPanelDrop: CGFloat = 6
    static let filterPanelFootGap: CGFloat = DesignTokens.Spacing.sm
}

nonisolated extension DesignTokens.Opacity {
    /// A bubble on a glass panel, where glass of its own would be lost: the dark of the well a form's bubble
    /// reads as, and the light of its rim.
    static let typeBubbleWell: Double = 0.16
    static let typeBubbleRim: Double = 0.1
}
