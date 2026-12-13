import XCTest

/// "Recent sessions" on the Coaching pane, mirrored by hand from `AccessibilityIdentifiers+CoachingRecent.swift`,
/// with the mock coach's two finished lessons (`MockCoachFixtures`) and the invitation to write a session's notes
/// on its page (`AccessibilityIdentifiers+SessionNotes.swift`).
enum CoachingRecentIDs {
    static let section = "coaching-recent"
    static let rowPrefix = "coaching-recent-row-"
    /// Piotr's lesson of two weeks ago and the one two weeks before it; nothing is written about either.
    static let piotrLatest = "b00c1e00-0000-4000-8000-000000000024"
    static let piotrEarlier = "b00c1e00-0000-4000-8000-000000000025"
    static let notesWrite = "session-notes-write"
}

/// The coach's way to a session that is over, against the mock coach's world. A test in an extension is
/// discovered only when `@objc`.
extension LilyCoachingTests {
    /// The pane ends with "Recent sessions": the two lessons Piotr had, the later one first, each naming him and
    /// the lesson and saying that its notes can be written. A row opens the session's own page, which offers
    /// the notes, and Back returns to the pane.
    @objc @MainActor
    func testTheCoachOpensAFinishedSessionFromRecentSessions() {
        openCoaching()
        let recent = app.descendants(matching: .any)[CoachingRecentIDs.section]
        XCTAssertTrue(recent.waitForExistence(timeout: 10), "the sessions that are over have a section")
        XCTAssertTrue(recent.staticTexts["Recent sessions"].exists, "under its heading")
        let latest = app.buttons[CoachingRecentIDs.rowPrefix + CoachingRecentIDs.piotrLatest]
        let earlier = app.buttons[CoachingRecentIDs.rowPrefix + CoachingRecentIDs.piotrEarlier]
        for row in [latest, earlier] {
            XCTAssertTrue(row.waitForExistence(timeout: 10), "each finished session is a row")
            XCTAssertTrue(row.label.contains("Piotr"), "which names who came: \(row.label)")
            XCTAssertTrue(row.label.contains("Lesson"), "and what for: \(row.label)")
            XCTAssertTrue(row.label.contains("Write notes"), "and says that its notes can be written: \(row.label)")
        }
        XCTAssertLessThan(latest.frame.minY, earlier.frame.minY, "the later session first")
        // A plain stack reports the frames of what is below the fold, so the order is read without a scroll.
        let later = app.descendants(matching: .any)[CoachingIDs.later]
        XCTAssertGreaterThanOrEqual(recent.frame.minY, later.frame.maxY, "after the sessions still to come")

        tapAfterScrolling(latest, "the row is the way to the session")
        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 10), "a row opens the session's own page")
        let person = app.buttons[CoachingPaneIDs.sessionPagePerson]
        XCTAssertTrue(person.waitForExistence(timeout: 10), "which names who came")
        XCTAssertTrue(person.label.contains("Piotr"), "Piotr: \(person.label)")
        XCTAssertTrue(app.buttons[CoachingRecentIDs.notesWrite].waitForExistence(timeout: 10),
                      "and offers the coach the session's notes")

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(latest.waitForExistence(timeout: 10), "Back returns to the pane, where the session still stands")
    }
}
