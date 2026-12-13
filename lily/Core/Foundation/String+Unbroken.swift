import Foundation

nonisolated extension String {
    /// The text with every space a no-break one, for a fact that must keep to one line (a number with its unit, a
    /// price with its currency): a wrapped line then breaks before or after it, never inside. For display only.
    var unbroken: String {
        replacingOccurrences(of: " ", with: "\u{00A0}")
    }
}
