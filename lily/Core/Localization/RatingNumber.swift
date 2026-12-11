import Foundation

/// A rating as its number, one decimal: "4.9", or "4,9" where the language writes it so.
nonisolated enum RatingNumber {
    static func text(_ rating: Double, locale: Locale) -> String {
        rating.formatted(.number.precision(.fractionLength(1)).locale(locale))
    }
}
