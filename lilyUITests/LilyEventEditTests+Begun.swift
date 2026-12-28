import XCTest

/// The host's edit of a game that began (`-mock-begun-game`: "Thursday futsal", hosted by the caller, started an
/// hour before the launch). A game that began is no longer among the upcoming ones on Home or Explore: its host
/// finds it in the history, as on the backend. The history stands in the profile's sheet, and a sheet presents no
/// other: the form is a page of that sheet's stack.
extension LilyEventEditTests {
    /// The form shows the start as it is stored, with no picker to move it, and says why; the title still changes,
    /// and Save takes it to the detail. The edit puts the game back on no list of upcoming games.
    @MainActor
    func testAGameThatBeganKeepsItsStartAndTakesANewTitle() {
        relaunch(appending: "-mock-begun-game")
        tapSignInWithApple()
        openBegunGameFromActivity()
        openEditSheet()

        XCTAssertFalse(app.buttons["create-cancel"].exists,
                       "the form is a page of the profile's sheet, left by the bar's back button: no sheet of its own")
        let start = app.descendants(matching: .any)["create-fixed-start"].firstMatch
        XCTAssertTrue(start.waitForExistence(timeout: 5), "a game that began shows its start")
        XCTAssertTrue(start.label.hasPrefix("When"), "the row is the start's, under the picker's own title: \(start.label)")
        XCTAssertFalse(app.datePickers.firstMatch.exists, "and offers no picker to move it")
        XCTAssertTrue(labelled("The event has started, so its start can't change.").waitForExistence(timeout: 5),
                      "the section says why")

        let save = app.buttons["create-submit"]
        XCTAssertFalse(save.isEnabled, "nothing to save until something changed")
        replaceText(in: app.textFields["create-title"], with: "Thursday futsal, hall two")
        assertBecomesEnabled(save, "the title of a game that began can still change")
        save.tap()
        XCTAssertTrue(app.navigationBars["Edit event"].waitForNonExistence(timeout: 10), "the sheet must close once saved")
        XCTAssertTrue(app.staticTexts["Thursday futsal, hall two"].waitForExistence(timeout: 5),
                      "the detail must show the new title")

        closeProfileSheet()
        openHomeTab()
        let onHome = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Thursday futsal'"))
        XCTAssertFalse(onHome.firstMatch.waitForExistence(timeout: 3),
                       "the edit of a game that began puts it among no upcoming games")
    }

    /// Profile, Activity, the row of the game the caller hosts: the latest that began, so it leads the history.
    @MainActor
    private func openBegunGameFromActivity() {
        openProfileSheet()
        let activity = app.buttons["profile-activity"]
        XCTAssertTrue(activity.waitForExistence(timeout: 5), "the signed-in profile root offers the history")
        activity.tap()
        XCTAssertTrue(app.navigationBars["Activity"].waitForExistence(timeout: 5))
        let game = app.descendants(matching: .any)["shared-event-row-mock-event-hosted"]
        XCTAssertTrue(game.waitForExistence(timeout: 5), "the game that began an hour ago is in the history")
        XCTAssertTrue(game.label.contains("Thursday futsal"), "the row shows the game: \(game.label)")
        XCTAssertTrue(game.label.contains("Started"), "an hour in, with no finish, all it says is that it began: \(game.label)")
        game.tap()
    }
}
