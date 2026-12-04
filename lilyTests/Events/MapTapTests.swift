import CoreGraphics
import Testing
@testable import lily

@MainActor
@Suite("MapTap")
struct MapTapTests {
    /// A 15-character title: its room is 15 * 6 + 16 = 106 pt wide and one line (34 pt) tall.
    private func pin(_ id: String, x: CGFloat, y: CGFloat = 300, titleLength: Int = 15) -> MapTap.Pin {
        MapTap.Pin(id: id, anchor: CGPoint(x: x, y: y), titleLength: titleLength)
    }

    private var pins: [MapTap.Pin] { [pin("sunset", x: 100), pin("doubles", x: 300)] }

    private func tapped(_ x: CGFloat, _ y: CGFloat, _ pins: [MapTap.Pin]) -> String? {
        MapTap.pin(at: CGPoint(x: x, y: y), pins: pins)
    }

    @Test("A tap on a pin, or within the margin around it, is that pin's")
    func onAPinOrAroundIt() {
        #expect(tapped(100, 280, pins) == "sunset")
        // The body is 46 pt about the centre (100, 280): 257...303; the margin adds 20.
        #expect(tapped(100, 238, pins) == "sunset")
        #expect(tapped(142, 280, pins) == "sunset")
        #expect(tapped(258, 262, pins) == "doubles")
    }

    @Test("A tap on the title under a pin is that pin's, as far as the title is long")
    func onATitle() {
        #expect(tapped(100, 330, pins) == "sunset")
        #expect(tapped(48, 333, pins) == "sunset")
        #expect(tapped(352, 325, pins) == "doubles")
        #expect(tapped(46, 333, pins) == nil, "past the end of a 15-character title")
        #expect(tapped(100, 335, pins) == nil, "under a one-line title")
    }

    @Test("A long title is wider, up to where MapKit wraps it, and then two lines tall")
    func aLongTitle() {
        let long = [pin("long", x: 200, titleLength: 41)]
        #expect(tapped(200 + 84, 330, long) == "long")
        #expect(tapped(200 + 86, 330, long) == nil)
        #expect(tapped(200, 343, long) == "long")
        #expect(tapped(200, 345, long) == nil)
        let short = [pin("short", x: 200, titleLength: 10)]
        #expect(tapped(200 + 37, 330, short) == "short")
        #expect(tapped(200 + 39, 330, short) == nil)
    }

    @Test("A tap past the margin and the title's room is bare map")
    func bareMap() {
        #expect(tapped(100, 236, pins) == nil)
        #expect(tapped(144, 280, pins) == nil)
        #expect(tapped(200, 280, pins) == nil)
        #expect(tapped(100, 280, []) == nil)
    }

    @Test("Where pins crowd, the tap is for the one whose centre is nearest")
    func crowdedPins() {
        // 10 pt apart sideways and 20 pt in height: each body covers the other's centre.
        let upper = pin("upper", x: 100, y: 300)
        let lower = pin("lower", x: 110, y: 320)
        #expect(tapped(100, 280, [upper, lower]) == "upper")
        #expect(tapped(110, 300, [upper, lower]) == "lower")
        #expect(tapped(110, 300, [lower, upper]) == "lower", "the order they come in does not decide")
    }

    @Test("A pin's body counts before a neighbour's title, and a title before a neighbour's margin")
    func bodyThenTitleThenMargin() {
        let upper = pin("upper", x: 100, y: 300)
        // Standing on the upper pin's title: a tap on its body is its own, though the title's pin is as near.
        let below = pin("below", x: 100, y: 345)
        #expect(tapped(100, 312, [upper, below]) == "below")
        // Beside the upper pin's title, its body 30 pt off: the title's end is inside this pin's margin.
        let beside = pin("beside", x: 190, y: 330)
        #expect(tapped(150, 315, [upper, beside]) == "upper")
        #expect(tapped(150, 315, [beside]) == "beside", "alone, the margin takes the tap")
    }
}
