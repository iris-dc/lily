import CoreGraphics
import Testing
@testable import lily

/// How a picture sits behind the square opening while a profile photo is framed, and which part of it is kept.
struct CropFrameTests {
    private let landscape = CropFrame(pictureSize: CGSize(width: 3000, height: 2000), side: 300)

    private func isClose(_ lhs: CGRect, _ rhs: CGRect) -> Bool {
        abs(lhs.minX - rhs.minX) < 0.001 && abs(lhs.minY - rhs.minY) < 0.001
            && abs(lhs.width - rhs.width) < 0.001 && abs(lhs.height - rhs.height) < 0.001
    }

    @Test func thePictureFillsTheOpeningAndTheMiddleSquareIsKept() {
        #expect(landscape.displayed == CGSize(width: 450, height: 300), "the shorter side fills the opening")
        #expect(isClose(landscape.unitRect, CGRect(x: 1.0 / 6, y: 0, width: 2.0 / 3, height: 1)))
        let square = CropFrame(pictureSize: CGSize(width: 800, height: 800), side: 300)
        #expect(isClose(square.unitRect, .unit), "a square picture is kept whole")
    }

    @Test func aMoveStopsWhereThePictureWouldUncoverTheOpening() {
        let moved = landscape.adjusted(movedBy: CGSize(width: 500, height: 40))

        #expect(moved.offset == CGSize(width: 75, height: 0), "half the overhang, and nothing along the side that fits")
        #expect(isClose(moved.unitRect, CGRect(x: 0, y: 0, width: 2.0 / 3, height: 1)), "the picture's leading square")
        let back = moved.adjusted(movedBy: CGSize(width: -1000, height: 0))
        #expect(isClose(back.unitRect, CGRect(x: 1.0 / 3, y: 0, width: 2.0 / 3, height: 1)), "and its trailing one")
    }

    @Test func aPinchMagnifiesAroundTheCentreWithinItsLimits() {
        let doubled = landscape.adjusted(magnifiedBy: 2)

        #expect(doubled.zoom == 2 && doubled.displayed == CGSize(width: 900, height: 600))
        #expect(isClose(doubled.unitRect, CGRect(x: 1.0 / 3, y: 0.25, width: 1.0 / 3, height: 0.5)))
        #expect(landscape.adjusted(magnifiedBy: 100).zoom == CGFloat(AppConfig.Media.cropMaxZoom))
        #expect(landscape.adjusted(magnifiedBy: 0.2).zoom == 1, "never smaller than the opening")
    }

    /// Pinching back out brings a picture that was moved to its edge back inside the opening.
    @Test func zoomingOutSettlesAMovedPictureInsideTheOpening() {
        let far = landscape.adjusted(magnifiedBy: 3).adjusted(movedBy: CGSize(width: 2000, height: 2000))
        #expect(isClose(CGRect(origin: .zero, size: far.offset), CGRect(x: 0, y: 0, width: 525, height: 300)))

        let out = far.adjusted(magnifiedBy: 1.0 / 3)

        #expect(out.zoom == 1 && isClose(CGRect(origin: .zero, size: out.offset), CGRect(x: 0, y: 0, width: 75, height: 0)))
    }

    @Test func aPictureWithoutASizeKeepsEverything() {
        let empty = CropFrame(pictureSize: .zero, side: 300)
        #expect(empty.displayed == CGSize(width: 300, height: 300) && isClose(empty.unitRect, .unit))
    }
}
