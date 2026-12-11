import XCTest

/// The map's pins and the panel a selected one pulls up.
extension LilyUITestCase {
    /// A pin by its title. The panel's heading carries the same words as text, so the pin is asked for by its kind.
    @MainActor
    func mapPin(_ title: String) -> XCUIElement {
        app.otherElements[title].firstMatch
    }

    /// Brings the map close enough for the fixtures' pins to stand apart.
    @MainActor
    func zoomMapIn() {
        app.maps.firstMatch.pinch(withScale: 3, velocity: 3)
    }

    @MainActor
    func selectOnMap(_ pin: XCUIElement, showing panel: XCUIElement) {
        XCTAssertTrue(pin.waitForExistence(timeout: 10))
        waitUntilHittableAndStill(pin)
        pin.tap()
        XCTAssertTrue(panel.waitForExistence(timeout: 5))
    }
}
