import SwiftUI
import Testing
@testable import lily

/// The outline of a mark or a card's control: a capsule round one line of words, corners of one line's rounding
/// round more.
struct LineCapsuleTests {
    @Test func oneLineIsACapsule() {
        #expect(LineCapsule.holdsOneLine(height: 32, lineRadius: 16))
        #expect(LineCapsule.cornerRadius(height: 32, lineRadius: 16) == 16)
        // A line that measures a hair more or less than the size it was grown from is still one line.
        #expect(LineCapsule.cornerRadius(height: 32.8, lineRadius: 16) == 16.4)
        #expect(LineCapsule.cornerRadius(height: 30, lineRadius: 16) == 15)
    }

    /// How far past one line's height a shape is still one line's is the token's, and no further.
    @Test func aCapsuleRunsPastOneLineByItsSlackAndNoMore() {
        let slack = DesignTokens.Layout.lineCapsuleSlack
        #expect(slack > 0 && slack < 16, "a hair, far from a second line")
        #expect(LineCapsule.holdsOneLine(height: 32 + slack, lineRadius: 16))
        #expect(!LineCapsule.holdsOneLine(height: 32 + slack + 0.5, lineRadius: 16))
    }

    @Test func moreLinesKeepOneLinesRounding() {
        #expect(!LineCapsule.holdsOneLine(height: 50, lineRadius: 16))
        #expect(LineCapsule.cornerRadius(height: 50, lineRadius: 16) == 16)
        #expect(LineCapsule.cornerRadius(height: 132, lineRadius: 36.5) == 36.5)
    }

    /// The shape is drawn inside its bounds, and an inset draws it that much further in: a hairline stroked on
    /// the inset shape stays inside the bounds.
    @Test func theOutlineStaysInsideItsBounds() {
        let bounds = CGRect(x: 0, y: 0, width: 130, height: 32)
        #expect(LineCapsule(lineRadius: 16).path(in: bounds).boundingRect == bounds)
        let inset = LineCapsule(lineRadius: 16).inset(by: 0.5).path(in: bounds).boundingRect
        #expect(inset == bounds.insetBy(dx: 0.5, dy: 0.5))
        let tall = CGRect(x: 0, y: 0, width: 130, height: 60)
        #expect(LineCapsule(lineRadius: 16).inset(by: 0.5).path(in: tall).boundingRect == tall.insetBy(dx: 0.5, dy: 0.5))
    }
}
