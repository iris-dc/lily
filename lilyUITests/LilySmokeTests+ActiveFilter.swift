import XCTest

/// The section that says Explore's filter is on, as a control: its words open the filter, the room around its
/// Reset is Reset's, and at the accessibility text sizes the words stand over Reset.
extension LilySmokeTests {
    /// `UIContentSizeCategory.accessibilityExtraExtraExtraLarge`'s raw value, the largest size (AX5).
    private static let largestType = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]

    /// A finger that lands at `offset` of Reset's capsule, just outside it and inside the section, resets and
    /// opens nothing: the room around the capsule is Reset's, not the words'.
    @MainActor
    private func assertNearMissResets(at offset: CGVector, _ side: String) {
        let words = app.buttons["active-filter-open"]
        let reset = app.buttons["active-filter-reset"]
        XCTAssertTrue(reset.waitForExistence(timeout: 5))
        reset.coordinate(withNormalizedOffset: offset).tap()
        XCTAssertTrue(words.waitForNonExistence(timeout: 5), "a near miss \(side) the capsule still resets")
        XCTAssertEqual(app.buttons["events-filter"].value as? String, "Off")
        XCTAssertFalse(app.navigationBars["Filters"].waitForExistence(timeout: 2),
                       "and the filter's form stays closed: the tap \(side) the capsule was Reset's alone")
    }

    /// A tap on the section's words opens the filter's form, as the toolbar's button does, and a finger that lands
    /// just beside Reset's capsule, above it or before it, resets all the same and opens nothing.
    @MainActor
    func testTheFilterSectionOpensTheFilterAndItsResetTakesANearMiss() {
        relaunchAsGuest()
        XCTAssertTrue(app.staticTexts["Pickup at the Cage"].waitForExistence(timeout: 5))
        chooseSport("football")
        let form = app.navigationBars["Filters"]
        XCTAssertTrue(form.waitForNonExistence(timeout: 5), "the sheet has gone")

        let words = app.buttons["active-filter-open"]
        XCTAssertTrue(words.waitForExistence(timeout: 5), "the section says the filter is on")
        XCTAssertTrue(words.label.hasPrefix("Filtered by"), "and reads as one element: \(words.label)")
        let resetLeft = app.buttons["active-filter-reset"].frame.minX
        XCTAssertGreaterThanOrEqual(resetLeft, words.frame.maxX, "Reset stands beside the words, after them")
        words.tap()
        XCTAssertTrue(form.waitForExistence(timeout: 5), "the section's words open the filter")
        app.buttons["Done"].tap()
        XCTAssertTrue(form.waitForNonExistence(timeout: 5))

        assertNearMissResets(at: CGVector(dx: 0.5, dy: -0.1), "above")

        chooseSport("football")
        XCTAssertTrue(form.waitForNonExistence(timeout: 5))
        XCTAssertTrue(words.waitForExistence(timeout: 5), "the section is back")
        // Between the words and the capsule: the gap is Reset's too.
        assertNearMissResets(at: CGVector(dx: -0.1, dy: 0.5), "before")
    }

    /// At the largest text size a row cannot hold the words beside Reset: Reset stands under them, from the
    /// leading edge, and each still does its own.
    @objc @MainActor
    func testTheFilterSectionStandsItsWordsOverResetAtTheLargestTextSize() {
        relaunch(appendingArguments: ["-start-as-guest"] + Self.largestType)
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        chooseSport("football")

        let words = app.buttons["active-filter-open"]
        let reset = app.buttons["active-filter-reset"]
        XCTAssertTrue(words.waitForExistence(timeout: 5), "the section says the filter is on")
        XCTAssertTrue(reset.waitForExistence(timeout: 5))
        XCTAssertGreaterThanOrEqual(reset.frame.minY, words.frame.maxY - 1, "Reset stands under the words")
        XCTAssertLessThan(reset.frame.minX, words.frame.midX, "from the leading edge")
        attachScreenshot(named: "filter-section-largest-type")

        reset.tap()
        XCTAssertTrue(words.waitForNonExistence(timeout: 5), "Reset lifts the filter from there")
        XCTAssertEqual(app.buttons["events-filter"].value as? String, "Off")
    }
}
