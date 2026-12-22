import XCTest

/// The meeting point and the share of a coach's own page, on the coach's side of the mock world: the coach
/// profile page and the coach's own page as the mock coach (`-mock-coach`), and the become-a-coach flow, whose
/// place page takes a meeting point and whose end offers the new page's link. A test in an extension is
/// discovered only when `@objc`.
extension LilyCoachSetupTests {
    /// The coach profile page holds the meeting point with the place; changed and saved, the coach's own page
    /// shows the new one under "Where". That page's share raises the sheet with the QR code, the link in full,
    /// the system's share and Copy, which confirms in place.
    @objc @MainActor
    func testACoachChangesTheMeetingPointAndTheirOwnPageOffersItsQRCode() {
        openCoaching()
        tapAfterScrolling(app.buttons[CoachingIDs.profile])
        XCTAssertTrue(app.navigationBars["Coach profile"].waitForExistence(timeout: 10), "the chip opens the coach profile")

        let field = app.textFields[CoachContactIDs.meetingPointField]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "the place has its meeting point")
        dragToMiddle(field)
        XCTAssertEqual(field.value as? String, CoachContactIDs.callerMeetingPoint, "as the coach has it stored")
        XCTAssertTrue(labelled("It shows on your coach page and on every confirmed session.").exists,
                      "and the page says where it shows")
        let save = app.buttons["coach-profile-save"]
        XCTAssertFalse(save.isEnabled, "nothing changed, nothing to save")
        replaceText(in: field, with: "Gate B, court 2")
        assertBecomesEnabled(save, "a changed meeting point can be saved")
        save.tap()
        XCTAssertTrue(waitUntil(save, holds: "isEnabled == false", timeout: 10), "saved, the page holds what is stored")

        tapAfterScrolling(app.buttons["coach-profile-view-page"])
        XCTAssertTrue(app.descendants(matching: .any)[CoachIDs.stats].waitForExistence(timeout: 10), "the coach's own page opens")
        let shown = app.descendants(matching: .any)[CoachContactIDs.pageMeetingPoint]
        XCTAssertTrue(shown.waitForExistence(timeout: 10), "with the meeting point under the place")
        XCTAssertTrue(shown.label.contains("Gate B, court 2"), "the one just saved: \(shown.label)")

        let share = app.buttons[CoachContactIDs.pageShare]
        XCTAssertTrue(share.waitForExistence(timeout: 5), "the page's link can be passed on")
        share.tap()
        XCTAssertTrue(app.images[CoachContactIDs.shareCode].waitForExistence(timeout: 10), "the sheet draws a QR code")
        let link = app.staticTexts[CoachContactIDs.shareLink]
        XCTAssertTrue(link.label.hasPrefix(CoachContactIDs.linkPrefix) && link.label.count > CoachContactIDs.linkPrefix.count,
                      "and shows the link in full: \(link.label)")
        XCTAssertTrue(app.buttons[CoachContactIDs.shareSend].exists, "with the system's share")
        let copy = app.buttons[CoachContactIDs.shareCopy]
        tapAfterScrolling(copy)
        XCTAssertTrue(waitUntil(copy, holds: "label == %@", "Copied"), "the button confirms the copy in place")
        app.buttons[CoachContactIDs.shareDone].tap()
        XCTAssertTrue(link.waitForNonExistence(timeout: 5), "Done closes the sheet")
        XCTAssertTrue(share.waitForExistence(timeout: 5), "over the coach's page")
    }

    /// In the flow the place page takes a meeting point once a venue is named, which a coach may leave out; the
    /// last look draws it under the venue, as a player will find it, and the end offers the new coach's page to
    /// pass on, first among its rows.
    @objc @MainActor
    func testTheFlowTakesAMeetingPointAndItsEndOffersToShareThePage() {
        tapSignInWithApple()
        openCoachesTab()
        XCTAssertTrue(app.buttons[CoachIDs.lenaRow].waitForExistence(timeout: 10), "Find lists the coaches")
        tapAfterScrolling(app.buttons[CoachIDs.become], direction: .down)
        assertTheCoachFlowOpensOnItsFirstPage("the card's start opens the flow")
        tapNext()
        fillSportAndAbout(next: app.buttons["create-next"])

        waitForWizardStep("What do you offer?")
        tapAfterScrolling(app.buttons[CoachingIDs.offerAdd])
        XCTAssertTrue(app.navigationBars["New offer"].waitForExistence(timeout: 5), "Add offer opens the editor")
        enter("Lesson", into: app.textFields[CoachingIDs.offerName])
        let saveOffer = app.buttons[CoachingIDs.offerSave]
        assertBecomesEnabled(saveOffer, "a named offer can be saved")
        saveOffer.tap()
        tapNext()

        waitForWizardStep("Where do you coach?")
        enterPlaceAndPickSuggestion("Mauerpark", into: app.textFields[CoachingIDs.placeName])
        XCTAssertTrue(waitUntil(app.textFields[CoachVenueIDs.venueField], holds: "value == %@", "Mauerpark"),
                      "a picked place that is a venue names the venue")
        let field = app.textFields[CoachContactIDs.meetingPointField]
        XCTAssertTrue(field.waitForExistence(timeout: 5), "with a venue, the page asks where exactly the coach meets people")
        assertBecomesEnabled(app.buttons["create-next"], "and lets it be left out")
        enter("Gate B, court 2", into: field)
        tapNext()
        waitForWizardStep("When do you coach?")
        tapNext()
        passThePhotosStep()

        waitForWizardStep(CoachDoorIDs.previewTitle)
        let shown = app.descendants(matching: .any)[CoachContactIDs.pageMeetingPoint]
        XCTAssertTrue(shown.waitForExistence(timeout: 5), "the last look draws the place as a coach's page has it")
        XCTAssertTrue(shown.label.contains("Gate B, court 2"), "with the meeting point: \(shown.label)")
        let submit = app.buttons[CoachingIDs.wizardSubmit]
        assertBecomesEnabled(submit, "a complete profile can be sent")
        submit.tap()

        XCTAssertTrue(app.staticTexts[CoachDoorIDs.doneTitle].waitForExistence(timeout: 10), "sent, the flow says it worked")
        let share = app.buttons[CoachContactIDs.doneShare]
        XCTAssertTrue(share.waitForExistence(timeout: 5), "and offers the new page's link")
        XCTAssertTrue(share.label.contains("Share your coach page"), "by its name: \(share.label)")
        XCTAssertLessThan(share.frame.minY, app.buttons[CoachDoorIDs.doneBlockDays].frame.minY, "first among the rows")
    }
}
