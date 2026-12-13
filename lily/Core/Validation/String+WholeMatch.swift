import Foundation

nonisolated extension String {
    /// Whether the text matches `pattern`, a regular expression, and holds nothing more: the match must cover the
    /// whole of it, since `$` alone lets a trailing line break through.
    func matchesWhole(_ pattern: String) -> Bool {
        range(of: pattern, options: .regularExpression) == startIndex..<endIndex
    }
}
