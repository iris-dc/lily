import XCTest

/// A session's new time: the action on the session's page, the card of a proposal that stands and the page where
/// a start is picked, mirrored by hand from `AccessibilityIdentifiers+NewTime.swift` and
/// `AccessibilityIdentifiers+Session.swift`.
enum NewTimeIDs {
    static let action = "session-action-new-time"
    static let card = "session-proposal"
    static let title = "session-proposal-title"
    static let time = "session-proposal-time"
    static let instead = "session-proposal-instead"
    static let waiting = "session-proposal-waiting"
    static let accept = "session-proposal-accept"
    static let decline = "session-proposal-decline"
    static let withdraw = "session-proposal-withdraw"
    static let current = "new-time-current"
    static let selection = "new-time-selection"
    static let propose = "new-time-propose"
    /// The caller's confirmed session with Marta for which she proposed a start an hour later
    /// (`MockCoachFixtures.callerNewTimeBookingID`).
    static let martaSession = "b00c1e00-0000-4000-8000-000000000004"
}

/// The person who booked answers a coach's proposed time on the session's own page, against the mock world. A
/// test in an extension is discovered only when `@objc`.
extension LilyCoachSessionsTests {
    /// Marta proposed an hour later: the card under the header says who proposes which time instead of which,
    /// Accept asks nothing, and the page then shows the session at the proposed time and offers another one.
    @objc @MainActor
    func testACoachsProposedTimeIsAcceptedOnTheSessionsPageWhichThenShowsIt() {
        tapSignInWithApple()
        openMySessions()
        let card = openTheSessionMartaWouldMove()
        XCTAssertEqual(app.staticTexts[NewTimeIDs.title].label, "Marta proposes a new time")
        let proposed = app.staticTexts[NewTimeIDs.time].label
        let hours = proposedHours()
        let instead = app.staticTexts[NewTimeIDs.instead].label
        XCTAssertTrue(instead.hasPrefix("Instead of "), "the time the session has is named beside it: \(instead)")
        XCTAssertFalse(instead.contains(proposed), "and is another time: \(instead) against \(proposed)")
        for relative in ["Today", "Tomorrow"] {
            XCTAssertFalse(instead.contains(relative) || proposed.contains(relative),
                           "both days are named by their date: \(proposed), \(instead)")
        }
        XCTAssertFalse(app.buttons[NewTimeIDs.action].exists, "nobody proposes beside a proposal that stands")
        XCTAssertFalse(app.buttons[NewTimeIDs.withdraw].exists, "it is not the caller's to withdraw")

        app.buttons[NewTimeIDs.accept].tap()

        XCTAssertTrue(card.waitForNonExistence(timeout: 10), "accepted without a question, the proposal no longer stands")
        XCTAssertTrue(labelled(hours).waitForExistence(timeout: 10), "and the session stands at the new time: \(hours)")
        let status = app.descendants(matching: .any)[SessionPageIDs.status]
        XCTAssertEqual(status.label, "Confirmed")
        XCTAssertTrue(app.buttons[NewTimeIDs.action].waitForExistence(timeout: 5), "another time can be asked for again")
    }

    /// Decline asks first. Kept, the proposal stands; declined, the card goes, the session keeps its time and
    /// another time can be asked for.
    @objc @MainActor
    func testACoachsProposedTimeIsDeclinedAfterAQuestionAndTheSessionKeepsItsTime() {
        tapSignInWithApple()
        openMySessions()
        let card = openTheSessionMartaWouldMove()
        let hours = proposedHours()
        let decline = app.buttons[NewTimeIDs.decline]
        XCTAssertEqual(decline.label, "Decline")

        decline.tap()
        confirm("Not now")
        XCTAssertTrue(card.waitForExistence(timeout: 5), "not now: the proposal still stands")
        decline.tap()
        confirm("Decline")

        XCTAssertTrue(card.waitForNonExistence(timeout: 10), "declined, the proposal no longer stands")
        XCTAssertFalse(labelled(hours).exists, "and the session keeps its time, not \(hours)")
        let status = app.descendants(matching: .any)[SessionPageIDs.status]
        XCTAssertEqual(status.label, "Confirmed")
        XCTAssertTrue(app.buttons[NewTimeIDs.action].waitForExistence(timeout: 5), "another time can be asked for")
    }

