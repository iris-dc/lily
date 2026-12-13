import XCTest

/// The coach's side of a finished session's notes, against the mock coach's world. A test in an extension is
/// discovered only when `@objc`.
extension LilyCoachingTests {
    private static let workedOn = "We worked on the serve toss."
    private static let toPractise = "Fifty tosses a day."
    private static let workedOnEdited = "Serve toss: higher, and further in front."

    /// The page of a finished session the coach has written nothing about offers the notes. Cancel leaves the
    /// sheet with nothing written; Save waits for what was worked on, closes the sheet and the page shows the
    /// notes with the homework under them. Edit opens the sheet on those words; a change saved shows on the
    /// page, marked as edited.
    @objc @MainActor
    func testTheCoachWritesTheNotesOfAFinishedSessionAndEditsThem() {
        openCoaching()
        openAFinishedSessionWithPiotr()
        let write = app.buttons[SessionNotesIDs.write]
        let sheet = app.navigationBars[SessionNotesIDs.sheetTitle]
        openTheNotesSheetAndCancelIt(write, sheet)

        tapAfterScrolling(write, "the notes are still offered")
        let save = app.buttons[SessionNotesIDs.save]
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        XCTAssertFalse(save.isEnabled, "nothing written, nothing to save")
        enter(Self.toPractise, into: notesField(SessionNotesIDs.homeworkField))
        XCTAssertFalse(save.isEnabled, "the homework alone is no notes")
        enter(Self.workedOn, into: notesField(SessionNotesIDs.summaryField))
        assertBecomesEnabled(save, "what was worked on can be saved")
        save.tap()
        XCTAssertTrue(sheet.waitForNonExistence(timeout: 10), "a save closes the sheet")
        assertThePageShowsTheNotes(summary: Self.workedOn, homework: Self.toPractise, edited: false)
        XCTAssertFalse(write.exists, "the notes took the invitation's place")

        let edit = app.buttons[SessionNotesIDs.edit]
        scrollUntilHittable(edit, "the coach may edit them", maxSwipes: 6)
        XCTAssertEqual(edit.label, "Edit")
        edit.tap()
        XCTAssertTrue(sheet.waitForExistence(timeout: 10), "Edit opens the sheet")
        let field = notesField(SessionNotesIDs.summaryField)
        XCTAssertEqual(field.value as? String, Self.workedOn, "on what was written")
        XCTAssertEqual(notesField(SessionNotesIDs.homeworkField).value as? String, Self.toPractise)
        XCTAssertFalse(save.isEnabled, "nothing edited, nothing to save")
        replaceText(in: field, with: Self.workedOnEdited)
        assertBecomesEnabled(save, "a change can be saved")
        save.tap()
        XCTAssertTrue(sheet.waitForNonExistence(timeout: 10), "a saved edit closes the sheet")
        assertThePageShowsTheNotes(summary: Self.workedOnEdited, homework: Self.toPractise, edited: true)
    }

    /// A first write offers nothing to remove. Once the notes are written, Edit's sheet offers "Remove notes"
    /// under its fields. The removal asks first: Cancel keeps the sheet and the notes; the coach's word closes
    /// the sheet, and the page offers the invitation again, with nothing left to read and, on its sheet, nothing
    /// to remove.
    @objc @MainActor
    func testTheCoachRemovesTheNotesAfterTheQuestionAndTheInvitationStandsAgain() {
        openCoaching()
        openAFinishedSessionWithPiotr()
        let write = app.buttons[SessionNotesIDs.write]
        let sheet = app.navigationBars[SessionNotesIDs.sheetTitle]
        let remove = app.buttons[SessionNotesIDs.remove]
        let worked = app.descendants(matching: .any)[SessionNotesIDs.summary]

        tapAfterScrolling(write, "the coach of a finished session is offered its notes")
        let save = app.buttons[SessionNotesIDs.save]
        XCTAssertTrue(save.waitForExistence(timeout: 10), "the invitation opens the sheet")
        XCTAssertFalse(remove.exists, "nothing is written, so nothing can be removed")
        enter(Self.workedOn, into: notesField(SessionNotesIDs.summaryField))
        assertBecomesEnabled(save, "what was worked on can be saved")
        save.tap()
        XCTAssertTrue(sheet.waitForNonExistence(timeout: 10), "a save closes the sheet")
        XCTAssertTrue(worked.waitForExistence(timeout: 10), "and the page carries the notes")

        tapAfterScrolling(app.buttons[SessionNotesIDs.edit], "the coach may edit them")
        XCTAssertTrue(sheet.waitForExistence(timeout: 10), "Edit opens the sheet")
        askToRemoveTheNotes(remove)
        confirm("Cancel")
        XCTAssertTrue(app.alerts.firstMatch.waitForNonExistence(timeout: 5), "the question is answered")
        XCTAssertTrue(sheet.exists && remove.exists, "not confirmed: the sheet stays")
        XCTAssertEqual(notesField(SessionNotesIDs.summaryField).value as? String, Self.workedOn, "with the notes")
        askToRemoveTheNotes(remove)
        confirm(SessionNotesIDs.removeConfirm)

        XCTAssertTrue(sheet.waitForNonExistence(timeout: 10), "a removal closes the sheet")
        XCTAssertTrue(write.waitForExistence(timeout: 10), "and the page invites the coach to write again")
        XCTAssertTrue(worked.waitForNonExistence(timeout: 5), "with no notes left to read")
        XCTAssertFalse(app.buttons[SessionNotesIDs.edit].exists, "and none to edit")
        tapAfterScrolling(write, "the invitation opens the sheet again")
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        XCTAssertFalse(remove.exists, "which has nothing to remove")
        XCTAssertNotEqual(notesField(SessionNotesIDs.summaryField).value as? String, Self.workedOn, "and starts empty")
    }

