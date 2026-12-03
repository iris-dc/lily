import Testing
import UIKit
@testable import lily

@MainActor
struct TabBadgeRendererTests {
    private let renderer = TabBadgeRenderer()

    private func icon(_ count: Int) -> UIImage? {
        renderer.icon(symbol: "message", count: count, glyphColor: .white, badgeColor: .red)
    }

    @Test func zeroOrLessDrawsNoBadge() {
        #expect(icon(0) == nil)
        #expect(icon(-2) == nil)
    }

    @Test func theCountIsCappedLikeTheSystemBadge() {
        #expect(TabBadgeRenderer.label(for: 1) == "1")
        #expect(TabBadgeRenderer.label(for: 99) == "99")
        #expect(TabBadgeRenderer.label(for: 100) == "99+")
        #expect(TabBadgeRenderer.label(for: 5000) == "99+")
    }

    @Test func everySingleDigitWearsTheSameRoundCapsuleAndTheCapOneSize() throws {
        let one = try #require(icon(1))
        let nine = try #require(icon(9))
        #expect(one.size == nine.size, "a single digit's capsule is the circle, whatever the digit")
        let hundred = try #require(icon(100))
        let thousands = try #require(icon(5000))
        #expect(hundred.size == thousands.size, "every capped count reads 99+ and shares one size")
        #expect(hundred.size.width > one.size.width, "three characters need a wider capsule")
    }

    @Test func theCompositeIsCachedPerCountAndNeverTemplated() throws {
        let first = try #require(icon(5))
        #expect(first === icon(5), "the image for a count is rendered once, not per frame")
        #expect(first.renderingMode == .alwaysOriginal, "a template image would tint the badge with the glyph")
    }

    /// The circle guard swaps only our composites: the rendered image by instance, a rewrapped one by its
    /// backing image (bridging may rewrap), and never a plain or foreign glyph — the identity rule that keeps
    /// the re-apply from looping.
    @Test func theCircleGuardRecognisesOnlyOurComposites() throws {
        let composite = try #require(icon(3))
        #expect(renderer.isComposite(composite))
        let rewrapped = try #require(composite.cgImage.map { UIImage(cgImage: $0) })
        #expect(renderer.isComposite(rewrapped))
        #expect(!renderer.isComposite(nil))
        #expect(!renderer.isComposite(UIImage(systemName: "message")))
    }

    /// The canvas grows by one symmetric inset around the glyph, so the bar, centring the image, keeps the glyph
    /// where the plain template one sits.
    @Test func theCanvasPadsTheGlyphSymmetrically() throws {
        let configuration = UIImage.SymbolConfiguration(pointSize: DesignTokens.TabBar.badgeGlyphPointSize,
                                                        weight: DesignTokens.TabBar.symbolWeight)
        let glyph = try #require(UIImage(systemName: "message", withConfiguration: configuration))
        let badged = try #require(icon(3))
        let grownWidth = badged.size.width - glyph.size.width
        let grownHeight = badged.size.height - glyph.size.height
        // A glyph a third of a point tall leaves the two sums a rounding error apart, far below a pixel.
        #expect(grownWidth > 0 && abs(grownWidth - grownHeight) < 0.001, "the glyph stays centred under the badge")
    }
}
