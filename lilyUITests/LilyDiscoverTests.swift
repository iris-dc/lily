import XCTest

/// Relevance on Explore against the mock repositories: the groups carousel and Discover come nearest first around the
/// mock position and show each group's place and distance, and a public group is founded with a place that its detail
/// then shows. Identifiers mirror `AccessibilityIdentifiers+Groups`; the mock ids mirror `MockGroupFixtures`.
final class LilyDiscoverTests: LilyUITestCase {
    /// The tiles carry the place and the distance from the mock position; Discover lists the nearest group first and
    /// its cards show the same place line.
    @MainActor
    func testCarouselAndDiscoverShowPlacesAndDistancesNearestFirst() {
        relaunchAsGuest()
        let volley = app.buttons[MockIDs.volleyRow]
        XCTAssertTrue(volley.waitForExistence(timeout: 10), "the carousel shows public groups to a guest")
        XCTAssertTrue(volley.label.contains("Beach Mitte"), "the tile names the place: \(volley.label)")
        XCTAssertTrue(volley.label.contains(" km") || volley.label.contains(" m"), "the tile shows the distance: \(volley.label)")

        showDiscover()
        let firstCard = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'group-row-'")).firstMatch
        XCTAssertTrue(firstCard.waitForExistence(timeout: 10))
        XCTAssertEqual(firstCard.identifier, MockIDs.volleyRow, "the nearest group comes first")
        XCTAssertTrue(firstCard.label.contains("Beach Mitte"), "the card names the place: \(firstCard.label)")
        XCTAssertTrue(app.buttons[MockIDs.kickersRow].exists, "every public group is on Discover")
    }

    /// A public group walks the wizard's six steps — Name, the optional Description, Type and Who can join as
    /// auto-advancing cards, Place, then Permissions with the create button. A public group needs a place, and a
    /// typed name alone is no place (round 5): Next stays off with the pick-a-suggestion hint until a suggestion is
    /// tapped, and the detail and Home then show the new group with its place.
    @MainActor
    func testCreatingAPublicGroupNeedsAPlaceThatTheDetailShows() {
        tapSignInWithApple()
        tapCreateMenuItem("New group")

        let name = "Thursday Runners"
        waitForWizardStep("Group name")
        enter(name, into: app.textFields["create-group-name"])
        tapNext()
        waitForWizardStep("Description")
        tapNext()
        pickWizardCard("create-type-any", on: "Type")
        pickWizardCard("create-visibility-public", on: "Who can join")
        waitForWizardStep("Place")
        let next = app.buttons["create-next"]
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        XCTAssertFalse(next.isEnabled, "a public group without a place cannot advance")

        let place = "Görli Clubhouse"
        enter(place, into: app.textFields["create-group-location-name"])
        let suggestion = app.buttons["create-place-suggestion-0"]
        XCTAssertTrue(suggestion.waitForExistence(timeout: 5), "the typed place must offer a suggestion")
        XCTAssertFalse(next.isEnabled, "free text alone must not enable Next")
        XCTAssertTrue(app.staticTexts["Pick a suggested place or set the spot on the map"].exists,
                      "the hint must say to pick a suggestion or set the spot")
        suggestion.tap()
        assertBecomesEnabled(next, "the picked suggestion completes the page")
        next.tap()
        waitForWizardStep("Permissions")
        let submit = app.buttons["create-group-submit"]
        XCTAssertTrue(submit.waitForExistence(timeout: 5))
        assertBecomesEnabled(submit, "the walked draft must be complete")
        submit.tap()

        XCTAssertTrue(app.navigationBars["Permissions"].waitForNonExistence(timeout: 10), "the wizard must close once created")
        XCTAssertTrue(app.buttons["group-open-chat"].waitForExistence(timeout: 10), "the founder must land in the new group")
        XCTAssertTrue(labelled(name).waitForExistence(timeout: 5), "the detail must be the new group's")
        XCTAssertTrue(labelled(place).waitForExistence(timeout: 5), "the detail must show where the group plays")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Home"].waitForExistence(timeout: 5))
        selectHomeSegment("Groups")
        XCTAssertTrue(labelled(name).waitForExistence(timeout: 10), "the new group must be listed on Home")
    }
}
