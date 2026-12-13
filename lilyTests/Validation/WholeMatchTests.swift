import Testing
@testable import lily

/// A text matches a pattern whole or not at all: this is what keeps a line break, or anything else, from riding
/// along with an id or a token.
struct WholeMatchTests {
    private let pattern = "^[a-z]{3}$"

    @Test func theWholeTextMustMatch() {
        #expect("abc".matchesWhole(pattern))
        #expect(!"abcd".matchesWhole(pattern) && !"ab".matchesWhole(pattern) && !"".matchesWhole(pattern))
        #expect(!" abc".matchesWhole(pattern) && !"abc ".matchesWhole(pattern))
    }

    /// `$` matches before a line break that ends the text, so the pattern alone would let one through.
    @Test func aTrailingLineBreakIsNoPartOfAMatch() {
        #expect(!"abc\n".matchesWhole(pattern))
    }

    @Test func aPatternWithoutAnchorsStillHasToCoverTheWholeText() {
        #expect("abc".matchesWhole("[a-z]{3}") && !"abcdef".matchesWhole("[a-z]{3}"))
    }
}
