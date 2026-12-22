import XCTest

/// A coach's own photos, as the mock coach (`-mock-coach`), with the library's pick stood in for: the page behind
/// the profile editor's row, and the step of the become-a-coach flow. A test in an extension is discovered only
/// when `@objc`.
extension LilyCoachSetupTests {
    /// The row leads to ten places. Two photos are added one after the other, the second is made the cover from
    /// its menu, and one is removed; the bar counts the places taken.
    @objc @MainActor
    func testACoachAddsPhotosMakesOneTheCoverAndRemovesOne() {
        relaunch(appendingArguments: ["-mock-coach", PhotoIDs.standInPicker])
        tapSignInWithApple()
        openCoachesTab()
        showCoachPane(.coaching)
        tapAfterScrolling(app.buttons[CoachingIDs.profile])
        XCTAssertTrue(app.navigationBars["Coach profile"].waitForExistence(timeout: 10), "the chip opens the coach profile")
        let row = app.buttons[PhotoIDs.coachRow]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "the profile leads to the photos")
        XCTAssertTrue(row.label.contains(PhotoIDs.coachStepTitle), "and says what they are for while empty: \(row.label)")
        row.tap()

        let count = app.staticTexts[PhotoIDs.coachCount]
        XCTAssertTrue(count.waitForExistence(timeout: 10), "the photos have a page of their own")
        XCTAssertEqual(count.label, "0 of 10", "which counts the places taken")
        addACoachPhotoFromTheLibrary()
        XCTAssertTrue(waitUntil(count, holds: "label == '1 of 10'", timeout: 15), "a picked picture takes a place")
        let first = app.descendants(matching: .any)[PhotoIDs.coachTile(0)]
        XCTAssertTrue(first.waitForExistence(timeout: 15), "and stands first")
        XCTAssertTrue(app.staticTexts[PhotoIDs.coachCover].waitForExistence(timeout: 15), "as the cover, once it is stored")
        addACoachPhotoFromTheLibrary()
        let second = app.descendants(matching: .any)[PhotoIDs.coachTile(1)]
        XCTAssertTrue(second.waitForExistence(timeout: 15), "a second one stands after it")
        XCTAssertTrue(waitUntil(second, holds: "label == 'Photo 2 of 2'", timeout: 15), "once it is stored")

        // A tile is named by its place, so the two pictures are told apart by what they are drawn in.
        let (earlier, later) = (settledColor(of: first), settledColor(of: second))
        XCTAssertGreaterThan(distance(earlier, later), 30, "the two stand-in pictures differ: \(earlier) \(later)")
        // Over the grid's own hold for a carry and well under the system's hold for a menu.
        second.press(forDuration: 0.3, thenDragTo: first)
        XCTAssertTrue(waitUntil(first, shows: later, not: earlier), "a carried tile takes the place it was dropped on")
        XCTAssertTrue(waitUntil(second, shows: earlier, not: later), "and the one that stood there moves on")
        XCTAssertTrue(app.staticTexts[PhotoIDs.coachCover].waitForExistence(timeout: 5), "and the first place is still the cover")

        let makeCover = app.buttons[PhotoIDs.coachMakeCover]
        openContextMenu(on: second, until: makeCover)
        makeCover.tap()
        XCTAssertTrue(makeCover.waitForNonExistence(timeout: 5), "the menu closes on the choice")
        XCTAssertTrue(waitUntil(first, shows: earlier, not: later), "the photo made the cover stands first again")
        XCTAssertTrue(waitUntil(second, shows: later, not: earlier), "and the other after it")
        XCTAssertEqual(count.label, "2 of 10", "the order changed, the count did not")

        let remove = app.buttons[PhotoIDs.coachRemove]
        openContextMenu(on: app.descendants(matching: .any)[PhotoIDs.coachTile(1)], until: remove)
        remove.tap()
        XCTAssertTrue(waitUntil(count, holds: "label == '1 of 10'", timeout: 10), "a removed photo frees its place")
        XCTAssertFalse(app.descendants(matching: .any)[PhotoIDs.coachTile(1)].exists, "and its tile goes")
    }

    /// The flow's photos step takes a picture, which joins the coach the flow stores: the new coach's page opens
    /// on it as the cover.
    @objc @MainActor
    func testAPhotoPickedInTheFlowIsTheNewCoachsCover() {
        relaunch(appending: PhotoIDs.standInPicker)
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
        enterPlaceAndPickSuggestion("Mauerpark", into: app.textFields[CoachingIDs.placeName])
        tapNext()
        waitForWizardStep("When do you coach?")
        tapNext()

        waitForWizardStep(PhotoIDs.coachStepTitle)
        addACoachPhotoFromTheLibrary()
        XCTAssertTrue(app.staticTexts[PhotoIDs.coachCover].waitForExistence(timeout: 15),
                      "the picked picture is uploaded and marked as the cover")
        tapNext()
        waitForWizardStep(CoachDoorIDs.previewTitle)
        let submit = app.buttons[CoachingIDs.wizardSubmit]
        assertBecomesEnabled(submit, "a complete profile can be sent")
        submit.tap()
        leaveTheEndForCoaching()

        showCoachPane(.find)
        let own = app.buttons[CoachingIDs.ownRow]
        scrollUntilHittable(own, maxSwipes: 8)
        own.tap()
        XCTAssertTrue(app.descendants(matching: .any)[PhotoIDs.pageCover].waitForExistence(timeout: 10),
                      "the new coach's page opens on the photo")
    }
}
