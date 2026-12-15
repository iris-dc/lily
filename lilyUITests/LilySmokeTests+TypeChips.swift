import XCTest

/// The sport chips a type picker draws at the accessibility text sizes, in Explore's filter form. Identifiers
/// mirror `AccessibilityIdentifiers` (`filterTypeAny`, `filterType(_:)`). A test in an extension is discovered only
/// when `@objc`.
extension LilySmokeTests {
    private static let largestTypeForChips = ["-UIPreferredContentSizeCategoryName",
                                              "UICTContentSizeCategoryAccessibilityXXXL"]

    /// The chips of one flow are one height, whatever glyph each carries: a tall figure, a low one, or the
    /// asterisk of "Any type".
    @objc @MainActor
    func testTheSportChipsAreOneHeightAtTheLargestTextSize() {
        relaunch(appendingArguments: ["-start-as-guest"] + Self.largestTypeForChips)
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        app.buttons["events-filter"].tap()
        let any = app.buttons["filter-type-any"]
        XCTAssertTrue(any.waitForExistence(timeout: 5), "the form opens on its sports, as chips")
        XCTAssertGreaterThan(any.frame.height, 50, "the largest text size was applied, or the walk proves nothing")
        for sport in ["football", "basketball", "tennis"] {
            let chip = app.buttons["filter-type-\(sport)"]
            XCTAssertTrue(chip.waitForExistence(timeout: 5))
            XCTAssertEqual(chip.frame.height, any.frame.height, accuracy: 0.5, "\(sport) stands as tall as Any type")
        }
        attachScreenshot(named: "sport-chips-largest-type")
    }
}
