import XCTest

/// The booking screens' identifiers, mirrored by hand from `AccessibilityIdentifiers+Coaches.swift`.
enum CoachBookingIDs {
    static let segment = "coaches-segment"
    static let offer = "coach-schedule-offer"
    static let martaExtendedOffer = "coach-schedule-offer-6d617274-0000-4000-8000-000000000002"
    static let nextWeek = "coach-week-next"
    static let previousWeek = "coach-week-previous"
    static let freeSlotPrefix = "coach-slot-free-"
    static let takenSlotPrefix = "coach-slot-taken-"
    static let selection = "coach-schedule-selection"
    static let proceed = "coach-schedule-continue"
    static let summary = "coach-request-summary"
    static let note = "coach-request-note"
    static let submit = "coach-request-submit"
    static let waiting = "sessions-waiting"
    static let upcoming = "sessions-upcoming"
    static let calledOff = "sessions-called-off"
    static let past = "sessions-past"
    static let openPrefix = "session-open-"
    static let cancelPrefix = "session-cancel-"
    static let ratePrefix = "session-rate-"
    static let messagePrefix = "session-message-"
}

/// Booking a session against the mock world: the schedule page with its week grid, the request sheet and the page
/// it turns into once the request was sent, My sessions with its next session, its sections and the two ways a
/// booking is cancelled, and a session's own page. "Called off" and "Past" stand folded to their headings: a walk
/// opens one (`openSessionsFold`) before it looks for a card there.
final class LilyCoachBookingTests: LilyUITestCase {
    /// A free start is chosen on the grid and asked for with a note; the sheet says the request was sent, and
    /// after Done it stands under "Waiting for approval" on the tab's root; withdrawing the request, which asks
    /// first, moves it to the ones called off, behind their heading: its date is still ahead.
    @MainActor
    func testARequestedSessionWaitsForApprovalAndCanBeWithdrawn() {
        tapSignInWithApple()
        openCoachesTab()
        let segment = coachPanes
        XCTAssertTrue(segment.waitForExistence(timeout: 10), "the root offers its panes")
        let restingTop = segment.frame.minY
        // A coach far down Find's list, so the root is scrolled when the request lands on it.
        openSchedule(of: CoachIDs.danielRow, named: "Daniel Okafor")
        let offer = app.descendants(matching: .any)[CoachBookingIDs.offer]
        XCTAssertTrue(offer.waitForExistence(timeout: 5), "the offer stands over the grid")
        XCTAssertTrue(offer.label.contains("Shooting session"), "a coach's one offer is named: \(offer.label)")
        let proceed = app.buttons[CoachBookingIDs.proceed]
        XCTAssertTrue(proceed.waitForExistence(timeout: 5))
        XCTAssertFalse(proceed.isEnabled, "nothing chosen, nothing to continue with")
        XCTAssertFalse(app.buttons[CoachBookingIDs.previousWeek].isEnabled, "no week before this one")

        chooseAFreeStartOfTheComingWeek(continuingWith: proceed)
        XCTAssertTrue(app.navigationBars["Request a session"].waitForExistence(timeout: 5), "Continue opens the request")
        let summary = app.descendants(matching: .any)[CoachBookingIDs.summary]
        XCTAssertTrue(summary.waitForExistence(timeout: 5))
        XCTAssertTrue(summary.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Daniel Okafor")).firstMatch.exists,
                      "the request names the coach")
        XCTAssertTrue(labelled("Mauerpark Courts").exists, "and the place")
        enter("Footwork off the dribble", into: app.textFields[CoachBookingIDs.note])
        app.buttons[CoachBookingIDs.submit].tap()
        passRequestSent(with: "Daniel Okafor")

        assertTheRootRestsOnMySessions(segment, top: restingTop)
        let request = session(with: "Daniel Okafor", in: CoachBookingIDs.waiting)
        XCTAssertTrue(request.waitForExistence(timeout: 10), "the request waits for the coach's approval")
        XCTAssertTrue(request.label.contains("Shooting session"), "its card says what was booked: \(request.label)")

        withdrawAfterTheQuestion(request)
        XCTAssertTrue(calledOffSession(with: "Daniel Okafor").waitForExistence(timeout: 5),
                      "it stands with the ones called off, not with the past ones: its date is still ahead")
    }

