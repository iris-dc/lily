import XCTest

/// The coach's side of a confirmed session's card in the conversation with a client, against the mock coach's
/// world. A test in an extension is discovered only when `@objc`.
extension LilyCoachingTests {
    /// The conversation with Mia, opened from her confirmed session's card on the Coaching pane, carries the
    /// coach's own approval as a card with the place and its two controls; a tap on the card opens the session's
    /// page over the Coaching pane, the coach's side of the booking.
    @objc @MainActor
    func testTheCoachsConfirmedSessionCardInTheConversationOpensTheSession() {
        openCoaching()
        tapAfterScrolling(app.buttons[BookingCardIDs.coachingChatPrefix + CoachingPaneIDs.miaSession],
                          "Mia's confirmed session offers the conversation")

        let card = assertTheConversationShowsAConfirmedSessionsCard(offer: "Lesson", place: "Tennisplätze Monbijoupark")
        tapTheSurface(of: card)
        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 10), "a tap on the card opens the session's page")
        let status = app.descendants(matching: .any)[CoachingPaneIDs.sessionPageStatus]
        XCTAssertTrue(status.waitForExistence(timeout: 10), "which says how the session stands")
        XCTAssertEqual(status.label, "Confirmed")
        XCTAssertTrue(app.descendants(matching: .any)[BookingCardIDs.composer].waitForNonExistence(timeout: 5),
                      "the conversation is left behind")

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.descendants(matching: .any)[CoachingIDs.requests].waitForExistence(timeout: 10),
                      "Back leads to the Coaching pane")
        assertCoachPaneIsShown(.coaching, "the pane of the coach's side")
    }
}
