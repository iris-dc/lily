import XCTest

/// A finished session's notes on its page and the sheet the coach writes them on, mirrored by hand from
/// `AccessibilityIdentifiers+SessionNotes.swift`, with the mock world's sessions and the words its coach wrote
/// (`MockCoachFixtures`).
enum SessionNotesIDs {
    static let section = "session-notes"
    static let summary = "session-notes-summary"
    static let homework = "session-notes-homework"
    static let stamp = "session-notes-stamp"
    static let write = "session-notes-write"
    static let edit = "session-notes-edit"
    static let summaryField = "session-notes-summary-field"
    static let homeworkField = "session-notes-homework-field"
    static let save = "session-notes-save"
    static let cancel = "session-notes-cancel"
    static let remove = "session-notes-remove"
    static let sheetTitle = "Session notes"
    /// The question a removal asks first, and the word that confirms it, which is the button's own.
    static let removeQuestion = "Remove these notes?"
    static let removeConfirm = "Remove notes"
    /// What the section's last line says of notes that were changed.
    static let edited = "edited"
    /// The caller's session with Marta of six days ago, which carries her notes, and yesterday's, which has none.
    static let notedSession = "b00c1e00-0000-4000-8000-000000000005"
    static let finishedSession = "b00c1e00-0000-4000-8000-000000000003"
    static let seededSummary = "We worked on your backhand: turn the shoulders earlier and meet the ball in front of "
        + "your hip. The slice already holds up when the pace goes up."
    static let seededHomework = "Ten minutes of shadow swings a day, and film twenty backhands before we meet again."
}

/// What the player's and the coach's walks to a session's notes share.
extension LilyUITestCase {
    /// One of the notes' two fields on the coach's sheet, which a growing field exposes as a text view.
    @MainActor
    func notesField(_ identifier: String) -> XCUIElement {
        let view = app.textViews[identifier]
        return view.waitForExistence(timeout: 5) ? view : app.textFields[identifier]
    }

    /// The session's page on screen carries the notes: what was worked on, under it the homework as a block of
    /// its own, and a last line that says when they were written and whether they were edited.
    @MainActor
    func assertThePageShowsTheNotes(summary: String, homework: String, edited: Bool) {
        let worked = app.descendants(matching: .any)[SessionNotesIDs.summary]
        XCTAssertTrue(worked.waitForExistence(timeout: 10), "the page carries the coach's notes")
        scrollUntilHittable(worked, "what was worked on can be read", maxSwipes: 6)
        // A text that can be selected may expose its words as its value.
        XCTAssertTrue(waitUntil(worked, holds: "label == %@ OR value == %@", summary, summary),
                      "what was worked on: \(text(of: worked))")
        XCTAssertTrue(app.descendants(matching: .any)[SessionNotesIDs.section].staticTexts["Session notes"].exists,
                      "under its heading")

        let toDo = app.descendants(matching: .any)[SessionNotesIDs.homework]
        XCTAssertTrue(toDo.waitForExistence(timeout: 5), "the homework stands on the page too")
        XCTAssertTrue(waitUntil(toDo, holds: "label == %@ OR value == %@", homework, homework),
                      "as it was written: \(text(of: toDo))")
        XCTAssertGreaterThanOrEqual(toDo.frame.minY, worked.frame.maxY, "as a block of its own under the notes")

        let stamp = app.descendants(matching: .any)[SessionNotesIDs.stamp]
        XCTAssertTrue(stamp.waitForExistence(timeout: 5), "the last line says when they were written")
        XCTAssertFalse(stamp.label.isEmpty)
        XCTAssertEqual(stamp.label.contains(SessionNotesIDs.edited), edited, "and whether they were edited: \(stamp.label)")
    }
}

/// The notes of a finished session as the person who booked reads them, against the mock world. A test in an
/// extension is discovered only when `@objc`.
extension LilyCoachSessionsTests {
    /// Yesterday's session with Marta, which nothing is written about, shows no notes at all. The one of six days
    /// ago carries her notes: its page shows them under where the booking stands, the homework as a block of
    /// its own, and offers the person who booked no way to write. The past sessions stand latest first, so the
    /// walk goes down the list.
    @objc @MainActor
    func testAFinishedSessionsPageShowsTheCoachsNotesAndHomework() {
        tapSignInWithApple()
        openMySessions()
        let timeline = app.descendants(matching: .any)[SessionPageIDs.timeline]
        let section = app.descendants(matching: .any)[SessionNotesIDs.section]

        openTheSession(SessionNotesIDs.finishedSession)
        XCTAssertTrue(timeline.waitForExistence(timeout: 10), "a session nothing is written about says where it stands")
        XCTAssertFalse(section.exists, "and shows no notes")
        XCTAssertFalse(app.buttons[SessionNotesIDs.write].exists, "nor a way to write them")
        app.navigationBars.buttons.firstMatch.tap()

        openTheSession(SessionNotesIDs.notedSession)
        assertThePageShowsTheNotes(summary: SessionNotesIDs.seededSummary,
                                   homework: SessionNotesIDs.seededHomework,
                                   edited: false)
        XCTAssertGreaterThanOrEqual(section.frame.minY, timeline.frame.maxY, "the notes stand under where the booking stands")
        XCTAssertFalse(app.buttons[SessionNotesIDs.edit].exists, "reading is all the person who booked does")
        XCTAssertFalse(app.buttons[SessionNotesIDs.write].exists, "with no way to write")
    }

    /// Opens the page of one of the caller's finished sessions from its card on My sessions, by the booking's
    /// id: under "Past", which stands folded until its heading is opened.
    @MainActor
    private func openTheSession(_ id: String) {
        openSessionsFold(SessionFoldIDs.past)
        let card = app.buttons[CoachBookingIDs.openPrefix + id]
        XCTAssertTrue(card.waitForExistence(timeout: 10), "the session is listed")
        scrollUntilHittable(card, maxSwipes: 8)
        card.tap()
        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 5), "its card opens the session's own page")
        XCTAssertTrue(app.descendants(matching: .any)[SessionPageIDs.status].waitForExistence(timeout: 5),
                      "which says how the booking stands")
    }
}
