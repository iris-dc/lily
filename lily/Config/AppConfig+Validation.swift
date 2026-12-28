import Foundation

nonisolated extension AppConfig.Auth {
    /// The longest local part (before the `@`) an email may have, in UTF-16 units, as Laurel's `@Email` (Hibernate
    /// Validator) measures it; a longer one is a 400 no retry gets past. The whole address is capped at the contact
    /// form by `AppConfig.Feedback.replyEmailMaxLength`.
    static let emailLocalPartMaxLength = 64
    /// The ASCII marks that rule takes beside letters and digits, in the local part and in a domain's label; a
    /// hyphen too, anywhere in the local part and inside a label.
    static let emailAtomMarks = "!#$%&'*+/=?^_`{|}~"
    /// The characters above ASCII that rule takes: the Basic Multilingual Plane, so an emoji beyond it is refused.
    static let emailWideScalars: ClosedRange<UInt32> = 0x80...0xFFFF
    /// The longest label of a domain and the longest domain, in UTF-16 units.
    static let emailLabelMaxLength = 63
    static let emailDomainMaxLength = 255
}

nonisolated extension AppConfig {
    /// What Laurel judges a request's texts by (`Texts`, `TextFolding`), as ranges of code points, so the app
    /// reads a typed text as the backend stores it whatever Unicode tables the device carries.
    enum Texts {
        /// What goes from both ends of a text before it is stored (`Texts.stripped`): white space and the spaces
        /// of other widths, control characters, the format characters of the basic plane (a zero-width space, a
        /// soft hyphen, a direction mark, a byte order mark) and the fillers that are drawn as nothing.
        static let padding: [ClosedRange<UInt32>] = [
            0x00...0x20, 0x7F...0xA0, 0xAD...0xAD, 0x600...0x605, 0x61C...0x61C, 0x6DD...0x6DD, 0x70F...0x70F,
            0x890...0x891, 0x8E2...0x8E2, 0x115F...0x1160, 0x1680...0x1680, 0x180E...0x180E, 0x2000...0x200F,
            0x2028...0x202F, 0x205F...0x2064, 0x2066...0x206F, 0x2800...0x2800, 0x3000...0x3000, 0x3164...0x3164,
            0xFEFF...0xFEFF, 0xFFA0...0xFFA0, 0xFFF9...0xFFFB
        ]
        /// What a name on one line must not hold (`TextFolding.breaksItsLine`): control characters (a tab and a
        /// line break among them), the line and paragraph separators, and the direction embeddings, overrides
        /// and isolates, which draw what stands beside the name in another order.
        static let lineBreakers: [ClosedRange<UInt32>] = [0x00...0x1F, 0x7F...0x9F, 0x2028...0x202E, 0x2066...0x2069]
        /// Letters and symbols by category that are drawn as nothing (`TextFolding.isBlankByItself`): the
        /// fillers, the blank Braille pattern, the variation selectors and the tags.
        static let blanks: [ClosedRange<UInt32>] = [
            0x034F...0x034F, 0x115F...0x1160, 0x17B4...0x17B5, 0x180B...0x180F, 0x2065...0x2065, 0x2800...0x2800,
            0x3164...0x3164, 0xFE00...0xFE0F, 0xFFA0...0xFFA0, 0xFFF0...0xFFF8, 0xE0000...0xE0FFF
        ]
    }
}
