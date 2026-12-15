import XCTest

/// Explore's filter as the walks that narrow by a sport reach it. Identifiers mirror `AccessibilityIdentifiers`.
extension LilyUITestCase {
    /// Chooses `type` in Explore's filter form and closes the form, which opens on the common sports.
    @MainActor
    func chooseSport(_ type: String) {
        app.buttons["events-filter"].tap()
        let entry = app.buttons["filter-type-\(type)"]
        XCTAssertTrue(entry.waitForExistence(timeout: 5), "the filter sheet opens on the common sports")
        entry.tap()
        app.buttons["Done"].tap()
    }
}
