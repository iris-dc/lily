import Foundation
import Testing
@testable import lily

struct StringUnbrokenTests {
    /// No space is left for a line to break at, and nothing else of the text is changed.
    @Test func aFactKeepsToOneLine() {
        let fact = "5 sessions for 180 €"
        let shown = fact.unbroken

        #expect(!shown.contains(" ") && shown.replacingOccurrences(of: "\u{00A0}", with: " ") == fact)
        #expect(shown.unicodeScalars.filter { $0 == "\u{00A0}" }.count == 4)
        #expect("".unbroken.isEmpty && "€45".unbroken == "€45")
    }
}
