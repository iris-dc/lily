import XCTest

/// The meeting point on a session, against the mock world: Aylin names one, and the caller's confirmed session
/// with her carries it. A test in an extension is discovered only when `@objc`.
extension LilyCoachSessionsTests {
    /// A session's page says where exactly the two meet, under the place's name; the coach's page, one tap
    /// further, says the same under "Where".
    @objc @MainActor
    func testASessionsPageSaysWhereExactlyTheTwoMeetAndSoDoesTheCoachsPage() {
        tapSignInWithApple()
        openMySessions()
        let next = app.buttons[SessionPageIDs.nextOpen]
        XCTAssertTrue(next.waitForExistence(timeout: 10), "the next confirmed session stands on a card of its own")
        next.tap()
        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 5), "its card opens the session's own page")

        let map = app.buttons[SessionPageIDs.map]
        XCTAssertTrue(map.waitForExistence(timeout: 5), "the place is on a map")
        let meetingPoint = app.descendants(matching: .any)[CoachContactIDs.sessionMeetingPoint]
        XCTAssertTrue(meetingPoint.waitForExistence(timeout: 5), "and the page says where exactly the two meet there")
        XCTAssertTrue(meetingPoint.label.contains(CoachContactIDs.aylinMeetingPoint), "as Aylin has it: \(meetingPoint.label)")
        XCTAssertGreaterThan(meetingPoint.frame.minY, map.frame.minY, "under the map and the place's name")

        app.buttons[SessionPageIDs.person].tap()
        XCTAssertTrue(app.navigationBars["Aylin Demir"].waitForExistence(timeout: 10), "the coach's line opens their page")
        let onThePage = app.descendants(matching: .any)[CoachContactIDs.pageMeetingPoint]
        XCTAssertTrue(onThePage.waitForExistence(timeout: 10), "which names the meeting point under the place")
        XCTAssertTrue(onThePage.label.contains(CoachContactIDs.aylinMeetingPoint), "the same one: \(onThePage.label)")
    }
}
