import SwiftUI
import Testing
import UIKit
@testable import lily

/// The tokens a card's controls and marks are laid out by. A card's capsules and its circle are laid out as they
/// are drawn and bring no room of their own, so what keeps two apart is a gap the rows name; and a status mark's
/// outline is a capsule round one line and a rounded box round two, which a radius between the two decides.
struct CardControlTokensTests {
    private typealias Layout = DesignTokens.Layout

    private static var typeSizes: [UIContentSizeCategory] {
        [.extraSmall, .small, .medium, .large, .extraLarge, .extraExtraLarge, .extraExtraExtraLarge,
         .accessibilityMedium, .accessibilityLarge, .accessibilityExtraLarge, .accessibilityExtraExtraLarge,
         .accessibilityExtraExtraExtraLarge]
    }

    /// Two controls never touch, side by side or under each other: the gaps are the rows' own and the same at
    /// every type size, where the controls' tap rooms once kept them apart only while a capsule was lower than
    /// one.
    @Test func twoControlsOfACardAreKeptApartBothWays() {
        #expect(Layout.cardControlGap > 0)
        #expect(Layout.cardControlStackGap > 0)
        #expect(Layout.cardControlStackGap >= Layout.cardControlGap, "under each other no closer than side by side")
    }

    /// A control's tap room is a full control high, and the gap between two is narrower than that: a tap in the
    /// gap is never further from a capsule than a finger is wide.
    @Test func aGapIsNarrowerThanATapRoom() {
        #expect(Layout.cardControlGap < Layout.controlHeight)
        #expect(Layout.cardControlStackGap < Layout.controlHeight)
    }

    /// The controls of a card that opens something are laid where a glass card's content stands, and a
    /// conversation's where its card's does: the paddings of the two surfaces.
    @Test func theControlsStandWhereTheCardsContentDoes() {
        #expect(Layout.cardInset == DesignTokens.Spacing.lg)
        #expect(Layout.bookingCardInset == DesignTokens.Spacing.lg)
    }

    /// At every type size the mark's rounding, grown as the view grows it, is at least half the height of a
    /// mark with one line of words, which then stands in a capsule, and less than half of one with two lines,
    /// whose corners keep that rounding.
    @Test func oneLineOfAMarkIsACapsuleAndTwoAreNot() {
        for size in Self.typeSizes {
            let traits = UITraitCollection(preferredContentSizeCategory: size)
            let metrics = UIFontMetrics(forTextStyle: .footnote)
            let line = UIFont.preferredFont(forTextStyle: .footnote, compatibleWith: traits).lineHeight
            let radius = metrics.scaledValue(for: Layout.markLineRadius, compatibleWith: traits)
            // The room over and under the words grows with them, as the view grows it.
            let padding = 2 * metrics.scaledValue(for: Layout.markVerticalPadding, compatibleWith: traits)

            #expect(LineCapsule.holdsOneLine(height: line + padding, lineRadius: radius), "one line at \(size.rawValue)")
            #expect(!LineCapsule.holdsOneLine(height: 2 * line + padding, lineRadius: radius), "two lines at \(size.rawValue)")
        }
    }

    /// A card's control: at every type size one line of its words stands in a capsule and two do not. The view
    /// rounds by the line of the control's own font, and a text measures its line up to the next pixel.
    @Test(arguments: [DynamicTypeSize.xSmall, .large, .xxxLarge, .accessibility1, .accessibility3, .accessibility5])
    func oneLineOfAControlIsACapsuleAndTwoAreNot(size: DynamicTypeSize) {
        let padding = 2 * Layout.cardControlVerticalPadding
        let line = size.cardControlLine
        let radius = line / 2 + Layout.cardControlVerticalPadding
        let measured = (line * 3).rounded(.up) / 3

        #expect(line > 0)
        #expect(LineCapsule.holdsOneLine(height: measured + padding, lineRadius: radius))
        #expect(!LineCapsule.holdsOneLine(height: 2 * measured + padding, lineRadius: radius))
    }

    /// A quiet control is told from a status mark at a glance: it has a fill, which a mark has not, and stands
    /// taller than one at the default size.
    /// A section that arrives among cards that settle waits, then fades in, and is whole when they stand: its
    /// wait and its fade together are the settle, each a part of it.
    @Test func anArrivingSectionIsWholeWhenTheCardsStand() {
        let (wait, fade) = (DesignTokens.Duration.cardsSettleArrivalDelay, DesignTokens.Duration.cardsSettleArrival)
        #expect(wait > 0 && fade > 0)
        #expect(abs(wait + fade - DesignTokens.Duration.cardsSettle) < 0.001)
        #expect(wait > fade, "the cards are most of their way before it shows")
    }

    @Test func aQuietControlIsNoMark() {
        #expect(DesignTokens.Opacity.cardControlFill > 0)
        #expect(DesignTokens.Opacity.cardControlRim > 0)
        let control = DynamicTypeSize.large.cardControlLine + 2 * Layout.cardControlVerticalPadding
        let traits = UITraitCollection(preferredContentSizeCategory: .large)
        let words = UIFont.preferredFont(forTextStyle: .footnote, compatibleWith: traits).lineHeight
        let mark = words + 2 * Layout.markVerticalPadding
        #expect(abs(control - 32) < 0.5)
        #expect(mark < control)
    }
}
