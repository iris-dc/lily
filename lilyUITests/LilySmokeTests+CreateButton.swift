import XCTest

/// Where the floating "+" stands on Explore.
extension LilySmokeTests {
    /// The "+" floats over the list's corner with air between it and the tab bar: the two never touch.
    @MainActor
    func testThePlusStandsClearOfTheTabBar() {
        relaunchAsGuest()
        let create = app.buttons["events-create"]
        XCTAssertTrue(create.waitForExistence(timeout: 5))
        waitUntilHittableAndStill(create)
        let home = app.tabBars.buttons["Home"]
        XCTAssertTrue(home.waitForExistence(timeout: 5))
        let air = home.frame.minY - create.frame.maxY
        XCTAssertGreaterThanOrEqual(air, minimumAir, "the + \(create.frame) must stand clear of the tab bar \(home.frame)")
    }

    /// Less than the air the layout gives, so a point of rounding does not fail the test.
    private var minimumAir: CGFloat { 6 }
}
