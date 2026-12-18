import XCTest

/// Session packs on the coach's side, mirrored by hand from `AccessibilityIdentifiers+CoachPacks.swift`, with the
/// mock coach's two packs (`MockCoachFixtures+Packs`): the request Piotr made for five lessons, which waits, and
/// the pack of five Mia holds, one session of it taken.
enum CoachingPackIDs {
    static let requestPrefix = "coaching-pack-request-"
    static let personPrefix = "coaching-pack-person-"
    static let approvePrefix = "coaching-pack-approve-"
    static let declinePrefix = "coaching-pack-decline-"
    static let chatPrefix = "coaching-pack-chat-"
    static let section = "coaching-packs"
    static let packPrefix = "coaching-pack-"
    static let leftPrefix = "coaching-pack-left-"
    static let closePrefix = "coaching-pack-close-"
    static let editorSection = "coach-offer-packs"
    static let editorAdd = "coach-offer-pack-add"
    static let editorPricePrefix = "coach-offer-pack-price-"
    static let editorRemovePrefix = "coach-offer-pack-remove-"
    static let editorLinePrefix = "coach-offer-pack-line-"
    /// A pack's row under its offer's price on a coach's page (`AccessibilityIdentifiers+PlayerPacks.swift`):
    /// the prefix, then the offer's id and the pack's size.
    static let pagePackPrefix = "coach-page-pack-"
    static let profileViewPage = "coach-profile-view-page"
    static let piotrRequest = "9ac4e700-0000-4000-8000-000000000021"
    static let miaPack = "9ac4e700-0000-4000-8000-000000000022"
}

/// The coach's side of session packs against the mock coach's world: a request for a pack answered on the
/// Coaching pane, the packs clients hold, and a pack added to an offer in its editor. A test in an extension is
/// discovered only when `@objc`.
extension LilyCoachSetupTests {
    /// The pack Piotr asks for waits inside "To answer" and is counted there and in the pane's title. Decline
    /// asks first and, kept, changes nothing; approved, the request leaves "To answer", the count follows, and
    /// the pack stands under "Packs" with all of its sessions left.
    @objc @MainActor
    func testTheCoachApprovesAPackRequestAndTheCountFollows() {
        openCoaching()
        let request = app.descendants(matching: .any)[CoachingPackIDs.requestPrefix + CoachingPackIDs.piotrRequest]
        XCTAssertTrue(request.waitForExistence(timeout: 10), "the pack Piotr asks for waits")
        let person = app.descendants(matching: .any)[CoachingPackIDs.personPrefix + CoachingPackIDs.piotrRequest]
        XCTAssertTrue(person.label.contains("Piotr"), "the card names who asks: \(person.label)")
        XCTAssertTrue(person.label.contains("Asks for a pack"), "and that it is a pack they ask for: \(person.label)")
        // The pack's terms stand in the words every screen has for them.
        for fact in ["Lesson", "5 sessions for", "180", "Asked"] {
            let line = request.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", fact)).firstMatch
            XCTAssertTrue(line.exists, "the card says which offer, how many sessions at what price and when: \(fact)")
        }
        let requests = app.descendants(matching: .any)[CoachingIDs.requests]
        XCTAssertLessThanOrEqual(request.frame.maxY, requests.frame.maxY + 1, "inside To answer")
        let count = app.staticTexts[CoachingPaneIDs.requestsCount]
        XCTAssertTrue(waitUntil(count, holds: "label == %@", "4"),
                      "the heading counts it beside the two requests and the new time: \(count.label)")
        assertCoachPane(.coaching, counts: 4, "and so does the pane's title")

        let decline = app.buttons[CoachingPackIDs.declinePrefix + CoachingPackIDs.piotrRequest]
        tapAfterScrolling(decline)
        XCTAssertTrue(app.alerts.firstMatch.staticTexts["Decline this pack request?"].waitForExistence(timeout: 5),
                      "a decline asks first")
        confirm("Keep request")
        XCTAssertTrue(request.waitForExistence(timeout: 5), "kept: the request stays")
        XCTAssertEqual(count.label, "4", "and is still counted")

        tapAfterScrolling(app.buttons[CoachingPackIDs.approvePrefix + CoachingPackIDs.piotrRequest])
        XCTAssertTrue(request.waitForNonExistence(timeout: 10), "an approved pack is no longer one to answer")
        XCTAssertTrue(waitUntil(count, holds: "label == %@", "3"), "and the count follows")
        assertCoachPane(.coaching, counts: 3, "in the pane's title too")
        let pack = app.descendants(matching: .any)[CoachingPackIDs.packPrefix + CoachingPackIDs.piotrRequest]
        scrollUntilHittable(pack, maxSwipes: 8)
        XCTAssertTrue(pack.exists, "it stands with the packs clients hold")
        let left = app.descendants(matching: .any)[CoachingPackIDs.leftPrefix + CoachingPackIDs.piotrRequest]
        XCTAssertEqual(left.label, "5 of 5 left", "with every session of it still to book")
    }

