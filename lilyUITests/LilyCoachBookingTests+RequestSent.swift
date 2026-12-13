import XCTest

/// "Request sent" with "Say hello" against the mock world: a first message to the coach from the page a request's
/// sheet turns into, where that message stands afterwards, and what one that does not go leaves. A test in an
/// extension is discovered only when `@objc`.
extension LilyCoachBookingTests {
    /// A request goes through and its sheet says so. A ready line is tapped and stands as sent; words typed in
    /// the field go with the send control and the field clears. Done lands on My sessions with the request
    /// waiting, and the circle on its card opens the conversation with the coach, where both messages stand.
    @objc @MainActor
    func testARequestSentSaysHelloAndTheMessagesStandInTheConversationWithTheCoach() {
        tapSignInWithApple()
        openSchedule(of: CoachIDs.lenaRow, named: "Lena Fischer")
        let proceed = app.buttons[CoachBookingIDs.proceed]
        XCTAssertTrue(proceed.waitForExistence(timeout: 5))
        chooseAFreeStartOfTheComingWeek(continuingWith: proceed)
        XCTAssertTrue(app.navigationBars["Request a session"].waitForExistence(timeout: 5), "Continue opens the request")
        app.buttons[CoachBookingIDs.submit].tap()

        passRequestSent(with: "Lena Fischer") { [self] in
            sayHelloWithAReadyLine()
            sayHelloInWords("See you on court")
        }

        XCTAssertTrue(coachPanes.waitForExistence(timeout: 10), "Done lands on the tab's root")
        assertCoachPaneIsShown(.mySessions, "with My sessions showing")
        let request = session(with: "Lena Fischer", in: CoachBookingIDs.waiting)
        XCTAssertTrue(request.waitForExistence(timeout: 10), "the request waits for the coach's approval")

        let id = request.identifier.replacingOccurrences(of: CoachBookingIDs.openPrefix, with: "")
        let message = app.buttons[CoachBookingIDs.messagePrefix + id]
        scrollUntilHittable(message, maxSwipes: 4)
        message.tap()
        XCTAssertTrue(app.descendants(matching: .any)["chat-composer"].waitForExistence(timeout: 10),
                      "the circle on its card opens the conversation with the coach")
        XCTAssertTrue(app.staticTexts["It's my first session"].waitForExistence(timeout: 10),
                      "the ready line stands in the conversation as a message of the caller's")
        XCTAssertTrue(app.staticTexts["See you on court"].waitForExistence(timeout: 5), "and so do the words typed after it")
    }

    /// A first message that does not go: the shared popup says so over the sheet, the words stay in the field,
    /// and the page is free again, so Done still leads on to the request that waits. The popup is held open for
    /// the run: it fades after four seconds on its own, which on the runner was before the test had looked.
    @objc @MainActor
    func testAHelloThatDoesNotGoShowsThePopupOnTheSheetAndKeepsItsWords() {
        relaunch(appending: "-hold-popups")
        tapSignInWithApple()
        openSchedule(of: CoachIDs.lenaRow, named: "Lena Fischer")
        let proceed = app.buttons[CoachBookingIDs.proceed]
        XCTAssertTrue(proceed.waitForExistence(timeout: 5))
        chooseAFreeStartOfTheComingWeek(continuingWith: proceed)
        XCTAssertTrue(app.navigationBars["Request a session"].waitForExistence(timeout: 5), "Continue opens the request")
        app.buttons[CoachBookingIDs.submit].tap()

        passRequestSent(with: "Lena Fischer") { [self] in
            // The mock chat fails a message that starts so, as a lost connection would.
            sayAHelloThatDoesNotGo("!fail")
        }

        XCTAssertTrue(coachPanes.waitForExistence(timeout: 10), "Done lands on the tab's root")
        XCTAssertTrue(session(with: "Lena Fischer", in: CoachBookingIDs.waiting).waitForExistence(timeout: 10),
                      "the request waits for the coach's approval all the same")
    }

    /// Words that will not go are typed and sent: the popup tells it above the sheet, the words stay in the
    /// field, and the send control and the ready lines are free for another try.
    @MainActor
    private func sayAHelloThatDoesNotGo(_ words: String) {
        let field = app.textFields[RequestSentIDs.field]
        let send = app.buttons[RequestSentIDs.send]
        scrollUntilHittable(field, maxSwipes: 2)
        enter(words, into: field)
        assertBecomesEnabled(send, "typed words can be sent")
        send.tap()

        // The popup combines its children into one element, so match on the label.
        let popup = labelled("You're offline")
        XCTAssertTrue(popup.waitForExistence(timeout: 10), "a message that did not go reaches the shared popup")
        waitUntilHittableAndStill(popup)
        XCTAssertTrue(popup.isHittable, "which sits above the sheet, not behind it")
        XCTAssertEqual(field.value as? String, words, "the words stay in the field to be sent again")
        assertBecomesEnabled(send, "the send control is free for another try")
        assertBecomesEnabled(app.buttons[RequestSentIDs.firstSessionLine], "and so are the ready lines")
    }

    /// "Say hello" offers its three ready lines; the first is tapped, stands as sent and is told so.
    @MainActor
    private func sayHelloWithAReadyLine() {
        let line = app.buttons[RequestSentIDs.firstSessionLine]
        scrollUntilHittable(line, maxSwipes: 2)
        XCTAssertEqual(line.label, "It's my first session")
        for other in [RequestSentIDs.whatToBringLine, RequestSentIDs.whereToMeetLine] {
            XCTAssertTrue(app.buttons[other].exists, "\(other) is offered too")
        }
        line.tap()
        XCTAssertTrue(waitUntil(line, holds: "isSelected == true"), "a line that went stands as sent")
        XCTAssertFalse(app.buttons[RequestSentIDs.whatToBringLine].isSelected, "the others are still to send")
    }

    /// The field names the coach by their first name; the send control is off until there are words, sends
    /// them, and the field clears.
    @MainActor
    private func sayHelloInWords(_ words: String) {
        let field = app.textFields[RequestSentIDs.field]
        let send = app.buttons[RequestSentIDs.send]
        XCTAssertTrue(field.waitForExistence(timeout: 5), "Say hello has a field")
        XCTAssertTrue(text(of: field).contains("Write to Lena…"), "it says whom it writes to: \(text(of: field))")
        XCTAssertFalse(send.isEnabled, "nothing typed, nothing to send")
        enter(words, into: field)
        assertBecomesEnabled(send, "typed words can be sent")
        send.tap()
        XCTAssertTrue(waitUntil(field, holds: "value != %@", words), "the field clears once its words went")
        XCTAssertTrue(waitUntil(send, holds: "isEnabled == false"), "and the control is off again")
    }
}
