import SwiftUI
import Testing
import UIKit
@testable import lily

/// The link card's Share and Copy where a word is too long for its capsule: the word gives up its glyph, then
/// stands back for it, and never takes a second line, so no label breaks inside a word. At an ordinary size
/// the card is as high whatever the words.
@MainActor
struct LinkShareCardLabelTests {
    /// The card's column on a 402 pt phone.
    private let column: CGFloat = 354
    private let short = LinkShareLabels(share: "Share", copy: "Copy", copied: "Copied")
    /// The catalog's longest: neither fits its capsule at the largest type size, with the glyph or without.
    private let long = LinkShareLabels(share: "Поделиться", copy: "Скопировать", copied: "Скопировано")

    private func height(of labels: LinkShareLabels, at type: DynamicTypeSize, isCopied: Bool = false) throws -> CGFloat {
        let link = try #require(URL(string: "https://iskra.red/join#MockFridayPadelInvite1"))
        let card = LinkShareCard(request: ShareRequest(link: link, subject: "a test link"),
                                 labels: labels,
                                 identifiers: LinkShareIdentifiers(link: "link", share: "share", copy: "copy"),
                                 isCopied: isCopied,
                                 onCopy: {})
        let host = UIHostingController(rootView: card.frame(width: column).dynamicTypeSize(type))
        // Room for any height: a label that wraps measures as high as its lines.
        return host.sizeThatFits(in: CGSize(width: column, height: UIView.layoutFittingExpandedSize.height)).height
    }

    /// What the label measures in `room` at the largest type size, in the button's font.
    private func width(of label: some View, in room: CGFloat) -> CGFloat {
        let host = UIHostingController(rootView: label.font(LilyTheme.Fonts.button).dynamicTypeSize(.accessibility5))
        return host.sizeThatFits(in: CGSize(width: room, height: 400)).width
    }

    @Test func atTheLargestSizeAWordItsCapsuleCannotHoldTakesNoSecondLine() throws {
        let oneLine = try height(of: short, at: .accessibility5)
        #expect(try height(of: long, at: .accessibility5) <= oneLine, "two capsules of one line, or of a glyph")
        #expect(try height(of: long, at: .accessibility5, isCopied: true) <= oneLine, "and so while Copy reads Copied")
    }

    @Test func atAnOrdinarySizeTheCardIsAsHighWhateverTheWords() throws {
        #expect(try height(of: long, at: .large) == height(of: short, at: .large))
        #expect(try height(of: long, at: .xxxLarge) == height(of: short, at: .xxxLarge))
    }

    /// The label's three forms, by the room it is given: the glyph with the word, the word, the glyph.
    @Test func theLabelGivesUpItsGlyphForTheWordAndTheWordWhereItCannotStandWhole() {
        let label = DetailBarPrimaryLabel(title: long.share, systemImage: DesignTokens.Symbols.share)
        let whole = width(of: label, in: 2000)
        let word = width(of: Text(long.share), in: 2000)
        let glyph = width(of: Image(systemName: DesignTokens.Symbols.share), in: 2000)
        #expect(glyph < word && word < whole)

        #expect(abs(width(of: label, in: whole + 1) - whole) <= 1, "room for both: the glyph with the word")
        #expect(abs(width(of: label, in: whole - 1) - word) <= 1, "short of that: the word alone, whole")
        #expect(abs(width(of: label, in: word - 1) - glyph) <= 1, "short of the word: the glyph, never half a word")
    }
}
