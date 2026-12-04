import XCTest

extension LilySmokeTests {
    /// What a touch on the map does to the selected card. The filter leaves the one football pin, so every point
    /// away from it is bare map. A tap there hides the card; so does the first tap of a double tap, which is what
    /// tells the map's own tap from MapKit's (MapKit waits out a double tap and then keeps the selection): the
    /// speed itself is not something a UI test can read. The card's own tap, a tap on the title under the pin, a
    /// pan and a pinch leave the card up. The location button is left out: it asks Core Location, which a test
    /// run does not own (`MapTapGestureTests` covers the controls).
    @MainActor
    func testATapOnTheMapHidesTheSelectedCard() {
        relaunchAsGuest()
        showMap()
        app.buttons["events-filter"].tap()
        let football = app.buttons["filter-type-football"]
        XCTAssertTrue(football.waitForExistence(timeout: 5))
        football.tap()
        app.buttons["Done"].tap()

        let pin = app.descendants(matching: .any)["Sunset 5-a-side"].firstMatch
        let card = app.buttons["map-selected-card"]
        selectOnMap(pin, showing: card)
        bareMap(above: pin).tap()
        XCTAssertTrue(card.waitForNonExistence(timeout: 5), "a tap beside the pins must hide the card")

        selectOnMap(pin, showing: card)
        card.tap()
        XCTAssertTrue(app.navigationBars["Sunset 5-a-side"].waitForExistence(timeout: 5), "the card opens its event")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(card.waitForExistence(timeout: 5), "the card's own tap must not clear the selection")

        waitUntilHittableAndStill(pin)
        pin.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 1)).withOffset(CGVector(dx: 0, dy: 14)).tap()
        XCTAssertFalse(card.waitForNonExistence(timeout: 2), "a tap on the pin's title is MapKit's, not the map's")

        let before = pin.frame
        let start = bareMap(above: pin)
        start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 40, dy: 30)))
        waitUntilHittableAndStill(pin)
        XCTAssertGreaterThan(pin.frame.minX, before.minX, "the map must still pan")
        XCTAssertTrue(card.exists, "a pan must keep the card")

        let panned = pin.frame
        app.maps.firstMatch.pinch(withScale: 1.3, velocity: 1)
        waitUntilHittableAndStill(pin)
        XCTAssertNotEqual(pin.frame, panned, "the map must still zoom")
        XCTAssertTrue(card.exists, "a pinch must keep the card")

        bareMap(above: pin).doubleTap()
        XCTAssertTrue(card.waitForNonExistence(timeout: 5), "the first tap of a double tap must hide the card")
    }

    @MainActor
    private func selectOnMap(_ pin: XCUIElement, showing card: XCUIElement) {
        XCTAssertTrue(pin.waitForExistence(timeout: 10))
        waitUntilHittableAndStill(pin)
        pin.tap()
        XCTAssertTrue(card.waitForExistence(timeout: 5))
    }

    /// A point of the map well clear of the pin and of the title under it.
    @MainActor
    private func bareMap(above pin: XCUIElement) -> XCUICoordinate {
        pin.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0)).withOffset(CGVector(dx: 0, dy: -110))
    }
}