    /// A start someone holds is drawn on the grid and cannot be chosen; another offer is picked from the menu.
    @MainActor
    func testATakenStartCannotBeChosen() {
        tapSignInWithApple()
        openSchedule(of: CoachIDs.martaRow, named: "Marta Kowalska")
        let proceed = app.buttons[CoachBookingIDs.proceed]
        XCTAssertTrue(proceed.waitForExistence(timeout: 5))

        // The caller's own request holds a start within the coming seven days: in this week or the next.
        let taken = slots(CoachBookingIDs.takenSlotPrefix, of: .any).firstMatch
        if !taken.waitForExistence(timeout: 5) { app.buttons[CoachBookingIDs.nextWeek].tap() }
        XCTAssertTrue(taken.waitForExistence(timeout: 10), "a held start shows as taken")
        waitUntilTheWeekStands(taken)
        scrollUntilHittable(taken, maxSwipes: 6)
        XCTAssertTrue(taken.label.contains("Taken"), "a taken start says so: \(taken.label)")
        taken.tap()
        XCTAssertFalse(app.descendants(matching: .any)[CoachBookingIDs.selection].waitForExistence(timeout: 2),
                       "a taken start is no choice")
        XCTAssertFalse(proceed.isEnabled, "so there is nothing to continue with")

        let offer = app.descendants(matching: .any)[CoachBookingIDs.offer]
        scrollUntilHittable(offer, direction: .down, maxSwipes: 6)
        XCTAssertTrue(offer.label.contains("Private lesson"), "the first offer is chosen at first: \(offer.label)")
        offer.tap()
        let extended = app.descendants(matching: .any)[CoachBookingIDs.martaExtendedOffer]
        XCTAssertTrue(extended.waitForExistence(timeout: 5), "the menu lists the coach's offers")
        extended.tap()
        XCTAssertTrue(waitUntil(offer, holds: "label CONTAINS %@", "Extended session"), "the picked offer is on the control")
    }

    /// My sessions shows the next confirmed session on a card of its own over what waits, what is confirmed and
    /// what is over; a confirmed session asks before it is cancelled, the one after it then takes the card, a
    /// finished one offers Rate, and a card opens the session's own page, whose header leads on to the coach's.
    /// What stands over that card, the new time to answer, is another test's (`LilyCoachBookingTests+ToAnswer.swift`).
    @MainActor
    func testMySessionsShowsItsSectionsAndAConfirmedSessionAsksBeforeCancelling() {
        tapSignInWithApple()
        openMySessions()
        for section in [CoachBookingIDs.waiting, CoachBookingIDs.upcoming, CoachBookingIDs.past] {
            XCTAssertTrue(app.descendants(matching: .any)[section].waitForExistence(timeout: 10), "\(section) is shown")
        }
        XCTAssertTrue(session(with: "Marta Kowalska", in: CoachBookingIDs.waiting).exists, "the request with Marta waits")
        let next = app.buttons[SessionPageIDs.nextOpen]
        XCTAssertTrue(next.waitForExistence(timeout: 5), "the next confirmed session stands on a card of its own")
        XCTAssertTrue(next.label.contains("Aylin Demir"), "naming its coach: \(next.label)")
        let waiting = app.descendants(matching: .any)[CoachBookingIDs.waiting]
        XCTAssertLessThan(next.frame.minY, waiting.frame.minY, "over the agenda's sections")

        let confirmed = session(with: "Aylin Demir", in: CoachBookingIDs.upcoming)
        XCTAssertTrue(confirmed.waitForExistence(timeout: 5), "the confirmed session is ahead")
        let cancel = cancelButton(of: confirmed)
        scrollUntilHittable(cancel, maxSwipes: 4)
        XCTAssertEqual(cancel.label, "Cancel session")
        cancel.tap()
        confirm("Keep session")
        XCTAssertTrue(confirmed.waitForExistence(timeout: 5), "kept: the session stays")
        cancel.tap()
        confirm("Cancel session")
        XCTAssertTrue(confirmed.waitForNonExistence(timeout: 10), "a cancelled session is no longer ahead")
        XCTAssertTrue(waitUntil(next, holds: "label CONTAINS %@", "Marta Kowalska"),
                      "nor the next one: the confirmed session after it takes its card")
        let cancelled = calledOffSession(with: "Aylin Demir")
        scrollUntilHittable(cancelled, maxSwipes: 6)
        openSessionsFold(SessionFoldIDs.past)
        XCTAssertFalse(session(with: "Aylin Demir", in: CoachBookingIDs.past).exists, "next Saturday is not past")

        let rate = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", CoachBookingIDs.ratePrefix)).firstMatch
        scrollUntilHittable(rate, maxSwipes: 6)
        rate.tap()
        let star = app.buttons[CoachReviewIDs.star(1)]
        XCTAssertTrue(star.waitForExistence(timeout: 5), "Rate opens the review sheet")
        app.buttons[CoachReviewIDs.notNow].tap()
        XCTAssertTrue(star.waitForNonExistence(timeout: 5), "Not now closes it")

        XCTAssertTrue(cancelled.waitForExistence(timeout: 5))
        scrollUntilHittable(cancelled, direction: .down, maxSwipes: 6)
        cancelled.tap()
        assertTheSessionsPageLeadsOnToItsCoach(named: "Aylin Demir", standing: "Cancelled")
    }

