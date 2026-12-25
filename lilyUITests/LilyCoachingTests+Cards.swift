import XCTest

/// The cards of the Coaching pane as the coach meets them, against the mock coach's world: a card is one tap to
/// its session, its actions are one family with a tap room of their own, and the chips over the week stand
/// centred. A test in an extension is discovered only when `@objc`.
extension LilyCoachingTests {
    /// The name at the head of a request's card opens the session's page, not the person's profile, and so does
    /// the card's own edge under its buttons; the way to the person is the page's header, which opens their
    /// profile. On the card Approve, Decline and the chat circle are one height, the circle round and last in
    /// their row.
    @objc @MainActor
    func testACardIsOneTapToItsSessionAndThePageLeadsOnToThePerson() {
        openCoaching()
        let card = app.descendants(matching: .any)[CoachingIDs.requestPrefix + CoachingIDs.piotrRequest]
        XCTAssertTrue(card.waitForExistence(timeout: 10), "Piotr's request waits")
        let lines = app.buttons[CoachingPaneIDs.openPrefix + CoachingIDs.piotrRequest]
        XCTAssertTrue(lines.label.contains("Piotr"), "the card's lines name who asks: \(lines.label)")
        assertTheAnswersAndTheChatCircleAreOneHeight()

        // Where the name stands, past the initials: the link to the profile it used to be.
        dragToMiddle(card)
        card.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 100, dy: 28)).tap()
        assertThePageOfPiotrsRequestIsOpen("a tap on the name opens the session")
        let person = app.buttons[CoachingPaneIDs.sessionPagePerson]
        XCTAssertTrue(person.waitForExistence(timeout: 10), "whose header names who asks")
        XCTAssertTrue(person.label.contains("Piotr"), "Piotr: \(person.label)")
        person.tap()
        XCTAssertTrue(app.navigationBars["Piotr"].waitForExistence(timeout: 10), "and is the way to their profile")
        app.navigationBars.buttons.firstMatch.tap()
        assertThePageOfPiotrsRequestIsOpen("Back returns to the session")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(card.waitForExistence(timeout: 10), "and Back again to the pane")

        // The card's own padding is the card's too: its top trailing corner, clear of every button's hit area.
        dragToMiddle(card)
        card.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 0)).withOffset(CGVector(dx: -8, dy: 8)).tap()
        assertThePageOfPiotrsRequestIsOpen("a tap on the card's edge opens the session as well")
    }

    /// Between Approve and Decline the card is the card's: a tap in the gap that keeps the two apart opens the
    /// session and answers nothing. A tap just over Decline, in the room a finger needs and outside what is
    /// drawn, is Decline's, which asks first; kept, the request still waits.
    @objc @MainActor
    func testTheGapBetweenTwoAnswersIsTheCardsAndATapBesideOneIsItsOwn() {
        openCoaching()
        let card = app.descendants(matching: .any)[CoachingIDs.requestPrefix + CoachingIDs.piotrRequest]
        XCTAssertTrue(card.waitForExistence(timeout: 10), "Piotr's request waits")
        let approve = app.buttons[CoachingIDs.approvePrefix + CoachingIDs.piotrRequest]
        let decline = app.buttons[CoachingIDs.declinePrefix + CoachingIDs.piotrRequest]
        XCTAssertTrue(approve.exists && decline.exists, "with its two answers")

        dragToMiddle(card)
        let first = drawnFrame(ofRoomedControl: approve)
        let second = drawnFrame(ofRoomedControl: decline)
        XCTAssertLessThan(abs(first.midY - second.midY), 2, "side by side")
        let gap = second.minX - first.maxX
        XCTAssertEqual(gap, SessionCardIDs.controlGap, accuracy: 1, "a gap of the row's own keeps them apart: \(gap)")
        let between = CGVector(dx: first.maxX + gap / 2, dy: first.midY)
        app.coordinate(withNormalizedOffset: .zero).withOffset(between).tap()
        assertThePageOfPiotrsRequestIsOpen("a tap between the two answers opens the session")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(card.waitForExistence(timeout: 10), "Back returns to the pane")

        dragToMiddle(card)
        tapJustOver(cardControl: decline, by: SessionCardIDs.besideACapsule)
        XCTAssertTrue(app.alerts.firstMatch.staticTexts["Decline this request?"].waitForExistence(timeout: 5),
                      "a tap just over Decline presses it: it asks first")
        confirm("Keep request")
        XCTAssertTrue(card.waitForExistence(timeout: 5), "kept: the request still waits")
    }

    /// The three chips and the one that passes the coach's page on stand centred in the pane, each line of them
    /// where they wrap: as far from the pane's leading edge as from its trailing one.
    @objc @MainActor
    func testTheToolChipsStandCentred() {
        openCoaching()
        let identifiers = [CoachingIDs.schedule, CoachingIDs.offers, CoachingIDs.profile, "coaching-share"]
        let chips = identifiers.map { app.buttons[$0] }
        for chip in chips {
            XCTAssertTrue(chip.waitForExistence(timeout: 10), "\(chip.identifier) is offered")
        }
        // The chips stand under the pane's cards, and the one that passes the page on arrives with the own
        // coach: the row is brought into view and judged once it stands still.
        dragToMiddle(chips[0])
        waitUntilHittableAndStill(chips[0])
        let lines = Dictionary(grouping: chips.map(\.frame)) { Int($0.midY.rounded()) }
        for line in lines.values {
            let leading = line.map(\.minX).min() ?? 0
            let trailing = app.frame.maxX - (line.map(\.maxX).max() ?? 0)
            // A line that fills the pane stands at both margins; a shorter one has the same room on both sides.
            XCTAssertEqual(leading, trailing, accuracy: 2, "a line of chips is centred: \(line)")
        }
    }

    @MainActor
    private func assertThePageOfPiotrsRequestIsOpen(_ message: String) {
        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 10), message)
        XCTAssertTrue(app.buttons["session-page-approve"].waitForExistence(timeout: 10), "where the coach answers it")
    }

    @MainActor
    private func assertTheAnswersAndTheChatCircleAreOneHeight() {
        let approve = app.buttons[CoachingIDs.approvePrefix + CoachingIDs.piotrRequest]
        let decline = app.buttons[CoachingIDs.declinePrefix + CoachingIDs.piotrRequest]
        let chat = app.buttons["coaching-chat-" + CoachingIDs.piotrRequest]
        XCTAssertTrue(approve.exists && decline.exists && chat.exists, "the card offers its answers and the conversation")
        let first = drawnFrame(ofRoomedControl: approve)
        let second = drawnFrame(ofRoomedControl: decline)
        let circle = drawnFrame(ofRoomedControl: chat)
        XCTAssertEqual(second.height, first.height, accuracy: 1, "the two answers are one height")
        XCTAssertEqual(circle.height, first.height, accuracy: 1, "and the chat circle is as tall")
        XCTAssertEqual(circle.width, circle.height, accuracy: 1, "and round")
        XCTAssertLessThan(abs(circle.midY - first.midY), 2, "in their row")
        XCTAssertGreaterThan(circle.minX, second.maxX, "which it ends")
        XCTAssertEqual(second.minX - first.maxX, SessionCardIDs.controlGap, accuracy: 1, "the answers one gap apart")
        let card = app.descendants(matching: .any)[CoachingIDs.requestPrefix + CoachingIDs.piotrRequest]
        let inset = SessionCardIDs.cardInset
        XCTAssertEqual(card.frame.maxX - circle.maxX, inset, accuracy: 1, "at the card's content edge")
        XCTAssertEqual(card.frame.maxY - first.maxY, inset, accuracy: 1, "over the card's padding and no more")
    }
}
