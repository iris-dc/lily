import XCTest

/// The pages of the become-a-coach walk that `testBecomingACoachLandsOnCoaching` steps through besides the ones
/// that fill the offers, the place and the hours: the two that ask for a sport and a name, the last look and the
/// flow's end. In a file of their own: the flow's other walks begin with the first of them too.
extension LilyCoachSetupTests {
    /// The flow's first two steps that ask something: a sport, and the name with a headline. An account without a
    /// name of its own cannot go on without one, nor under the name every account starts with.
    @MainActor
    func fillSportAndAbout(next: XCUIElement) {
        waitForWizardStep("What do you coach?")
        XCTAssertFalse(next.isEnabled, "no sport, no way on")
        app.buttons["interest-tennis"].tap()
        tapNext()

        waitForWizardStep("About you")
        let name = app.textFields[CoachingIDs.name]
        XCTAssertTrue(waitForKeyboardFocus(name), "an account without a name starts in the name field")
        enter("Club coach, beginners welcome", into: app.textFields[CoachingIDs.headline])
        XCTAssertFalse(next.isEnabled, "no name, no way on")
        XCTAssertTrue(labelled("Enter your name").waitForExistence(timeout: 5), "the step says what it waits for")
        enter("Player", into: name)
        XCTAssertTrue(labelled("Choose a name other players will see").waitForExistence(timeout: 5),
                      "the name every account starts with is nobody's own")
        XCTAssertFalse(next.isEnabled, "and no way on either")
        replaceText(in: name, with: "Ada Lovelace")
        tapNext()
    }

    /// The flow's last step, a look before going live: the coach's card as Find will draw it, the prices of a
    /// coach's page and the hours in words. A chip leads back to the offers, from which Next leads here again.
    @MainActor
    func lookOverWhatPlayersWillSee() {
        waitForWizardStep(CoachDoorIDs.previewTitle)
        let card = app.descendants(matching: .any)[CoachDoorIDs.previewCard]
        XCTAssertTrue(card.waitForExistence(timeout: 5), "the last look draws the coach's card")
        for part in ["Ada Lovelace", "Club coach, beginners welcome", "Tennis", "Next free"] {
            XCTAssertTrue(card.label.contains(part), "as Find will draw it, with \(part): \(card.label)")
        }
        XCTAssertTrue(app.descendants(matching: .any)[CoachIDs.prices].exists, "under it the prices, as on a coach's page")
        XCTAssertTrue(app.descendants(matching: .any)[CoachDoorIDs.previewHours].exists, "and the hours in words")

        tapAfterScrolling(app.buttons[CoachDoorIDs.previewEditOffers])
        waitForWizardStep("What do you offer?")
        XCTAssertTrue(labelled("Lesson").waitForExistence(timeout: 5), "the chip leads back to the offers as they were left")
        for step in ["Where do you coach?", "When do you coach?", PhotoIDs.coachStepTitle, CoachDoorIDs.previewTitle] {
            tapNext()
            waitForWizardStep(step)
        }
    }

    /// The flow's end says it worked and offers what a new coach does next; its button closes the flow on the
    /// Coaching pane, which has no request yet.
    @MainActor
    func leaveTheEndForCoaching() {
        XCTAssertTrue(app.staticTexts[CoachDoorIDs.doneTitle].waitForExistence(timeout: 10), "sent, the flow says it worked")
        XCTAssertFalse(app.buttons["create-cancel"].exists, "on a page nothing leads back from")
        XCTAssertTrue(app.buttons[CoachDoorIDs.doneBlockDays].exists, "which offers the schedule, for single days")
        app.buttons[CoachDoorIDs.doneOpen].tap()

        XCTAssertTrue(coachPanes.waitForExistence(timeout: 10), "the flow closes on the tab's root")
        assertCoachPaneIsShown(.coaching, "with Coaching showing")
        XCTAssertTrue(app.descendants(matching: .any)[CoachingIDs.noRequests].waitForExistence(timeout: 10),
                      "a new coach has no request yet")
        XCTAssertTrue(app.buttons[CoachingIDs.schedule].exists, "and the way to the schedule")
    }
}
