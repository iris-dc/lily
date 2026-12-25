import XCTest

/// The mock caller's request with Marta and yesterday's finished session with her (`MockCoachFixtures`), whose
/// cards carry a cancel, a chat circle and Rate.
enum SessionCardIDs {
    static let pendingSession = "b00c1e00-0000-4000-8000-000000000001"
    static let finishedSession = "b00c1e00-0000-4000-8000-000000000003"
    /// How far inside a card's edges its content stands, mirrored by hand from `DesignTokens.Layout.cardInset`.
    static let cardInset: CGFloat = 16
    /// How far over a capsule a tap still presses it: inside the room a finger needs, outside what is drawn.
    static let besideACapsule: CGFloat = 3
    /// The least a control's tap room measures each way, mirrored by hand from `DesignTokens.Layout.controlHeight`.
    static let tapRoom: CGFloat = 44
    /// The room between two controls on one line, mirrored by hand from `DesignTokens.Layout.cardControlGap`.
    static let controlGap: CGFloat = 8
}

/// The cards of My sessions as the caller meets them, against the mock world: what stands folded, that a
/// card's actions are one family, and that a card is the way to its session wherever it is tapped away from
/// them. A test in an extension is discovered only when `@objc`.
extension LilyCoachSessionsTests {
    /// "Past" stands folded to its heading, which counts its sessions and says that it is closed; nothing was
    /// called off, so that section is no heading at all. The heading opens the section on its cards and folds it
    /// again, and stands over them as a section's title stands over its own. On a card every action is one
    /// capsule's height, the chat circle included, which is round, stands in the capsules' row and ends at the
    /// card's content edge; how a session stands is said in words that are no button, and a mark's outline is
    /// lower than one.
    @objc @MainActor
    func testPastStandsFoldedAndACardsActionsAreOneFamily() {
        tapSignInWithApple()
        openMySessions()
        let past = app.buttons[SessionFoldIDs.past]
        XCTAssertTrue(past.waitForExistence(timeout: 10), "what is over has its heading")
        XCTAssertTrue(past.label.contains("Past") && past.label.contains("2"), "which counts its sessions: \(past.label)")
        XCTAssertEqual(past.value as? String, SessionFoldIDs.collapsed, "and says that it is folded")
        XCTAssertFalse(app.buttons[SessionFoldIDs.calledOff].exists, "nothing was called off, so nothing says so")
        let opens = NSPredicate(format: "identifier BEGINSWITH %@", CoachBookingIDs.openPrefix)
        let cards = app.descendants(matching: .any)[CoachBookingIDs.past].buttons.matching(opens)
        XCTAssertEqual(cards.count, 0, "a folded section draws no card")

        assertTheActionsOfACardAreOneFamily()

        openSessionsFold(SessionFoldIDs.past)
        XCTAssertTrue(cards.firstMatch.waitForExistence(timeout: 5), "opened, the section draws its cards")
        XCTAssertEqual(cards.count, 2, "the two sessions that are over")
        assertTheOpenedSectionShowsItsFirstCard(cards.firstMatch, under: past)
        let cancel = app.buttons[CoachBookingIDs.cancelPrefix + SessionCardIDs.pendingSession]
        let rate = app.buttons[CoachBookingIDs.ratePrefix + SessionCardIDs.finishedSession]
        XCTAssertTrue(rate.waitForExistence(timeout: 5), "yesterday's session can be rated")
        let rateCapsule = drawnFrame(ofRoomedControl: rate)
        let cancelCapsule = drawnFrame(ofRoomedControl: cancel)
        let heights = "\(rateCapsule.height), \(cancelCapsule.height)"
        XCTAssertEqual(rateCapsule.height, cancelCapsule.height, accuracy: 0.5, "Rate, with its glyph, is as tall: \(heights)")
        let notes = app.descendants(matching: .any)[SessionProposalIDs.notesMarkPrefix + SessionProposalIDs.notedSession]
        XCTAssertTrue(notes.waitForExistence(timeout: 5), "the session with notes carries their mark")
        XCTAssertLessThan(notes.frame.height, rateCapsule.height, "and a mark's outline is lower than a button")
        assertTheMarksStartAtOneColumn()
        assertTheHeadingStandsAsASectionsTitleDoes(past, over: cards.firstMatch)

        scrollUntilHittable(past, direction: .down, maxSwipes: 6)
        past.tap()
        XCTAssertTrue(waitUntil(past, holds: "value == %@", SessionFoldIDs.collapsed), "a second tap folds the section again")
        XCTAssertEqual(cards.count, 0, "and its cards are gone")
    }

