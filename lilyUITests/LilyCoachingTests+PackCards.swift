import XCTest

/// A pack of sessions as a client's conversation and the inbox tell of it, on the coach's side, against the
/// mock coach's world. A test in an extension is discovered only when `@objc`.
extension LilyCoachingTests {
    /// The conversation with Mia carries the coach's own approval of her pack as a card; a tap on it lands on
    /// the Coaching pane, where the pack stands for its coach. The conversation is started from her confirmed
    /// session's card on the Coaching pane, then left; the card is tapped in it from Chats while the Coaches
    /// root shows Find, so only a landing that picks the pane can end on Coaching.
    @objc @MainActor
    func testThePacksCardInAClientsConversationLandsOnTheCoachingPane() {
        openCoaching()
        tapAfterScrolling(app.buttons[BookingCardIDs.coachingChatPrefix + CoachingPaneIDs.miaSession],
                          "Mia's confirmed session offers the conversation")
        let composer = app.descendants(matching: .any)[BookingCardIDs.composer]
        XCTAssertTrue(composer.waitForExistence(timeout: 10), "which opens over the pane")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(composer.waitForNonExistence(timeout: 5), "Back leaves the conversation")
        scrollUntilHittable(coachPanes, "the pane scrolls back up to the picker", direction: .down)
        showCoachPane(.find)
        assertCoachPaneIsShown(.find, "the Coaches root is left on Find")

        let conversation = chatsRow(PackToldIDs.miaConversationRow)
        scrollUntilHittable(conversation, "Chats lists the conversation that was started")
        conversation.tap()
        let card = packCard(saying: PackToldIDs.confirmed)
        for part in ["Lesson", PackToldIDs.terms, PackToldIDs.opensCoaching] {
            XCTAssertTrue(card.label.contains(part), "the card says \"\(part)\": \(card.label)")
        }
        card.tap()

        XCTAssertTrue(app.descendants(matching: .any)[CoachingIDs.requests].waitForExistence(timeout: 10),
                      "a tap on the card lands on the Coaching pane")
        assertCoachPaneIsShown(.coaching, "the pane of the pack's coach, not the one the root was left on")
    }

    /// The coach's inbox holds the notice of the pack Piotr asks for; its card says who asks for which offer
    /// and lands on the Coaching pane, where the request waits for its answer.
    @objc @MainActor
    func testTheInboxTellsOfAPackRequestAndItsNoticeLandsOnTheCoachingPane() {
        relaunch(appending: "-mock-coach")
        tapSignInWithApple()
        openInbox()
        let notice = app.buttons[PackToldIDs.requestedNotice]
        XCTAssertTrue(notice.waitForExistence(timeout: 10), "the inbox holds the notice of the pack asked for")
        scrollUntilHittable(notice, "the notice scrolls into view", direction: .down)
        for part in [PackToldIDs.requested, "Piotr", "Lesson", PackToldIDs.terms, PackToldIDs.opensCoaching] {
            XCTAssertTrue(notice.label.contains(part), "the notice says \"\(part)\": \(notice.label)")
        }
        notice.tap()

        XCTAssertTrue(coachPanes.waitForExistence(timeout: 10), "the notice lands on the Coaches root")
        assertCoachPaneIsShown(.coaching, "on Coaching: the notice was written for the pack's coach")
    }
}
