import SwiftUI

nonisolated extension DesignTokens.Symbols {
    /// A pack of sessions, wherever either side reads of one: its rows on a coach's page, its terms and what it
    /// has left on a card, a conversation's card and a notice, and the line of a session taken from it.
    static let playerPack = "rectangle.stack"
}

nonisolated extension DesignTokens.Layout {
    /// The meter of what a pack has left, beside its count on the pack's card.
    static let packMeterWidth: CGFloat = 72
}