    /// A fold that closes takes its cards' room with it: the page comes to its new end, the closed heading at
    /// its foot where it stood before it was opened, whether the cards stood where the page had brought them
    /// or, the page dragged on, higher on the screen. At rest the page never stands on empty room.
    @objc @MainActor
    func testAClosedFoldLeavesThePageAtItsNewEnd() {
        tapSignInWithApple()
        openMySessions()
        let past = app.buttons[SessionFoldIDs.past]
        XCTAssertTrue(past.waitForExistence(timeout: 10), "what is over has its heading")
        swipeToThePagesEnd(watching: past)
        let foot = past.frame.minY

        past.tap()
        XCTAssertTrue(waitUntil(past, holds: "value == %@", SessionFoldIDs.expanded), "the heading opens its section")
        XCTAssertTrue(waitUntilStill(past), "the page comes to rest")
        XCTAssertLessThan(past.frame.minY, foot - SessionCardIDs.tapRoom, "and the page rises to show its first card")
        closeTheFoldAndAssertThePageStandsAtItsEnd(past, foot: foot)

        past.tap()
        XCTAssertTrue(waitUntil(past, holds: "value == %@", SessionFoldIDs.expanded), "opened again")
        XCTAssertTrue(waitUntilStill(past), "the page comes to rest")
        let opened = past.frame.minY
        swipeToThePagesEnd(watching: past)
        XCTAssertLessThan(past.frame.minY, opened - 1, "dragged on, the heading stands higher, over all its cards")
        closeTheFoldAndAssertThePageStandsAtItsEnd(past, foot: foot)
    }

    /// Folds the section by its heading where it stands. The page then rests with the heading, its last element
    /// now, where it stood when the page was first at its end: nothing is left under it but the page's own foot.
    @MainActor
    private func closeTheFoldAndAssertThePageStandsAtItsEnd(_ heading: XCUIElement, foot: CGFloat) {
        heading.tap()
        XCTAssertTrue(waitUntil(heading, holds: "value == %@", SessionFoldIDs.collapsed), "the heading folds its section")
        XCTAssertTrue(waitUntilStill(heading), "the page comes to rest")
        XCTAssertEqual(heading.frame.minY, foot, accuracy: 1, "folded, the heading stands at the page's foot again")
    }

    /// Swipes the page up until `last`, its last element, moves no further: the page stands at its end.
    @MainActor
    private func swipeToThePagesEnd(watching last: XCUIElement) {
        var top = last.frame.minY
        for _ in 0..<8 {
            app.swipeUp()
            XCTAssertTrue(waitUntilStill(last), "the page comes to rest")
            if abs(last.frame.minY - top) < 1 { return }
            top = last.frame.minY
        }
        XCTFail("the page never came to its end")
    }

    /// The heading stands at the page's end, so its cards land under the foot of the screen: the page brings
    /// the first of them whole into view, and the heading stays in sight over it.
    @MainActor
    private func assertTheOpenedSectionShowsItsFirstCard(_ first: XCUIElement, under heading: XCUIElement) {
        XCTAssertTrue(waitUntilStill(first), "the page comes to rest")
        let screen = app.frame
        XCTAssertLessThanOrEqual(first.frame.maxY, screen.maxY, "the first card is whole on the screen: \(first.frame)")
        XCTAssertGreaterThan(heading.frame.minY, screen.minY, "under its heading, still in sight: \(heading.frame)")
        XCTAssertLessThan(heading.frame.maxY, first.frame.minY + 1, "which stands over it")
    }

