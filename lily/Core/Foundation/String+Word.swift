import Foundation

nonisolated extension StringProtocol {
    /// The text's words in order: its runs of letters and digits, an apostrophe between two letters with them
    /// ("O'Brien", "В'ячеслав", "don't"). Whatever else stands between two ends a word, a hyphen too, so
    /// "Anna-Maria's" is two.
    var words: [SubSequence] {
        var words: [SubSequence] = []
        var start: Index?
        for index in indices {
            if isInAWord(at: index) {
                start = start ?? index
            } else if let from = start {
                words.append(self[from..<index])
                start = nil
            }
        }
        if let from = start { words.append(self[from...]) }
        return words
    }

    private func isInAWord(at index: Index) -> Bool {
        let character = self[index]
        if character.isLetter || character.isNumber { return true }
        guard character.isApostrophe, index > startIndex else { return false }
        let next = self.index(after: index)
        return next < endIndex && self[next].isLetter && self[self.index(before: index)].isLetter
    }
}

nonisolated extension Character {
    /// The three marks an apostrophe is typed as: the keyboard's straight one, the typographic one it turns
    /// into, and the modifier letter Ukrainian spelling asks for.
    private static let apostrophes: Set<Character> = ["'", "\u{2019}", "\u{02BC}"]

    var isApostrophe: Bool { Self.apostrophes.contains(self) }
}
