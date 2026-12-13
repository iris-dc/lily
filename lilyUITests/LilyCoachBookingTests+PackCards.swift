import XCTest

/// Where the mock world tells of the caller's pack of five private lessons with Marta: the card of her approval
/// in their conversation (`AccessibilityIdentifiers+PackUpdates.swift`), the inbox's notice, mirrored by hand
/// from `MockInboxFixtures.packApprovedID` and `packRequestedID`, and what both say.
enum PackToldIDs {
    static let cardPrefix = "pack-update-"
    static let approvedNotice = "inbox-item-01J8MOCKNA0000000000000009"
    /// The mock coach's notice of the pack Piotr asks for.
    static let requestedNotice = "inbox-item-01J8MOCKNA0000000000000010"
    static let confirmed = "Pack confirmed"
    static let requested = "Pack requested"
    /// A pack's terms as every screen words them, up to the price.
    static let terms = "5 sessions for"
    /// Where a card and a notice say their tap leads, for VoiceOver (`AppBranding.Coaches.PackUpdate.open`).
    static let opensMySessions = "Open my sessions"
    static let opensCoaching = "Open my coaching"
    /// The Chats row of the mock coach's conversation with Mia, once it is started
    /// (`MockGroupFixtures.directConversationID(for:)` over `MockCoachFixtures.personID("Mia")`).
    static let miaConversationRow = "group-row-mock-dm-mock-user-mia"
}

/// What the player's and the coach's walks to a pack's card share.
extension LilyUITestCase {
    /// The card of the conversation on screen that says `caption` of a pack, scrolled into reach: the pack was
    /// agreed before its sessions, so its cards stand above theirs.
    @MainActor
    func packCard(saying caption: String) -> XCUIElement {
        XCTAssertTrue(app.descendants(matching: .any)[BookingCardIDs.composer].waitForExistence(timeout: 10),
                      "the conversation with the other side opens")
        let cards = NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", PackToldIDs.cardPrefix, caption)
        let card = app.buttons.matching(cards).firstMatch
        _ = card.waitForExistence(timeout: 3)
        scrollUntilHittable(card, "the conversation carries \"\(caption)\" as a card", direction: .down)
        waitUntilHittableAndStill(card)
        return card
    }
}

/// A pack of sessions as the conversation with the coach and the inbox tell of it, on the player's side, against
/// the mock world. A test in an extension is discovered only when `@objc`.
extension LilyCoachBookingTests {
    /// The conversation with Marta, opened from her page, carries her approval of the caller's pack as a card
    /// that says what happened over the offer's name and the pack's terms, as a session's card reads, with no
    /// sentence about who did what. No button opens anything: a tap on the card itself lands on My sessions,
    /// where the pack stands for the person who asked.
    @objc @MainActor
    func testAPackConfirmedStandsInTheConversationAndItsCardLandsOnMySessions() {
        tapSignInWithApple()
        openCoachesTab()
        tapAfterScrolling(app.buttons[CoachIDs.martaRow], "Find lists Marta")
        XCTAssertTrue(app.navigationBars["Marta Kowalska"].waitForExistence(timeout: 5), "her card opens her page")
        let chat = app.buttons[CoachIDs.chat]
        XCTAssertTrue(chat.waitForExistence(timeout: 5), "which offers the conversation with her")
        waitUntilHittableAndStill(chat)
        chat.tap()

        let card = packCard(saying: PackToldIDs.confirmed)
        for part in [PackToldIDs.confirmed, "Private lesson", PackToldIDs.terms, PackToldIDs.opensMySessions] {
            XCTAssertTrue(card.label.contains(part), "the card says \"\(part)\": \(card.label)")
        }
        XCTAssertFalse(card.label.contains("pack of"), "and no sentence that says the caption twice: \(card.label)")
        card.tap()

        XCTAssertTrue(coachPanes.waitForExistence(timeout: 10), "a tap on the card lands on the Coaches root")
        assertCoachPaneIsShown(.mySessions, "on My sessions: the caller is the one who asked for the pack")
        let composer = app.descendants(matching: .any)[BookingCardIDs.composer]
        XCTAssertTrue(composer.waitForNonExistence(timeout: 5), "the conversation is left behind")
    }

    /// The inbox holds the notice that Marta approved the pack; its card says so, names her, the offer and the
    /// pack's terms, and lands on My sessions.
    @objc @MainActor
    func testTheInboxTellsOfAPackConfirmedAndItsNoticeLandsOnMySessions() {
        tapSignInWithApple()
        openInbox()
        let notice = app.buttons[PackToldIDs.approvedNotice]
        XCTAssertTrue(notice.waitForExistence(timeout: 10), "the inbox holds the notice of the approved pack")
        scrollUntilHittable(notice, "the notice scrolls into view", direction: .down)
        for part in [PackToldIDs.confirmed, "Marta Kowalska", "Private lesson", PackToldIDs.terms, PackToldIDs.opensMySessions] {
            XCTAssertTrue(notice.label.contains(part), "the notice says \"\(part)\": \(notice.label)")
        }
        notice.tap()

        XCTAssertTrue(coachPanes.waitForExistence(timeout: 10), "the notice lands on the Coaches root")
        assertCoachPaneIsShown(.mySessions, "on My sessions: the notice was written for the person who asked")
    }
}
