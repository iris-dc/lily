import XCTest

/// The Coaching pane's sections, mirrored by hand from `AccessibilityIdentifiers+CoachingToday.swift` and
/// `AccessibilityIdentifiers+SessionProposals.swift`, with the mock world's confirmed sessions and the head of a
/// session's page (`AccessibilityIdentifiers+Session.swift`).
enum CoachingPaneIDs {
    static let requestsCount = "coaching-requests-count"
    /// A new time to answer: the row that leads to its session's page.
    static let proposalPrefix = "proposal-answer-"
    static let today = "coaching-today"
    static let noSessionsToday = "coaching-no-sessions-today"
    static let todayRowPrefix = "coaching-today-"
    static let weekLine = "coaching-week-line"
    static let openPrefix = "coaching-open-"
    static let miaSession = "b00c1e00-0000-4000-8000-000000000023"
    /// Felix's confirmed session of the week after next, for which he proposed the evening after it.
    static let felixSession = "b00c1e00-0000-4000-8000-000000000026"
    static let sessionPageStatus = "session-page-status"
    static let sessionPagePerson = "session-page-person"
}

/// The mock coach's week as the pane's line counts it. Of the world's two confirmed sessions only Mia's can fall
/// in it: hers is on the first Saturday after today on the coaches' clock in Berlin, so it counts while that
/// Saturday falls in the week the device's calendar draws on that clock, and Felix's is more than a week ahead
/// whatever day it is. Mia is new to the coach, whom nobody has reviewed yet.
enum MockCoachWeek {
    private static let saturday = 7
    private static let daysPerWeek = 7

    static func line(at now: Date = Date()) -> String {
        var calendar = Calendar.current
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin") ?? calendar.timeZone
        let today = calendar.component(.weekday, from: now)
        let ahead = (saturday - today + daysPerWeek - 1) % daysPerWeek + 1
        guard let session = calendar.date(byAdding: .day, value: ahead, to: now),
              let week = calendar.dateInterval(of: .weekOfYear, for: now), session < week.end else {
            return "0 sessions"
        }
        return "1 session · 1 new client"
    }
}

