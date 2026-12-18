import XCTest

/// The panel of a pin whose spot the filter narrows: the page it shows stays the same game when the filter is
/// lifted and other games come before it on the spot.
extension LilySmokeTests {
    /// The `-mock-shared-venue` launch puts three games on one spot, one of them football. With football chosen
    /// the pin stands for that game alone and its panel shows it; Reset on the map's own section brings the other
    /// two back before it, and the panel still shows the football game, now the third of three, with its own
    /// controls. A test sees the pages beside the shown one too, so the page on screen is told by where its
    /// words stand.
    @objc @MainActor
    func testThePanelKeepsItsGameWhenTheFilterIsLifted() {
        relaunch(appendingArguments: ["-start-as-guest", "-mock-shared-venue"])
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        chooseSport("football")
        showMap()
        zoomMapIn()
        let panel = app.otherElements["map-selected-card"]
        selectOnMap(mapPin("Kickabout on the field"), showing: panel)
        let kickabout = app.staticTexts["Kickabout on the field"]
        XCTAssertTrue(standsOnScreen(kickabout), "the panel shows the one football game of the spot")
        XCTAssertFalse(app.staticTexts["1 of 1"].exists, "one game needs no steps")

        let reset = app.buttons["active-filter-reset"]
        XCTAssertTrue(reset.waitForExistence(timeout: 5), "the map says the filter is on, and lifts it")
        reset.tap()

        let third = app.staticTexts["3 of 3"]
        XCTAssertTrue(third.waitForExistence(timeout: 5), "the spot holds its three games again")
        XCTAssertTrue(standsOnScreen(third) && standsOnScreen(kickabout),
                      "the panel still shows the game it showed, the third on the spot now")
        XCTAssertFalse(standsOnScreen(app.staticTexts["1 of 3"]), "the first game did not take the page")
        XCTAssertFalse(standsOnScreen(app.staticTexts["Sunrise yoga"]))
        attachScreenshot(named: "map-panel-after-reset")
    }

    /// Whether the element's middle is on the screen: what tells the shown page from its neighbours.
    @MainActor
    private func standsOnScreen(_ element: XCUIElement) -> Bool {
        guard element.waitForExistence(timeout: 2) else { return false }
        let frame = element.frame
        return !frame.isEmpty && app.frame.contains(CGPoint(x: frame.midX, y: frame.midY))
    }
}
