import Foundation

nonisolated extension String {
    /// The text with a zero-width space between its characters, for showing a long token that must wrap wherever
    /// the line ends: left whole, the system hyphenates it at the large text sizes, and a hyphen is a character a
    /// token may hold. For display only; what is copied or shared is the text itself.
    var breakingAnywhere: String {
        map(String.init).joined(separator: "\u{200B}")
    }
}
