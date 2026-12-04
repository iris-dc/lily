import CoreGraphics
import Testing
@testable import lily

@MainActor
@Suite("MapTap")
struct MapTapTests {
    private let sunset = CGPoint(x: 100, y: 300)
    private let doubles = CGPoint(x: 300, y: 300)

    @Test("A tap on a pin, or within MapKit's margin around it, is not the map's")
    func onAPinOrAroundIt() {
        #expect(!MapTap.isClearOfPins(CGPoint(x: 100, y: 280), anchors: [sunset, doubles]))
        #expect(!MapTap.isClearOfPins(CGPoint(x: 100, y: 300 - 46 - 19), anchors: [sunset, doubles]))
        #expect(!MapTap.isClearOfPins(CGPoint(x: 100 + 23 + 19, y: 280), anchors: [sunset, doubles]))
        #expect(!MapTap.isClearOfPins(CGPoint(x: 300 - 23 - 19, y: 260), anchors: [sunset, doubles]))
    }

    @Test("A tap in the room of a pin's title is not the map's")
    func onATitle() {
        #expect(!MapTap.isClearOfPins(CGPoint(x: 100, y: 330), anchors: [sunset, doubles]))
        #expect(!MapTap.isClearOfPins(CGPoint(x: 100 - 84, y: 343), anchors: [sunset, doubles]))
        #expect(!MapTap.isClearOfPins(CGPoint(x: 300 + 84, y: 301), anchors: [sunset, doubles]))
    }

    @Test("A tap past the margin and the title's room is the map's")
    func clearOfThePins() {
        #expect(MapTap.isClearOfPins(CGPoint(x: 100, y: 300 - 46 - 21), anchors: [sunset, doubles]))
        #expect(MapTap.isClearOfPins(CGPoint(x: 100 + 23 + 21, y: 280), anchors: [sunset, doubles]))
        #expect(MapTap.isClearOfPins(CGPoint(x: 100, y: 345), anchors: [sunset, doubles]))
        #expect(MapTap.isClearOfPins(CGPoint(x: 200, y: 320), anchors: [sunset, doubles]))
        #expect(MapTap.isClearOfPins(CGPoint(x: 200, y: 280), anchors: [sunset, doubles]))
    }

    @Test("A map with no pins is all map")
    func noPins() {
        #expect(MapTap.isClearOfPins(CGPoint(x: 100, y: 280), anchors: []))
    }
}
