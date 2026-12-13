import XCTest

/// "My packs" on My sessions and a session booked from a pack, against the mock world: the caller holds an
/// approved pack of five private lessons with Marta, two of them left, and a request that waits for Aylin. A test
/// in an extension is discovered only when `@objc`.
extension LilyCoachBookingTests {
    /// "My packs" stands after the next session and over the agenda's sections. The approved pack names its
    /// coach and offer and says "2 of 5 left"; its "Book a session" opens Marta's schedule on the pack's offer,
    /// where the bar and the request say the session is taken from the pack and what the pack has left, with
    /// the switch to pay for it instead. The request sent says so too, and back on My sessions the pack has
    /// one left.
    @objc @MainActor
    func testMyPacksShowsTheApprovedPackAndASessionBookedFromItSaysSo() {
        tapSignInWithApple()
        openMySessions()
        let pack = assertMyPacksShowsTheApprovedPack()
        let book = app.buttons[PlayerPackIDs.bookPrefix + PlayerPackIDs.activePack]
        scrollUntilHittable(book, maxSwipes: 4)
        XCTAssertEqual(book.label, "Book a session")
        book.tap()

        XCTAssertTrue(app.navigationBars["Pick a time"].waitForExistence(timeout: 10), "Book a session opens the schedule")
        let offer = app.descendants(matching: .any)[CoachBookingIDs.offer]
        XCTAssertTrue(offer.waitForExistence(timeout: 5), "the offer stands over the grid")
        XCTAssertTrue(offer.label.contains("Private lesson"), "the pack's offer is the one chosen: \(offer.label)")
        requestASessionFromThePack()

        XCTAssertTrue(coachPanes.waitForExistence(timeout: 10), "Done lands on the tab's root")
        assertCoachPaneIsShown(.mySessions, "with My sessions showing")
        XCTAssertTrue(pack.waitForExistence(timeout: 10), "where the pack still stands")
        XCTAssertTrue(waitUntil(pack, holds: "label CONTAINS %@", "1 of 5 left", timeout: 10),
                      "with one session fewer left: \(pack.label)")
        let fromPack = NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@",
                                   CoachBookingIDs.openPrefix,
                                   PlayerPackIDs.sessionLine)
        let waiting = app.descendants(matching: .any)[CoachBookingIDs.waiting]
        XCTAssertTrue(waiting.buttons.matching(fromPack).firstMatch.waitForExistence(timeout: 10),
                      "and the request that waits says it is taken from the pack")
    }

    /// "My packs" under its heading, between the next session and the agenda's sections, with the approved
    /// pack's card: its coach, its offer, what it has left and its Close. Answers the card's lines.
    @MainActor
    private func assertMyPacksShowsTheApprovedPack() -> XCUIElement {
        let section = app.descendants(matching: .any)[PlayerPackIDs.section]
        XCTAssertTrue(section.waitForExistence(timeout: 10), "the caller's packs stand on My sessions")
        XCTAssertTrue(section.staticTexts["My packs"].exists, "under their heading")
        let next = app.descendants(matching: .any)[SessionPageIDs.nextSession]
        let waiting = app.descendants(matching: .any)[CoachBookingIDs.waiting]
        XCTAssertTrue(next.waitForExistence(timeout: 5) && waiting.waitForExistence(timeout: 5))
        XCTAssertLessThan(next.frame.minY, section.frame.minY, "after the next session")
        XCTAssertLessThan(section.frame.minY, waiting.frame.minY, "and over the agenda's sections")

        let pack = app.descendants(matching: .any)[PlayerPackIDs.linesPrefix + PlayerPackIDs.activePack]
        XCTAssertTrue(pack.waitForExistence(timeout: 5), "the approved pack has its card")
        XCTAssertTrue(pack.label.contains("Marta Kowalska") && pack.label.contains("Private lesson"),
                      "naming its coach and its offer: \(pack.label)")
        XCTAssertTrue(pack.label.contains("2 of 5 left"), "and what it has left: \(pack.label)")
        let close = app.buttons[PlayerPackIDs.closePrefix + PlayerPackIDs.activePack]
        XCTAssertTrue(close.exists, "it can be closed")
        XCTAssertEqual(close.label, "Close pack", "in words that say what is closed")
        let book = app.buttons[PlayerPackIDs.bookPrefix + PlayerPackIDs.activePack]
        // The card's last row starts at the card's own edge, under the initials' circle, as a session card's
        // does; the lines' own frame begins at the initials' letters, a little inside that edge.
        XCTAssertLessThanOrEqual(book.frame.minX,
                                 pack.frame.minX,
                                 "Book a session stands under the initials, not under the words")
        return pack
    }

    /// On the schedule of a coach the caller holds a pack with: a free start is chosen and the bar says the
    /// session is taken from the pack and what the pack has left; the request says the same in the price's
    /// place, with the switch to pay for this one instead; the page it turns into says which pack, and Done
    /// closes it.
    @MainActor
    private func requestASessionFromThePack() {
        let proceed = app.buttons[CoachBookingIDs.proceed]
        XCTAssertTrue(proceed.waitForExistence(timeout: 5))
        chooseAFreeStartOfTheComingWeek(continuingWith: proceed) { chosen in
            XCTAssertTrue(chosen.label.contains("From your pack") && chosen.label.contains("2 left"),
                          "the bar says where the session comes from and what is left there: \(chosen.label)")
        }

        XCTAssertTrue(app.navigationBars["Request a session"].waitForExistence(timeout: 5), "Continue opens the request")
        let line = app.descendants(matching: .any)[PlayerPackIDs.requestPack]
        XCTAssertTrue(line.waitForExistence(timeout: 5), "the request is taken from the pack")
        XCTAssertTrue(line.label.contains("From your pack") && line.label.contains("2 left"), "which has two left: \(line.label)")
        XCTAssertFalse(labelled("paid on the spot").exists, "it stands in the price's place")
        XCTAssertTrue(app.switches[PlayerPackIDs.paySingly].exists, "with the way to pay for this one instead")
        app.buttons[CoachBookingIDs.submit].tap()
        passRequestSent(with: "Marta Kowalska") { [self] in
            XCTAssertTrue(labelled(PlayerPackIDs.sessionLine).exists, "the session's card says which pack it is taken from")
        }
    }

    /// The request that waits for Aylin stands under "My packs" as the quieter card: what was asked for and
    /// whose answer it waits for, no booking, and Withdraw, which asks first. Kept, it stays; withdrawn, it
    /// leaves the section, and the approved pack stays.
    @objc @MainActor
    func testARequestForAPackIsWithdrawnAfterTheQuestion() {
        tapSignInWithApple()
        openMySessions()
        let request = app.descendants(matching: .any)[PlayerPackIDs.linesPrefix + PlayerPackIDs.pendingPack]
        XCTAssertTrue(request.waitForExistence(timeout: 10), "the request stands under My packs")
        XCTAssertTrue(request.label.contains("Aylin Demir") && request.label.contains("Running form check"),
                      "naming its coach and its offer: \(request.label)")
        XCTAssertTrue(request.label.contains("5 sessions for"), "and what was asked for: \(request.label)")
        XCTAssertTrue(labelled("Waiting for Aylin").exists, "it says whose answer it waits for")
        XCTAssertFalse(app.buttons[PlayerPackIDs.bookPrefix + PlayerPackIDs.pendingPack].exists, "a request books nothing yet")

        let withdraw = app.buttons[PlayerPackIDs.withdrawPrefix + PlayerPackIDs.pendingPack]
        scrollUntilHittable(withdraw, maxSwipes: 4)
        XCTAssertEqual(withdraw.label, "Withdraw")
        withdraw.tap()
        XCTAssertTrue(app.alerts["Withdraw this request?"].waitForExistence(timeout: 5), "Withdraw asks first")
        confirm("Keep request")
        XCTAssertTrue(request.waitForExistence(timeout: 5), "kept: the request still waits")
        withdraw.tap()
        confirm("Withdraw")

        XCTAssertTrue(request.waitForNonExistence(timeout: 10), "a withdrawn request leaves My packs")
        XCTAssertTrue(app.descendants(matching: .any)[PlayerPackIDs.linesPrefix + PlayerPackIDs.activePack].exists,
                      "the approved pack stays")
    }
}