    /// Taps "Remove notes" under the sheet's fields and waits for the question it raises.
    @MainActor
    private func askToRemoveTheNotes(_ remove: XCUIElement) {
        XCTAssertTrue(remove.waitForExistence(timeout: 5), "notes that exist can be removed")
        scrollUntilHittable(remove, "under the sheet's fields", maxSwipes: 4)
        XCTAssertEqual(remove.label, SessionNotesIDs.removeConfirm)
        remove.tap()
        XCTAssertTrue(labelled(SessionNotesIDs.removeQuestion).waitForExistence(timeout: 5), "the removal asks first")
    }

    /// The invitation on the page of a session nothing is written about opens the sheet, and Cancel closes it
    /// again with nothing written.
    @MainActor
    private func openTheNotesSheetAndCancelIt(_ write: XCUIElement, _ sheet: XCUIElement) {
        XCTAssertTrue(write.waitForExistence(timeout: 10), "the coach of a finished session is offered its notes")
        scrollUntilHittable(write, maxSwipes: 6)
        XCTAssertEqual(write.label, "Write notes")
        XCTAssertFalse(app.descendants(matching: .any)[SessionNotesIDs.summary].exists, "nothing is written yet")
        write.tap()
        XCTAssertTrue(sheet.waitForExistence(timeout: 10), "which opens the sheet")
        let cancel = app.buttons[SessionNotesIDs.cancel]
        XCTAssertTrue(cancel.waitForExistence(timeout: 5), "with its way out")
        cancel.tap()
        XCTAssertTrue(sheet.waitForNonExistence(timeout: 10), "Cancel closes it")
        XCTAssertTrue(write.waitForExistence(timeout: 5), "with nothing written")
    }

    /// A finished session reached through its conversation. The conversation with Piotr, opened from his request's
    /// card, carries a confirmation card for each of the two lessons he had; the lower one on screen is the later
    /// lesson, two weeks ago (`MockCoachFixtures.piotrFinishedSessionID`), and its surface opens that session's
    /// page over the pane. Neither lesson has notes, so either would serve the walk.
    @MainActor
    private func openAFinishedSessionWithPiotr() {
        tapAfterScrolling(app.buttons[BookingCardIDs.coachingChatPrefix + CoachingIDs.piotrRequest],
                          "Piotr's request offers the conversation")
        XCTAssertTrue(app.descendants(matching: .any)[BookingCardIDs.composer].waitForExistence(timeout: 10),
                      "the conversation with Piotr opens")
        let cards = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", BookingCardIDs.updatePrefix))
        XCTAssertTrue(cards.firstMatch.waitForExistence(timeout: 10), "it carries the sessions the two had")
        let lowest = cards.allElementsBoundByIndex.max { $0.frame.minY < $1.frame.minY }
        guard let found = lowest else { return XCTFail("no confirmed session's card in the conversation") }
        // Held by its own identifier from here: a row that joins the transcript would shift the query's order.
        let card = app.buttons[found.identifier]
        XCTAssertTrue(card.label.contains("Session confirmed"), "a lesson that was confirmed: \(card.label)")
        waitUntilHittableAndStill(card)
        tapTheSurface(of: card)

        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 10), "a tap on the card opens the session's page")
        XCTAssertTrue(app.descendants(matching: .any)[SessionPageIDs.status].waitForExistence(timeout: 10),
                      "which says how the session stands")
        XCTAssertFalse(app.buttons[SessionPageIDs.cancel].exists, "it is over: nothing to call off")
    }
}
