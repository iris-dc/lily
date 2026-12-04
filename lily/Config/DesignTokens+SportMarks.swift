import Foundation

/// The sport marks (a white glyph on the maroon-to-accent fill).
nonisolated extension DesignTokens.Layout {
    /// The glyph's share of a sport mark's diameter.
    static let sportGlyphFraction: CGFloat = 0.46
    /// The soft accent glow under a sport mark, so the fill lifts off the glass around it.
    static let sportMarkGlowRadius: CGFloat = 4
    /// The hairline highlight around a sport mark's fill.
    static let sportMarkRimWidth: CGFloat = 0.5
    /// The small sport mark inside an `EventTypeChip`, scaled with the chip's text; no taller than the caption's line,
    /// so the chip stays the height of the price chip beside it.
    static let chipMarkSize: CGFloat = 16
}

nonisolated extension DesignTokens.Opacity {
    /// The glow under a sport mark.
    static let sportMarkGlow: Double = 0.45
    /// The hairline highlight around a sport mark's fill.
    static let sportMarkRim: Double = 0.18
    /// How strongly maroon tints an `EventTypeChip`'s glass.
    static let sportGlassTint: Double = 0.55
}
