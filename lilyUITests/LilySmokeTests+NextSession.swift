import XCTest

/// The next session's card and a session's page, mirrored by hand from `AccessibilityIdentifiers+Session.swift`.
enum HomeSessionIDs {
    static let card = "next-session"
    static let open = "next-session-open"
    /// How the booking stands, at the head of a session's page.
    static let pageStatus = "session-page-status"
}

/// Home's card of the next session; a test in an extension is discovered only when `@objc`.
extension LilySmokeTests {
    /// A signed-in player's Home shows their next session with a coach above the list, whichever segment is
    /// picked: the mock world's confirmed session with Aylin. Its body opens the session's own page on the
    /// Coaches tab, and Back from there leads to My sessions.
    @objc @MainActor
    func testHomeShowsTheNextSessionAndItsBodyOpensTheSessionsPage() {
        tapSignInWithApple()
        openHomeTab()

        let card = app.descendants(matching: .any)[HomeSessionIDs.card]
        XCTAssertTrue(card.waitForExistence(timeout: 10), "the confirmed session ahead stands on Home")
        let open = app.buttons[HomeSessionIDs.open]
        XCTAssertTrue(open.waitForExistence(timeout: 5), "the card's lines are its way to the session")
        XCTAssertTrue(open.label.contains("Aylin Demir"), "the session is the one with Aylin: \(open.label)")
        XCTAssertLessThan(app.buttons[HomeIDs.create].frame.minY, card.frame.minY, "under the create button")

        selectHomeSegment("Tournaments")
        XCTAssertTrue(card.waitForExistence(timeout: 5), "the card stands on every segment")

        tapAfterScrolling(open, direction: .down)
        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 10), "the body opens the session's page")
        XCTAssertTrue(app.descendants(matching: .any)[HomeSessionIDs.pageStatus].waitForExistence(timeout: 10),
                      "which says how the session stands")
        XCTAssertTrue(labelled("Aylin Demir").exists, "and who it is with")

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(coachPanes.waitForExistence(timeout: 10), "Back leads to the Coaches root")
        assertCoachPaneIsShown(.mySessions, "on My sessions")
    }
}
