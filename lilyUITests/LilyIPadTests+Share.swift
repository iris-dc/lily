import XCTest

/// The share of a coach's page on a regular width, where the system's share is a popover that must hang on
/// something: the bar's item of somebody's page, and the Share inside the sheet with the QR code. In its own file
/// to keep the class's main file in its length limit. A test in an extension is discovered only when `@objc`.
extension LilyIPadTests {
    /// A corner clear of both popovers, the one under the bar's trailing item and the one on the sheet in the
    /// middle of the window: a tap there is outside the system's share and closes it.
    private static let clearOfThePopovers = CGVector(dx: 0.04, dy: 0.96)

    /// As the mock coach (`-mock-coach`): the bar's share of Marta's page raises the system's share on the
    /// first tap, and closed, the page stands. The caller's own page raises the sheet with the QR code, whose
    /// Share raises the system's share over it; closed, the sheet stands.
    @objc @MainActor
    func testTheBarsShareAndTheQRSheetsShareRaiseTheSystemsShare() {
        relaunch(appending: "-mock-coach")
        tapSignInWithApple()
        openCoachesTab()
        tapAfterScrolling(app.buttons[CoachIDs.martaRow])
        XCTAssertTrue(app.navigationBars["Marta Kowalska"].waitForExistence(timeout: 10), "the card opens the coach's page")
        let share = app.buttons[CoachContactIDs.pageShare]
        XCTAssertTrue(share.waitForExistence(timeout: 10) && share.isEnabled, "whose bar has its share")
        share.tap()
        assertTheSystemShareIsUp("one tap on the bar's share raises the system's share")
        closeTheSystemShare(tappingAt: Self.clearOfThePopovers)
        XCTAssertTrue(app.navigationBars["Marta Kowalska"].exists, "over the coach's page, which stands")

        app.navigationBars["Marta Kowalska"].buttons.firstMatch.tap()
        showCoachPane(.coaching)
        tapAfterScrolling(app.buttons[CoachingIDs.profile])
        XCTAssertTrue(app.navigationBars["Coach profile"].waitForExistence(timeout: 10), "the chip opens the coach profile")
        tapAfterScrolling(app.buttons["coach-profile-view-page"])
        XCTAssertTrue(share.waitForExistence(timeout: 10), "the coach's own page has its share")
        share.tap()
        let code = app.images[CoachContactIDs.shareCode]
        XCTAssertTrue(code.waitForExistence(timeout: 10), "one tap raises the sheet with the QR code")

        tapAfterScrolling(app.buttons[CoachContactIDs.shareSend])
        assertTheSystemShareIsUp("the sheet's Share raises the system's share")
        closeTheSystemShare(tappingAt: Self.clearOfThePopovers)
        let done = app.buttons[CoachContactIDs.shareDone]
        XCTAssertTrue(done.waitForExistence(timeout: 5) && code.exists, "over the sheet, which stands")
        done.tap()
        XCTAssertTrue(code.waitForNonExistence(timeout: 5), "Done closes the sheet")
    }
}
