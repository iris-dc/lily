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
    /// Every session request that goes through turns its sheet into "Request sent" before the caller is led on to
    /// My sessions: the title, the line that `coach` approves each request, and the session as a card that waits,
    /// on a sheet that has grown to its whole height. `sayingHello` runs on the page, for a test that writes to
    /// the coach first; then Done closes the sheet.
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
        done.tap()
        XCTAssertTrue(done.waitForNonExistence(timeout: 10), "Done closes the sheet")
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