/// The Coaching pane as it reads top-down, against the mock coach's world: two requests waiting, a pack asked for
/// and a new time a client proposed, a confirmed session next Saturday, another the week after next, and none
/// today. A test in an extension is discovered only when `@objc`.
extension LilyCoachingTests {
    /// What needs the coach comes first: "To answer" with its count over the requests, the pack Piotr asks for
    /// and, under them, the new time Felix proposed; then "Today", the three chips, the week in one line and the
    /// confirmed sessions under it. Neither of the mock world's confirmed sessions is ever today's
    /// (`MockCoachFixtures.next`), so Today says so in one line. A request's card opens the session's own page,
    /// and Back returns to the pane.
    @objc @MainActor
    func testThePaneReadsTopDownAndARequestOpensItsSession() {
        openCoaching()
        let requests = app.descendants(matching: .any)[CoachingIDs.requests]
        XCTAssertTrue(requests.staticTexts["To answer"].waitForExistence(timeout: 10), "what waits comes first")
        let count = app.staticTexts[CoachingPaneIDs.requestsCount]
        XCTAssertTrue(count.waitForExistence(timeout: 10), "with its count")
        XCTAssertTrue(waitUntil(count, holds: "label == %@", "4"),
                      "Piotr's and Sara's requests, the pack Piotr asks for and Felix's new time: \(count.label)")
        assertCoachPane(.coaching, counts: 4, "which the pane's title counts too")

        let today = app.descendants(matching: .any)[CoachingPaneIDs.today]
        let noSessions = app.staticTexts[CoachingPaneIDs.noSessionsToday]
        XCTAssertTrue(noSessions.waitForExistence(timeout: 10), "a day without a session says so")
        XCTAssertEqual(noSessions.label, "No sessions today")
        XCTAssertTrue(today.staticTexts["Today"].exists, "under its heading")
        let rows = NSPredicate(format: "identifier BEGINSWITH %@", CoachingPaneIDs.todayRowPrefix)
        XCTAssertFalse(app.buttons.matching(rows).firstMatch.exists, "and draws no hour")

        let week = app.staticTexts[CoachingPaneIDs.weekLine]
        XCTAssertTrue(week.waitForExistence(timeout: 10), "the week's line is drawn once the bookings answered")
        XCTAssertEqual(week.label, MockCoachWeek.line(), "and counts the week's sessions and who is new among them")
        let session = app.descendants(matching: .any)[CoachingIDs.sessionPrefix + CoachingPaneIDs.miaSession]
        XCTAssertTrue(session.waitForExistence(timeout: 5), "Mia's confirmed session stands with the ones ahead")
        // A plain stack reports the frames of what is below the fold, so the order is read without a scroll.
        let order = [requests, today, app.buttons[CoachingIDs.schedule], week, session].map(\.frame.minY)
        XCTAssertEqual(order, order.sorted(), "To answer, Today, the chips, the week, the sessions: \(order)")
        XCTAssertEqual(Set(order).count, order.count, "each under the one before: \(order)")

        tapAfterScrolling(app.buttons[CoachingPaneIDs.openPrefix + CoachingIDs.piotrRequest], direction: .down)
        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 10), "a request's card opens its session")
        XCTAssertTrue(app.descendants(matching: .any)[CoachingPaneIDs.sessionPageStatus].waitForExistence(timeout: 10),
                      "on a page of its own")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(requests.waitForExistence(timeout: 10), "and Back returns to the pane")
        assertFelixsNewTimeStandsUnderTheRequests(in: requests)
    }

    /// The new time Felix proposed for his session is to answer under the two requests and the request for a
    /// pack, inside "To answer": a row that says who proposes and offers no answer of its own. His session still
    /// stands with the confirmed ones, where its card says that a new time is proposed, the same one. The row
    /// opens the session's page, where the answer is given, and Back returns to the pane.
    @MainActor
    private func assertFelixsNewTimeStandsUnderTheRequests(in requests: XCUIElement) {
        let row = app.buttons[CoachingPaneIDs.proposalPrefix + CoachingPaneIDs.felixSession]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "a new time a client proposed is to answer too")
        XCTAssertTrue(row.label.contains("Felix proposes a new time"), "the row says who proposes: \(row.label)")
        // The requests stand by their start, so which of the two is the lower one depends on the weekday; the
        // request for a pack stands under both.
        let cards = [CoachingIDs.piotrRequest, CoachingIDs.saraRequest].map {
            app.descendants(matching: .any)[CoachingIDs.requestPrefix + $0].frame.maxY
        }
        let pack = app.descendants(matching: .any)[CoachingPackIDs.requestPrefix + CoachingPackIDs.piotrRequest].frame
        XCTAssertGreaterThanOrEqual(pack.minY, cards.max() ?? .infinity, "the pack asked for under both requests: \(cards)")
        XCTAssertGreaterThanOrEqual(row.frame.minY, pack.maxY, "and the new time under every request: \(pack)")
        XCTAssertLessThanOrEqual(row.frame.maxY, requests.frame.maxY + 1, "inside To answer")
        XCTAssertFalse(app.buttons[CoachingIDs.approvePrefix + CoachingPaneIDs.felixSession].exists, "the list offers no answer")

        let later = app.descendants(matching: .any)[CoachingIDs.later]
        let session = later.buttons[CoachingPaneIDs.openPrefix + CoachingPaneIDs.felixSession]
        XCTAssertTrue(session.exists, "the session still stands with the confirmed ones of the weeks after")
        let line = session.label.components(separatedBy: "New time proposed: ")
        XCTAssertEqual(line.count, 2, "where its card says that a new time is proposed: \(session.label)")
        let proposed = line.last ?? ""
        XCTAssertFalse(proposed.isEmpty, "and which: \(session.label)")
        XCTAssertTrue(row.label.contains(proposed), "the one the row names: \(row.label)")
        XCTAssertFalse(row.label.contains("Instead of " + proposed), "not the time the session has now: \(row.label)")

        dragToMiddle(row)
        row.tap()
        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 10), "the row opens the session's page")
        let person = app.buttons[CoachingPaneIDs.sessionPagePerson]
        XCTAssertTrue(person.waitForExistence(timeout: 10), "which names who booked")
        XCTAssertTrue(person.label.contains("Felix"), "Felix: \(person.label)")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(requests.waitForExistence(timeout: 10), "and Back returns to the pane")
    }

    /// The ways to the coach's own pages are three chips in one row, each opening its page.
    @objc @MainActor
    func testTheToolChipsOpenTheirPages() {
        openCoaching()
        let chips = [(id: CoachingIDs.schedule, label: "Hours", page: "Schedule"),
                     (id: CoachingIDs.offers, label: "Offers", page: "Offers"),
                     (id: CoachingIDs.profile, label: "Profile", page: "Coach profile")]
        for chip in chips {
            XCTAssertTrue(app.buttons[chip.id].waitForExistence(timeout: 10), "\(chip.label) is offered")
        }
        let tops = chips.map { app.buttons[$0.id].frame.minY }
        XCTAssertEqual(Set(tops).count, 1, "the three stand in one row: \(tops)")

        for chip in chips {
            let button = app.buttons[chip.id]
            XCTAssertEqual(button.label, chip.label)
            tapAfterScrolling(button)
            XCTAssertTrue(app.navigationBars[chip.page].waitForExistence(timeout: 10), "\(chip.label) opens \(chip.page)")
            app.navigationBars.buttons.firstMatch.tap()
            XCTAssertTrue(app.descendants(matching: .any)[CoachingIDs.requests].waitForExistence(timeout: 10),
                          "Back returns to the pane")
        }
    }
}
