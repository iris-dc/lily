import XCTest

/// The two ways a coach passes their page on from the coaching side, tapped through to the system's share: the
/// Coaching pane's chip, whose sheet holds the QR code, and the row at the end of the become-a-coach flow. A test
/// in an extension is discovered only when `@objc`.
extension LilyCoachSetupTests {
    /// Mirrors `AccessibilityIdentifiers.coachingShare`.
    private static let shareChip = "coaching-share"

    /// The Coaching pane's Share chip raises the sheet with the QR code, and that sheet's Share raises the
    /// system's share over it; closed, the sheet stands, and Done returns to the pane.
    @objc @MainActor
    func testTheCoachingChipsSheetHandsTheLinkToTheSystemsShare() {
        openCoaching()
        tapAfterScrolling(app.buttons[Self.shareChip])
        let code = app.images[CoachContactIDs.shareCode]
        XCTAssertTrue(code.waitForExistence(timeout: 10), "the chip raises the sheet with the QR code")

        tapAfterScrolling(app.buttons[CoachContactIDs.shareSend])
        assertTheSystemShareIsUp("one tap on the sheet's Share raises the system's share")
        closeTheSystemShare()
        let done = app.buttons[CoachContactIDs.shareDone]
        XCTAssertTrue(done.waitForExistence(timeout: 5), "over the sheet, which stands")

        done.tap()
        XCTAssertTrue(code.waitForNonExistence(timeout: 5), "Done closes the sheet")
        XCTAssertTrue(app.buttons[Self.shareChip].waitForExistence(timeout: 5), "over the pane")
    }

    /// The flow's end offers the new coach's page: one tap on its row raises the system's share, and closed, the
    /// end stands as it was.
    @objc @MainActor
    func testTheFlowsEndRowHandsTheNewPageToTheSystemsShare() {
        walkTheFlowToItsEnd()
        let share = app.buttons[CoachContactIDs.doneShare]
        XCTAssertTrue(share.waitForExistence(timeout: 5), "the end offers the new page's link")

        tapAfterScrolling(share)
        assertTheSystemShareIsUp("one tap on the row raises the system's share")
        closeTheSystemShare()

        XCTAssertTrue(app.staticTexts[CoachDoorIDs.doneTitle].waitForExistence(timeout: 5), "over the end, which stands")
        XCTAssertTrue(share.isHittable && app.buttons[CoachDoorIDs.doneOpen].exists, "with its rows and its button")
    }

    /// Becomes a coach by the shortest way through the flow: a sport and a name, one offer, an area with no
    /// venue, the hours as they are offered, and the last look sent as it stands.
    @MainActor
    private func walkTheFlowToItsEnd() {
        tapSignInWithApple()
        openCoachesTab()
        XCTAssertTrue(app.buttons[CoachIDs.lenaRow].waitForExistence(timeout: 10), "Find lists the coaches")
        tapAfterScrolling(app.buttons[CoachIDs.become], direction: .down)
        assertTheCoachFlowOpensOnItsFirstPage("the card's start opens the flow")
        tapNext()
        let next = app.buttons["create-next"]
        fillSportAndAbout(next: next)

        waitForWizardStep("What do you offer?")
        tapAfterScrolling(app.buttons[CoachingIDs.offerAdd])
        XCTAssertTrue(app.navigationBars["New offer"].waitForExistence(timeout: 5), "Add offer opens the editor")
        enter("Lesson", into: app.textFields[CoachingIDs.offerName])
        let saveOffer = app.buttons[CoachingIDs.offerSave]
        assertBecomesEnabled(saveOffer, "a named offer can be saved")
        saveOffer.tap()
        tapNext()

        waitForWizardStep("Where do you coach?")
        enterPlaceAndPickSuggestion("Berlin", into: app.textFields[CoachingIDs.placeName])
        assertBecomesEnabled(next, "the area alone is a whole place")
        tapNext()
        waitForWizardStep("When do you coach?")
        tapNext()
        passThePhotosStep()

        waitForWizardStep(CoachDoorIDs.previewTitle)
        let submit = app.buttons[CoachingIDs.wizardSubmit]
        assertBecomesEnabled(submit, "a complete profile can be sent")
        submit.tap()
        XCTAssertTrue(app.staticTexts[CoachDoorIDs.doneTitle].waitForExistence(timeout: 10), "sent, the flow says it worked")
    }
}
