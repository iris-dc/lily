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
        XCTAssertTrue(add.waitForExistence(timeout: 10), "the card offers its management")
        dragToMiddle(add)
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

    /// The Tempelhof Sevens opens on the caller's standing team: teammates with accounts beside a hand-added one,
    /// and the captain takes a real teammate out through the row's menu.
    @MainActor
    func testCaptainRemovesATeammateFromAStandingTeam() {
        tapSignInWithApple()
        openFromHome(app.buttons[MockIDs.tempelhofSevensRow], segment: "Tournaments")
        XCTAssertTrue(app.navigationBars["Tempelhof Sevens"].waitForExistence(timeout: 10))
        // The card's last control: with it on screen the lower rows of the roster are too.
        let add = app.buttons["tournament-add-player"]
        XCTAssertTrue(add.waitForExistence(timeout: 10), "the captain's card offers its management")
        dragToMiddle(add)

        let sam = app.descendants(matching: .any)["participant-row-mock-user-sam"]
        XCTAssertTrue(sam.waitForExistence(timeout: 5), "a teammate with an account has a row")
        app.buttons["tournament-member-menu-mock-user-sam"].tap()
        let remove = app.buttons["tournament-remove-player"]
        XCTAssertTrue(remove.waitForExistence(timeout: 5))
        remove.tap()
        confirm("Remove from team")
        XCTAssertTrue(sam.waitForNonExistence(timeout: 10), "the teammate left the card")
    }

    /// In the pushed Teams list a hand-added player's row leads nowhere: they have no account, so no profile.
    @MainActor
    func testHandAddedPlayerOpensNoProfileFromTheTeamsList() {
        tapSignInWithApple()
        openFromHome(app.buttons[MockIDs.tempelhofSevensRow], segment: "Tournaments")
        XCTAssertTrue(app.navigationBars["Tempelhof Sevens"].waitForExistence(timeout: 10))
        let people = app.descendants(matching: .any)["people-row"]
        XCTAssertTrue(people.waitForExistence(timeout: 10))
        people.tap()

        let handAdded = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'participant-row-manual#'")).firstMatch
        scrollUntilHittable(handAdded)
        handAdded.tap()
        XCTAssertFalse(app.navigationBars["Kuba"].waitForExistence(timeout: 2), "no profile behind a hand-added player")
        XCTAssertTrue(handAdded.exists, "the Teams list stays up")
    }
}
