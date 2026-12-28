import XCTest

/// The owner's management of a group from its detail's menu: the edit sheet and the delete after its question.
/// The caller owns Sunday Padel Crew (`MockGroupFixtures`); the form's identifiers mirror
/// `AccessibilityIdentifiers+Groups`, the menu's two items carry none and are found by their titles.
extension LilyRosterTests {
    private static let crew = "Sunday Padel Crew"

    /// Signs in, opens Sunday Padel Crew from Home and its menu, and answers the item titled `title`.
    @MainActor
    private func ownersMenuItem(_ title: String) -> XCUIElement {
        tapSignInWithApple()
        openFromHome(app.buttons[MockIDs.padelRow], segment: "Groups")
        let more = app.buttons["group-more"]
        XCTAssertTrue(more.waitForExistence(timeout: 10))
        more.tap()
        let item = app.buttons[title]
        XCTAssertTrue(item.waitForExistence(timeout: 5), "the owner's menu offers \(title)")
        return item
    }

    /// Save waits for a change; a new name closes the sheet and heads the detail and the group's row on Home.
    @MainActor
    func testAnOwnerRenamesTheGroupFromItsMenu() {
        ownersMenuItem("Edit").tap()
        XCTAssertTrue(app.navigationBars["Edit group"].waitForExistence(timeout: 10), "Edit opens the group's form")
        let save = app.buttons["create-group-submit"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        XCTAssertFalse(save.isEnabled, "nothing to save until something changed")

        replaceText(in: app.textFields["create-group-name"], with: "Sunday Padel Club")
        assertBecomesEnabled(save, "a changed name is something to save")
        save.tap()
        XCTAssertTrue(app.navigationBars["Edit group"].waitForNonExistence(timeout: 10), "the sheet closes once saved")
        XCTAssertTrue(labelled("Sunday Padel Club").waitForExistence(timeout: 10), "the detail heads with the new name")

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Home"].waitForExistence(timeout: 5))
        let row = app.buttons[MockIDs.padelRow]
        XCTAssertTrue(waitUntil(row, holds: "label CONTAINS %@", "Sunday Padel Club", timeout: 10),
                      "the row behind carries it too: \(row.label)")
    }

    /// The delete asks first and says what goes with the group; confirmed, the detail closes and Home and Chats
    /// drop the group without a refresh.
    @MainActor
    func testAnOwnerDeletesTheGroupAfterTheQuestion() {
        ownersMenuItem("Delete group").tap()
        let question = app.alerts.firstMatch
        XCTAssertTrue(question.waitForExistence(timeout: 5), "deleting asks first")
        XCTAssertTrue(question.staticTexts["Delete \(Self.crew)? Its chat is deleted too."].exists,
                      "the question names the group and what goes with it")
        confirm("Delete group")

        XCTAssertTrue(app.navigationBars["Home"].waitForExistence(timeout: 10), "a deleted group's detail closes")
        XCTAssertTrue(app.buttons[MockIDs.padelRow].waitForNonExistence(timeout: 10), "Home drops the group")
        openChatsTab()
        XCTAssertTrue(app.buttons[MockIDs.padelRow].waitForNonExistence(timeout: 10), "its room leaves Chats with it")
    }
}
