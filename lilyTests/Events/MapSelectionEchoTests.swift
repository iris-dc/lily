import Foundation
import Testing
@testable import lily

@MainActor
@Suite("MapSelectionEcho")
struct MapSelectionEchoTests {
    private let tap = Date(timeIntervalSince1970: 1_800_000_000)
    private var window: TimeInterval { AppConfig.Events.mapSelectionEchoSeconds }

    @Test("What MapKit reports soon after a tap the map answered is that tap's echo: the deselection and the selection")
    func echoOfATap() {
        let echo = MapSelectionEcho()
        echo.tapAnswered(at: tap)
        #expect(echo.isEcho(at: tap.addingTimeInterval(0.55)))
        #expect(echo.isEcho(at: tap.addingTimeInterval(0.56)))
        #expect(echo.isEcho(at: tap.addingTimeInterval(window)))
    }

    @Test("A report with no tap before it is MapKit's own")
    func noTap() {
        #expect(!MapSelectionEcho().isEcho(at: tap))
    }

    @Test("A report long after the tap is not its echo")
    func late() {
        let echo = MapSelectionEcho()
        echo.tapAnswered(at: tap)
        #expect(!echo.isEcho(at: tap.addingTimeInterval(window + 0.1)))
    }

    @Test("The latest tap is the one a report answers")
    func twoTaps() {
        let echo = MapSelectionEcho()
        echo.tapAnswered(at: tap)
        echo.tapAnswered(at: tap.addingTimeInterval(window))
        #expect(echo.isEcho(at: tap.addingTimeInterval(window + 0.5)))
    }
}
