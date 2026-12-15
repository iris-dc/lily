import XCTest

/// A search over the types keeps what is chosen in sight after the matches, by one rule wherever it is typed: in
/// the edit form's list once it stands unfolded, and on the wizard's Type step. Identifiers mirror the draft-type
/// and create-type literals by hand.
extension LilyEventEditTests {
    /// The edit form's list stands unfolded on `unfoldedOn`, the choice at that moment. A type taken from the rest
    /// is the choice a search then keeps, not the one the list unfolded on; cleared, the list is whole again and
    /// folds back around the new choice.
    @MainActor
    func assertTheUnfoldedListsSearchKeepsTheChoiceAsItStands(search: XCUIElement,
                                                              expander: XCUIElement,
                                                              unfoldedOn former: XCUIElement) {
        let padel = app.buttons["draft-type-padel"]
        padel.tap()
        XCTAssertTrue(waitUntil(padel, holds: "isSelected == true"), "the draft takes a type of the rest")
        enter("ten", into: search)
        XCTAssertTrue(app.buttons["draft-type-hockey"].waitForNonExistence(timeout: 5), "the search narrows the list")
        XCTAssertTrue(app.buttons["draft-type-tennis"].exists)
        XCTAssertTrue(padel.exists, "what was chosen since the list unfolded stays in sight while a search is typed")
        XCTAssertFalse(former.exists, "and what it replaced, no match and no longer chosen, does not")

        replaceText(in: search, with: "")
        XCTAssertTrue(app.buttons["draft-type-hockey"].waitForExistence(timeout: 5), "the list is whole again")
        expander.tap()
        XCTAssertTrue(app.buttons["draft-type-hockey"].waitForNonExistence(timeout: 5), "Show less folds the list back")
        XCTAssertTrue(padel.waitForExistence(timeout: 5), "the current choice is never hidden when folded")
        XCTAssertFalse(former.exists, "a type beyond the top three that is not chosen folds away")
    }

    /// The wizard's Type step, entered again with a type chosen: a search shows its matches and then the choice,
    /// and where no name answers, the choice alone under the picker's line.
    @MainActor
    func testTheWizardsTypeSearchKeepsTheChosenTypeInSight() {
        tapSignInWithApple()
        tapCreateMenuItem("New event")
        waitForWizardStep("Event name")
        enter("Type search check", into: app.textFields["create-title"])
        tapNext()
        pickWizardEventType("padel")
        waitForWizardStep("When")
        tapWizardBack(from: "When", to: "Type")

        let padel = app.buttons["create-type-padel"]
        XCTAssertTrue(waitUntil(padel, holds: "isSelected == true"), "the step shows the choice it was left with")
        let search = app.textFields["create-type-search"]
        enter("ten", into: search)
        XCTAssertTrue(app.buttons["create-type-football"].waitForNonExistence(timeout: 5), "the search narrows the page")
        XCTAssertTrue(app.buttons["create-type-tennis"].exists)
        XCTAssertTrue(padel.exists, "the chosen type stays in sight after the matches")
        XCTAssertTrue(padel.isSelected)

        replaceText(in: search, with: "zzz")
        XCTAssertTrue(app.buttons["create-type-tennis"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["No types match your search"].waitForExistence(timeout: 5),
                      "a query no name contains says so")
        XCTAssertTrue(padel.exists, "over the choice, which stays")
    }
}
