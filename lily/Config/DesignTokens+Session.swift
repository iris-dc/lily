import SwiftUI

nonisolated extension DesignTokens.Symbols {
    /// A line of a session's "Where it stands": one that has happened, one still ahead.
    static let stepDone = "circle.fill"
    static let stepAhead = "circle"
}

nonisolated extension DesignTokens.Layout {
    /// How many actions of a session's page stand side by side.
    static let sessionActionsPerRow = 2
    /// The accent hairline round the card of the next session.
    static let nextSessionRim: CGFloat = 1
}

nonisolated extension DesignTokens.Opacity {
    /// The hairline round the card of the next session: a mark the accent may colour, quieter than a fill.
    static let nextSessionRim: Double = 0.55
}
