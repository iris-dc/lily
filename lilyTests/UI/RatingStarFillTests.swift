import Foundation
import Testing
@testable import lily

/// The one rule behind every row of rating stars: lit to the nearest half.
struct RatingStarFillTests {
    @Test func aRatingIsRoundedToTheNearestHalf() {
        #expect(RatingStarFill.fills(for: 4.9) == [.full, .full, .full, .full, .full])
        #expect(RatingStarFill.fills(for: 4.7) == [.full, .full, .full, .full, .half])
        #expect(RatingStarFill.fills(for: 4.2) == [.full, .full, .full, .full, .empty])
        #expect(RatingStarFill.fills(for: 2.5) == [.full, .full, .half, .empty, .empty])
        #expect(RatingStarFill.fills(for: 4) == [.full, .full, .full, .full, .empty])
    }

    @Test func aRatingOutsideTheScaleIsDrawnAsItsNearestEnd() {
        #expect(RatingStarFill.fills(for: 0) == Array(repeating: .empty, count: RatingStarFill.scale))
        #expect(RatingStarFill.fills(for: -3) == Array(repeating: .empty, count: RatingStarFill.scale))
        #expect(RatingStarFill.fills(for: 9) == Array(repeating: .full, count: RatingStarFill.scale))
    }

    /// The stars and the average beside them draw one number: read aloud, a rating line says it once, then how
    /// many reviews stand behind it.
    @Test func aRatingLineIsReadAloudWithItsNumberOnce() {
        let number = RatingStars.text(5)
        let spoken = RatingLine.spokenText(average: 5, count: 12)

        #expect(spoken.components(separatedBy: number).count == 2, "the number stands in it once: \(spoken)")
        #expect(spoken.hasPrefix(AppBranding.Rating.label(number)))
        #expect(spoken.hasSuffix(AppBranding.Coaches.Page.reviewCount(12)))
        #expect(RatingLine.spokenText(average: 4.9, count: 1).hasSuffix(AppBranding.Coaches.Page.reviewCount(1)))
    }

    @Test func eachFillHasItsGlyph() {
        #expect(RatingStarFill.full.symbolName == DesignTokens.Symbols.star)
        #expect(RatingStarFill.half.symbolName == DesignTokens.Symbols.starHalf)
        #expect(RatingStarFill.empty.symbolName == DesignTokens.Symbols.starEmpty)
    }
}
