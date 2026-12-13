import XCTest

/// A coach's meeting point and the ways a coach's page is passed on, mirrored by hand from
/// `AccessibilityIdentifiers+CoachContact.swift`, with the mock world's meeting points (`MockCoachFixtures`) and a
/// coach's share link (`AppConfig.CoachLinks`).
enum CoachContactIDs {
    static let meetingPointField = "coach-meeting-point"
    static let pageMeetingPoint = "coach-page-meeting-point"
    static let sessionMeetingPoint = "session-page-meeting-point"
    static let pageShare = "coach-page-share"
    static let doneShare = "coach-done-share"
    static let shareCode = "coach-share-code"
    static let shareLink = "coach-share-link"
    static let shareSend = "coach-share-send"
    static let shareCopy = "coach-share-copy"
    static let shareDone = "coach-share-done"
    static let linkPrefix = "https://api.iskra.red/coach/"
    static let martaLink = linkPrefix + "mock-coach-marta"
    static let martaMeetingPoint = "Court 4, behind the clubhouse"
    static let aylinMeetingPoint = "Märchenbrunnen, by the fountain steps"
    static let callerMeetingPoint = "Clubhouse door, court 3"
}

/// A coach's share link against the mock world. A UI test cannot tap a universal link, so the app is launched
/// with `-open-url` (`AppConfig.LaunchArguments.openURL`), which hands the link over the same way. A test in an
/// extension is discovered only when `@objc`.
extension LilyCoachesTests {
    /// The link opens that coach's page on the Coaches tab, for a guest too: the page anyone finds, with the
    /// meeting point under the place and its own link to pass on. Back leads to Find and the other coaches.
    @objc @MainActor
    func testACoachLinkOpensThatCoachsPageForAGuestAndBackLeadsToFind() {
        relaunch(appendingArguments: ["-start-as-guest", "-open-url", CoachContactIDs.martaLink])

        XCTAssertTrue(app.navigationBars["Marta Kowalska"].waitForExistence(timeout: 10), "the link opens the coach's page")
        XCTAssertTrue(app.descendants(matching: .any)[CoachIDs.stats].waitForExistence(timeout: 10), "read as any page is")
        XCTAssertTrue(app.buttons[CoachIDs.book].waitForExistence(timeout: 5), "a guest is offered the booking")
        let meetingPoint = app.descendants(matching: .any)[CoachContactIDs.pageMeetingPoint]
        XCTAssertTrue(meetingPoint.waitForExistence(timeout: 5), "under the place, where exactly the coach meets people")
        XCTAssertTrue(meetingPoint.label.contains(CoachContactIDs.martaMeetingPoint), "in her words: \(meetingPoint.label)")
        XCTAssertTrue(app.buttons[CoachContactIDs.pageShare].exists, "the page's own link can be passed on")

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(coachPanes.waitForExistence(timeout: 10), "Back leads to the tab's root")
        assertCoachPaneIsShown(.find, "on Find")
        XCTAssertTrue(app.buttons[CoachIDs.lenaRow].waitForExistence(timeout: 10), "where the other coaches are")
    }
}
