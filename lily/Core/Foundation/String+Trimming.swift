import Foundation

nonisolated extension String {
    /// The text without what shows nothing at its ends, how every typed field is read: what the backend drops
    /// before it stores a text (`AppConfig.Texts.padding`), so a length is measured on the form that is kept.
    /// White space and line breaks, the spaces of other widths, control and format characters and the fillers
    /// go; what stands inside the text stays as typed.
    var trimmed: String {
        let scalars = unicodeScalars
        guard let first = scalars.firstIndex(where: { !$0.isPadding }),
              let last = scalars.lastIndex(where: { !$0.isPadding }) else { return "" }
        guard first != scalars.startIndex || scalars.index(after: last) != scalars.endIndex else { return self }
        return String(scalars[first...last])
    }

    /// `trimmed`, or `nil` when nothing but padding was written: what an optional payload field omits.
    var nonBlankTrimmed: String? {
        let text = trimmed
        return text.isEmpty ? nil : text
    }
}

nonisolated extension String? {
    var trimmed: String { self?.trimmed ?? "" }

    var nonBlankTrimmed: String? { self?.nonBlankTrimmed }
}

nonisolated extension Unicode.Scalar {
    /// Whether the backend drops it from an end of a text.
    var isPadding: Bool { AppConfig.Texts.padding.contains { $0.contains(value) } }
}
