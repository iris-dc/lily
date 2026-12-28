import XCTest

/// Reporting and blocking a person where they never wrote a line: from the menu of their profile and from the
/// card of an invite they sent. Identifiers mirror `AccessibilityIdentifiers(+People, +Inbox, +Moderation)`; the
/// item ids mirror `MockInboxFixtures`, where Noor sent all three invites (into her padel tournament, into
/// Climbing Buddies and into her game).
extension LilyPeopleTests {
    private enum ModerationIDs {
        static let profileMore = "profile-more"
        static let profileReport = "profile-report"
        static let profileBlock = "profile-block"
        static let cardReport = "inbox-report-sender"
        static let cardBlock = "inbox-block-sender"
        static let tournamentInvite = "inbox-item-01J8MOCKNB0000000000000001"
        static let reminder = "inbox-item-01J8MOCKNB0000000000000002"
        static let groupInvite = "inbox-item-01J8MOCKNB0000000000000004"
        static let eventInvite = "inbox-item-01J8MOCKNB0000000000000007"
    }

    /// Jonas plays in "Sunset 5-a-side" with the caller: his profile's menu reports him, in the report sheet
    /// titled for a person, and blocks him after the centered question; one blocked is not offered a second block.
    @objc @MainActor
    func testAPersonIsReportedAndBlockedFromTheirProfile() {
        tapSignInWithApple()
        openSunsetParticipants()
        tapAfterScrolling(app.buttons[MockIDs.jonasRow], "Jonas is in the game")
        XCTAssertTrue(app.navigationBars["Jonas"].waitForExistence(timeout: 10), "the row opens his profile")

        let more = app.buttons[ModerationIDs.profileMore]
        XCTAssertTrue(more.waitForExistence(timeout: 10), "another person's profile has a menu")
        more.tap()
        let report = app.buttons[ModerationIDs.profileReport]
        XCTAssertTrue(report.waitForExistence(timeout: 5), "which offers to report the person")
        report.tap()
        sendTheReport(titled: "Report person")

        XCTAssertTrue(more.waitForExistence(timeout: 5), "Done returns to the profile")
        more.tap()
        let block = app.buttons[ModerationIDs.profileBlock]
        XCTAssertTrue(block.waitForExistence(timeout: 5), "and to block them")
        block.tap()
        assertTheBlockIsAsked(about: "Jonas")
        confirm("Block")

        XCTAssertTrue(app.alerts.firstMatch.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.navigationBars["Jonas"].exists, "the profile stays")
        more.tap()
        XCTAssertTrue(report.waitForExistence(timeout: 5), "a blocked person can still be reported")
        XCTAssertFalse(block.exists, "and is not offered a second block")
    }

    /// The Chats tab's first row says it is the app's own. In the inbox, a long press on Noor's invite lifts the
    /// card with Report person and Block; the report sheet opens for her, and a confirmed block takes her three
    /// invites off the inbox while what the app wrote stays.
    @objc @MainActor
    func testAnInvitesSenderIsReportedAndBlockedFromItsCard() {
        tapSignInWithApple()
        openChatsTab()
        let row = app.buttons["inbox-row"]
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        XCTAssertTrue(row.label.contains("The app's own messages"), "the row carries the app's seal: \(row.label)")
        row.tap()
        XCTAssertTrue(app.navigationBars["iskra"].waitForExistence(timeout: 10))

        let card = app.descendants(matching: .any)[ModerationIDs.eventInvite]
        XCTAssertTrue(card.waitForExistence(timeout: 10), "Noor's invite into her game is the newest card")
        let report = app.buttons[ModerationIDs.cardReport]
        openContextMenu(on: card, until: report)
        XCTAssertTrue(app.buttons[ModerationIDs.cardBlock].exists, "the menu offers the block beside the report")
        report.tap()
        sendTheReport(titled: "Report person")

        // The menu of the last card stands over the card above, whose Accept and Decline lie under Block: one
        // tap at the item's middle, over those buttons, must raise the question.
        let block = app.buttons[ModerationIDs.cardBlock]
        openContextMenu(on: card, until: block)
        waitUntilHittableAndStill(block)
        block.tap()
        assertTheBlockIsAsked(about: "Noor")
        confirm("Block")

        XCTAssertTrue(card.waitForNonExistence(timeout: 10), "the invite leaves the inbox")
        XCTAssertFalse(app.descendants(matching: .any)[ModerationIDs.groupInvite].exists, "and so do her other two")
        XCTAssertFalse(app.descendants(matching: .any)[ModerationIDs.tournamentInvite].exists)
        XCTAssertTrue(app.descendants(matching: .any)[ModerationIDs.reminder].exists, "a reminder is nobody's: it stays")
    }
}
