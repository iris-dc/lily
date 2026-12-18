import XCTest

/// A session's own page and the next session's card, mirrored by hand from
/// `AccessibilityIdentifiers+Session.swift`.
enum SessionPageIDs {
    static let status = "session-page-status"
    static let person = "session-page-person"
    static let map = "session-page-map"
    static let timeline = "session-page-timeline"
    static let cancel = "session-page-cancel"
    static let approve = "session-page-approve"
    static let decline = "session-page-decline"
    static let message = "session-action-message"
    static let directions = "session-action-directions"
    static let calendar = "session-action-calendar"
    static let requestedStep = "session-step-requested"
    static let waitingStep = "session-step-waiting"
    static let confirmedStep = "session-step-confirmed"
    static let reminderStep = "session-step-reminder"
    static let nextSession = "next-session"
    static let nextOpen = "next-session-open"
}

/// A session's own page against the mock world: what it shows of a confirmed session and of a request, the
/// cancel at its foot, and the conversation a card of My sessions opens. A test in an extension is discovered
/// only when `@objc`.
extension LilyCoachSessionsTests {
    /// A confirmed session's page, opened from the next session's card: the place on a map, the three things one
    /// does with a session, where it stands, and at its foot the cancel, which asks first and leaves the page
    /// saying Cancelled with the conversation alone. Back on My sessions the session after it has the card, which
    /// says that its coach proposed another time for it.
    @objc @MainActor
    func testAConfirmedSessionsPageShowsThePlaceTheActionsAndWhereItStandsAndIsCancelledThere() {
        tapSignInWithApple()
        openMySessions()
        let next = app.buttons[SessionPageIDs.nextOpen]
        XCTAssertTrue(next.waitForExistence(timeout: 10), "the next confirmed session stands on a card of its own")
        next.tap()
        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 5), "its card opens the session's own page")
        XCTAssertTrue(app.tabBars.buttons["Home"].waitForNonExistence(timeout: 5), "which covers the tab bar")

        let status = app.descendants(matching: .any)[SessionPageIDs.status]
        XCTAssertTrue(status.waitForExistence(timeout: 5))
        XCTAssertEqual(status.label, "Confirmed")
        XCTAssertTrue(app.buttons[SessionPageIDs.person].label.contains("Aylin Demir"), "the page names the coach")
        XCTAssertTrue(app.buttons[SessionPageIDs.map].waitForExistence(timeout: 5), "the place is on a map")
        for action in [SessionPageIDs.message, SessionPageIDs.directions, SessionPageIDs.calendar] {
            XCTAssertTrue(app.buttons[action].waitForExistence(timeout: 5), "\(action) is offered")
        }
        XCTAssertTrue(app.descendants(matching: .any)[SessionPageIDs.timeline].waitForExistence(timeout: 5),
                      "the page says where the booking stands")
        for step in [SessionPageIDs.requestedStep, SessionPageIDs.confirmedStep, SessionPageIDs.reminderStep] {
            XCTAssertTrue(app.descendants(matching: .any)[step].exists, "\(step) is listed")
        }

        let cancel = app.buttons[SessionPageIDs.cancel]
        scrollUntilHittable(cancel, maxSwipes: 6)
        XCTAssertEqual(cancel.label, "Cancel session")
        cancel.tap()
        confirm("Keep session")
        XCTAssertTrue(cancel.waitForExistence(timeout: 5), "kept: the session stays")
        XCTAssertEqual(status.label, "Confirmed")
        cancel.tap()
        confirm("Cancel session")
        XCTAssertTrue(cancel.waitForNonExistence(timeout: 10), "a cancelled session offers no cancel")
        XCTAssertTrue(waitUntil(status, holds: "label == %@", "Cancelled"), "and the page says how it stands")
        XCTAssertTrue(app.buttons[SessionPageIDs.message].exists, "the conversation stays")
        XCTAssertFalse(app.buttons[SessionPageIDs.directions].exists, "the way there goes with the session")
        XCTAssertFalse(app.descendants(matching: .any)[SessionPageIDs.reminderStep].exists, "and so does its reminder")

        goBackToTheTabBar()
        XCTAssertTrue(waitUntil(next, holds: "label CONTAINS %@", "Marta Kowalska"),
                      "My sessions follows: the confirmed session after it is the next one")
        XCTAssertTrue(calledOffSession(with: "Aylin Demir").waitForExistence(timeout: 10),
                      "and the session stands with the ones called off, behind their heading")
        XCTAssertTrue(next.label.contains("New time proposed: "), "whose card says Marta proposed another time: \(next.label)")
    }

    /// A request's page says that it waits and offers its withdrawal; back on My sessions, the circle on its card
    /// opens the conversation with the coach in place.
    @objc @MainActor
    func testARequestsPageOffersItsWithdrawalAndACardsMessageOpensTheChat() {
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
        XCTAssertTrue(app.descendants(matching: .any)[SessionPageIDs.waitingStep].waitForExistence(timeout: 5),
                      "it waits for the coach's answer")
        XCTAssertTrue(labelled("First session. I would like to work on my backhand.").exists, "the note is on the page")
        let cancel = app.buttons[SessionPageIDs.cancel]
        scrollUntilHittable(cancel, maxSwipes: 6)
        XCTAssertEqual(cancel.label, "Cancel request")
        app.navigationBars.buttons.firstMatch.tap()

        XCTAssertTrue(request.waitForExistence(timeout: 5), "Back returns to My sessions")
        let message = messageButton(of: request)
        scrollUntilHittable(message, maxSwipes: 4)
        XCTAssertEqual(message.label, "Message")
        message.tap()
        XCTAssertTrue(app.descendants(matching: .any)["chat-composer"].waitForExistence(timeout: 10),
                      "the circle opens the conversation with the coach")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(request.waitForExistence(timeout: 5), "and Back returns to My sessions")
    }

    /// The session's page a card opened: how the booking stands, with no cancel for one that is over, and its
    /// header leading on to the coach's page.
    @MainActor
    func assertTheSessionsPageLeadsOnToItsCoach(named coach: String, standing: String) {
        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 5), "a card opens the session's own page")
        let status = app.descendants(matching: .any)[SessionPageIDs.status]
        XCTAssertTrue(status.waitForExistence(timeout: 5), "which says how the booking stands")
        XCTAssertEqual(status.label, standing)
        XCTAssertFalse(app.buttons[SessionPageIDs.cancel].exists, "what is over offers no cancel")
        let person = app.buttons[SessionPageIDs.person]
        XCTAssertTrue(person.waitForExistence(timeout: 5), "its header names the coach")
        person.tap()
        XCTAssertTrue(app.navigationBars[coach].waitForExistence(timeout: 5), "and leads on to the coach's page")
        XCTAssertTrue(app.descendants(matching: .any)[CoachIDs.stats].waitForExistence(timeout: 5), "with the coach on it")
    }

    /// Back from the session's page, which covered the tab bar: the bar stands again.
    @MainActor
    private func goBackToTheTabBar() {
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 5), "Back brings the tab bar back")
    }

    /// The circle on the card `session` that opens the conversation with its coach.
    @MainActor
    private func messageButton(of session: XCUIElement) -> XCUIElement {
        let id = session.identifier.replacingOccurrences(of: CoachBookingIDs.openPrefix, with: "")
        return app.buttons[CoachBookingIDs.messagePrefix + id]
    }
}
