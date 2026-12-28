import Foundation

/// A name on one line (a person's, a group's, a tournament's, a game's title, a place, a team, an offer, a
/// headline) as Laurel judges one (`TextFolding.showsNothing`, `TextFolding.breaksItsLine`): the one place a
/// typed name is read, so every form refuses at its own field what the backend would refuse.
nonisolated extension String {
    /// Whether the text shows a reader nothing: every code point is white space, a space of another width, a
    /// control or format character, a mark with no letter under it, or a filler that is drawn as nothing.
    var showsNothing: Bool { unicodeScalars.allSatisfy(\.showsNothing) }

    /// Whether the text holds what a name on one line must not (`AppConfig.Texts.lineBreakers`).
    var breaksItsLine: Bool { unicodeScalars.contains(where: \.breaksALine) }

    /// A typed name as it is sent and measured: what would break its line is dropped (a pasted tab, a line
    /// break, a direction override; none of them can be seen in a field, so none can be asked to be removed),
    /// the ends are trimmed, and a name that shows nothing is no name at all, which every draft reads as missing.
    /// A joiner inside an emoji, a variation selector and a zero-width space inside the name stay.
    var asName: String {
        let line = breaksItsLine ? String(String.UnicodeScalarView(unicodeScalars.filter { !$0.breaksALine })) : self
        let name = line.trimmed
        return name.showsNothing ? "" : name
    }

    /// `asName`, or `nil` when no name was written: what an optional payload field omits.
    var nonBlankName: String? {
        let name = asName
        return name.isEmpty ? nil : name
    }
}

nonisolated extension Unicode.Scalar {
    var breaksALine: Bool { AppConfig.Texts.lineBreakers.contains { $0.contains(value) } }

    var showsNothing: Bool {
        switch properties.generalCategory {
        case .spaceSeparator, .lineSeparator, .paragraphSeparator, .control, .format, .nonspacingMark, .enclosingMark:
            true
        default:
            AppConfig.Texts.blanks.contains { $0.contains(value) }
        }
    }
}
