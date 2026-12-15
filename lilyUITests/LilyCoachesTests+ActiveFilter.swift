import XCTest

/// The section that says Find's filter is on, as a control.
extension LilyCoachesTests {
    /// A tap on the section's words opens Find's filter form, as the toolbar's button does.
    @MainActor
    func testTheFilterSectionOpensFindsFilter() {
        relaunchAsGuest()
        openCoachesTab()
        XCTAssertTrue(app.buttons[CoachIDs.lenaRow].waitForExistence(timeout: 10))
        app.buttons[CoachIDs.filter].tap()
        let form = app.navigationBars["Filters"]
        XCTAssertTrue(form.waitForExistence(timeout: 5))
        app.buttons["filter-type-tennis"].tap()
        app.buttons[CoachIDs.filterSubmit].tap()
        XCTAssertTrue(form.waitForNonExistence(timeout: 5), "the sheet has gone")

        let words = app.buttons["active-filter-open"]
        XCTAssertTrue(words.waitForExistence(timeout: 5), "the section says the filter is on")
        XCTAssertTrue(words.label.contains("Tennis"), "and names what narrows the list: \(words.label)")
        words.tap()
        XCTAssertTrue(form.waitForExistence(timeout: 5), "the section's words open Find's filter")
    }
}