    /// The card of the pack Piotr asks for offers the conversation with him where a session's request has its
    /// chat circle, at the trailing edge of its answers, and it opens over the pane as that one does.
    @objc @MainActor
    func testAPackRequestsCardOpensTheConversationWithWhoeverAsks() {
        openCoaching()
        let request = app.descendants(matching: .any)[CoachingPackIDs.requestPrefix + CoachingPackIDs.piotrRequest]
        XCTAssertTrue(request.waitForExistence(timeout: 10), "the pack Piotr asks for waits")
        let chat = app.buttons[CoachingPackIDs.chatPrefix + CoachingPackIDs.piotrRequest]
        XCTAssertTrue(chat.waitForExistence(timeout: 5), "its card offers the conversation with him")
        XCTAssertEqual(chat.label, "Message", "named as every card's chat circle is")
        let decline = app.buttons[CoachingPackIDs.declinePrefix + CoachingPackIDs.piotrRequest]
        XCTAssertGreaterThan(chat.frame.minX, decline.frame.maxX, "at the trailing edge, after the two answers")
        XCTAssertLessThan(abs(chat.frame.midY - decline.frame.midY), 2, "in their row")

        tapAfterScrolling(chat, "the circle scrolls into reach")
        let composer = app.descendants(matching: .any)[BookingCardIDs.composer]
        XCTAssertTrue(composer.waitForExistence(timeout: 10), "the conversation with Piotr opens over the pane")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(composer.waitForNonExistence(timeout: 5), "Back leaves the conversation")
        XCTAssertTrue(request.waitForExistence(timeout: 10), "and the request still waits for its answer")
        assertCoachPane(.coaching, counts: 4, "nothing was answered by that")
    }

