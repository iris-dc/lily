import XCTest

/// A request taken back against the mock world: what the conversation with its coach tells of it, and the
/// question its own page asks first. A test in an extension is discovered only when `@objc`.
extension LilyCoachBookingTests {
    /// A session is asked of Daniel and taken back from its card, which asks first. The request then stands
    /// among the ones called off, and the circle on its card opens the conversation with him, which carries
    /// what became of it as a card: "Request withdrawn", in the caller's own words, and no cancelled session.
    @objc @MainActor
    func testAWithdrawnRequestLeavesItsCardInTheConversationWithTheCoach() {
        tapSignInWithApple()
        openSchedule(of: CoachIDs.danielRow, named: "Daniel Okafor")
        let proceed = app.buttons[CoachBookingIDs.proceed]
        XCTAssertTrue(proceed.waitForExistence(timeout: 5))
        chooseAFreeStartOfTheComingWeek(continuingWith: proceed)
        XCTAssertTrue(app.navigationBars["Request a session"].waitForExistence(timeout: 5), "Continue opens the request")
        app.buttons[CoachBookingIDs.submit].tap()
        passRequestSent(with: "Daniel Okafor")

        XCTAssertTrue(coachPanes.waitForExistence(timeout: 10), "Done lands on the tab's root")
        assertCoachPaneIsShown(.mySessions, "with My sessions showing")
        let request = session(with: "Daniel Okafor", in: CoachBookingIDs.waiting)
        XCTAssertTrue(request.waitForExistence(timeout: 10), "the request waits for the coach's approval")
        let id = request.identifier.replacingOccurrences(of: CoachBookingIDs.openPrefix, with: "")

        let cancel = app.buttons[CoachBookingIDs.cancelPrefix + id]
        scrollUntilHittable(cancel, maxSwipes: 4)
        XCTAssertEqual(cancel.label, "Cancel request")
        cancel.tap()
        XCTAssertTrue(app.alerts.firstMatch.staticTexts["Cancel this request?"].waitForExistence(timeout: 5),
                      "a withdrawal asks first, by the request's name")
        confirm("Cancel request")
        XCTAssertTrue(request.waitForNonExistence(timeout: 10), "a withdrawn request no longer waits")

        XCTAssertTrue(calledOffSession(with: "Daniel Okafor").waitForExistence(timeout: 10),
                      "it stands with the ones called off, behind their heading")
        let message = app.buttons[CoachBookingIDs.messagePrefix + id]
        scrollUntilHittable(message, maxSwipes: 6)
        XCTAssertEqual(message.label, "Message")
        message.tap()
        XCTAssertTrue(app.descendants(matching: .any)[BookingCardIDs.composer].waitForExistence(timeout: 10),
                      "the circle on its card opens the conversation with the coach")

        let withdrawn = updateCard(saying: "Request withdrawn")
        XCTAssertTrue(withdrawn.waitForExistence(timeout: 10), "the conversation carries what became of the request as a card")
        XCTAssertTrue(withdrawn.label.contains("You withdrew your request for"),
                      "in the words of the one who took it back: \(withdrawn.label)")
        XCTAssertTrue(withdrawn.label.contains("Shooting session"), "naming what was asked for: \(withdrawn.label)")
        XCTAssertFalse(withdrawn.label.localizedCaseInsensitiveContains("cancel"),
                       "no session was cancelled: \(withdrawn.label)")
        XCTAssertFalse(updateCard(saying: "Session cancelled").exists, "and no card says that one was")
    }

    /// The page of a request that waits asks before it withdraws it, in the words its card asks with: kept, the
    /// request still waits; withdrawn, the page says how it stands and offers no cancel, and My sessions no
    /// longer lists it among the ones that wait.
    @objc @MainActor
    func testARequestsPageAsksBeforeItIsWithdrawn() {
        tapSignInWithApple()
        openMySessions()
        let request = session(with: "Marta Kowalska", in: CoachBookingIDs.waiting)
        XCTAssertTrue(request.waitForExistence(timeout: 10), "the request with Marta waits")
        scrollUntilHittable(request, maxSwipes: 4)
        request.tap()
        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 5), "a card opens the session's own page")
        let status = app.descendants(matching: .any)[SessionPageIDs.status]
        XCTAssertTrue(status.waitForExistence(timeout: 5))
        XCTAssertEqual(status.label, "Waiting for approval")

        let cancel = app.buttons[SessionPageIDs.cancel]
        scrollUntilHittable(cancel, maxSwipes: 6)
        XCTAssertEqual(cancel.label, "Cancel request")
        cancel.tap()
        XCTAssertTrue(app.alerts.firstMatch.staticTexts["Cancel this request?"].waitForExistence(timeout: 5),
                      "the page asks first, by the request's name")
        confirm("Keep request")
        XCTAssertTrue(cancel.waitForExistence(timeout: 5), "kept: the request still waits")
        XCTAssertEqual(status.label, "Waiting for approval")
        cancel.tap()
        confirm("Cancel request")
        XCTAssertTrue(cancel.waitForNonExistence(timeout: 10), "a withdrawn request offers no cancel")
        XCTAssertTrue(waitUntil(status, holds: "label == %@", "Cancelled"), "and the page says how it stands")

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(coachPanes.waitForExistence(timeout: 10), "Back returns to My sessions")
        XCTAssertTrue(request.waitForNonExistence(timeout: 10), "where the request no longer waits")
    }

    /// The card of the conversation on screen that says what became of a session under `caption`: the cards'
    /// identifiers end in the message's id, which the mock mints per run.
    @MainActor
    private func updateCard(saying caption: String) -> XCUIElement {
        let cards = NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", BookingCardIDs.updatePrefix, caption)
        return app.buttons.matching(cards).firstMatch
    }
}
