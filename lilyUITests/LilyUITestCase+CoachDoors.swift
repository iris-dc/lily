import XCTest

/// The ways into coaching and the pages the become-a-coach flow opens and ends with, mirrored by hand from
/// `AccessibilityIdentifiers+CoachDoors.swift`, with the titles of the flow's first page, its last look and its
/// end. The door itself is `CoachIDs.become`: the card's start button while the card stands first on Find, the
/// quiet row under the list once the card was put away.
enum CoachDoorIDs {
    static let card = "coach-become-card"
    static let notNow = "coach-become-not-now"
    static let profileRow = "profile-coaching"
    static let intro = "coach-wizard-intro"
    static let previewCard = "coach-preview-card"
    static let previewHours = "coach-preview-hours"
    static let previewEditOffers = "coach-preview-edit-offers"
    static let done = "coach-wizard-done"
    static let doneBlockDays = "coach-done-block-days"
    static let doneOpen = "coach-done-open"
    static let introTitle = "How coaching works"
    static let previewTitle = "This is what players see"
    static let doneTitle = "You are a coach on iskra"
}

/// What the classes that walk the doors into coaching share. In its own file because the base file is at its
/// length limit.
extension LilyUITestCase {
    /// The become-a-coach flow's first page is up: it says how coaching works and asks nothing, so Next is on.
    @MainActor
    func assertTheCoachFlowOpensOnItsFirstPage(_ message: String) {
        XCTAssertTrue(app.navigationBars[CoachDoorIDs.introTitle].waitForExistence(timeout: 10), message)
        XCTAssertTrue(app.descendants(matching: .any)[CoachDoorIDs.intro].waitForExistence(timeout: 5),
                      "the first page says what coaching comes to")
        XCTAssertTrue(labelled("You approve each request").exists, "in plain statements")
        XCTAssertTrue(app.buttons["create-next"].isEnabled, "and asks nothing")
    }

    /// Cancels the flow from its first page: nothing was typed, so it closes without the discard question.
    @MainActor
    func cancelTheCoachFlowOnItsFirstPage() {
        app.buttons["create-cancel"].tap()
        XCTAssertTrue(app.navigationBars[CoachDoorIDs.introTitle].waitForNonExistence(timeout: 5),
                      "nothing was typed: the flow closes at once")
        XCTAssertFalse(app.alerts.firstMatch.exists, "with no draft to be asked about")
    }
}
