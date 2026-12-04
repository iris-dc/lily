import XCTest

extension LilySmokeTests {
    /// What a touch on the map does to the selected pin's panel. Zoomed in, "Hills ride" stands clear of every other
    /// pin, so the points around it are bare map. A tap there hides the panel; so does the first tap of a double tap, which is
    /// what tells the map's own tap from MapKit's (MapKit waits out a double tap and then keeps the selection): the
    /// speed itself is not something a UI test can read. A tap on the title under the pin, a pan and a pinch leave
    /// the panel up. The location button is left out: it asks Core Location, which a test run does not own
    /// (`MapTapGestureTests` covers the controls).
    @MainActor
    func testATapOnTheMapHidesTheSelectedCard() {
        relaunchAsGuest()
        showMap()
        zoomMapIn()

        let pin = mapPin("Hills ride")
        let panel = app.otherElements["map-selected-card"]
        selectOnMap(pin, showing: panel)
        bareMap(above: pin).tap()
        XCTAssertTrue(panel.waitForNonExistence(timeout: 5), "a tap beside the pins must hide the panel")

        selectOnMap(pin, showing: panel)
        pin.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 1)).withOffset(CGVector(dx: 0, dy: 14)).tap()
        XCTAssertFalse(panel.waitForNonExistence(timeout: 2), "a tap on the pin's title is the pin's, not bare map")

        let before = pin.frame
        let start = bareMap(above: pin)
        // Up and towards the middle of the map: the pin stays clear of the panel under it, and the pinch after it
        // cannot push the pin off the screen.
        start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: -40, dy: -30)))
        waitUntilHittableAndStill(pin)
        XCTAssertLessThan(pin.frame.minX, before.minX, "the map must still pan")
        XCTAssertTrue(panel.exists, "a pan must keep the panel")

        let panned = pin.frame
        app.maps.firstMatch.pinch(withScale: 1.3, velocity: 1)
        waitUntilHittableAndStill(pin)
        XCTAssertNotEqual(pin.frame, panned, "the map must still zoom")
        XCTAssertTrue(panel.exists, "a pinch must keep the panel")

        let pinched = pin.frame
        bareMap(above: pin).doubleTap()
        XCTAssertTrue(panel.waitForNonExistence(timeout: 5), "the first tap of a double tap must hide the panel")
        waitUntilHittableAndStill(pin)
        XCTAssertNotEqual(pin.frame, pinched, "a double tap must still zoom the map")
    }

    /// MapKit answers a tap on its "Legal" link itself, by where the tap fell and with no control there to take the
    /// touch: the map's own tap must still be heard on it.
    @MainActor
    func testTheMapsLegalLinkStillOpens() {
        relaunchAsGuest()
        showMap()
        let legal = labelled("Legal")
        XCTAssertTrue(legal.waitForExistence(timeout: 10))
        legal.tap()
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 10), "the link leaves the app for the page")
    }

    /// The panel at rest and pulled up, for a guest: the "+" gives it the room, the way to the event's page is there
    /// from the start, the grabber shows what the host wrote, the join leads to sign-in, and the close button puts
    /// it all back.
    @MainActor
    func testTheMapPanelPullsUpAndSendsAGuestToSignIn() {
        relaunchAsGuest()
        showMap()
        zoomMapIn()
        let create = app.buttons["events-create"]
        XCTAssertTrue(create.waitForExistence(timeout: 5))

        let pin = mapPin("Hills ride")
        let panel = app.otherElements["map-selected-card"]
        selectOnMap(pin, showing: panel)
        XCTAssertTrue(waitUntilNotHittable(create), "the + must give the panel its room")
        let page = app.buttons["map-panel-page"]
        let details = labelled("60 km with two proper climbs")
        XCTAssertTrue(page.exists, "at rest the panel already links to the event's page")
        XCTAssertFalse(details.exists, "at rest the panel keeps its details folded")

        app.buttons["map-panel-grabber"].tap()
        XCTAssertTrue(details.waitForExistence(timeout: 5), "pulled up, the panel shows what the host wrote")
        page.tap()
        XCTAssertTrue(app.navigationBars["Hills ride"].waitForExistence(timeout: 5), "the link opens the event")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(details.waitForExistence(timeout: 5), "back from the event the panel is as it was left")
        XCTAssertTrue(staysNotHittable(create), "back from the event the + still gives the panel its room")

        let join = app.buttons["map-panel-primary"]
        XCTAssertEqual(join.label, "Join")
        join.tap()
        let apple = app.buttons["Continue with Apple"]
        XCTAssertTrue(apple.waitForExistence(timeout: 5), "a guest's join leads to sign-in")
        app.buttons["sign-in-close"].tap()
        XCTAssertTrue(apple.waitForNonExistence(timeout: 5))

        app.buttons["map-panel-close"].tap()
        XCTAssertTrue(panel.waitForNonExistence(timeout: 5), "the close button sends the panel away")
        waitUntilHittableAndStill(create)
    }

    /// The "+" stays in the tree while the panel is up (it fades, and a menu cannot be hidden from the tree), so
    /// what tells it gone is that a touch no longer reaches it.
    @MainActor
    private func waitUntilNotHittable(_ element: XCUIElement, timeout: TimeInterval = 5) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while isOnScreenAndHittable(element), Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        return !isOnScreenAndHittable(element)
    }

    /// Whether nothing brings the element back within reach for a while: a pop is still running when the screen
    /// under it first counts as there.
    @MainActor
    private func staysNotHittable(_ element: XCUIElement, for duration: TimeInterval = 2) -> Bool {
        let deadline = Date().addingTimeInterval(duration)
        while Date() < deadline {
            if isOnScreenAndHittable(element) { return false }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        return true
    }

    /// The panel under the finger: a drag up pulls it up, a drag down folds it, and a drag down from rest sends it
    /// away; a tap on its words pulls it up again.
    @MainActor
    func testTheMapPanelFollowsADrag() {
        relaunchAsGuest()
        showMap()
        zoomMapIn()
        let pin = mapPin("Hills ride")
        let panel = app.otherElements["map-selected-card"]
        let details = labelled("60 km with two proper climbs")
        selectOnMap(pin, showing: panel)

        dragPanel(panel, by: -120)
        XCTAssertTrue(details.waitForExistence(timeout: 5), "a drag up pulls the panel up")
        dragPanel(panel, by: 120)
        XCTAssertTrue(details.waitForNonExistence(timeout: 5), "a drag down folds it")
        XCTAssertTrue(panel.exists, "folded, the panel stays")

        labelled("Old Mill Car Park").tap()
        XCTAssertTrue(details.waitForExistence(timeout: 5), "a tap on the panel's words pulls it up")
        app.buttons["map-panel-grabber"].tap()
        XCTAssertTrue(details.waitForNonExistence(timeout: 5), "the grabber folds it")

        dragPanel(panel, by: 120)
        XCTAssertTrue(panel.waitForNonExistence(timeout: 5), "a drag down from rest sends the panel away")
    }

    /// A game its host wrote nothing about has nothing to pull up: no grabber to press, the way to its page all the
    /// same, and after a drag up and a tap on its words one drag down still sends it away.
    @MainActor
    func testAMapPanelWithNothingToPullUpStaysAtRest() {
        relaunchAsGuest()
        showMap()
        keepOnMap(type: "climbing")
        let panel = app.otherElements["map-selected-card"]
        selectOnMap(mapPin("Bouldering intro"), showing: panel)
        XCTAssertTrue(app.buttons["map-panel-page"].exists, "the way to the event's page is there")
        XCTAssertFalse(app.buttons["map-panel-grabber"].exists, "with nothing to show there is nothing to pull up")

        dragPanel(panel, by: -120)
        labelled("Crux Climbing").tap()
        XCTAssertFalse(panel.waitForNonExistence(timeout: 1), "a drag up and a tap leave the panel as it is")
        dragPanel(panel, by: 120)
        XCTAssertTrue(panel.waitForNonExistence(timeout: 5), "one drag down sends the panel away")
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

    /// Tournaments stand on the map under the trophy with a panel of their own: an individual joins in one tap and
    /// may then invite; a team is sent to the tournament's page, where its name is asked for.
    @MainActor
    func testTheMapPanelEntersATournament() {
        tapSignInWithApple()
        openExploreTab()
        showMap()
        zoomMapIn()

        let panel = app.otherElements["map-selected-card"]
        let primary = app.buttons["map-panel-primary"]
        selectOnMap(mapPin("Moabit Badminton Open"), showing: panel)
        XCTAssertEqual(primary.label, "Join tournament")
        XCTAssertTrue(labelled("0 of 8 players").exists)
        primary.tap()
        XCTAssertTrue(labelled("1 of 8 players").waitForExistence(timeout: 5), "the panel shows the server's count")
        XCTAssertTrue(app.staticTexts["You're in"].waitForExistence(timeout: 5), "an entrant is told so")
        let invite = app.buttons["map-panel-invite"]
        XCTAssertTrue(invite.waitForExistence(timeout: 5), "an entrant may invite")
        invite.tap()
        XCTAssertTrue(app.navigationBars["Invite people"].waitForExistence(timeout: 5), "the invite sheet opens")
        app.navigationBars["Invite people"].buttons["Done"].tap()
        XCTAssertTrue(app.navigationBars["Invite people"].waitForNonExistence(timeout: 5))
        app.buttons["map-panel-close"].tap()
        XCTAssertTrue(panel.waitForNonExistence(timeout: 5))

        // "Kickers Cup" stands half over a game's pin, down and to its left: a tap on the cup's far side is the
        // cup's, and stays the cup's whatever MapKit makes of the same tap and once the map has moved.
        let cup = mapPin("Kickers Cup")
        XCTAssertTrue(cup.waitForExistence(timeout: 5))
        cup.coordinate(withNormalizedOffset: CGVector(dx: 0.75, dy: 0.25)).tap()
        XCTAssertTrue(panel.waitForExistence(timeout: 5))
        XCTAssertEqual(primary.label, "Join with your team")
        XCTAssertFalse(app.buttons["Leave"].waitForExistence(timeout: 2), "MapKit's late pick must not take the panel over")
        // A tap on a pin already selected is where MapKit would hand the selection to the pin under it.
        cup.coordinate(withNormalizedOffset: CGVector(dx: 0.75, dy: 0.25)).tap()
        XCTAssertFalse(app.buttons["Leave"].waitForExistence(timeout: 2), "a second tap on the cup must keep the cup")
        XCTAssertEqual(primary.label, "Join with your team")
        let bare = cup.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0)).withOffset(CGVector(dx: 60, dy: -120))
        bare.press(forDuration: 0.1, thenDragTo: bare.withOffset(CGVector(dx: 30, dy: 20)))
        XCTAssertFalse(panel.waitForNonExistence(timeout: 2), "a pan after it must not drop the panel")
        XCTAssertEqual(primary.label, "Join with your team")
        primary.tap()
        XCTAssertTrue(app.navigationBars["Kickers Cup"].waitForExistence(timeout: 5), "a team is entered on the page")
    }

    /// A pin by its title. The panel's heading carries the same words as text, so the pin is asked for by its kind.
    @MainActor
    private func mapPin(_ title: String) -> XCUIElement {
        app.otherElements[title].firstMatch
    }

    /// Brings the map close enough for the fixtures' pins to stand apart.
    @MainActor
    private func zoomMapIn() {
        app.maps.firstMatch.pinch(withScale: 3, velocity: 3)
    }

    /// Leaves the games of one type on the map, through the filter sheet; the tournaments' pins stay. The less
    /// common types are folded behind the sheet's "See all".
    @MainActor
    private func keepOnMap(type: String) {
        app.buttons["events-filter"].tap()
        let chip = app.buttons["filter-type-\(type)"]
        if !chip.waitForExistence(timeout: 2) {
            app.buttons["filter-type-expand"].tap()
        }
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