    /// A guest is offered My sessions and asked to sign in there; signed in, their sessions show.
    @MainActor
    func testAGuestIsAskedToSignInOnMySessions() {
        relaunchAsGuest()
        openMySessions()
        XCTAssertTrue(app.staticTexts["You're browsing as a guest"].waitForExistence(timeout: 5), "a guest has no sessions")
        XCTAssertFalse(app.descendants(matching: .any)[CoachBookingIDs.waiting].exists)

        tapSignInWithApple()
        XCTAssertTrue(app.descendants(matching: .any)[CoachBookingIDs.waiting].waitForExistence(timeout: 10),
                      "signed in, the sessions load in place")
    }

    /// Opens the Coaches tab, a coach's page from their card and the schedule behind "Book a session".
    @MainActor
    func openSchedule(of row: String, named name: String) {
        openCoachesTab()
        XCTAssertTrue(app.buttons[CoachIDs.lenaRow].waitForExistence(timeout: 10), "Find lists the coaches")
        tapAfterScrolling(app.buttons[row])
        XCTAssertTrue(app.navigationBars[name].waitForExistence(timeout: 5), "the card opens the coach's page")
        let book = app.buttons[CoachIDs.book]
        XCTAssertTrue(book.waitForExistence(timeout: 5))
        book.tap()
        XCTAssertTrue(app.navigationBars["Pick a time"].waitForExistence(timeout: 5), "Book a session opens the schedule")
    }

    /// The coming week: every start in it is far enough ahead, whatever day the test runs on. `checking` reads
    /// the bar's chosen session before Continue is tapped, for a test with something to say of it.
    @MainActor
    func chooseAFreeStartOfTheComingWeek(continuingWith proceed: XCUIElement,
                                         checking chosen: (@MainActor (XCUIElement) -> Void)? = nil) {
        app.buttons[CoachBookingIDs.nextWeek].tap()
        let free = slots(CoachBookingIDs.freeSlotPrefix, of: .button).firstMatch
        XCTAssertTrue(free.waitForExistence(timeout: 10), "the coming week has free starts")
        waitUntilTheWeekStands(free)
        scrollUntilHittable(free, maxSwipes: 4)
        free.tap()
        XCTAssertTrue(waitUntil(free, holds: "isSelected == true"), "the tapped start is the choice")
        let selection = app.descendants(matching: .any)[CoachBookingIDs.selection]
        XCTAssertTrue(selection.waitForExistence(timeout: 5), "the bar spells the chosen session")
        chosen?(selection)
        assertBecomesEnabled(proceed, "a chosen start can be continued with")
        proceed.tap()
    }

