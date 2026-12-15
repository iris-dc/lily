import XCTest

/// Discover's type filter, the dropdown panel that scrolls. Identifiers mirror `AccessibilityIdentifiers`
/// (`groupsTypeFilter`, `filterPanel`, `filterTypeAny`, `filterType(_:)`). A test in an extension is discovered
/// only when `@objc`.
extension LilyDiscoverTests {
    /// A text size up, where the bubbles are larger: the panel is then taller than any phone, so its last sports
    /// start under the fold whatever the simulator.
    private static let largerType = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXXXL"]

    /// The panel holds every sport and scrolls, and ends above the tab bar. A sport chosen from its last lines is
    /// in sight when the panel is opened again: a choice is never hidden.
    @objc @MainActor
    func testDiscoversTypePanelOpensOnTheChosenSport() {
        relaunch(appendingArguments: ["-start-as-guest"] + Self.largerType)
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        showDiscover()

        let filter = app.buttons["groups-type-filter"]
        XCTAssertTrue(filter.waitForExistence(timeout: 5), "Discover has its type filter")
        XCTAssertEqual(filter.value as? String, "Off")
        filter.tap()
        let any = app.buttons["filter-type-any"]
        XCTAssertTrue(any.waitForExistence(timeout: 5), "the panel drops down on its first sports")
        let panel = app.otherElements["filter-panel"]
        let tabBar = app.tabBars.firstMatch
        XCTAssertTrue(panel.waitForExistence(timeout: 5))
        XCTAssertTrue(tabBar.exists, "Discover keeps the tab bar")
        XCTAssertLessThanOrEqual(panel.frame.maxY, tabBar.frame.minY, "the panel ends above the tab bar")
        let hockey = app.buttons["filter-type-hockey"]
        XCTAssertTrue(hockey.waitForExistence(timeout: 5), "every sport is in the panel")
        XCTAssertFalse(isOnScreenAndHittable(hockey), "the last sports start under the fold, or the walk proves nothing")
        scrollUntilHittable(hockey, "the panel scrolls to its last sports")
        hockey.tap()
        XCTAssertTrue(waitUntil(hockey, holds: "isSelected == true"), "the sport is taken")
        app.buttons["Done"].tap()
        XCTAssertTrue(any.waitForNonExistence(timeout: 5), "the panel has gone")
        XCTAssertEqual(filter.value as? String, "On")

        filter.tap()
        XCTAssertTrue(hockey.waitForExistence(timeout: 5), "the panel drops down again")
        waitUntilHittableAndStill(hockey, timeout: 5)
        XCTAssertTrue(waitUntil(hockey, holds: "isSelected == true"), "and opens with the chosen sport in sight")
        attachScreenshot(named: "discover-type-panel-reopened")
    }
}
