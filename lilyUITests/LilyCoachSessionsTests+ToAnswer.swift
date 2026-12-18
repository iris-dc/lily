import XCTest

/// What My sessions says about a new time and about a session's notes, mirrored by hand from
/// `AccessibilityIdentifiers+SessionProposals.swift`, with the mock world's two sessions that carry them
/// (`MockCoachFixtures`).
enum SessionProposalIDs {
    static let toAnswer = "sessions-to-answer"
    static let toAnswerCount = "sessions-to-answer-count"
    static let rowPrefix = "proposal-answer-"
    static let notesMarkPrefix = "session-card-notes-"
    static let cardPrefix = "session-row-"
    /// The caller's confirmed session with Marta, for which she proposed a start an hour later.
    static let newTimeSession = "b00c1e00-0000-4000-8000-000000000004"
    /// The caller's finished session with Marta that she wrote notes on.
    static let notedSession = "b00c1e00-0000-4000-8000-000000000005"
    /// How a card says that the other side proposed a time, before the time itself.
    static let proposedLine = "New time proposed: "
}

/// The player's side of a proposed time in the lists, against the mock world: Marta would rather start the
/// caller's confirmed session an hour later. A test in an extension is discovered only when `@objc`.
extension LilyCoachSessionsTests {
    /// My sessions opens on what the caller must answer: "To answer" with its count stands first, over the next
    /// session, and the pane's title counts it. Its row says who proposes which time instead of which, for which
    /// session, and offers no answer of its own. The session still stands under Upcoming, where its card says
    /// the same time. A finished session Marta wrote notes on carries their mark, once "Past" is opened. The
    /// row opens the session's own page, and Back returns to a pane where the new time still waits.
    @objc @MainActor
    func testMySessionsOpensOnWhatIsToAnswerAndItsRowOpensTheSession() {
        tapSignInWithApple()
        openMySessions()
        let toAnswer = app.descendants(matching: .any)[SessionProposalIDs.toAnswer]
        XCTAssertTrue(toAnswer.waitForExistence(timeout: 10), "a new time a coach proposed waits for the caller's answer")
        XCTAssertTrue(toAnswer.staticTexts["To answer"].exists, "under its heading")
        XCTAssertEqual(app.staticTexts[SessionProposalIDs.toAnswerCount].label, "1", "which counts it")
        assertCoachPane(.mySessions, counts: 1, "and so does the pane's title")
        let next = app.descendants(matching: .any)[SessionPageIDs.nextSession]
        XCTAssertTrue(next.waitForExistence(timeout: 5), "the next session has its card")
        XCTAssertLessThan(toAnswer.frame.minY, next.frame.minY, "what is to answer stands first, over it")

        let row = app.buttons[SessionProposalIDs.rowPrefix + SessionProposalIDs.newTimeSession]
        assertTheRowNamesMartasProposedTime(row, in: toAnswer)
        let notes = app.descendants(matching: .any)[SessionProposalIDs.notesMarkPrefix + SessionProposalIDs.notedSession]
        let noted = app.descendants(matching: .any)[SessionProposalIDs.cardPrefix + SessionProposalIDs.notedSession]
        XCTAssertFalse(notes.exists, "what is over stands folded to its heading")
        openSessionsFold(SessionFoldIDs.past)
        XCTAssertTrue(notes.waitForExistence(timeout: 5), "a finished session its coach wrote notes on carries their mark")
        XCTAssertTrue(holds(notes, within: noted), "on its own card: \(noted.frame), \(notes.frame)")

        tapAfterScrolling(row, "the row is the way to the answer", direction: .down)
        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 10), "the row opens the session's own page")
        let person = app.buttons[SessionPageIDs.person]
        XCTAssertTrue(person.waitForExistence(timeout: 10), "which names its coach")
        XCTAssertTrue(person.label.contains("Marta Kowalska"), "the session with Marta: \(person.label)")

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Back returns to My sessions, where the new time still waits")
        assertCoachPane(.mySessions, counts: 1, "and is still counted")
    }

    /// Whether `element` stands inside `container`, to within a point: each frame is rounded on its own.
    @MainActor
    private func holds(_ element: XCUIElement, within container: XCUIElement) -> Bool {
        container.frame.insetBy(dx: -1, dy: -1).contains(element.frame)
    }

    /// The row of the session Marta proposed a new time for: who proposes, which time instead of the one the
    /// session has, and for which session; nothing in "To answer" answers. The session still stands with the
    /// confirmed ones, and its card names the proposed time as the row does. The times are in the device's zone
    /// and wording, so the row is held against the card and no hour is spelled here.
    @MainActor
    private func assertTheRowNamesMartasProposedTime(_ row: XCUIElement, in toAnswer: XCUIElement) {
        XCTAssertTrue(row.waitForExistence(timeout: 10), "the new time is a row")
        XCTAssertTrue(row.label.contains("Marta Kowalska proposes a new time"), "which says who proposes: \(row.label)")
        XCTAssertTrue(row.label.contains("Instead of "), "instead of which time: \(row.label)")
        XCTAssertTrue(row.label.contains("Private lesson"), "and for which session: \(row.label)")
        XCTAssertTrue(holds(row, within: toAnswer), "inside To answer: \(toAnswer.frame), \(row.frame)")
        XCTAssertEqual(toAnswer.buttons.count, 1, "where the list offers no answer of its own")

        let upcoming = app.descendants(matching: .any)[CoachBookingIDs.upcoming]
        let card = upcoming.buttons[CoachBookingIDs.openPrefix + SessionProposalIDs.newTimeSession]
        XCTAssertTrue(card.exists, "the session still stands with the confirmed ones")
        let line = card.label.components(separatedBy: SessionProposalIDs.proposedLine)
        XCTAssertEqual(line.count, 2, "where its card says that a new time is proposed: \(card.label)")
        let proposed = line.last ?? ""
        XCTAssertFalse(proposed.isEmpty, "and which: \(card.label)")
        XCTAssertTrue(row.label.contains(proposed), "the one the row names: \(row.label)")
        XCTAssertFalse(row.label.contains("Instead of " + proposed), "not the time the session has now: \(row.label)")
    }
}
