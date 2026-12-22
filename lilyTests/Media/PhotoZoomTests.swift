import CoreGraphics
import Testing
@testable import lily

/// A photo opened full screen, pinched and carried: what was under the fingers stays there, and what the fingers
/// leave lands between the photo's own size and the limit, with the photo's edge never inside the page's.
struct PhotoZoomTests {
    private let page = CGSize(width: 400, height: 800)
    private let limits = PhotoZoom.Limits(most: 4, rest: 1.1)
    /// A photo of the page's own shape, and a wide one that is only 300 high on it.
    private var full: PhotoZoom.Stage { PhotoZoom.Stage(page: page, aspect: 0.5) }
    private var wide: PhotoZoom.Stage { PhotoZoom.Stage(page: page, aspect: 4.0 / 3) }

    private func near(_ one: CGFloat, _ other: CGFloat) -> Bool { abs(one - other) < 0.001 }

    @Test func aPhotoFitsItsPageWhole() {
        #expect(full.photo == page)
        #expect(wide.photo == CGSize(width: 400, height: 300))
        #expect(PhotoZoom.Stage(page: page, aspect: 0.25).photo == CGSize(width: 200, height: 800))
        #expect(PhotoZoom.Stage(page: page, aspect: 0).photo == page, "a photo of no known shape takes the page")
    }

    @Test func aPhotoStartsAtItsOwnSize() {
        let zoom = PhotoZoom()

        #expect(zoom.scale == 1 && zoom.offset == .zero && !zoom.isZoomed)
        #expect(zoom.settled(on: full, within: limits) == zoom)
    }

    /// A point `c` of the photo is drawn at `c * scale + offset`: the one under the fingers must not move.
    @Test func aPinchKeepsThePointUnderTheFingers() {
        let finger = CGPoint(x: 100, y: -200)
        let once = PhotoZoom().pinched(by: 2, about: finger)
        #expect(once.scale == 2 && once.offset == CGSize(width: -100, height: 200))

        // The photo's point under the finger after the first pinch, held through a second one elsewhere.
        let held = CGPoint(x: -50, y: 120)
        let content = CGPoint(x: (held.x - once.offset.width) / once.scale, y: (held.y - once.offset.height) / once.scale)
        let twice = once.pinched(by: 1.5, about: held)

        #expect(twice.scale == 3)
        #expect(near(content.x * twice.scale + twice.offset.width, held.x))
        #expect(near(content.y * twice.scale + twice.offset.height, held.y))
    }

    /// Past the limit the photo comes back to it about the fingers: the point they held is where it was.
    @Test func aPinchPastTheLimitComesBackAboutTheFingers() {
        let finger = CGPoint(x: 100, y: 150)
        let landed = PhotoZoom().pinched(by: 10, about: finger).settled(on: full, within: limits, about: finger)

        #expect(landed.scale == 4)
        #expect(near(landed.offset.width, -300) && near(landed.offset.height, -450), "the held point did not move")

        let centred = PhotoZoom().pinched(by: 10, about: finger).settled(on: full, within: limits)
        #expect(centred.offset != landed.offset, "without the fingers' point the photo would come back about the centre")
    }

    @Test func aPhotoLetGoSmallerOrHardlyLargerGoesBackToItsOwnSize() {
        let smaller = PhotoZoom().pinched(by: 0.4, about: CGPoint(x: 150, y: 300))
        #expect(smaller.settled(on: full, within: limits) == PhotoZoom(), "smaller than it fits is not a place to rest")

        let resting = PhotoZoom().pinched(by: 1.05, about: CGPoint(x: 10, y: 10))
        #expect(resting.settled(on: full, within: limits) == PhotoZoom(), "two fingers resting on a photo do not magnify it")

        let meant = PhotoZoom().pinched(by: 1.2, about: .zero).settled(on: full, within: limits)
        #expect(meant.isZoomed && near(meant.scale, 1.2))
    }

    /// Numbers no finger makes are no place to rest: the photo goes back to its own size.
    @Test func anEndlessPinchLandsOnThePhotosOwnSize() {
        let endless = PhotoZoom().pinched(by: .infinity, about: CGPoint(x: 10, y: 10))

        #expect(endless.settled(on: full, within: limits) == PhotoZoom())
        #expect(PhotoZoom().pinched(by: 0, about: .zero).settled(on: full, within: limits) == PhotoZoom())
    }

    /// At twice its size a photo that fills the page overhangs it by half a page each way, and is carried that far.
    @Test func aCarriedPhotoStopsWhereItsEdgeMeetsThePages() {
        let zoomed = PhotoZoom().pinched(by: 2, about: .zero)

        let within = zoomed.dragged(by: CGSize(width: 120, height: -300)).settled(on: full, within: limits)
        #expect(within.offset == CGSize(width: 120, height: -300))

        let beyond = zoomed.dragged(by: CGSize(width: 900, height: -2000)).settled(on: full, within: limits)
        #expect(beyond.scale == 2 && beyond.offset == CGSize(width: 200, height: -400))
    }

    /// A wide photo is 300 high on an 800 page: at twice its size it is still shorter than the page and stays
    /// centred up and down; at four times it overhangs by 200 each way, not by the page's 1200.
    @Test func aPhotoShorterThanThePageCannotBeCarriedOffIt() {
        let twice = PhotoZoom().pinched(by: 2, about: .zero).dragged(by: CGSize(width: 900, height: 900))
        let landedTwice = twice.settled(on: wide, within: limits)
        #expect(landedTwice.offset == CGSize(width: 200, height: 0))

        let most = PhotoZoom().pinched(by: 4, about: .zero).dragged(by: CGSize(width: -5000, height: -5000))
        let landedMost = most.settled(on: wide, within: limits)
        #expect(landedMost.offset == CGSize(width: -600, height: -200))

        // A pinch that began in the black band above the photo cannot leave the photo below the screen.
        let band = PhotoZoom().pinched(by: 2, about: CGPoint(x: 0, y: -350)).settled(on: wide, within: limits)
        #expect(band.offset.height == 0)
    }
}
