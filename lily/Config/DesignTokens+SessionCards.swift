import SwiftUI

nonisolated extension DesignTokens.Symbols {
    /// The glyphs of a status mark on a session's or a pack's card: something waits for an answer, a session
    /// took place, a booking came to nothing. A confirmed one carries the tick (`chosen`).
    static let markWaiting = "hourglass"
    static let markFinished = "checkmark.circle"
    static let markCalledOff = "xmark"
}

nonisolated extension DesignTokens.Layout {
    /// How far inside a glass card's edges its content stands (`GlassCard`), and so where the controls of a card
    /// that opens something are laid over it (`OpenableCard`).
    static let cardInset: CGFloat = DesignTokens.Spacing.lg
    /// The room between two controls of a card that share a line, and between a card's actions and the circle
    /// that ends their row. The controls are laid out as they are drawn, so this is the whole of it.
    static let cardControlGap: CGFloat = DesignTokens.Spacing.sm
    /// The room between two controls of a card that stand under each other, at every type size: no less than
    /// side by side, and at the default size more than a capsule's tap room reaches past it over and under, so
    /// neither room touches the other capsule.
    static let cardControlStackGap: CGFloat = DesignTokens.Spacing.md
    /// A card's control as it is drawn (`CardButtonStyle`): the room beside its words and over and under them,
    /// and between a glyph and the words it stands before. A line of the words and the room over and under it
    /// are the height of every control of one line, with a glyph or without (32 pt at the default type size).
    static let cardControlPadding: CGFloat = DesignTokens.Spacing.md
    static let cardControlVerticalPadding: CGFloat = 7
    static let cardControlGlyphGap: CGFloat = DesignTokens.Spacing.sm
    /// The hairline round a quiet control.
    static let cardControlRim: CGFloat = 1
    /// A status mark (`lilyOutlinedMark()`) at the default type size: the room beside its words and over and
    /// under them, which keeps it lower than a card's buttons, and its hairline. The rooms grow with the words.
    static let markPadding: CGFloat = DesignTokens.Spacing.sm
    static let markVerticalPadding: CGFloat = 3
    static let markRim: CGFloat = 1
    /// The rounding of a status mark's outline at the default type size: more than half of one line's height,
    /// so one line stands in a capsule, and less than half of two lines', whose corners keep that rounding.
    static let markLineRadius: CGFloat = 14
    /// How much higher than one line's capsule a shape may be and still be drawn as one (`LineCapsule`): a
    /// text's measured line may run a hair past the size it was grown from.
    static let lineCapsuleSlack: CGFloat = 1
    /// How far under itself a folding section's list still draws while it is uncovered or drawn in: room for
    /// what a card draws just outside itself (the glass's shadow). It is the gap that stands under the cards,
    /// so the list is cut where "Show more" begins and short of the next section.
    static let foldClipRoom: CGFloat = DesignTokens.Spacing.md
    /// What the page of the Coaches panes keeps under its pane: a column that keeps its height at the page's
    /// end (`cardsSettle(on:over:)`) need not make up for it.
    static let paneFoot: CGFloat = DesignTokens.Spacing.xxl
}

nonisolated extension DesignTokens.Opacity {
    /// The hairline round a status mark: ink, quiet enough to read as an outline and not as a control's edge.
    static let markRim: Double = 0.28
    /// A quiet control on a card: black under its words, so it stands a shade darker than the card, inside a
    /// hairline of ink. The two together are what says "button" on glass and on a conversation's plain card
    /// alike, where glass inside glass lost its rim.
    static let cardControlFill: Double = 0.1
    static let cardControlRim: Double = 0.14
    /// A control that cannot be pressed.
    static let cardControlDisabled: Double = 0.5
}

nonisolated extension DesignTokens.Duration {
    /// A card leaving a list while the cards under it close the gap (`cardsSettle(on:)`).
    static let cardsSettle: TimeInterval = 0.3
    /// A section that arrives among cards that settle (`withCardsSettle`): how long it waits, the cards still
    /// close to its place, and how long it then fades in. Together they are the settle, so it is whole when
    /// the cards stand.
    static let cardsSettleArrivalDelay: TimeInterval = 0.2
    static let cardsSettleArrival: TimeInterval = cardsSettle - cardsSettleArrivalDelay
}
