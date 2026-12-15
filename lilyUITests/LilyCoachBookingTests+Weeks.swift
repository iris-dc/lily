import XCTest

/// The schedule's weeks as pages, against the mock world: a sideways drag on the grid carries the next week in
/// and the header's dates follow, and a start chosen in one week stays the bar's while another is on screen. A
/// test in an extension is discovered only when `@objc`.
extension LilyCoachBookingTests {
    /// The week header's dates, mirrored by hand from `AccessibilityIdentifiers+Coaches.swift`.
    private static let weekTitle = "coach-week-title"

    /// A drag to the left on the grid brings the coming week: the header's dates change and the way back
    /// opens. A drag to the right brings this week back, where there is no way further back.
    @objc @MainActor
    func testADragOnTheGridPagesToTheComingWeekAndBack() {
        tapSignInWithApple()
        openSchedule(of: CoachIDs.lenaRow, named: "Lena Fischer")
        let title = app.descendants(matching: .any)[Self.weekTitle]
        XCTAssertTrue(title.waitForExistence(timeout: 5), "the header names the week on screen")
        let thisWeek = title.label
        let previous = app.buttons[CoachBookingIDs.previousWeek]
        XCTAssertFalse(previous.isEnabled, "no week before this one")

        dragTheWeeks(from: 0.85, to: 0.15)
        XCTAssertTrue(waitUntil(title, holds: "label != %@", thisWeek), "the header's dates follow the week the drag brought")
        assertBecomesEnabled(previous, "the way back opens")
        XCTAssertTrue(freeStarts.firstMatch.waitForExistence(timeout: 10), "the coming week stands with its free starts")

        dragTheWeeks(from: 0.15, to: 0.85)
        XCTAssertTrue(waitUntil(title, holds: "label == %@", thisWeek), "a drag the other way brings this week back")
        XCTAssertTrue(waitUntil(previous, holds: "isEnabled == false"), "and there is no week before it")
    }

    /// A start chosen in the coming week stays the bar's while this week is on screen, where it can still be
    /// continued with; back on its own week it is still the pick.
    @objc @MainActor
    func testAChosenStartStaysTheBarsWhileAnotherWeekIsOnScreen() {
        tapSignInWithApple()
        openSchedule(of: CoachIDs.lenaRow, named: "Lena Fischer")
        let proceed = app.buttons[CoachBookingIDs.proceed]
        XCTAssertTrue(proceed.waitForExistence(timeout: 5))
        let next = app.buttons[CoachBookingIDs.nextWeek]
        let previous = app.buttons[CoachBookingIDs.previousWeek]

        next.tap()
        let free = freeStarts.firstMatch
        XCTAssertTrue(free.waitForExistence(timeout: 10), "the coming week has free starts")
        waitUntilTheWeekStands(free)
        scrollUntilHittable(free, maxSwipes: 4)
        free.tap()
        let selection = app.descendants(matching: .any)[CoachBookingIDs.selection]
        XCTAssertTrue(selection.waitForExistence(timeout: 5), "the bar spells the chosen session")
        let chosen = selection.label

        previous.tap()
        XCTAssertTrue(waitUntil(previous, holds: "isEnabled == false"), "this week is on screen again")
        XCTAssertTrue(selection.exists, "the choice stays while its week is off screen")
        XCTAssertEqual(selection.label, chosen)
        XCTAssertTrue(proceed.isEnabled, "and can be continued with from any week")

        next.tap()
        XCTAssertTrue(waitUntil(free, holds: "isSelected == true"), "back on its week, the start is still the pick")
    }

    /// Two weeks on by the arrows. The week after the coming one is read while the pages slide to the coming
    /// week, and a page draws what was read once the pages stand: it is there with its free starts.
    @objc @MainActor
    func testAWeekReadWhileThePagesMovedIsDrawnOnceTheyStand() {
        tapSignInWithApple()
        openSchedule(of: CoachIDs.lenaRow, named: "Lena Fischer")
        let title = app.descendants(matching: .any)[Self.weekTitle]
        XCTAssertTrue(title.waitForExistence(timeout: 5), "the header names the week on screen")
        let next = app.buttons[CoachBookingIDs.nextWeek]

        next.tap()
        let free = freeStarts.firstMatch
        XCTAssertTrue(free.waitForExistence(timeout: 10), "the coming week has free starts")
        waitUntilTheWeekStands(free)
        let comingWeek = title.label

        next.tap()
        XCTAssertTrue(waitUntil(title, holds: "label != %@", comingWeek), "the header names the week after")
        XCTAssertTrue(freeStarts.firstMatch.waitForExistence(timeout: 10),
                      "the week that was read during the slide stands with its free starts")
    }

    /// The free starts of the week on screen, in reading order: the weeks off screen are no part of what a
    /// test, or VoiceOver, meets.
    @MainActor
    private var freeStarts: XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", CoachBookingIDs.freeSlotPrefix))
    }

    /// One measured drag across the grid, between two points of the screen's width, that carries no momentum:
    /// more than half a page, so the pages come to rest on the next week.
    @MainActor
    private func dragTheWeeks(from start: CGFloat, to end: CGFloat) {
        let height: CGFloat = 0.6
        app.coordinate(withNormalizedOffset: CGVector(dx: start, dy: height))
            .press(forDuration: 0.05,
                   thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: end, dy: height)),
                   withVelocity: .default,
                   thenHoldForDuration: 0.1)
    }
}
