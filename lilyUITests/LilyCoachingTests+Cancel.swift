import XCTest

/// The coach's cancel of a confirmed session on the Coaching pane. Mia's is the mock coach's next confirmed
/// session (`MockCoachFixtures`, the first Saturday ahead), so it has never begun and its card offers the cancel.
extension LilyCoachingTests {
    /// The cancel asks first and says what the other side learns; kept, the session stays with the confirmed
    /// ones; cancelled, its card leaves them.
    @MainActor
    func testTheCoachCancelsAConfirmedSessionAfterTheQuestion() {
        openCoaching()
        let session = app.descendants(matching: .any)[CoachingIDs.sessionPrefix + CoachingPaneIDs.miaSession]
        XCTAssertTrue(session.waitForExistence(timeout: 10), "Mia's confirmed session stands with the ones ahead")
        let cancel = app.buttons["coaching-cancel-" + CoachingPaneIDs.miaSession]
        scrollUntilHittable(cancel, "a confirmed session that has not begun offers its cancel", maxSwipes: 6)
        cancel.tap()
        let question = app.alerts.firstMatch
        XCTAssertTrue(question.waitForExistence(timeout: 5), "cancelling asks first")
        XCTAssertTrue(question.staticTexts["Cancel this session?"].exists)
        XCTAssertTrue(question.staticTexts["The person is told, and the time becomes free again."].exists,
                      "the question says what the other side learns")
        confirm("Keep session")
        XCTAssertTrue(session.waitForExistence(timeout: 5), "kept: the session stays")

        scrollUntilHittable(cancel, maxSwipes: 2)
        cancel.tap()
        confirm("Cancel session")
        XCTAssertTrue(session.waitForNonExistence(timeout: 10), "a cancelled session leaves the confirmed ones")
        XCTAssertFalse(cancel.exists, "and with it its cancel")
    }
}
