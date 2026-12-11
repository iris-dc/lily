import XCTest

/// The map on a wide window: the panel of a selected pin is a column, and the map beside it stays the map's.
extension LilyIPadTests {
    /// Three games stand on one spot (`-mock-shared-venue`). Their panel pages inside its column: the pages beside
    /// the shown one are cut at the column's sides and take no touch, so a tap on the map where the next page
    /// would lie lets the selection go instead of opening that page's event. In landscape, where the map is
    /// wider than the column.
    @MainActor
    func testAStackedPinsPanelLeavesTheMapBesideItsColumnAlone() {
        relaunch(appendingArguments: ["-start-as-guest", "-mock-shared-venue"])
        XCUIDevice.shared.orientation = .landscapeLeft
        addTeardownBlock { XCUIDevice.shared.orientation = .portrait }
        waitForOrientation(landscape: true)
        let picker = app.segmentedControls["events-presentation"]
        if picker.waitForExistence(timeout: 3) { picker.buttons["map"].tap() }
        let map = app.maps.firstMatch
        XCTAssertTrue(map.waitForExistence(timeout: 10))
        zoomMapIn()

        let panel = app.otherElements["map-selected-card"]
        selectOnMap(mapPin("Tempelhofer Feld"), showing: panel)
        let position = app.staticTexts["1 of 3"]
        XCTAssertTrue(position.waitForExistence(timeout: 5), "the panel says how many stand here")
        let pageLink = app.buttons.matching(identifier: "map-panel-page").firstMatch
        XCTAssertTrue(pageLink.waitForExistence(timeout: 5))
        waitUntilHittableAndStill(pageLink)
        attachScreenshot(named: "ipad-map-pages")

        // Past the column's side, where the second page's capsule would stand if the column did not cut it.
        let beside = CGPoint(x: pageLink.frame.maxX + besideTheColumn, y: pageLink.frame.midY)
        guard beside.x < map.frame.maxX - mapEdgeClearance else {
            XCTFail("the map leaves no room beside the panel's column: \(map.frame) against \(pageLink.frame)")
            return
        }
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: beside.x, dy: beside.y)).tap()
        XCTAssertTrue(position.waitForNonExistence(timeout: 5), "a tap beside the column is a tap on the map")
        XCTAssertFalse(app.navigationBars["Airfield intervals"].waitForExistence(timeout: 2),
                       "and never opens the next page's event")
    }

    /// From the shown page's capsule to a point clear of the column: the capsule stops 56 pt short of the column's
    /// side (the page's padding, the gap, the neighbour's showing edge and the margin).
    private var besideTheColumn: CGFloat { 100 }
    private var mapEdgeClearance: CGFloat { 20 }
}
