import CoreGraphics
import Testing
@testable import lily

@MainActor
@Suite("SignInFormFit")
struct SignInFormFitTests {
    /// A phone's sheet: a 70 pt bar over a page, 34 pt of bottom inset a page may draw under, 436 pt at half.
    private let half: CGFloat = 436
    private let foot: CGFloat = 24

    private func fit(content: CGFloat) -> SignInFormFit {
        SignInFormFit(contentHeight: content, topInset: 70, bottomInset: 34)
    }

    @Test("With no form laid out the sheet rests half")
    func nothingToFit() {
        #expect(SignInFormFit().restHeight(overHalf: half, footPadding: foot) == nil)
        #expect(fit(content: 0).restHeight(overHalf: half, footPadding: foot) == nil)
    }

    @Test("A column the half sheet shows whole, or all but its foot padding, leaves the sheet half")
    func halfShowsIt() {
        #expect(fit(content: 380).restHeight(overHalf: half, footPadding: foot) == nil)
        // 417 + 70 - 34 = 453 is 17 pt over, all of it the column's own padding.
        #expect(fit(content: 417).restHeight(overHalf: half, footPadding: foot) == nil)
        #expect(fit(content: 424).restHeight(overHalf: half, footPadding: foot) == nil, "exactly the padding over")
    }

    @Test("A column whose words the half sheet would cut rests the sheet as tall as shows all of it, padding too")
    func tallerThanHalf() {
        #expect(fit(content: 425).restHeight(overHalf: half, footPadding: foot) == 461)
        #expect(fit(content: 474).restHeight(overHalf: half, footPadding: foot) == 510)
    }

    @Test("The bottom inset is room the column may draw under; without one the sheet has to be that much taller")
    func withoutABottomInset() {
        let homeButton = SignInFormFit(contentHeight: 474, topInset: 70, bottomInset: 0)
        #expect(homeButton.restHeight(overHalf: 334, footPadding: foot) == 544)
    }
}
