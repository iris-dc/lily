import XCTest

/// Activity's finished coach sessions, mirrored by hand from `AccessibilityIdentifiers+Profile.swift`, with the
/// mock world's finished sessions (`MockCoachFixtures`).
enum ActivitySessionIDs {
    static let section = "activity-sessions"
    static let rowPrefix = "activity-session-row-"
    /// The caller's session with Marta that ended yesterday, and the one six days ago.
    static let martaLatest = "b00c1e00-0000-4000-8000-000000000003"
    static let martaEarlier = "b00c1e00-0000-4000-8000-000000000005"
    /// The mock coach's lesson with Piotr of two weeks ago.
    static let piotrLatest = "b00c1e00-0000-4000-8000-000000000024"
}

/// Activity's third section against the mock world. In its own file because the class is at its length limit; a
/// test declared in an extension is discovered by XCTest only when it is `@objc`.
extension LilyProfileTests {
    /// The caller's two finished sessions with Marta stand under "Past sessions", the later one first, each
    /// naming the offer and the coach and saying that she was the caller's coach; the profile's link row names
    /// the sessions too. A row leaves the profile sheet for the session's own page on the Coaches tab, and Back
    /// there leads to My sessions.
    @objc @MainActor
    func testActivityListsTheFinishedSessionsAndARowOpensTheSessionsPage() {
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        openActivity()
        let section = app.descendants(matching: .any)[ActivitySessionIDs.section]
        XCTAssertTrue(section.waitForExistence(timeout: 10), "the finished coach sessions have a section")
        XCTAssertTrue(section.staticTexts["Past sessions"].exists, "under its heading")
        let latest = app.buttons[ActivitySessionIDs.rowPrefix + ActivitySessionIDs.martaLatest]
        let earlier = app.buttons[ActivitySessionIDs.rowPrefix + ActivitySessionIDs.martaEarlier]
        // The rows are lazy: the section's last one is in the tree only once it is on the screen.
        _ = earlier.waitForExistence(timeout: 10)
        scrollUntilHittable(earlier, "the section's last row is reached")
        for row in [latest, earlier] {
            XCTAssertTrue(row.waitForExistence(timeout: 10), "each finished session is a row")
            XCTAssertTrue(row.label.contains("Private lesson"), "which names what it was: \(row.label)")
            XCTAssertTrue(row.label.contains("Marta Kowalska"), "and with whom: \(row.label)")
            XCTAssertTrue(row.label.contains("Your coach"), "and says which side the caller was on: \(row.label)")
        }
        XCTAssertLessThan(latest.frame.minY, earlier.frame.minY, "the later session first")

        tapAfterScrolling(latest, "the row is the way to the session", direction: .down)
        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 10), "a row opens the session's own page")
        XCTAssertTrue(app.navigationBars["Activity"].waitForNonExistence(timeout: 5), "with the profile sheet gone")
        let person = app.buttons[SessionPageIDs.person]
        XCTAssertTrue(person.waitForExistence(timeout: 10), "the page names the coach")
        XCTAssertTrue(person.label.contains("Marta Kowalska"), "Marta: \(person.label)")

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Coaches"].waitForExistence(timeout: 10), "Back leads to the Coaches tab")
        assertCoachPaneIsShown(.mySessions, "on the pane of the side the caller was on")
    }

    /// A coach's Activity lists the lessons they gave in the same section, each naming the client and saying so;
    /// such a row opens the session's page over the Coaching pane, with what the row showed of the session on it.
    @objc @MainActor
    func testACoachsActivityAlsoListsTheSessionsTheyGave() {
        relaunch(appending: "-mock-coach")
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        openActivity()
        let taken = app.buttons[ActivitySessionIDs.rowPrefix + ActivitySessionIDs.martaLatest]
        XCTAssertTrue(taken.waitForExistence(timeout: 10), "the sessions the coach took as a player stay")
        XCTAssertTrue(taken.label.contains("Your coach"), "each under its side: \(taken.label)")
        let given = app.buttons[ActivitySessionIDs.rowPrefix + ActivitySessionIDs.piotrLatest]
        _ = given.waitForExistence(timeout: 10)
        scrollUntilHittable(given, "the lesson the coach gave is a row of the same section")
        XCTAssertTrue(given.label.contains("Lesson"), "which names what it was: \(given.label)")
        XCTAssertTrue(given.label.contains("Piotr"), "and who came: \(given.label)")
        XCTAssertTrue(given.label.contains("Your client"), "and says which side the caller was on: \(given.label)")

        given.tap()
        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 10), "the row opens the session's own page")
        let person = app.buttons[SessionPageIDs.person]
        XCTAssertTrue(person.waitForExistence(timeout: 10), "the page names who came")
        XCTAssertTrue(person.label.contains("Piotr"), "Piotr: \(person.label)")
        let status = app.descendants(matching: .any)[SessionPageIDs.status]
        XCTAssertTrue(status.waitForExistence(timeout: 5), "and stands whole, on the booking the row handed it")
        XCTAssertTrue(status.label.contains("Finished"), "a lesson that was given: \(status.label)")
        XCTAssertTrue(labelled("Lesson").exists, "under the offer the row named")

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Coaches"].waitForExistence(timeout: 10), "Back leads to the Coaches tab")
        assertCoachPaneIsShown(.coaching, "on the Coaching pane, the coach's side")
    }

    /// Opens the profile sheet and pushes Activity from its link row, which names the sessions beside the games
    /// and the tournaments.
    @MainActor
    private func openActivity() {
        openProfileSheet()
        let row = app.buttons["profile-activity"]
        XCTAssertTrue(row.waitForExistence(timeout: 5), "the signed-in profile root offers the history")
        XCTAssertTrue(row.label.contains("sessions"), "and says that it holds the sessions too: \(row.label)")
        row.tap()
        XCTAssertTrue(app.navigationBars["Activity"].waitForExistence(timeout: 5))
    }
}
