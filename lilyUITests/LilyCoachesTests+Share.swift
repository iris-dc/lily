import XCTest

/// The share of a coach's page against the mock world: one tap raises what it is for, at once and again after
/// it was closed (the system's sheet is found and closed by `LilyUITestCase+SystemShare`). A test in an
/// extension is discovered only when `@objc`.
extension LilyCoachesTests {
    /// Anyone's page: the share is in the bar as soon as the page is, and a tap sent before the page's own
    /// content was waited for raises the system's share. Closed and asked for again, it comes up again: nothing
    /// is left over from the first time.
    @objc @MainActor
    func testTheShareOfACoachsPageRaisesTheSystemsSheetOnTheFirstTap() {
        relaunchAsGuest()
        openMartasPage()

        let share = app.buttons[CoachContactIDs.pageShare]
        XCTAssertTrue(share.waitForExistence(timeout: 10), "the page's bar has its share")
        XCTAssertTrue(share.isEnabled, "which is on from the first frame of a page opened on the list's copy")
        share.tap()
        assertTheSystemShareIsUp("one tap raises the system's share")
        closeTheSystemShare()

        share.tap()
        assertTheSystemShareIsUp("and one tap raises it again")
        closeTheSystemShare()
        XCTAssertTrue(app.navigationBars["Marta Kowalska"].exists, "over the coach's page, which stands")
    }

    /// The caller's own page, as the mock coach (`-mock-coach`): one tap raises the sheet with the QR code, and
    /// that sheet's Share raises the system's share over it.
    @objc @MainActor
    func testACoachsOwnPageRaisesItsSheetOnTheFirstTapAndTheSheetSharesTheLink() {
        relaunch(appending: "-mock-coach")
        tapSignInWithApple()
        openCoachesTab()
        showCoachPane(.coaching)
        tapAfterScrolling(app.buttons[CoachingIDs.profile])
        XCTAssertTrue(app.navigationBars["Coach profile"].waitForExistence(timeout: 10), "the chip opens the coach profile")
        tapAfterScrolling(app.buttons["coach-profile-view-page"])

        let share = app.buttons[CoachContactIDs.pageShare]
        XCTAssertTrue(share.waitForExistence(timeout: 10), "the coach's own page has its share")
        share.tap()
        let code = app.images[CoachContactIDs.shareCode]
        XCTAssertTrue(code.waitForExistence(timeout: 10), "one tap raises the sheet with the QR code")

        tapAfterScrolling(app.buttons[CoachContactIDs.shareSend])
        assertTheSystemShareIsUp("the sheet's Share raises the system's share")
        closeTheSystemShare()
        XCTAssertTrue(app.buttons[CoachContactIDs.shareDone].waitForExistence(timeout: 5), "over the sheet, which stands")

        app.buttons[CoachContactIDs.shareDone].tap()
        XCTAssertTrue(code.waitForNonExistence(timeout: 5), "Done closes the sheet")
        XCTAssertTrue(share.waitForExistence(timeout: 5), "over the coach's page")
    }
}
