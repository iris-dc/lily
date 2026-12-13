import XCTest

/// The profile's row into coaching. In its own file because the class is at its length limit; a test declared in
/// an extension is discovered by XCTest only when it is `@objc`.
extension LilyProfileTests {
    /// The door into coaching that is always there: for a caller who is no coach the profile's row reads "Coach on
    /// iskra"; it lowers the sheet, shows the Coaches tab and starts the become-a-coach flow on its first page.
    /// Cancelled there, where nothing was typed, the flow closes without a question, on Find.
    @objc @MainActor
    func testTheCoachingRowOnProfileStartsTheCoachFlow() {
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        openProfileSheet()
        let row = app.buttons[CoachDoorIDs.profileRow]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "a caller the backend said is no coach is offered the door")
        XCTAssertTrue(row.label.contains("Coach on iskra"), "under the door's own name: \(row.label)")
        tapAfterScrolling(row)

        assertTheCoachFlowOpensOnItsFirstPage("the row starts the flow")
        cancelTheCoachFlowOnItsFirstPage()
        XCTAssertTrue(app.navigationBars["Coaches"].waitForExistence(timeout: 5), "over the Coaches tab")
        XCTAssertFalse(app.navigationBars["Profile"].exists, "with the profile sheet gone")
        XCTAssertTrue(coachPane(.find).isSelected, "on Find, where the door's card stands")
        XCTAssertTrue(app.descendants(matching: .any)[CoachDoorIDs.card].waitForExistence(timeout: 5))
    }
}
