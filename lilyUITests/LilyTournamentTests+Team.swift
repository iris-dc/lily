import XCTest

/// The Your team card on the tournament detail: the caller's own team managed in place.
extension LilyTournamentTests {
    /// Naming a team shows the card, Add player grows the roster with a hand-added name, and the member's menu takes
    /// them out again through the centered confirmation.
    @MainActor
    func testOwnTeamCardAddsAndRemovesAHandAddedPlayer() {
        tapSignInWithApple()
        openKickersCup()
        createTeam(named: "Late Bloomers")
        XCTAssertTrue(app.descendants(matching: .any)["tournament-team-card"].waitForExistence(timeout: 10),
                      "the caller's team has its card on the detail")

        let add = app.buttons["tournament-add-player"]
        scrollUntilHittable(add)
        add.tap()
        XCTAssertTrue(app.navigationBars["Add player"].waitForExistence(timeout: 5))
        enter("Ola Zimna", into: app.textFields["tournament-player-name"])
        let submit = app.buttons["tournament-player-submit"]
        assertBecomesEnabled(submit, "two characters name a player")
        submit.tap()
        XCTAssertTrue(app.navigationBars["Add player"].waitForNonExistence(timeout: 10),
                      "the sheet closes on the fresh detail")
        XCTAssertTrue(labelled("Ola Zimna").waitForExistence(timeout: 10), "the hand-added player is on the card")

        let menu = app.buttons
            .matching(NSPredicate(format: "identifier BEGINSWITH 'tournament-member-menu-manual#'")).firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: 5), "a hand-added member still offers management")
        menu.tap()
        let remove = app.buttons["tournament-remove-player"]
        XCTAssertTrue(remove.waitForExistence(timeout: 5))
        remove.tap()
        confirm("Remove from team")
        XCTAssertTrue(labelled("Ola Zimna").waitForNonExistence(timeout: 10), "the player left the card")
    }
}
