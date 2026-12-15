import XCTest

/// The coach moves a confirmed session, as the mock coach (`-mock-coach`): the page of free starts behind "New
/// time" on the session's page, and the card that waits for the client's answer. A test in an extension is
/// discovered only when `@objc`.
extension LilyCoachingTests {
    /// "New time" on Mia's confirmed session opens the coach's own free starts for its offer. A start chosen
    /// there is spelled in the bar and proposed, which leads back to the session's page: it reads "Waiting for
    /// Mia", offers no second proposal, and its Withdraw asks first and leaves the session where it was.
    @objc @MainActor
    func testTheCoachProposesANewTimeFromASessionsPageAndWaitsForTheAnswer() {
        openCoaching()
        tapAfterScrolling(app.buttons[CoachingPaneIDs.openPrefix + CoachingPaneIDs.miaSession])
        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 10), "a confirmed session's card opens its page")
        let newTime = app.buttons[NewTimeIDs.action]
        XCTAssertTrue(newTime.waitForExistence(timeout: 10), "the coach of a confirmed session may move it")
        XCTAssertEqual(newTime.label, "New time")
        tapAfterScrolling(newTime)

        XCTAssertTrue(app.navigationBars["New time"].waitForExistence(timeout: 10), "New time opens the page of free starts")
        let current = app.descendants(matching: .any)[NewTimeIDs.current]
        XCTAssertTrue(current.waitForExistence(timeout: 5), "which names the session being moved")
        XCTAssertTrue(current.label.contains("Mia"), "by the person it is with: \(current.label)")
        let propose = app.buttons[NewTimeIDs.propose]
        XCTAssertTrue(propose.waitForExistence(timeout: 5))
        XCTAssertEqual(propose.label, "Propose this time")
        XCTAssertFalse(propose.isEnabled, "nothing chosen, nothing to propose")

        chooseAFreeStartForTheNewTime()
        assertBecomesEnabled(propose, "a chosen start can be proposed")
        propose.tap()

        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 10), "a proposal leads back to the session")
        let waiting = app.staticTexts[NewTimeIDs.waiting]
        XCTAssertTrue(waiting.waitForExistence(timeout: 10), "whose page says that the new time waits")
        XCTAssertEqual(waiting.label, "Waiting for Mia")
        let words = app.staticTexts[NewTimeIDs.title].frame.height
        XCTAssertGreaterThan(waiting.frame.height, words, "in the outline a waiting pack's mark has, not as a bare line")
        XCTAssertEqual(app.staticTexts[NewTimeIDs.title].label, "You proposed a new time")
        let withdraw = app.buttons[NewTimeIDs.withdraw]
        XCTAssertTrue(withdraw.exists, "the proposer may take it back")
        XCTAssertFalse(app.buttons[NewTimeIDs.accept].exists, "and answers nothing")
        XCTAssertFalse(newTime.exists, "nobody proposes beside a proposal that stands")

        withdraw.tap()
        confirm("Not now")
        XCTAssertTrue(waiting.waitForExistence(timeout: 5), "not now: the proposal still stands")
        withdraw.tap()
        confirm("Withdraw")
        XCTAssertTrue(waiting.waitForNonExistence(timeout: 10), "withdrawn, the proposal no longer stands")
        XCTAssertTrue(newTime.waitForExistence(timeout: 5), "and another time can be asked for")
    }

    /// Chooses the first free start of the week the page opened on, or of the week after it when that one has
    /// none left, and waits for the bar to spell it.
    @MainActor
    private func chooseAFreeStartForTheNewTime() {
        let starts = NSPredicate(format: "identifier BEGINSWITH %@", CoachBookingIDs.freeSlotPrefix)
        let free = app.buttons.matching(starts).firstMatch
        if !free.waitForExistence(timeout: 5) { app.buttons[CoachBookingIDs.nextWeek].tap() }
        XCTAssertTrue(free.waitForExistence(timeout: 10), "the coach's free starts are on the grid")
        waitUntilTheWeekStands(free)
        scrollUntilHittable(free, maxSwipes: 6)
        free.tap()
        XCTAssertTrue(waitUntil(free, holds: "isSelected == true"), "the tapped start is the choice")
        XCTAssertTrue(app.descendants(matching: .any)[NewTimeIDs.selection].waitForExistence(timeout: 5),
                      "and the bar spells the new time")
    }
}
