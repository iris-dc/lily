import XCTest

extension LilySmokeTests {
    /// What a touch on the map does to the selected pin's panel. The filter leaves the one football pin, so every
    /// point away from it is bare map. A tap there hides the panel; so does the first tap of a double tap, which is
    /// what tells the map's own tap from MapKit's (MapKit waits out a double tap and then keeps the selection): the
    /// speed itself is not something a UI test can read. A tap on the title under the pin, a pan and a pinch leave
    /// the panel up. The location button is left out: it asks Core Location, which a test run does not own
    /// (`MapTapGestureTests` covers the controls).
    @MainActor
    func testATapOnTheMapHidesTheSelectedCard() {
        relaunchAsGuest()
        showMap()
        keepOnMap(type: "football")

        let pin = mapPin("Sunset 5-a-side")
        let panel = app.otherElements["map-selected-card"]
        selectOnMap(pin, showing: panel)
        bareMap(above: pin).tap()
        XCTAssertTrue(panel.waitForNonExistence(timeout: 5), "a tap beside the pins must hide the panel")

        selectOnMap(pin, showing: panel)
        pin.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 1)).withOffset(CGVector(dx: 0, dy: 14)).tap()
        XCTAssertFalse(panel.waitForNonExistence(timeout: 2), "a tap on the pin's title is MapKit's, not the map's")

        let before = pin.frame
        let start = bareMap(above: pin)
        start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 40, dy: 30)))
        waitUntilHittableAndStill(pin)
        XCTAssertGreaterThan(pin.frame.minX, before.minX, "the map must still pan")
        XCTAssertTrue(panel.exists, "a pan must keep the panel")

        let panned = pin.frame
        app.maps.firstMatch.pinch(withScale: 1.3, velocity: 1)
        waitUntilHittableAndStill(pin)
        XCTAssertNotEqual(pin.frame, panned, "the map must still zoom")
        XCTAssertTrue(panel.exists, "a pinch must keep the panel")

        bareMap(above: pin).doubleTap()
        XCTAssertTrue(panel.waitForNonExistence(timeout: 5), "the first tap of a double tap must hide the panel")
    }

    /// The panel at rest and pulled up, for a guest: the "+" gives it the room, the grabber shows what the host
    /// wrote and the way to the event's page, the join leads to sign-in, and the close button puts it all back.
    @MainActor
    func testTheMapPanelPullsUpAndSendsAGuestToSignIn() {
        relaunchAsGuest()
        showMap()
        keepOnMap(type: "football")
        let create = app.buttons["events-create"]
        XCTAssertTrue(create.waitForExistence(timeout: 5))

        let pin = mapPin("Sunset 5-a-side")
        let panel = app.otherElements["map-selected-card"]
        selectOnMap(pin, showing: panel)
        XCTAssertTrue(create.waitForNonExistence(timeout: 5), "the + must give the panel its room")
        XCTAssertFalse(app.buttons["map-panel-page"].exists, "at rest the panel keeps its details folded")

        app.buttons["map-panel-grabber"].tap()
        let page = app.buttons["map-panel-page"]
        XCTAssertTrue(page.waitForExistence(timeout: 5), "pulled up, the panel links to the event's page")
        XCTAssertTrue(labelled("Looking for").exists, "pulled up, the panel shows who the host needs")
        page.tap()
        XCTAssertTrue(app.navigationBars["Sunset 5-a-side"].waitForExistence(timeout: 5), "the link opens the event")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(page.waitForExistence(timeout: 5), "back from the event the panel is as it was left")
        XCTAssertFalse(create.waitForExistence(timeout: 2), "back from the event the + still gives the panel its room")

        let join = app.buttons["map-panel-primary"]
        XCTAssertEqual(join.label, "Join")
        join.tap()
        let apple = app.buttons["Continue with Apple"]
        XCTAssertTrue(apple.waitForExistence(timeout: 5), "a guest's join leads to sign-in")
        app.buttons["sign-in-close"].tap()
        XCTAssertTrue(apple.waitForNonExistence(timeout: 5))

        app.buttons["map-panel-close"].tap()
        XCTAssertTrue(panel.waitForNonExistence(timeout: 5), "the close button sends the panel away")
        XCTAssertTrue(create.waitForExistence(timeout: 5), "the + comes back with the panel gone")
    }

    /// The panel under the finger: a drag up pulls it up, a drag down folds it, and a drag down from rest sends it
    /// away; a tap on its words pulls it up again.
    @MainActor
    func testTheMapPanelFollowsADrag() {
        relaunchAsGuest()
        showMap()
        keepOnMap(type: "football")
        let pin = mapPin("Sunset 5-a-side")
        let panel = app.otherElements["map-selected-card"]
        let page = app.buttons["map-panel-page"]
        selectOnMap(pin, showing: panel)

        dragPanel(panel, by: -120)
        XCTAssertTrue(page.waitForExistence(timeout: 5), "a drag up pulls the panel up")
        dragPanel(panel, by: 120)
        XCTAssertTrue(page.waitForNonExistence(timeout: 5), "a drag down folds it")
        XCTAssertTrue(panel.exists, "folded, the panel stays")

        app.staticTexts["Riverside Pitch 2"].firstMatch.tap()
        XCTAssertTrue(page.waitForExistence(timeout: 5), "a tap on the panel's words pulls it up")
        app.buttons["map-panel-grabber"].tap()
        XCTAssertTrue(page.waitForNonExistence(timeout: 5), "the grabber folds it")

        dragPanel(panel, by: 120)
        XCTAssertTrue(panel.waitForNonExistence(timeout: 5), "a drag down from rest sends the panel away")
    }

    /// Drags the panel by its heading, down for a positive distance.
    @MainActor
    private func dragPanel(_ panel: XCUIElement, by distance: CGFloat) {
        let start = panel.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0)).withOffset(CGVector(dx: 0, dy: 40))
        start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: distance)))
    }

    /// A join and a leave from the panel, by the detail's own rules: "Doubles, all levels" starts at 1 of 4 and
    /// unjoined; joined, the caller may invite, and the invite sheet opens over the map.
    @MainActor
    func testTheMapPanelJoinsLeavesAndInvites() {
        tapSignInWithApple()
        openExploreTab()
        showMap()
        keepOnMap(type: "tennis")

        let pin = mapPin("Doubles, all levels")
        let panel = app.otherElements["map-selected-card"]
        selectOnMap(pin, showing: panel)
        let primary = app.buttons["map-panel-primary"]
        let invite = app.buttons["map-panel-invite"]
        XCTAssertEqual(primary.label, "Join")
        XCTAssertTrue(app.staticTexts["3 spots left"].exists)
        XCTAssertFalse(invite.exists, "an outsider may not invite")

        primary.tap()
        XCTAssertTrue(app.buttons["Leave"].waitForExistence(timeout: 5), "a join must turn the control into Leave")
        XCTAssertTrue(app.staticTexts["2 spots left"].waitForExistence(timeout: 5), "the panel shows the server's count")
        XCTAssertTrue(app.buttons["map-panel-directions"].exists)

        XCTAssertTrue(invite.waitForExistence(timeout: 5), "a participant may invite")
        invite.tap()
        XCTAssertTrue(app.navigationBars["Invite people"].waitForExistence(timeout: 5), "the invite sheet opens")
        app.navigationBars["Invite people"].buttons["Done"].tap()
        XCTAssertTrue(app.navigationBars["Invite people"].waitForNonExistence(timeout: 5))

        primary.tap()
        XCTAssertTrue(app.buttons["Join"].waitForExistence(timeout: 5), "a leave must turn the control back into Join")
        XCTAssertTrue(app.staticTexts["3 spots left"].waitForExistence(timeout: 5))
    }

    /// A pin by its title. The panel's heading carries the same words as text, so the pin is asked for by its kind.
    @MainActor
    private func mapPin(_ title: String) -> XCUIElement {
        app.otherElements[title].firstMatch
    }

    /// Leaves the pins of one event type on the map, through the filter sheet.
    @MainActor
    private func keepOnMap(type: String) {
        app.buttons["events-filter"].tap()
        let chip = app.buttons["filter-type-\(type)"]
        XCTAssertTrue(chip.waitForExistence(timeout: 5))
        chip.tap()
        app.buttons["Done"].tap()
    }

    @MainActor
    private func selectOnMap(_ pin: XCUIElement, showing panel: XCUIElement) {
        XCTAssertTrue(pin.waitForExistence(timeout: 10))
        waitUntilHittableAndStill(pin)
        pin.tap()
        XCTAssertTrue(panel.waitForExistence(timeout: 5))
    }

    /// A point of the map well clear of the pin and of the title under it.
    @MainActor
    private func bareMap(above pin: XCUIElement) -> XCUICoordinate {
        pin.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0)).withOffset(CGVector(dx: 0, dy: -110))
    }
}
