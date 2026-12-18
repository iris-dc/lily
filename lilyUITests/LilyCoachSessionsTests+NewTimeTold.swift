import XCTest

/// Where the mock world tells of the new time Marta proposes for the caller's later Saturday session: the inbox's
/// notice, mirrored by hand from `MockInboxFixtures.bookingTimeProposedID`, and what its card and the
/// conversation's say.
enum NewTimeToldIDs {
    static let notice = "inbox-item-01J8MOCKNA0000000000000007"
    static let caption = "New time proposed"
    static let offer = "Private lesson"
    static let replaced = "Instead of"
    /// How an agenda names a day; a card that sets two times beside each other names both by the date.
    static let relativeDays = ["Today", "Tomorrow"]
}

/// A new time proposed, as the conversation with the coach and the inbox tell of it, against the mock world. A
/// test in an extension is discovered only when `@objc`.
extension LilyCoachSessionsTests {
    /// The conversation with Marta, opened from her page, carries her proposal as a card that names the offer
    /// and the time it would replace. No button opens the session: a tap on the card itself does, and Back leads
    /// to the Coaches root.
    @objc @MainActor
    func testANewTimeProposedStandsInTheConversationAndItsCardOpensTheSession() {
        tapSignInWithApple()
        openCoachesTab()
        tapAfterScrolling(app.buttons[CoachIDs.martaRow], "Find lists Marta")
        XCTAssertTrue(app.navigationBars["Marta Kowalska"].waitForExistence(timeout: 5), "her card opens her page")
        let chat = app.buttons[CoachIDs.chat]
        XCTAssertTrue(chat.waitForExistence(timeout: 5), "which offers the conversation with her")
        waitUntilHittableAndStill(chat)
        chat.tap()
        let composer = app.descendants(matching: .any)[BookingCardIDs.composer]
        XCTAssertTrue(composer.waitForExistence(timeout: 10), "the chat circle opens the conversation with Marta")

        let proposals = NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@",
                                    BookingCardIDs.updatePrefix,
                                    NewTimeToldIDs.caption)
        let card = app.buttons.matching(proposals).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 10), "the conversation carries her proposal as a card")
        for part in [NewTimeToldIDs.offer, NewTimeToldIDs.replaced] {
            XCTAssertTrue(card.label.contains(part), "the card says \"\(part)\": \(card.label)")
        }
        for day in NewTimeToldIDs.relativeDays {
            XCTAssertFalse(card.label.contains(day), "both its days are named by the date: \(card.label)")
        }
        scrollUntilHittable(card, "the card stands in view", direction: .down, maxSwipes: 3)
        waitUntilHittableAndStill(card)
        tapTheSurface(of: card)

        assertTheSessionWithMartaIsOpen("a tap on the card opens the session's page")
        XCTAssertTrue(composer.waitForNonExistence(timeout: 5), "the conversation is left behind")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.segmentedControls[CoachBookingIDs.segment].waitForExistence(timeout: 10),
                      "Back leads to the Coaches root")
    }

    /// The inbox holds the notice of the new time Marta proposes; its card says what is proposed for which
    /// offer and opens the session it speaks of.
    @objc @MainActor
    func testTheInboxTellsOfANewTimeAndItsNoticeOpensTheSession() {
        tapSignInWithApple()
        openInbox()
        let notice = app.buttons[NewTimeToldIDs.notice]
        XCTAssertTrue(notice.waitForExistence(timeout: 10), "the inbox holds the notice of the new time")
        scrollUntilHittable(notice, "the notice scrolls into view", direction: .down)
        for part in [NewTimeToldIDs.caption, NewTimeToldIDs.offer, NewTimeToldIDs.replaced] {
            XCTAssertTrue(notice.label.contains(part), "the notice says \"\(part)\": \(notice.label)")
        }
        notice.tap()

        assertTheSessionWithMartaIsOpen("the notice opens the session it speaks of")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.segmentedControls[CoachBookingIDs.segment].waitForExistence(timeout: 10),
                      "Back leads to the Coaches tab's root")
    }

    /// The session's own page stands on screen and names Marta as its coach.
    @MainActor
    private func assertTheSessionWithMartaIsOpen(_ message: String) {
        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 10), message)
        XCTAssertTrue(app.descendants(matching: .any)[SessionPageIDs.status].waitForExistence(timeout: 10),
                      "which says how the session stands")
        let person = app.buttons[SessionPageIDs.person]
        XCTAssertTrue(person.waitForExistence(timeout: 5), "and names its coach")
        XCTAssertTrue(person.label.contains("Marta Kowalska"), "the session with Marta: \(person.label)")
    }
}
