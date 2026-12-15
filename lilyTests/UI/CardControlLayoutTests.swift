import SwiftUI
import Testing
import UIKit
@testable import lily

/// A card's controls and marks as the layout has them: at the size they are drawn, whatever room a finger has
/// round them. The row's last line is then as tall as a capsule, and the circle's edge is the edge of what it
/// stands in.
@MainActor
struct CardControlLayoutTests {
    /// Room enough for any control, so each measures what it asks for.
    private let fitting = CGSize(width: 390, height: 844)
    /// A card's content width on a phone, with no height proposed.
    private let cardWidth: CGFloat = 338

    private func size(of control: some View) -> CGSize {
        UIHostingController(rootView: control).sizeThatFits(in: fitting)
    }

    /// What `content` measures in a card's width at the largest type size.
    private func largest(_ content: some View) -> CGSize {
        let host = UIHostingController(rootView: content.frame(width: cardWidth, alignment: .leading)
            .dynamicTypeSize(.accessibility5))
        return host.sizeThatFits(in: CGSize(width: cardWidth, height: UIView.layoutFittingCompressedSize.height))
    }

    private var capsule: CGSize {
        size(of: Button("Cancel request") {}.lilyCardButton())
    }

    private var circle: CGSize {
        size(of: Button {} label: { Image(systemName: DesignTokens.Symbols.chat) }.lilyCardIconButton())
    }

    private func glyphed(_ symbol: String, _ emphasis: CardButtonEmphasis) -> CGSize {
        size(of: Button {} label: { Label("Book a session", systemImage: symbol) }.lilyCardButton(emphasis))
    }

    /// A capsule on a card is lower than a full control, and its tap room, which is one, takes no room in the
    /// layout: the capsule is laid out as low as it is drawn.
    @Test func aCapsulesTapRoomTakesNoRoomInTheLayout() {
        #expect(capsule.height == 32)
        #expect(capsule.height < DesignTokens.Layout.controlHeight)
    }

    /// Every capsule of one line is one height: the accent one as the quiet one, and one with a glyph as one
    /// without, whichever glyph it is.
    @Test func everyCapsuleIsOneHeightWithAGlyphOrWithout() {
        let primary = size(of: Button("Approve") {}.lilyCardButton(.primary))
        #expect(primary.height == capsule.height, "one height, whatever the emphasis")
        let symbols = [DesignTokens.Symbols.addEvent, DesignTokens.Symbols.starEmpty, DesignTokens.Symbols.chat,
                       DesignTokens.Symbols.directions, DesignTokens.Symbols.writeNotes]
        for symbol in symbols {
            #expect(glyphed(symbol, .primary).height == capsule.height, "\(symbol) on the accent")
            #expect(glyphed(symbol, .quiet).height == capsule.height, "\(symbol) on the quiet capsule")
        }
    }

    /// The circle is laid out as the circle it draws: as wide as it is tall and as tall as a capsule, so it
    /// stands flush with what it is laid against.
    @Test func theCircleIsLaidOutAsTheCircleItDraws() {
        #expect(circle.width == circle.height)
        #expect(circle.height == capsule.height)
    }

    /// The four tool chips are one height, whatever their glyphs, at the default size and at the largest.
    @Test func theToolChipsAreOneHeight() {
        let chips = [("Hours", DesignTokens.Symbols.game), ("Offers", DesignTokens.Symbols.coachOffers),
                     ("Profile", DesignTokens.Symbols.profile), ("Share", DesignTokens.Symbols.share)]
        let heights = chips.map { size(of: CoachingToolChipLabel(title: $0.0, systemImage: $0.1)).height }
        #expect(Set(heights).count == 1, "at the default size: \(heights)")
        let grown = chips.map { largest(CoachingToolChipLabel(title: $0.0, systemImage: $0.1)).height }
        #expect(Set(grown).count == 1, "at the largest size: \(grown)")
    }

    /// At the largest type size a card's mark has a row of its own over the action, at the card's whole
    /// width: "Confirmed" stands on one line there and is not broken in the word.
    @Test func atTheLargestSizeAMarkHasARowOfItsOwn() {
        let mark = largest(SessionMark(text: "Confirmed", isConfirmed: true))
        let lone = UIHostingController(rootView: SessionMark(text: "Confirmed", isConfirmed: true)
            .dynamicTypeSize(.accessibility5)).sizeThatFits(in: CGSize(width: 2000, height: 2000))
        #expect(mark.height == lone.height, "the card is wide enough for the mark's one line")

        let action = largest(Button("Cancel session") {}.lilyCardButton())
        let row = largest(SessionActionRow {
            SessionMark(text: "Confirmed", isConfirmed: true)
        } action: {
            Button("Cancel session") {}.lilyCardButton()
        })
        #expect(row.height == mark.height + DesignTokens.Layout.cardControlStackGap + action.height)
    }

    /// At the largest type size a stacked mark is as wide as its own words and no wider: over a control that
    /// is narrower the stack is as wide as the mark alone, far from the card's width, so nothing stretches a
    /// mark to the width of the controls it stands over.
    @Test func atTheLargestSizeAStackedMarkHugsItsWords() {
        func hugging(_ content: some View) -> CGSize {
            UIHostingController(rootView: content.dynamicTypeSize(.accessibility5))
                .sizeThatFits(in: CGSize(width: cardWidth, height: UIView.layoutFittingCompressedSize.height))
        }
        let mark = hugging(SessionMark(text: "Notes", isConfirmed: false))
        let control = hugging(Button("OK") {}.lilyCardButton())
        let stack = hugging(SessionActionRow {
            SessionMark(text: "Notes", isConfirmed: false)
        } action: {
            Button("OK") {}.lilyCardButton()
        })
        #expect(control.width < mark.width, "the control under it is the narrower: \(control.width), \(mark.width)")
        #expect(stack.width == mark.width, "and the stack is as wide as the mark's words")
        #expect(mark.width < cardWidth, "which is not the card's width")
    }

    /// And the circle joins the stack under what the card offers, where it kept a column of its own beside it.
    @Test func atTheLargestSizeTheCircleJoinsTheStack() {
        let action = largest(Button("Cancel request") {}.lilyCardButton())
        let chat = largest(Button {} label: { Image(systemName: DesignTokens.Symbols.chat) }.lilyCardIconButton())
        let row = largest(CardActionsRow {
            Button("Cancel request") {}.lilyCardButton()
        } chat: {
            Button {} label: { Image(systemName: DesignTokens.Symbols.chat) }.lilyCardIconButton()
        })
        #expect(row.height == action.height + DesignTokens.Layout.cardControlStackGap + chat.height)
    }

    /// At the default size the mark and the action share a line, the mark from the row's leading edge.
    @Test func atTheDefaultSizeTheMarkAndTheActionShareALine() {
        let host = UIHostingController(rootView: SessionActionRow {
            SessionMark(text: "Confirmed", isConfirmed: true)
        } action: {
            Button("Cancel session") {}.lilyCardButton()
        }.frame(width: cardWidth))
        let row = host.sizeThatFits(in: CGSize(width: cardWidth, height: UIView.layoutFittingCompressedSize.height))
        #expect(row.height == capsule.height)
    }
}
