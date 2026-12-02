import Foundation
import Testing
@testable import lily

struct StringBreaksTests {
    /// A break may fall between any two characters, and nothing the text holds is changed or added to.
    @Test func aBreakMayFallBetweenAnyTwoCharacters() {
        let link = "https://api.iskra.red/join#Wvt_5GIP-M0MtZYiwDgsyf7"
        let shown = link.breakingAnywhere

        #expect(shown.replacingOccurrences(of: "\u{200B}", with: "") == link)
        #expect(shown.unicodeScalars.filter { $0 == "\u{200B}" }.count == link.count - 1)
        #expect("".breakingAnywhere.isEmpty && "a".breakingAnywhere == "a")
    }
}
