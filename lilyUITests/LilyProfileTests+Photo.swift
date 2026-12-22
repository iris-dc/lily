import XCTest

/// Profile photos: someone else's is reported from their profile, and the caller's own is set from the circle on
/// the profile, which opens its page, where a picked picture is framed and becomes the photo and is removed again
/// after a question. The library's pick is stood in for, so no system picker is met. A test in an extension is
/// discovered only when `@objc`.
extension LilyProfileTests {
    /// Someone else's photo is reported from their profile: Marta wears one in the mock world, and the bar's menu
    /// offers the report, which thanks the caller.
    @objc @MainActor
    func testAnotherPersonsPhotoIsReportedFromTheirProfile() {
        tapSignInWithApple()
        let sunset = card(containing: "Sunset 5-a-side")
        XCTAssertTrue(sunset.waitForExistence(timeout: 10))
        sunset.tap()
        let going = app.buttons["people-row"]
        XCTAssertTrue(going.waitForExistence(timeout: 10))
        going.tap()
        tapAfterScrolling(app.buttons[MockIDs.martaRow])
        XCTAssertTrue(app.navigationBars["Marta"].waitForExistence(timeout: 10))

        let more = app.buttons[PhotoIDs.profileMore]
        XCTAssertTrue(more.waitForExistence(timeout: 10), "a profile that shows a photo has a menu")
        more.tap()
        let report = app.buttons[PhotoIDs.profileReport]
        XCTAssertTrue(report.waitForExistence(timeout: 5), "which offers to report the photo")
        report.tap()
        XCTAssertTrue(app.navigationBars["Report photo"].waitForExistence(timeout: 10), "the report sheet opens for the photo")
        let submit = app.buttons["report-submit"]
        labelled("Inappropriate").tap()
        assertBecomesEnabled(submit, "a picked reason enables Send")
        submit.tap()
        XCTAssertTrue(labelled("Thanks, we'll look into it").waitForExistence(timeout: 10), "the sheet thanks the caller")
        app.buttons["report-done"].tap()
        XCTAssertTrue(more.waitForExistence(timeout: 5), "Done returns to the profile")
    }

    @objc @MainActor
    func testAProfilePhotoIsFramedSetAndRemoved() {
        relaunch(appending: PhotoIDs.standInPicker)
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        openProfileSheet()

        let circle = app.buttons[PhotoIDs.profilePhoto]
        XCTAssertTrue(circle.waitForExistence(timeout: 10), "the profile's circle is the way to the photo")
        XCTAssertEqual(circle.label, "Add a photo", "and says so while there is none")
        circle.tap()
        XCTAssertTrue(app.navigationBars["Photo"].waitForExistence(timeout: 5), "the photo has a page of its own")
        XCTAssertFalse(app.buttons[PhotoIDs.profileRemove].exists, "with nothing to remove yet")

        app.buttons[PhotoIDs.profileLibrary].tap()
        XCTAssertTrue(app.navigationBars["Move and pinch"].waitForExistence(timeout: 5), "a picked picture is framed first")
        let use = app.buttons[PhotoIDs.cropUse]
        assertBecomesEnabled(use, "once the picture is drawn it can be used")
        let area = app.descendants(matching: .any)[PhotoIDs.cropArea]
        XCTAssertTrue(area.waitForExistence(timeout: 5), "the picture stands under the round opening")
        area.pinch(withScale: 1.6, velocity: 1)
        use.tap()

        XCTAssertTrue(app.navigationBars["Photo"].waitForExistence(timeout: 5), "using it leads back to the photo's page")
        let remove = app.buttons[PhotoIDs.profileRemove]
        XCTAssertTrue(remove.waitForExistence(timeout: 15), "where the upload ends in a photo, which can be removed")
        assertBecomesEnabled(remove, "once the upload settled")
        app.navigationBars["Photo"].buttons.firstMatch.tap()
        XCTAssertTrue(waitUntil(circle, holds: "label == 'Change your photo'", timeout: 5), "the profile's circle wears it")

        circle.tap()
        XCTAssertTrue(remove.waitForExistence(timeout: 5), "the photo's page still offers the removal")
        remove.tap()
        confirm("Remove photo")
        XCTAssertTrue(remove.waitForNonExistence(timeout: 10), "the removal leaves the initials")
        app.navigationBars["Photo"].buttons.firstMatch.tap()
        XCTAssertTrue(waitUntil(circle, holds: "label == 'Add a photo'", timeout: 5), "and the circle offers a photo again")
    }
}
