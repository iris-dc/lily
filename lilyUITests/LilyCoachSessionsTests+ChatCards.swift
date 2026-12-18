import XCTest

/// The player's side of a confirmed session's card in the conversation with the coach, against the mock world.
/// A test in an extension is discovered only when `@objc`.
extension LilyCoachSessionsTests {
    /// The conversation with Aylin, opened from the next session's card, carries her approval of the caller's
    /// session as a card: confirmed, the offer, the place, and the way there and the calendar as controls of
    /// their own. No button opens the session: a tap on the card itself does, over My sessions. Message on that
    /// page opens the conversation again, and there the card leads back to the page it was opened from.
    @objc @MainActor
    func testAConfirmedSessionsCardInTheConversationOpensTheSession() {
        tapSignInWithApple()
        openMySessions()
        tapAfterScrolling(app.buttons[BookingCardIDs.nextSessionMessage],
                          "the next session offers the conversation with its coach",
                          direction: .down)

        let card = assertTheConversationShowsAConfirmedSessionsCard(offer: "Running form check",
                                                                    place: "Volkspark Friedrichshain")
        tapTheSurface(of: card)
        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 10), "a tap on the card opens the session's page")
        let status = app.descendants(matching: .any)[SessionPageIDs.status]
        XCTAssertTrue(status.waitForExistence(timeout: 10), "which says how the session stands")
        XCTAssertEqual(status.label, "Confirmed")
        let person = app.buttons[SessionPageIDs.person]
        XCTAssertTrue(person.waitForExistence(timeout: 5), "and names its coach")
        XCTAssertTrue(person.label.contains("Aylin Demir"), "the session with Aylin: \(person.label)")
        let composer = app.descendants(matching: .any)[BookingCardIDs.composer]
        XCTAssertTrue(composer.waitForNonExistence(timeout: 5), "the conversation is left behind")

        tapAfterScrolling(app.buttons[SessionPageIDs.message], "the session's page offers the conversation")
        XCTAssertTrue(composer.waitForExistence(timeout: 10), "Message opens the conversation over the session's page")
        XCTAssertTrue(card.waitForExistence(timeout: 10), "which carries the session's card")
        waitUntilHittableAndStill(card)
        tapTheSurface(of: card)
        XCTAssertTrue(composer.waitForNonExistence(timeout: 10), "the card puts the conversation away")
        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 10), "and shows the session it was opened from")
        XCTAssertTrue(status.waitForExistence(timeout: 10), "as it stands")
        XCTAssertEqual(status.label, "Confirmed")

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(coachPanes.waitForExistence(timeout: 10), "Back leads to the Coaches root")
        assertCoachPaneIsShown(.mySessions, "on My sessions: the caller is the one who booked")
    }
}
