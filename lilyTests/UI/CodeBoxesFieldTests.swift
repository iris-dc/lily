import Testing
@testable import lily

struct CodeBoxesFieldTests {
    @Test func digitsPassAsTyped() {
        #expect(CodeBoxesField.sanitized("123456", length: 6) == "123456")
        #expect(CodeBoxesField.sanitized("12", length: 6) == "12")
        #expect(CodeBoxesField.sanitized("", length: 6).isEmpty)
    }

    /// A paste out of a mail brings spaces, dashes and words along; a held key, a digit too many.
    @Test(arguments: [("123 456", "123456"), ("12-34-56", "123456"), ("Code: 987654.", "987654"), ("1234567", "123456"),
                      ("abc", "")])
    func everythingButTheCodesDigitsIsDropped(typed: String, kept: String) {
        #expect(CodeBoxesField.sanitized(typed, length: 6) == kept)
    }

    /// The pool's codes are ASCII: a digit typed on another script's keyboard is the same digit, and a number that
    /// is no digit (a fraction, a circled twelve) is nothing.
    @Test(arguments: [("١٢٣٤٥٦", "123456"), ("१२३", "123"), ("12½3", "123"), ("1⑫2", "12")])
    func digitsOfAnyScriptBecomeAscii(typed: String, kept: String) {
        #expect(CodeBoxesField.sanitized(typed, length: 6) == kept)
    }

    @Test func theLengthIsTheCodes() {
        #expect(CodeBoxesField.sanitized("123456", length: 4) == "1234")
    }
}
