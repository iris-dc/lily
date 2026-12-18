import Foundation

/// A person's first name as someone writes it by hand in a line to them: as it is, in any letter case, or with
/// the ending their language gives a name it speaks to ("Piotrze", "Іване", "Marto"). A word is the name when
/// it is the name whole, or when it begins with a capital letter, begins with the name's stem and goes on for a
/// few letters at most (`AppConfig.Coaches.nameEndingLimit`). The stem is the name without its last letter,
/// which an ending often replaces; a name of `nameStemsWholeUpTo` letters or fewer is its own stem, or little
/// would be left to go by. A name of several parts goes by its first; an apostrophe inside a name is part of
/// it, however it was typed ("В'ячеслав", "D’Arcy"). A first part of one letter is an initial ("J. Nowak"),
/// which half the small words of a language would match: it is no name to search for. Letter case and
/// diacritics fold as wherever the app compares names. The capital keeps an ordinary word apart ("on time" for
/// Tim, "sali" for Ala); one that opens a sentence on a short name's letters ("Time to go" for Tim, "Then" for
/// Theo) reads as the name.
nonisolated struct WrittenName: Equatable, Sendable {
    private let whole: String
    private let stem: String

    /// `nil` for a name with nothing to go by: no letter or digit, or a first part of one letter.
    init?(_ name: String) {
        guard let first = name.words.first, first.count > 1 else { return nil }
        whole = Self.folded(first)
        stem = whole.count <= AppConfig.Coaches.nameStemsWholeUpTo ? whole : String(whole.dropLast())
    }

    /// Whether a word of `line` is the name.
    func stands(in line: some StringProtocol) -> Bool {
        line.words.contains(where: isWritten)
    }

    private func isWritten(as word: some StringProtocol) -> Bool {
        let folded = Self.folded(word)
        if folded == whole { return true }
        guard word.first?.isUppercase == true, folded.hasPrefix(stem) else { return false }
        return folded.count - stem.count <= AppConfig.Coaches.nameEndingLimit
    }

    /// Without letter case and diacritics, an apostrophe as the one mark however it was typed.
    private static func folded(_ word: some StringProtocol) -> String {
        let plain = word.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
        return String(plain.map { $0.isApostrophe ? "'" : $0 })
    }
}
