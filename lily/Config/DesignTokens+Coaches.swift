import SwiftUI

nonisolated extension DesignTokens.Symbols {
    /// The Coaches tab, and the mark of whatever leads into coaching.
    static let coaches = "figure.2"
    /// A rating's stars: lit, half lit and unlit.
    static let star = "star.fill"
    static let starHalf = "star.leadinghalf.filled"
    static let starEmpty = "star"
    /// What a coach offers: the row that leads to the offers, and an offer's line on a booking's card.
    static let coachOffers = "tag"
    /// Writing a review of a coach.
    static let writeReview = "square.and.pencil"
    /// Returning a changed day to the general hours.
    static let resetDay = "arrow.uturn.backward"
    /// The hours a week grid leaves out between two rows, and the way to draw them on the coach's own grid.
    static let gridGap = "ellipsis"
    static let expandRows = "chevron.up.chevron.down"
    /// The coach's own public page, as others see it.
    static let viewPage = "eye"
    /// The week header's way to the week before; the way on is the shared `chevron`.
    static let chevronBack = "chevron.left"
}

nonisolated extension DesignTokens.Layout {
    /// A coach's avatar on a Find card and in the page's hero.
    static let coachCardAvatar: CGFloat = 64
    static let coachHeroAvatar: CGFloat = 96
    /// The gap between two stars of a rating.
    static let ratingStarSpacing: CGFloat = 2
    /// One bar of a rating's distribution, and the columns its star number and count are set in.
    static let ratingBarHeight: CGFloat = 5
    static let ratingBarLabelWidth: CGFloat = 10
    static let ratingBarCountWidth: CGFloat = 24
    /// The week grid: a cell's height, the gap between cells, the height of the mark where the rows skip hours with
    /// its line's width and dashes, a cell's corner, the column of row times, the dot of a closed cell and a
    /// legend's swatch.
    static let slotRowHeight: CGFloat = 34
    static let slotGap: CGFloat = 4
    static let slotGapMark: CGFloat = 24
    static let slotGapLine: CGFloat = 1
    static let slotGapDash: [CGFloat] = [3, 4]
    static let slotCornerRadius: CGFloat = 9
    static let slotAxisWidth: CGFloat = 38
    static let slotClosedDot: CGFloat = 3
    static let slotLegendSwatch = CGSize(width: 22, height: 16)
    /// How far a cell's time may shrink before it is cut, at the type sizes between the default and the
    /// accessibility ones, and the room it keeps from the cell's edge.
    static let slotLabelMinimumScale: CGFloat = 0.7
    static let slotLabelInset: CGFloat = 2
    /// The outline of a requested half hour on the coach's own grid, and the dot under a changed day's date.
    static let slotOutline: CGFloat = 1.5
    static let slotDayMark: CGFloat = 5
    /// The largest type size the coach's own grid and its week header follow: seven columns of half hours are a
    /// chart, and past the standard sizes a column no longer holds a weekday or a time. Everything around the
    /// grid follows the user's size.
    static let slotGridLargestType = DynamicTypeSize.xxxLarge
    /// How far from a week's page the pager of weeks may rest and still count as standing on it.
    static let weekPageRestTolerance: CGFloat = 1
    /// The lines a request's note may grow to before it scrolls.
    static let requestNoteLines = 1...3
    /// The review sheet: the lines its text may grow to, the height it rests at before its content was measured,
    /// the width its row of five stars shares, and the largest type size the stars follow, at which the five
    /// still stand side by side in that width.
    static let reviewTextLines = 3...6
    static let reviewPromptHeight: CGFloat = 296
    static let reviewStarsWidth: CGFloat = 300
    static let reviewStarsLargestType = DynamicTypeSize.xxxLarge
    /// A time chip on the day-by-day form of the grid at the default type size; the form is drawn at the
    /// accessibility sizes only, where the chip grows with its time, so two still stand side by side on a phone.
    static let slotChipSize = CGSize(width: 46, height: 24)
}

nonisolated extension DesignTokens.Typography {
    /// The average over a coach's reviews, the one large number on the page.
    static let ratingAverageSize: CGFloat = 48
}

nonisolated extension DesignTokens.Opacity {
    /// A taken start on the week grid: its ground and its time, both well under a free one's.
    static let slotTakenFill: Double = 0.07
    static let slotTakenLabel: Double = 0.32
    /// The dashed line of the hours a grid leaves out: quieter than a time, plainly a line.
    static let slotGapLine: Double = 0.34
    /// The dot that marks a closed cell.
    static let slotClosedDot: Double = 0.14
    /// The filled part of a rating's distribution bar, over the capacity track's faint ground.
    static let ratingBarFill: Double = 0.85
}

nonisolated extension DesignTokens.Duration {
    /// How long the system takes to grow a sheet from half to its whole height, with room to spare (filmed at
    /// 0.66 s from the request's answer): what a session request's sheet is given before the caller is led
    /// on under it (`RequestSheetHost`). "Get a pack", whole from the start, is given the same for its form
    /// to have faded into the page that says the request was sent.
    static let requestSheetGrowth: TimeInterval = 0.7
}