    /// "Packs" stands after the sessions still to come and before the ones that are over: Mia's pack of five
    /// lessons, which says that four are left and whose header leads to her profile. Its close asks first and
    /// says what closing means; kept, the pack stays; closed, it is gone, and with the last pack the section.
    /// Nothing was answered by that.
    @objc @MainActor
    func testAClientsPackStandsUnderPacksAndIsClosedAfterTheQuestion() {
        openCoaching()
        let packs = app.descendants(matching: .any)[CoachingPackIDs.section]
        XCTAssertTrue(packs.waitForExistence(timeout: 10), "the packs clients hold have a section")
        XCTAssertTrue(packs.staticTexts["Packs"].exists, "under its heading")
        let mia = app.descendants(matching: .any)[CoachingPackIDs.packPrefix + CoachingPackIDs.miaPack]
        XCTAssertTrue(mia.waitForExistence(timeout: 10), "Mia's pack is one")
        assertThePacksHeaderLeadsToMiasProfile(backTo: mia)
        let offer = mia.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "Lesson")).firstMatch
        XCTAssertTrue(offer.exists, "and which offer it is of, in a line of the card")
        let left = app.descendants(matching: .any)[CoachingPackIDs.leftPrefix + CoachingPackIDs.miaPack]
        XCTAssertEqual(left.label, "4 of 5 left", "one of its five sessions is taken")
        // A plain stack reports the frames of what is below the fold, so the order is read without a scroll.
        let later = app.descendants(matching: .any)[CoachingIDs.later]
        let recent = app.descendants(matching: .any)[CoachingRecentIDs.section]
        XCTAssertGreaterThanOrEqual(packs.frame.minY, later.frame.maxY, "after the sessions still to come")
        XCTAssertLessThanOrEqual(packs.frame.maxY, recent.frame.minY, "and before the ones that are over")

        let close = app.buttons[CoachingPackIDs.closePrefix + CoachingPackIDs.miaPack]
        XCTAssertTrue(close.waitForExistence(timeout: 10), "the pack has its quiet close")
        XCTAssertEqual(close.label, "Close pack", "which names what it closes")
        // What is left stands among the card's lines, over its last row, as on the card under My packs.
        XCTAssertLessThanOrEqual(left.frame.maxY, close.frame.minY + 1, "the count stands over the close")
        tapAfterScrolling(close)
        let question = app.alerts.firstMatch
        XCTAssertTrue(question.staticTexts["Close this pack?"].waitForExistence(timeout: 5), "closing asks first")
        let meaning = NSPredicate(format: "label CONTAINS %@ AND label CONTAINS %@", "booked from it", "stay as they are")
        XCTAssertTrue(question.staticTexts.matching(meaning).firstMatch.exists, "and says what it means")
        confirm("Keep pack")
        XCTAssertTrue(mia.waitForExistence(timeout: 5), "kept: the pack stays")

        tapAfterScrolling(close)
        confirm("Close pack")
        XCTAssertTrue(mia.waitForNonExistence(timeout: 10), "a closed pack is gone")
        XCTAssertTrue(packs.waitForNonExistence(timeout: 10), "and with the last one the section")
        assertCoachPane(.coaching, counts: 4, "nothing was answered by that")
    }

    /// The coach's offer lists its pack of five on the Offers page. In the offer's editor the packs stand under
    /// the price, each row saying what the pack comes to; a row added there asks for its price and holds the
    /// save until it has one, can be removed and added again, then says what a player saves. Saved, the offer
    /// shows both packs among the coach's own offers, and the coach's page, as anyone opens it, lists the new
    /// pack under the offer's price.
    @objc @MainActor
    func testTheCoachAddsAPackToAnOfferAndSeesItOnTheirPage() {
        openCoaching()
        tapAfterScrolling(app.buttons[CoachingIDs.offers])
        XCTAssertTrue(app.navigationBars["Offers"].waitForExistence(timeout: 5), "the chip opens the offers")
        let rows = NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", CoachingIDs.offerRowPrefix, "Lesson")
        let lesson = app.buttons.matching(rows).firstMatch
        XCTAssertTrue(lesson.waitForExistence(timeout: 5), "the coach's offer is listed")
        XCTAssertTrue(lesson.label.contains("5 sessions for") && lesson.label.contains("save 10%"),
                      "with the pack it lists and what that saves: \(lesson.label)")
        lesson.tap()
        XCTAssertTrue(app.navigationBars["Offer"].waitForExistence(timeout: 5), "the row opens the offer's editor")

        XCTAssertTrue(app.descendants(matching: .any)[CoachingPackIDs.editorSection].waitForExistence(timeout: 5),
                      "where the packs stand under the price")
        assertTheEditorShowsThePackTheOfferLists()
        let save = app.buttons[CoachingIDs.offerSave]
        XCTAssertFalse(save.isEnabled, "an offer as it is stored has nothing to save")

        tapAfterScrolling(app.buttons[CoachingPackIDs.editorAdd])
        let added = packLine(1)
        XCTAssertTrue(added.waitForExistence(timeout: 5), "Add pack adds a row")
        XCTAssertTrue(added.label.contains("price"), "which asks for its price: \(added.label)")
        XCTAssertFalse(save.isEnabled, "and holds the save until it has one")
        removeThePackAndAddItAgain(added)
        enter("340", into: app.textFields[CoachingPackIDs.editorPricePrefix + "1"])
        XCTAssertTrue(waitUntil(added, holds: "label CONTAINS %@ AND label CONTAINS %@", "10 sessions for", "save 15%"),
                      "priced, the row says what the pack saves against ten lessons one by one: \(added.label)")
        assertBecomesEnabled(save, "and the offer can be saved")
        save.tap()

        XCTAssertTrue(app.navigationBars["Offers"].waitForExistence(timeout: 10), "a saved offer returns to the list")
        XCTAssertTrue(waitUntil(lesson, holds: "label CONTAINS %@ AND label CONTAINS %@", "10 sessions for", "save 15%"),
                      "where the offer shows the new pack: \(lesson.label)")
        XCTAssertTrue(lesson.label.contains("5 sessions"), "beside the one it had: \(lesson.label)")

        app.navigationBars.buttons.firstMatch.tap()
        tapAfterScrolling(app.buttons[CoachingIDs.profile])
        XCTAssertTrue(app.navigationBars["Coach profile"].waitForExistence(timeout: 10), "the chip opens the coach profile")
        tapAfterScrolling(app.buttons[CoachingPackIDs.profileViewPage])
        // The pack of ten by its row's identifier, which ends in its size, and by its price in the row's words.
        let tenOnThePage = NSPredicate(format: "identifier BEGINSWITH %@ AND identifier ENDSWITH '-10' AND label CONTAINS '340'",
                                       CoachingPackIDs.pagePackPrefix)
        XCTAssertTrue(app.descendants(matching: .any).matching(tenOnThePage).firstMatch.waitForExistence(timeout: 10),
                      "the coach's own page lists the pack of ten under the lesson's price")
    }

    /// A pack has no page, so the person at the head of its card is the way to their profile: a button that
    /// names who holds the pack and opens them, and Back returns to the pane with the pack still there.
    @MainActor
    private func assertThePacksHeaderLeadsToMiasProfile(backTo pack: XCUIElement) {
        let person = app.buttons[CoachingPackIDs.personPrefix + CoachingPackIDs.miaPack]
        XCTAssertTrue(person.waitForExistence(timeout: 5), "who holds the pack is a button of the card")
        XCTAssertTrue(person.label.contains("Mia"), "it names who holds it: \(person.label)")
        tapAfterScrolling(person, "the header scrolls into reach")
        XCTAssertTrue(app.navigationBars["Mia"].waitForExistence(timeout: 10), "and leads to their profile")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(pack.waitForExistence(timeout: 10), "Back returns to the pane, the pack still there")
    }

    /// "Remove pack", the last line of a row's card, takes the row just added off again, and Add pack adds one
    /// once more under the same number.
    @MainActor
    private func removeThePackAndAddItAgain(_ added: XCUIElement) {
        tapAfterScrolling(app.buttons[CoachingPackIDs.editorRemovePrefix + "1"], "the added row has its way off")
        XCTAssertTrue(added.waitForNonExistence(timeout: 5), "Remove pack takes the row off")
        tapAfterScrolling(app.buttons[CoachingPackIDs.editorAdd])
        XCTAssertTrue(added.waitForExistence(timeout: 5), "and Add pack adds one again")
    }

    /// The pack the offer lists is a row of its editor, with what the pack comes to under it. The page's quiet
    /// lines start alike, a step in from the cards' edge: how the price is paid, and why the coach's only offer
    /// cannot be deleted.
    @MainActor
    private func assertTheEditorShowsThePackTheOfferLists() {
        let listed = packLine(0)
        XCTAssertTrue(listed.waitForExistence(timeout: 5), "the pack the offer lists is a row")
        XCTAssertTrue(listed.label.contains("5 sessions for") && listed.label.contains("save 10%"),
                      "which says what it comes to: \(listed.label)")
        let paid = app.staticTexts["Paid on the spot"]
        let lastOffer = app.staticTexts["A coach lists at least one offer."]
        XCTAssertTrue(paid.exists && lastOffer.exists, "the price says how it is paid and the only offer why it stays")
        XCTAssertEqual(lastOffer.frame.minX, paid.frame.minX, accuracy: 1, "both start where the page's footers do")
    }

    /// The line under the pack row numbered `row` in the offer's editor: what the pack comes to, or what keeps
    /// it from being saved. Found by its words, whichever element of the line carries them: a hint is a label
    /// with a mark beside its text.
    @MainActor
    private func packLine(_ row: Int) -> XCUIElement {
        let worded = NSPredicate(format: "identifier == %@ AND label != ''", CoachingPackIDs.editorLinePrefix + String(row))
        return app.descendants(matching: .any).matching(worded).firstMatch
    }
}
