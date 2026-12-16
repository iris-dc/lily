import XCTest

/// The page a session request's sheet turns into once the request was sent, mirrored by hand from
/// `AccessibilityIdentifiers+RequestSent.swift`.
enum RequestSentIDs {
    static let page = "request-sent"
    static let summary = "request-sent-summary"
    static let status = "request-sent-status"
    static let done = "request-sent-done"
    static let hello = "say-hello"
    static let field = "say-hello-field"
    static let send = "say-hello-send"
    static let firstSessionLine = "say-hello-line-first-session"
    static let whatToBringLine = "say-hello-line-what-to-bring"
    static let whereToMeetLine = "say-hello-line-where-to-meet"
}

extension LilyUITestCase {
    /// Every session request that goes through turns its sheet into "Request sent": the title, the line that
    /// `coach` approves each request, and the session as a card that waits, on a sheet that has grown to its
    /// whole height. `sayingHello` runs on the page, for a test that writes to the coach first. My sessions
    /// stands under the sheet before Done is tapped, the page the request was made on gone; then Done closes
    /// the sheet, which leaves over My sessions with the request's card in sight, no scroll needed.
    @MainActor
    func passRequestSent(with coach: String, sayingHello: (@MainActor () -> Void)? = nil) {
        XCTAssertTrue(app.staticTexts["Request sent"].waitForExistence(timeout: 10),
                      "the request's sheet turns into the page that says it was sent")
        XCTAssertTrue(app.staticTexts["\(coach) approves each request before it is booked."].waitForExistence(timeout: 5),
                      "and what comes next")
        XCTAssertTrue(app.buttons[CoachBookingIDs.submit].waitForNonExistence(timeout: 5), "the form is gone from it")
        assertTheSentPageStandsWhole()
        let summary = app.descendants(matching: .any)[RequestSentIDs.summary]
        XCTAssertTrue(summary.waitForExistence(timeout: 5), "the session stands on it as a card")
        XCTAssertTrue(summary.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", coach)).firstMatch.exists,
                      "which names the coach")
        let status = app.descendants(matching: .any)[RequestSentIDs.status]
        XCTAssertTrue(status.waitForExistence(timeout: 5), "and says how the booking stands")
        XCTAssertEqual(status.label, "Waiting for approval")

        sayingHello?()

        let done = app.buttons[RequestSentIDs.done]
        XCTAssertTrue(done.waitForExistence(timeout: 5), "the page ends in Done")
        XCTAssertEqual(done.label, "Done")
        assertMySessionsStandsUnderTheSheet(leaving: "Pick a time")
        XCTAssertTrue(done.exists, "while the sheet still stands")
        done.tap()
        XCTAssertTrue(done.waitForNonExistence(timeout: 10), "Done closes the sheet")
        assertCoachPaneIsShown(.mySessions, "over My sessions")
        let cards = NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", CoachBookingIDs.openPrefix, coach)
        let request = app.descendants(matching: .any)[CoachBookingIDs.waiting].buttons.matching(cards).firstMatch
        XCTAssertTrue(request.waitForExistence(timeout: 10), "where the request waits for \(coach)")
        XCTAssertTrue(waitUntil(request, holds: "isHittable == true", timeout: 10), "in sight, with no scroll")
    }

    /// What only a landing made under the sheet gives: before the sheet is closed, the Coaches root is what
    /// stands behind it, My sessions showing, and the page the request was made on (`page`, by its bar's
    /// title) is gone from the stack.
    @MainActor
    func assertMySessionsStandsUnderTheSheet(leaving page: String) {
        XCTAssertTrue(coachPanes.waitForExistence(timeout: 10), "the tab's root stands under the sheet")
        assertCoachPaneIsShown(.mySessions, "with My sessions showing")
        XCTAssertTrue(app.navigationBars[page].waitForNonExistence(timeout: 5), "\(page) is no longer under it")
    }

    /// The sheet that says the request was sent stands whole: everything on the page is in the tree at half
    /// as well, so its height is what tells a sheet that grew from one that did not. A phone's sheet only: a
    /// regular width's form sheet has one height.
    @MainActor
    private func assertTheSentPageStandsWhole() {
        guard UIDevice.current.userInterfaceIdiom != .pad else { return }
        let page = app.descendants(matching: .any)[RequestSentIDs.page]
        XCTAssertTrue(page.waitForExistence(timeout: 5), "the sent page is the sheet's own")
        XCTAssertTrue(holdsSoon { page.frame.height > app.frame.height / 2 },
                      "the sheet grows to its whole height: the sent page stands taller than half the window")
    }
}
