import XCTest

/// The coach's sports on the coach profile page, as the mock coach (`-mock-coach`): folded as the event's edit
/// form folds its type. Identifiers mirror `AccessibilityIdentifiers+FoldedTypes` and `interest(_:)`. A test in
/// an extension is discovered only when `@objc`.
extension LilyCoachSetupTests {
    /// The page shows the head of the sports with the coach's own, "See all" beside the search unfolds the rest,
    /// and a sport taken from the rest stays in sight once the list is folded back.
    @objc @MainActor
    func testTheCoachProfileFoldsTheSportsAndKeepsTheChoiceInSight() {
        openCoaching()
        tapAfterScrolling(app.buttons[CoachingIDs.profile])
        XCTAssertTrue(app.navigationBars["Coach profile"].waitForExistence(timeout: 10), "the chip opens the coach profile")

        let toggle = app.buttons["coach-sports-expand"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 10), "the sports are folded behind See all")
        dragToMiddle(toggle)
        let tennis = app.buttons["interest-tennis"]
        XCTAssertTrue(tennis.waitForExistence(timeout: 5), "the head of the list shows")
        XCTAssertTrue(waitUntil(tennis, holds: "isSelected == true"), "with the coach's sport chosen")
        XCTAssertGreaterThan(tennis.frame.width, app.frame.width / 5, "four across the page, as in every form on a phone")
        let hockey = app.buttons["interest-hockey"]
        XCTAssertFalse(hockey.exists, "a sport beyond the head hides while the list is folded")

        toggle.tap()
        XCTAssertTrue(hockey.waitForExistence(timeout: 5), "See all unfolds every sport")
        dragToMiddle(hockey)
        hockey.tap()
        XCTAssertTrue(waitUntil(hockey, holds: "isSelected == true"), "a sport of the rest is taken")

        dragToMiddle(toggle)
        toggle.tap()
        XCTAssertTrue(app.buttons["interest-handball"].waitForNonExistence(timeout: 5), "Show less folds the list back")
        XCTAssertTrue(hockey.waitForExistence(timeout: 5), "and the chosen sport stays in sight")
    }
}