    /// A request sent lands on the root with My sessions showing the request: its section stands at the top of
    /// the page's visible room, or the page rests at its own top (the picker at `top`) when everything fits;
    /// never where Find was left, and over the whole tab bar.
    @MainActor
    private func assertTheRootRestsOnMySessions(_ segment: XCUIElement, top: CGFloat) {
        XCTAssertTrue(coachPanes.waitForExistence(timeout: 10), "a request sent lands on the tab's root")
        assertCoachPaneIsShown(.mySessions, "with My sessions showing")
        let waiting = app.descendants(matching: .any)[CoachBookingIDs.waiting]
        XCTAssertTrue(waiting.waitForExistence(timeout: 10), "the request's section stands on it")
        XCTAssertTrue(waitUntilStill(waiting), "and comes to rest")
        let bar = app.navigationBars.firstMatch.frame.maxY
        let restsAtItsTop = segment.exists && abs(segment.frame.minY - top) <= 1
        let showsTheSection = waiting.frame.minY >= bar - 1 && waiting.frame.minY <= app.windows.firstMatch.frame.midY
        XCTAssertTrue(restsAtItsTop || showsTheSection,
                      "the page shows the request, however far Find was scrolled: section at \(waiting.frame.minY)")
        XCTAssertTrue(waitUntil(app.tabBars.buttons["Home"], holds: "isHittable == true"), "and over the whole tab bar")
    }

    /// Opens the Coaches tab on My sessions. The pane's title counts what waits for the caller's answer once
    /// their bookings are read ("My sessions · 1"), so the segment is found by the pane, not by one label.
    @MainActor
    func openMySessions() {
        openCoachesTab()
        showCoachPane(.mySessions)
    }

    /// The grid's cells of one kind, in reading order.
    @MainActor
    private func slots(_ prefix: String, of type: XCUIElement.ElementType) -> XCUIElementQuery {
        app.descendants(matching: type).matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix))
    }

    /// The card of the session with `coach` in one of the agenda's sections: the part of it that opens the session.
    @MainActor
    func session(with coach: String, in section: String) -> XCUIElement {
        let cards = NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", CoachBookingIDs.openPrefix, coach)
        return app.descendants(matching: .any)[section].buttons.matching(cards).firstMatch
    }

    /// The card of the session with `coach` among the ones called off, whose section is opened by its heading
    /// first: it stands folded until then.
    @MainActor
    func calledOffSession(with coach: String) -> XCUIElement {
        openSessionsFold(SessionFoldIDs.calledOff)
        return session(with: coach, in: CoachBookingIDs.calledOff)
    }

    /// The card of a request withdraws it only after the question, which names the request: kept, the request
    /// still waits; cancelled, it waits no longer.
    @MainActor
    private func withdrawAfterTheQuestion(_ request: XCUIElement) {
        let cancel = cancelButton(of: request)
        scrollUntilHittable(cancel, maxSwipes: 4)
        XCTAssertEqual(cancel.label, "Cancel request")
        cancel.tap()
        XCTAssertTrue(app.alerts.firstMatch.staticTexts["Cancel this request?"].waitForExistence(timeout: 5),
                      "a withdrawal asks first, by the request's name")
        confirm("Keep request")
        XCTAssertTrue(request.waitForExistence(timeout: 5), "kept: the request still waits")
        cancel.tap()
        confirm("Cancel request")
        XCTAssertTrue(request.waitForNonExistence(timeout: 10), "a withdrawn request no longer waits")
    }

    /// The cancel of the booking whose card `session` is: the two carry the booking's id.
    @MainActor
    private func cancelButton(of session: XCUIElement) -> XCUIElement {
        let id = session.identifier.replacingOccurrences(of: CoachBookingIDs.openPrefix, with: "")
        return app.buttons[CoachBookingIDs.cancelPrefix + id]
    }
}
