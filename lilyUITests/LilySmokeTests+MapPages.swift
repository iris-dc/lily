import XCTest

/// A pin that stands for several things: the pages of its panel. And where the map stands on a detail page.
extension LilySmokeTests {
    /// The `-mock-shared-venue` launch puts three games on one spot. The panel opens on the first with its place
    /// and "1 of 3"; a swipe, a step in the heading, a tap on the next one's edge and a swipe back go through
    /// them, one page at a time; a swipe that starts on a button pages without pressing it; a drag down, from a
    /// button too, sends the panel away. A test sees the pages beside the shown one too (hidden from VoiceOver,
    /// they stay in XCUITest's tree), so the page on screen is told by where its words stand.
    @MainActor
    func testAStackedPinPagesThroughItsEvents() {
        let panel = openTheSharedSpotsPanel()
        let first = app.staticTexts["1 of 3"]
        let second = app.staticTexts["2 of 3"]
        let third = app.staticTexts["3 of 3"]
        XCTAssertTrue(comesOnScreen(first), "the panel says how many stand here")
        XCTAssertTrue(isOnScreen(app.staticTexts["Sunrise yoga"]))
        XCTAssertFalse(isOnScreen(second), "the next page shows its edge only")
        attachScreenshot(named: "map-pages-first")

        drag(from: app.staticTexts["Sunrise yoga"], by: CGVector(dx: -200, dy: 0))
        XCTAssertTrue(comesOnScreen(second), "a swipe brings the next one over")
        XCTAssertTrue(isOnScreen(app.staticTexts["Airfield intervals"]))
        XCTAssertFalse(isOnScreen(first))
        attachScreenshot(named: "map-pages-second")

        // A short swipe that starts and ends on the wide "Event page" capsule: it pages, and presses nothing.
        let pageLink = onScreen(app.buttons.matching(identifier: "map-panel-page"))
        XCTAssertNotNil(pageLink, "the shown page offers the way to the event's page")
        if let pageLink { drag(from: pageLink, by: CGVector(dx: -90, dy: 0)) }
        XCTAssertTrue(comesOnScreen(third), "a swipe that starts on a button pages too")
        XCTAssertFalse(app.navigationBars["Airfield intervals"].waitForExistence(timeout: 2), "and does not press the button")
        XCTAssertTrue(isOnScreen(app.staticTexts["Kickabout on the field"]))
        drag(from: app.staticTexts["Kickabout on the field"], by: CGVector(dx: -200, dy: 0))
        XCTAssertTrue(isOnScreen(third), "nothing stands after the last")

        drag(from: app.staticTexts["Kickabout on the field"], by: CGVector(dx: 200, dy: 0))
        XCTAssertTrue(comesOnScreen(second), "a swipe the other way goes back")
        let previous = onScreen(app.buttons.matching(NSPredicate(format: "label == %@", "Previous")))
        XCTAssertNotNil(previous, "the shown page's heading steps too")
        previous?.tap()
        XCTAssertTrue(comesOnScreen(first))

        // The second page's edge shows at the screen's trailing side: a tap there brings it over.
        app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: app.frame.maxX - 8, dy: first.frame.midY + 80))
            .tap()
        XCTAssertTrue(comesOnScreen(second), "a tap on the neighbour's edge steps to it")
        XCTAssertTrue(panel.exists, "paging never sends the panel away")

        // The drag comes before the panel's controls: one that sets off on a button carries the panel all the same.
        let shownLink = onScreen(app.buttons.matching(identifier: "map-panel-page"))
        XCTAssertNotNil(shownLink)
        if let shownLink { drag(from: shownLink, by: CGVector(dx: 0, dy: 260)) }
        XCTAssertTrue(panel.waitForNonExistence(timeout: 5), "a drag down sends the panel away, whichever page shows")
        XCTAssertFalse(app.navigationBars["Airfield intervals"].waitForExistence(timeout: 2), "and presses nothing on its way")
    }

    /// Launches with three games on one spot and selects its pin on the map.
    @MainActor
    private func openTheSharedSpotsPanel() -> XCUIElement {
        relaunch(appendingArguments: ["-start-as-guest", "-mock-shared-venue"])
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        showMap()
        zoomMapIn()
        let panel = app.otherElements["map-selected-card"]
        selectOnMap(mapPin("Tempelhofer Feld"), showing: panel)
        return panel
    }

    /// The map of the place stands under the facts, above the people, on a game's page and on a tournament's.
    @MainActor
    func testTheMapStandsUnderTheFactsOnADetailPage() {
        relaunchAsGuest()
        let card = app.staticTexts["Sunset 5-a-side"]
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        card.tap()
        assertTheMapStandsAboveThePeople(app.buttons["event-detail-map"])

        app.navigationBars.buttons.firstMatch.tap()
        let cup = app.buttons[MockIDs.kickersCupRow]
        XCTAssertTrue(cup.waitForExistence(timeout: 5))
        cup.tap()
        assertTheMapStandsAboveThePeople(app.buttons["tournament-detail-map"])
    }

    @MainActor
    private func assertTheMapStandsAboveThePeople(_ map: XCUIElement) {
        XCTAssertTrue(map.waitForExistence(timeout: 10), "the page shows where it is")
        let people = app.descendants(matching: .any)["people-row"].firstMatch
        XCTAssertTrue(people.waitForExistence(timeout: 5))
        XCTAssertLessThanOrEqual(map.frame.maxY, people.frame.minY, "the map stands with the facts, above the people")
    }

    /// Whether the element's middle is on the screen: what tells the shown page from its neighbours.
    @MainActor
    private func isOnScreen(_ element: XCUIElement) -> Bool {
        guard element.exists else { return false }
        let frame = element.frame
        return !frame.isEmpty && app.frame.contains(CGPoint(x: frame.midX, y: frame.midY))
    }

    @MainActor
    private func comesOnScreen(_ element: XCUIElement, timeout: TimeInterval = 5) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            if isOnScreen(element) { return true }
            usleep(100_000)
        } while Date() < deadline
        return false
    }

    /// The one of the query's elements that is on the screen: the shown page's.
    @MainActor
    private func onScreen(_ query: XCUIElementQuery) -> XCUIElement? {
        query.allElementsBoundByIndex.first(where: isOnScreen)
    }

    /// A drag that starts on the middle of an element of the shown page.
    @MainActor
    private func drag(from element: XCUIElement, by offset: CGVector) {
        let frame = element.frame
        let start = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: frame.midX, dy: frame.midY))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(offset))
    }
}
