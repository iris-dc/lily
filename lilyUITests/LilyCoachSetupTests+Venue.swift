import XCTest

/// Becoming a coach without a venue, against the mock world: the flow asks for the area alone. A test in an
/// extension is discovered only when `@objc`.
extension LilyCoachSetupTests {
    /// The place page holds Next until an area is chosen. A town picked from its suggestion is the area and names
    /// no venue: the venue's field stays empty, no meeting point is asked for, and Next is on. The last look says
    /// that the place is to be agreed, as a player will read it, and the profile is sent as it stands.
    @objc @MainActor
    func testTheFlowIsFinishedWithoutAVenueAndTheLastLookSaysSo() {
        tapSignInWithApple()
        openCoachesTab()
        XCTAssertTrue(app.buttons[CoachIDs.lenaRow].waitForExistence(timeout: 10), "Find lists the coaches")
        tapAfterScrolling(app.buttons[CoachIDs.become], direction: .down)
        assertTheCoachFlowOpensOnItsFirstPage("the card's start opens the flow")
        tapNext()
        let next = app.buttons["create-next"]
        fillSportAndAbout(next: next)
        addAnOfferAndGoOn()

        waitForWizardStep("Where do you coach?")
        XCTAssertFalse(next.isEnabled, "no area, no way on")
        XCTAssertTrue(labelled("Pick a suggested place or set the spot on the map").waitForExistence(timeout: 5),
                      "the page says what it waits for")
        enterPlaceAndPickSuggestion("Berlin", into: app.textFields[CoachingIDs.placeName])
        let venue = app.textFields[CoachVenueIDs.venueField]
        XCTAssertTrue(venue.waitForExistence(timeout: 5), "the page offers a venue, to name or to leave out")
        XCTAssertNotEqual(venue.value as? String, "Berlin", "a town is an area and names no venue")
        XCTAssertFalse(app.textFields[CoachContactIDs.meetingPointField].exists, "and no meeting point is asked for without one")
        assertBecomesEnabled(next, "the area alone is a whole place")
        tapNext()
        waitForWizardStep("When do you coach?")
        tapNext()
        passThePhotosStep()

        waitForWizardStep(CoachDoorIDs.previewTitle)
        let agreed = app.descendants(matching: .any)[CoachVenueIDs.pagePlaceAgreed]
        XCTAssertTrue(agreed.waitForExistence(timeout: 5), "the last look says what stands for the place")
        XCTAssertTrue(agreed.label.contains("Place to be agreed"), "as a player will read it: \(agreed.label)")
        XCTAssertFalse(app.descendants(matching: .any)[CoachContactIDs.pageMeetingPoint].exists, "with no meeting point")
        let submit = app.buttons[CoachingIDs.wizardSubmit]
        assertBecomesEnabled(submit, "a profile without a venue can be sent")
        submit.tap()
        XCTAssertTrue(app.staticTexts[CoachDoorIDs.doneTitle].waitForExistence(timeout: 10), "sent, the flow says it worked")
    }

    /// The coach profile page never shows an empty search over an area that is set: the field reads the area's
    /// name, which is nothing to save, under a heading on the edge the page's other headings stand on. Words
    /// typed there look for another area and, left without a choice, give way to the name again.
    @objc @MainActor
    func testTheCoachProfilesSearchReadsTheAreaThatIsSet() {
        openCoaching()
        tapAfterScrolling(app.buttons[CoachingIDs.profile])
        XCTAssertTrue(app.navigationBars["Coach profile"].waitForExistence(timeout: 10), "the chip opens the coach profile")
        let field = app.textFields[CoachingIDs.placeName]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "the page has the area's search")
        dragToMiddle(field)
        XCTAssertTrue(waitUntil(field, holds: "value == %@", "Berlin"),
                      "the search reads the area that is set: \(String(describing: field.value))")
        let save = app.buttons["coach-profile-save"]
        XCTAssertFalse(save.isEnabled, "a name the page filled in is nothing to save")
        let area = app.staticTexts["Area"].firstMatch
        let venue = app.staticTexts["Venue"].firstMatch
        XCTAssertTrue(area.exists && venue.exists, "the area and the venue each have a heading")
        XCTAssertEqual(area.frame.minX, venue.frame.minX, accuracy: 1, "on one edge")
        let line = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "People nearby find you")).firstMatch
        let marker = app.staticTexts["Optional"].firstMatch
        XCTAssertTrue(line.exists && marker.exists, "the area has its line and the venue is marked optional")
        XCTAssertEqual(line.frame.minX, area.frame.minX, accuracy: 1, "the lines under the fields stand on that edge too")
        XCTAssertEqual(marker.frame.minX, area.frame.minX, accuracy: 1, "and so do the markers")

        enter(" M", into: field)
        XCTAssertTrue(app.buttons["create-place-suggestion-0"].waitForExistence(timeout: 5), "typing looks for another area")
        field.typeText("\n")
        XCTAssertTrue(waitUntil(field, holds: "value == %@", "Berlin"), "left without a choice, the field reads the area again")
        XCTAssertFalse(save.isEnabled, "and nothing changed")
    }

    /// The offers page: one offer added on its editor, then on to the place.
    @MainActor
    func addAnOfferAndGoOn() {
        waitForWizardStep("What do you offer?")
        tapAfterScrolling(app.buttons[CoachingIDs.offerAdd])
        XCTAssertTrue(app.navigationBars["New offer"].waitForExistence(timeout: 5), "Add offer opens the editor")
        enter("Lesson", into: app.textFields[CoachingIDs.offerName])
        let saveOffer = app.buttons[CoachingIDs.offerSave]
        assertBecomesEnabled(saveOffer, "a named offer can be saved")
        saveOffer.tap()
        tapNext()
    }
}