    /// The caller moves their next session, with Aylin, by half an hour over its own time. On the page of
    /// starts the start the session has reads taken, since it is no new time, and the one half an hour later
    /// is free although the session itself holds it. Proposed, the page of starts leaves for the session's
    /// page, which says at once that the new time waits for Aylin and offers no second one.
    @objc @MainActor
    func testTheNextSessionIsMovedByHalfAnHourOverItsOwnTime() {
        guard let start = MockNextSession.start(),
              let own = MockNextSession.cell(at: start, isFree: false),
              let later = MockNextSession.cell(at: start + MockNextSession.halfAnHour, isFree: true) else {
            return XCTFail("the mock world's next session has a start on this device's calendar")
        }
        tapSignInWithApple()
        openMySessions()
        let next = app.buttons[SessionPageIDs.nextOpen]
        XCTAssertTrue(next.waitForExistence(timeout: 10), "the next confirmed session stands on a card of its own")
        XCTAssertTrue(next.label.contains("Aylin Demir"), "it is the session with Aylin: \(next.label)")
        next.tap()
        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 10), "its card opens the session's own page")
        tapAfterScrolling(app.buttons[NewTimeIDs.action])
        XCTAssertTrue(app.navigationBars["New time"].waitForExistence(timeout: 10), "New time opens the page of starts")

        let free = app.buttons[later]
        XCTAssertTrue(free.waitForExistence(timeout: 10), "half an hour later is free for this session: \(later)")
        XCTAssertTrue(app.descendants(matching: .any)[own].exists, "and the start it has is no new time: \(own)")
        scrollUntilHittable(free, maxSwipes: 6)
        free.tap()
        XCTAssertTrue(waitUntil(free, holds: "isSelected == true"), "the tapped start is the choice")
        let propose = app.buttons[NewTimeIDs.propose]
        assertBecomesEnabled(propose, "a chosen start can be proposed")
        propose.tap()

        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 10), "a proposal leads back to the session")
        let waiting = app.staticTexts[NewTimeIDs.waiting]
        XCTAssertTrue(waiting.waitForExistence(timeout: 10), "whose page says that the new time waits")
        XCTAssertEqual(waiting.label, "Waiting for Aylin")
        let words = app.staticTexts[NewTimeIDs.title].frame.height
        XCTAssertGreaterThan(waiting.frame.height, words, "in the outline a waiting pack's mark has, not as a bare line")
        XCTAssertEqual(app.staticTexts[NewTimeIDs.title].label, "You proposed a new time")
        XCTAssertFalse(app.buttons[NewTimeIDs.action].exists, "nobody proposes beside a proposal that stands")
    }

    /// The hours of the proposed time as the card spells them, without its day: the card names the day by its
    /// date, the header by "Tomorrow" on the day before, and the hours read the same in both.
    @MainActor
    private func proposedHours() -> String {
        let proposed = app.staticTexts[NewTimeIDs.time].label
        return proposed.components(separatedBy: ", ").last ?? proposed
    }

    /// Opens the caller's session with Marta from My sessions, whichever of its cards comes first (the row under
    /// "To answer", or the session's own card), and answers the card of the proposed time on its page.
    @MainActor
    private func openTheSessionMartaWouldMove() -> XCUIElement {
        let cards = NSPredicate(format: "identifier ENDSWITH %@ AND (identifier BEGINSWITH %@ OR identifier BEGINSWITH %@)",
                                NewTimeIDs.martaSession,
                                CoachBookingIDs.openPrefix,
                                "proposal-answer-")
        let session = app.buttons.matching(cards).firstMatch
        XCTAssertTrue(session.waitForExistence(timeout: 10), "the session Marta would move is among the caller's")
        scrollUntilHittable(session, maxSwipes: 6)
        session.tap()
        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 10), "its card opens the session's own page")
        let card = app.descendants(matching: .any)[NewTimeIDs.card]
        XCTAssertTrue(card.waitForExistence(timeout: 10), "where the proposed time stands under the header")
        XCTAssertTrue(app.buttons[NewTimeIDs.accept].waitForExistence(timeout: 5), "for the caller to answer")
        return card
    }
}

/// The caller's next session in the mock world (`MockCoachFixtures.callerUpcomingSeed`): nine in the morning on
/// the coaches' clock in Berlin, on the first Saturday after today there. A start's cell on the week grid is
/// named by its column in the week the device's calendar draws and by its time of day on the device's clock.
enum MockNextSession {
    static let halfAnHour: TimeInterval = 30 * 60
    private static let saturday = 7
    private static let daysPerWeek = 7
    private static let hour = 9

    static func start(after now: Date = Date()) -> Date? {
        var berlin = Calendar(identifier: .gregorian)
        berlin.timeZone = TimeZone(identifier: "Europe/Berlin") ?? berlin.timeZone
        let today = berlin.component(.weekday, from: now)
        let ahead = (saturday - today + daysPerWeek - 1) % daysPerWeek + 1
        guard let day = berlin.date(byAdding: .day, value: ahead, to: berlin.startOfDay(for: now)) else { return nil }
        return berlin.date(bySettingHour: hour, minute: 0, second: 0, of: day)
    }

    /// The identifier of the cell of `instant`, as a free start or a taken one.
    static func cell(at instant: Date, isFree: Bool, calendar: Calendar = .current) -> String? {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: instant),
              let column = calendar.dateComponents([.day], from: week.start, to: calendar.startOfDay(for: instant)).day else {
            return nil
        }
        let time = calendar.dateComponents([.hour, .minute], from: instant)
        let prefix = isFree ? CoachBookingIDs.freeSlotPrefix : CoachBookingIDs.takenSlotPrefix
        return prefix + String(format: "%d-%02d%02d", column, time.hour ?? 0, time.minute ?? 0)
    }
}
