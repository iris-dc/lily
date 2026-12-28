import XCTest

/// The wizard's map chooses a spot only by the person's hand: a move of the map, or Done over the proposed
/// position (the smoke walk's part). Identifiers mirror the create literals by hand.
extension LilyEventEditTests {
    /// The Place step proposes the caller's position. Opening the map over it and leaving by Back is no choice;
    /// a drag is one, and Back keeps it as Done would.
    @MainActor
    func testTheWizardsMapChoosesNoSpotByItself() {
        tapSignInWithApple()
        tapCreateMenuItem("New event")
        waitForWizardStep("Event name")
        enter("Map arrival", into: app.textFields["create-title"])
        walkWizardNameToPlace()
        let row = app.descendants(matching: .any)["create-pick-on-map"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertTrue(text(of: row).contains("Not set"), "a proposed position is no chosen spot")

        openWizardMap(from: row)
        leaveWizardMapByBack()
        XCTAssertFalse(waitUntil(row, holds: "label CONTAINS %@ OR value CONTAINS %@", "Spot set", "Spot set", timeout: 2),
                       "the map's own arrival must choose nothing")

        let map = openWizardMap(from: row)
        let target = map.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4))
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
            .press(forDuration: 0.2, thenDragTo: target, withVelocity: .default, thenHoldForDuration: 0.3)
        waitUntilHittableAndStill(map)
        leaveWizardMapByBack()
        XCTAssertTrue(waitUntil(row, holds: "label CONTAINS %@ OR value CONTAINS %@", "Spot set", "Spot set"),
                      "a dragged spot is the person's choice, whichever way the map is left")
    }

    @MainActor
    @discardableResult
    private func openWizardMap(from row: XCUIElement) -> XCUIElement {
        row.tap()
        XCTAssertTrue(app.navigationBars["Where is it?"].waitForExistence(timeout: 5), "the map row must push the picker")
        let map = app.maps.firstMatch
        XCTAssertTrue(map.waitForExistence(timeout: 5))
        waitUntilHittableAndStill(map)
        return map
    }

    /// The bar's back button carries the step's title, or plain "Back" where the bar has no room for it.
    @MainActor
    private func leaveWizardMapByBack() {
        app.navigationBars["Where is it?"].buttons.firstMatch.tap()
        waitForWizardStep("Place")
    }
}