    /// A card of My sessions is the way to its session wherever it is tapped away from its buttons: in its
    /// padding, and in the empty room of its last row. A tap just over a capsule, in the room a finger needs, is
    /// the capsule's: the request's withdrawal asks, and kept, the request still waits. Between the capsule and
    /// the chat circle no strip is the card's: a tap there is the circle's.
    @objc @MainActor
    func testACardOpensItsSessionAwayFromItsLinesAndATapBesideACapsuleIsTheCapsules() {
        tapSignInWithApple()
        openMySessions()
        let card = app.descendants(matching: .any)[SessionProposalIDs.cardPrefix + SessionCardIDs.pendingSession]
        let cancel = app.buttons[CoachBookingIDs.cancelPrefix + SessionCardIDs.pendingSession]
        XCTAssertTrue(card.waitForExistence(timeout: 10) && cancel.exists, "the request's card stands with its cancel")

        // The card's top trailing corner: its padding, clear of its lines and of every button's room.
        dragToMiddle(card)
        card.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 0)).withOffset(CGVector(dx: -8, dy: 8)).tap()
        assertTheSessionsPageOpensAndBackReturns(to: card, "a tap in the card's padding opens the session")

        // The last row's empty room: level with the capsule, at the card's leading content edge.
        dragToMiddle(card)
        let row = cancel.frame.midY - card.frame.minY
        card.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: SessionCardIDs.cardInset + 4, dy: row)).tap()
        assertTheSessionsPageOpensAndBackReturns(to: card, "and so does a tap in the last row's empty room")

        dragToMiddle(card)
        tapJustOver(cardControl: cancel, by: SessionCardIDs.besideACapsule)
        XCTAssertTrue(app.alerts.firstMatch.staticTexts["Cancel this request?"].waitForExistence(timeout: 5),
                      "a tap just over the capsule presses it: the withdrawal asks")
        confirm("Keep request")
        XCTAssertTrue(cancel.waitForExistence(timeout: 5), "kept: the request still waits")

        // Hard by the capsule, in the gap that keeps the circle apart from it: the circle's room reaches the
        // capsule, so no strip of the card is left between the two.
        dragToMiddle(card)
        let capsule = drawnFrame(ofRoomedControl: cancel)
        let beside = CGVector(dx: capsule.maxX + 1, dy: capsule.midY)
        app.coordinate(withNormalizedOffset: .zero).withOffset(beside).tap()
        XCTAssertTrue(app.descendants(matching: .any)[BookingCardIDs.composer].waitForExistence(timeout: 10),
                      "a tap between the capsule and the circle opens the conversation, not the session")
    }

    @MainActor
    private func assertTheSessionsPageOpensAndBackReturns(to card: XCUIElement, _ message: String) {
        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 10), message)
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(card.waitForExistence(timeout: 10), "Back returns to My sessions")
    }

    /// The request's card: its cancel is a capsule, the chat circle beside it is as tall as the capsule, round,
    /// in its row and named for what it opens. Neither brings room of its own: the circle ends at the card's
    /// content edge, and under the capsule stands the card's padding and no more, while the room a finger has
    /// for each is a full control's. A confirmed session's card says "Confirmed" as words that are no button.
    @MainActor
    private func assertTheActionsOfACardAreOneFamily() {
        let cancel = app.buttons[CoachBookingIDs.cancelPrefix + SessionCardIDs.pendingSession]
        let message = app.buttons[CoachBookingIDs.messagePrefix + SessionCardIDs.pendingSession]
        XCTAssertTrue(cancel.waitForExistence(timeout: 10) && message.exists, "the request's card offers both")
        XCTAssertEqual(message.label, "Message", "the circle says what it opens")
        let capsule = drawnFrame(ofRoomedControl: cancel)
        let circle = drawnFrame(ofRoomedControl: message)
        XCTAssertEqual(circle.height, capsule.height, accuracy: 1, "the chat circle is as tall as the capsule")
        XCTAssertEqual(circle.width, circle.height, accuracy: 1, "and round")
        XCTAssertLessThan(abs(circle.midY - capsule.midY), 2, "in the capsule's row")
        XCTAssertEqual(circle.minX - capsule.maxX, SessionCardIDs.controlGap, accuracy: 1, "which it ends, one gap away")
        let card = app.descendants(matching: .any)[SessionProposalIDs.cardPrefix + SessionCardIDs.pendingSession]
        let inset = SessionCardIDs.cardInset
        XCTAssertEqual(card.frame.maxX - circle.maxX, inset, accuracy: 1, "the circle ends at the card's content edge")
        XCTAssertEqual(card.frame.maxY - capsule.maxY, inset, accuracy: 1, "and under the capsule stands the padding alone")
        let room = SessionCardIDs.tapRoom
        XCTAssertLessThan(capsule.height, room, "a capsule on a card is lower than a finger")
        XCTAssertGreaterThanOrEqual(cancel.frame.height, room - 0.5, "so the room it is pressed in is a full control high")
        XCTAssertGreaterThanOrEqual(min(message.frame.width, message.frame.height), room - 0.5, "and the circle's each way")

        let upcoming = app.descendants(matching: .any)[CoachBookingIDs.upcoming]
        let confirmed = NSPredicate(format: "label == %@", "Confirmed")
        XCTAssertTrue(upcoming.staticTexts.matching(confirmed).firstMatch.exists, "how a session stands is said in words")
        XCTAssertFalse(upcoming.buttons.matching(confirmed).firstMatch.exists, "which are no button")
    }

    /// A status mark starts at the card's content edge on every card: "Finished" on a card of Past, which has
    /// no button beside it, where "Confirmed" starts on a card of Upcoming, which has.
    @MainActor
    private func assertTheMarksStartAtOneColumn() {
        let any = app.descendants(matching: .any)
        let finished = any[CoachBookingIDs.past].staticTexts["Finished"].firstMatch
        let confirmed = any[CoachBookingIDs.upcoming].staticTexts["Confirmed"].firstMatch
        XCTAssertTrue(finished.exists && confirmed.exists, "a finished session and a confirmed one say how they stand")
        let card = any[SessionProposalIDs.cardPrefix + SessionCardIDs.finishedSession]
        let edge = card.frame.minX + SessionCardIDs.cardInset
        XCTAssertEqual(finished.frame.minX, edge, accuracy: 1, "a mark starts at its card's content edge")
        XCTAssertEqual(confirmed.frame.minX, edge, accuracy: 1, "on every card: \(finished.frame.minX), \(confirmed.frame.minX)")
    }

    /// The heading of a folded section takes its words' room and no more, as a section's title does: its line
    /// stands as far over its first card as "Upcoming" stands over its own.
    @MainActor
    private func assertTheHeadingStandsAsASectionsTitleDoes(_ heading: XCUIElement, over firstCard: XCUIElement) {
        let upcoming = app.descendants(matching: .any)[CoachBookingIDs.upcoming]
        let title = upcoming.staticTexts["Upcoming"]
        let opens = NSPredicate(format: "identifier BEGINSWITH %@", CoachBookingIDs.openPrefix)
        let firstUpcoming = upcoming.buttons.matching(opens).firstMatch
        XCTAssertTrue(title.exists && firstUpcoming.exists, "the confirmed sessions stand under their title")
        let underTheTitle = firstUpcoming.frame.minY - title.frame.midY
        let underTheHeading = firstCard.frame.minY - heading.frame.midY
        let rooms = "\(underTheHeading), \(underTheTitle)"
        XCTAssertEqual(underTheHeading, underTheTitle, accuracy: 2, "a heading stands as far over its cards as a title: \(rooms)")
    }
}
