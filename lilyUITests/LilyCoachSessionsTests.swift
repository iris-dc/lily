import XCTest

/// A player's sessions against the mock world: My sessions with its next session, what is to answer, its sections
/// and their cards, a session's own page (the place, the actions, a new time, the coach's notes), and the cards a
/// session leaves in the conversation and the inbox. Booking one is walked in `LilyCoachBookingTests`: two
/// classes, so that each fits a CI shard (`UI_SHARDS` in `scripts/ci.sh`). "Called off" and "Past" stand folded
/// to their headings: a walk opens one (`openSessionsFold`) before it looks for a card there.
final class LilyCoachSessionsTests: LilyUITestCase {
    /// My sessions shows the next confirmed session on a card of its own over what waits, what is confirmed and
    /// what is over; a confirmed session asks before it is cancelled, the one after it then takes the card, a
    /// finished one offers Rate, and a card opens the session's own page, whose header leads on to the coach's.
    /// What stands over that card, the new time to answer, is another test's (`LilyCoachSessionsTests+ToAnswer.swift`).
    @MainActor
    func testMySessionsShowsItsSectionsAndAConfirmedSessionAsksBeforeCancelling() {
        tapSignInWithApple()
        openMySessions()
        for section in [CoachBookingIDs.waiting, CoachBookingIDs.upcoming, CoachBookingIDs.past] {
            XCTAssertTrue(app.descendants(matching: .any)[section].waitForExistence(timeout: 10), "\(section) is shown")
        }
        XCTAssertTrue(session(with: "Marta Kowalska", in: CoachBookingIDs.waiting).exists, "the request with Marta waits")
        let next = app.buttons[SessionPageIDs.nextOpen]
        XCTAssertTrue(next.waitForExistence(timeout: 5), "the next confirmed session stands on a card of its own")
        XCTAssertTrue(next.label.contains("Aylin Demir"), "naming its coach: \(next.label)")
        let waiting = app.descendants(matching: .any)[CoachBookingIDs.waiting]
        XCTAssertLessThan(next.frame.minY, waiting.frame.minY, "over the agenda's sections")

        let confirmed = session(with: "Aylin Demir", in: CoachBookingIDs.upcoming)
        XCTAssertTrue(confirmed.waitForExistence(timeout: 5), "the confirmed session is ahead")
        let cancel = cancelButton(of: confirmed)
        scrollUntilHittable(cancel, maxSwipes: 4)
        XCTAssertEqual(cancel.label, "Cancel session")
        cancel.tap()
        confirm("Keep session")
        XCTAssertTrue(confirmed.waitForExistence(timeout: 5), "kept: the session stays")
        cancel.tap()
        confirm("Cancel session")
        XCTAssertTrue(confirmed.waitForNonExistence(timeout: 10), "a cancelled session is no longer ahead")
        XCTAssertTrue(waitUntil(next, holds: "label CONTAINS %@", "Marta Kowalska"),
                      "nor the next one: the confirmed session after it takes its card")
        let cancelled = calledOffSession(with: "Aylin Demir")
        scrollUntilHittable(cancelled, maxSwipes: 6)
        openSessionsFold(SessionFoldIDs.past)
        XCTAssertFalse(session(with: "Aylin Demir", in: CoachBookingIDs.past).exists, "next Saturday is not past")

        let rate = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", CoachBookingIDs.ratePrefix)).firstMatch
        scrollUntilHittable(rate, maxSwipes: 6)
        rate.tap()
        let star = app.buttons[CoachReviewIDs.star(1)]
        XCTAssertTrue(star.waitForExistence(timeout: 5), "Rate opens the review sheet")
        app.buttons[CoachReviewIDs.notNow].tap()
        XCTAssertTrue(star.waitForNonExistence(timeout: 5), "Not now closes it")

        XCTAssertTrue(cancelled.waitForExistence(timeout: 5))
        scrollUntilHittable(cancelled, direction: .down, maxSwipes: 6)
        cancelled.tap()
        assertTheSessionsPageLeadsOnToItsCoach(named: "Aylin Demir", standing: "Cancelled")
    }

    /// A guest is offered My sessions and asked to sign in there; signed in, their sessions show.
    @MainActor
    func testAGuestIsAskedToSignInOnMySessions() {
        relaunchAsGuest()
        openMySessions()
        XCTAssertTrue(app.staticTexts["You're browsing as a guest"].waitForExistence(timeout: 5), "a guest has no sessions")
        XCTAssertFalse(app.descendants(matching: .any)[CoachBookingIDs.waiting].exists)

        tapSignInWithApple()
        XCTAssertTrue(app.descendants(matching: .any)[CoachBookingIDs.waiting].waitForExistence(timeout: 10),
                      "signed in, the sessions load in place")
    }
}
