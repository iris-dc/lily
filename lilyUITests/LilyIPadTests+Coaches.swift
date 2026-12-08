import XCTest

/// The Coaches tab on a regular width: the tab among the top bar's, Find's grid, a coach's page in its readable
/// column, and the two sheets that are form sheets there. In its own file to keep the class's main file in its
/// length limit.
extension LilyIPadTests {
    /// Coaches is one of the top bar's tabs. Find lays its cards out as the other lists do, two to a row where the
    /// column holds two, and a coach's page keeps a readable column, the pinned bar's button with it.
    @MainActor
    func testTheCoachesTabOpensOnAGridAndACoachsPageKeepsAReadableColumn() {
        relaunchAsGuest()
        openCoachesTab()
        let lena = app.buttons[CoachIDs.lenaRow]
        let tomasz = app.buttons[CoachIDs.tomaszRow]
        XCTAssertTrue(lena.waitForExistence(timeout: 10) && tomasz.waitForExistence(timeout: 10), app.debugDescription)
        XCTAssertTrue(app.segmentedControls[CoachBookingIDs.segment].buttons["Find"].isSelected, "the root opens on Find")
        waitUntilHittableAndStill(lena)
        let usable = app.scrollViews.firstMatch.frame.maxX - lena.frame.minX
        if usable >= 2 * cardMinWidth + cardSpacing {
            XCTAssertEqual(lena.frame.minY, tomasz.frame.minY, accuracy: 2, "two coaches share a row")
            XCTAssertNotEqual(lena.frame.minX, tomasz.frame.minX, "side by side, not stacked")
        } else {
            XCTAssertLessThanOrEqual(lena.frame.width, cardMaxWidth, "a lone card stops at the grid's maximum")
        }

        tapAfterScrolling(app.buttons[CoachIDs.martaRow])
        XCTAssertTrue(app.navigationBars["Marta Kowalska"].waitForExistence(timeout: 5), "the card opens the coach's page")
        let stats = app.descendants(matching: .any)[CoachIDs.stats]
        XCTAssertTrue(stats.waitForExistence(timeout: 5), app.debugDescription)
        let window = app.windows.firstMatch.frame
        XCTAssertLessThanOrEqual(stats.frame.width, readableWidth, "the page keeps a readable column")
        XCTAssertEqual(stats.frame.midX, window.midX, accuracy: 2, "centred in the window")
        let book = app.buttons[CoachIDs.book]
        XCTAssertTrue(book.waitForExistence(timeout: 5) && book.isHittable, "the pinned bar offers the booking")
        XCTAssertLessThanOrEqual(book.frame.maxX, stats.frame.maxX + 1, "inside the same column")
    }

    /// Find's filter on a regular width is a form sheet, shorter than its form: the submit is the form's last row,
    /// under the weekdays, never a bar over them.
    @MainActor
    func testTheCoachesFilterIsAFormSheetWithItsSubmitUnderTheForm() {
        relaunchAsGuest()
        openCoachesTab()
        XCTAssertTrue(app.buttons[CoachIDs.lenaRow].waitForExistence(timeout: 10))
        app.buttons[CoachIDs.filter].tap()
        XCTAssertTrue(app.navigationBars["Filters"].waitForExistence(timeout: 5))
        let anySport = app.buttons["coach-filter-sport-any"]
        XCTAssertTrue(anySport.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertGreaterThan(anySport.frame.minX, 100, "the sheet is centred, not a page as wide as the window")

        let submit = app.buttons[CoachIDs.filterSubmit]
        scrollUntilHittable(submit, maxSwipes: 4)
        let anyDay = app.buttons["coach-filter-day-any"]
        XCTAssertTrue(anyDay.exists, "the weekdays are on the form")
        XCTAssertGreaterThanOrEqual(submit.frame.minY, anyDay.frame.maxY, "the submit stands under them")
        XCTAssertEqual(submit.label, "Show 6 coaches")
        submit.tap()
        XCTAssertTrue(app.navigationBars["Filters"].waitForNonExistence(timeout: 5), "and closes the sheet")
    }

    /// The request for a session on a regular width is a form sheet at its whole height, so the line under its
    /// button, that the coach approves each request, is on it.
    @MainActor
    func testTheSessionRequestShowsItsApprovalLineOnAFormSheet() {
        tapSignInWithApple()
        openCoachesTab()
        XCTAssertTrue(app.buttons[CoachIDs.lenaRow].waitForExistence(timeout: 10))
        tapAfterScrolling(app.buttons[CoachIDs.danielRow])
        XCTAssertTrue(app.navigationBars["Daniel Okafor"].waitForExistence(timeout: 5))
        app.buttons[CoachIDs.book].tap()
        XCTAssertTrue(app.navigationBars["Pick a time"].waitForExistence(timeout: 5), "Book a session opens the schedule")
        // The coming week: every start in it is far enough ahead, whatever day the test runs on.
        app.buttons[CoachBookingIDs.nextWeek].tap()
        let free = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", CoachBookingIDs.freeSlotPrefix))
            .firstMatch
        XCTAssertTrue(free.waitForExistence(timeout: 10), "the coming week has free starts")
        scrollUntilHittable(free, maxSwipes: 4)
        free.tap()
        let proceed = app.buttons[CoachBookingIDs.proceed]
        assertBecomesEnabled(proceed, "a chosen start can be continued with")
        proceed.tap()

        XCTAssertTrue(app.navigationBars["Request a session"].waitForExistence(timeout: 5), "Continue opens the request")
        let submit = app.buttons[CoachBookingIDs.submit]
        XCTAssertTrue(submit.waitForExistence(timeout: 5))
        XCTAssertLessThan(submit.frame.width, app.windows.firstMatch.frame.width - 200, "a form sheet, not a page")
        let approval = app.staticTexts["Daniel Okafor approves each request before it is booked."]
        XCTAssertTrue(approval.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(approval.isHittable, "the line under the button is on the sheet")
        XCTAssertGreaterThanOrEqual(approval.frame.minY, submit.frame.maxY, "under the button")
    }
}
