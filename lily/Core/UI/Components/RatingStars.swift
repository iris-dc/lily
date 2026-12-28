import SwiftUI

/// How one star of a rating is drawn. A pure rule, so tests pin it: the rating is rounded to the nearest half, and
/// each star is lit, half lit or unlit against it.
nonisolated enum RatingStarFill: Equatable, Sendable {
    case full
    case half
    case empty

    /// The stars drawn for a rating out of five.
    static let scale = 5
    private static let halvesPerStar = 2.0

    /// Five fills for `rating`, the first star first; a rating outside the scale is drawn as its nearest end.
    static func fills(for rating: Double) -> [RatingStarFill] {
        let halves = (min(max(rating, 0), Double(scale)) * halvesPerStar).rounded() / halvesPerStar
        return (1...scale).map { star in
            if Double(star) <= halves { return .full }
            return Double(star) - halves < 1 ? .half : .empty
        }
    }

    var symbolName: String {
        switch self {
        case .full: DesignTokens.Symbols.star
        case .half: DesignTokens.Symbols.starHalf
        case .empty: DesignTokens.Symbols.starEmpty
        }
    }
}

/// Five stars for a rating: the lit ones in the star colour, which nothing else in the app wears, the rest in
/// `.secondary`. Read aloud as the number, not as five glyphs.
struct RatingStars: View {
    let rating: Double
    var font: Font = .caption

    var body: some View {
        HStack(spacing: DesignTokens.Layout.ratingStarSpacing) {
            ForEach(Array(RatingStarFill.fills(for: rating).enumerated()), id: \.offset) { _, fill in
                Image(systemName: fill.symbolName)
                    .foregroundStyle(fill == .empty ? AnyShapeStyle(.secondary) : AnyShapeStyle(Color.lilyStar))
            }
        }
        .font(font)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(AppBranding.Rating.label(Self.text(rating)))
    }

    /// "4.9", or "4,9" where the language writes it so.
    nonisolated static func text(_ rating: Double) -> String {
        text(rating, locale: AppLocale.locale)
    }

    nonisolated static func text(_ rating: Double, locale: Locale) -> String {
        RatingNumber.text(rating, locale: locale)
    }
}

/// A rating in one line: the stars, the average in ink and the number of reviews behind it in `.secondary`. Where
/// the line is too narrow for all three (the largest type sizes) the numbers stand under the stars. Read aloud
/// as one element, the rating once: the stars and the average beside them draw the same number.
struct RatingLine: View {
    let average: Double
    let count: Int

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: DesignTokens.Spacing.sm) {
                RatingStars(rating: average)
                numbers
            }
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                RatingStars(rating: average)
                numbers
            }
        }
        .font(LilyTheme.Fonts.caption)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.spokenText(average: average, count: count))
    }

    /// "Rating 4.9 · 38 reviews".
    nonisolated static func spokenText(average: Double, count: Int) -> String {
        AppBranding.Rating.spoken(RatingStars.text(average), reviews: count)
    }

    private var numbers: some View {
        HStack(spacing: DesignTokens.Spacing.xs) {
            Text(RatingStars.text(average))
                .foregroundStyle(Color.lilyInk)
            Text("(\(count.formatted(.number.locale(AppLocale.locale))))")
                .foregroundStyle(.secondary)
        }
        .fixedSize()
    }
}

#if DEBUG
#Preview {
    ContentScreen {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            RatingLine(average: 4.9, count: 38)
            RatingLine(average: 3.4, count: 7)
            RatingStars(rating: 4, font: .footnote)
        }
        .padding()
    }
}
#endif
