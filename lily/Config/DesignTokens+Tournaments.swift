import Foundation

nonisolated extension DesignTokens.Symbols {
    /// A tournament: its room on Chats, its carousel, the "+" menu item.
    static let tournament = "trophy"
    /// The winner's line on a completed tournament's detail.
    static let winner = "trophy.fill"
    static let bracket = "rectangle.split.3x1"
    static let standings = "list.number"
    /// A team entry on the Players segment; an individual entry draws the person's avatar instead.
    static let team = "person.2.fill"
    static let captain = "flag.fill"
    static let registrationCloses = "hourglass"
    /// A disputed match, on its cell and on the chat's row; the match sheet's walkover menu; a scheduled match's time.
    static let disputed = "exclamationmark.triangle.fill"
    static let walkover = "person.fill.xmark"
    static let scheduled = "calendar.badge.clock"
    /// The organiser's list of the players they took out of the chat, and the way back they give one of them.
    static let chatRemovals = "person.crop.circle.badge.xmark"
    static let letBack = "arrow.uturn.backward"
}

nonisolated extension DesignTokens.Layout {
    /// A tile in the Explore tournaments carousel: the group tile's width, one row.
    static let tournamentTileWidth: CGFloat = groupTileWidth
    /// Two lines beside the mark; the group tile grew a third for its place.
    static let tournamentTileHeight: CGFloat = 64
    /// One round of a bracket (`BracketView`), one match cell in it, and the gaps between columns and cells; a later
    /// round's cell is centred on the two cells that feed it (`BracketLayout.slotHeight`).
    static let bracketColumnWidth: CGFloat = 220
    static let matchCellHeight: CGFloat = 72
    static let bracketColumnSpacing: CGFloat = DesignTokens.Spacing.lg
    static let bracketCellSpacing: CGFloat = DesignTokens.Spacing.md
    /// The two score fields of the match sheet.
    static let scoreFieldWidth: CGFloat = 88
    /// The number columns of the standings table; the name takes the rest.
    static let standingsRankWidth: CGFloat = 22
    static let standingsStatWidth: CGFloat = 22
    static let standingsDifferenceWidth: CGFloat = 36
    static let standingsPointsWidth: CGFloat = 32
    /// The Your team card's stand-in while a previewed detail loads: its name, count and first member's lines.
    static let teamCardPlaceholderHeight: CGFloat = 112
}

nonisolated extension DesignTokens.Opacity {
    /// The side that lost a decided match, faded against the winner in ink.
    static let matchLoser: Double = 0.45
    /// The accent wash behind the caller's row of the standings, and the accent border of the caller's own match.
    static let standingsHighlight: Double = 0.14
    static let ownMatchStroke: Double = 0.6
}
