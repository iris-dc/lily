import XCTest

/// What stands for a venue where a coach names none, and the venue's field on the coach's own screens, mirrored
/// by hand from `AccessibilityIdentifiers+CoachContact.swift` and `+Coaches.swift`.
enum CoachVenueIDs {
    static let venueField = "coach-venue-name"
    static let pagePlaceAgreed = "coach-page-place-agreed"
    static let sessionPlaceToAgree = "session-page-place-to-agree"
    static let coachMap = "coach-map"
    /// A road distance as the app words it: digits, then the unit of the simulator's region (the app keeps the
    /// device's units whatever its language), with or without a space between.
    static let distancePattern = #"\d\s?(km|m|mi|ft|yd)\b"#
}

/// A coach without a venue against the mock world: Jonas, who is found by the area he works in and agrees a
/// place with each client. A test in an extension is discovered only when `@objc`.
extension LilyCoachBookingTests {
    /// Find lists Jonas with a distance like any coach. His page says that the place is to be agreed and how
    /// far he is, with no map and nothing that leads to Maps. A session is asked of him as of anyone: the request
    /// and the page it turns into say what stands for the place, and the request's own page offers the
    /// conversation and the calendar under the line that the place is to be agreed, and no way there.
    @objc @MainActor
    func testACoachWithoutAVenueIsFoundWithADistanceBookedAndOffersNoWayThere() {
        tapSignInWithApple()
        openCoachesTab()
        XCTAssertTrue(app.buttons[CoachIDs.lenaRow].waitForExistence(timeout: 10), "Find lists the coaches")
        let jonas = app.buttons[CoachIDs.jonasRow]
        scrollUntilHittable(jonas, maxSwipes: 8)
        XCTAssertTrue(jonas.label.contains("Jonas Weber"), "Find lists him like any coach: \(jonas.label)")
        XCTAssertNotNil(jonas.label.range(of: CoachVenueIDs.distancePattern, options: .regularExpression),
                        "with how far his area is, a number and its unit: \(jonas.label)")
        jonas.tap()
        XCTAssertTrue(app.navigationBars["Jonas Weber"].waitForExistence(timeout: 5), "the card opens the coach's page")
        assertTheCoachsPageSaysThePlaceIsAgreedAndOffersNoMap()

        requestASessionOfTheCoachOnThePage(named: "Jonas Weber")

        XCTAssertTrue(coachPanes.waitForExistence(timeout: 10), "Done lands on the tab's root")
        let request = session(with: "Jonas Weber", in: CoachBookingIDs.waiting)
        XCTAssertTrue(request.waitForExistence(timeout: 10), "the request waits for the coach's approval")
        XCTAssertTrue(request.label.contains("Place to be agreed"), "its card says what stands for the place: \(request.label)")
        scrollUntilHittable(request, maxSwipes: 4)
        request.tap()
        assertTheSessionsPageSaysThePlaceIsToBeAgreedAndOffersNoWayThere()
    }

    /// "Where" on the page of a coach without a venue: roughly where he works over the one line, the distance,
    /// and neither a map nor Maps.
    @MainActor
    private func assertTheCoachsPageSaysThePlaceIsAgreedAndOffersNoMap() {
        let agreed = app.descendants(matching: .any)[CoachVenueIDs.pagePlaceAgreed]
        _ = agreed.waitForExistence(timeout: 10)
        scrollUntilHittable(agreed, "the page never showed what stands for the place", maxSwipes: 6)
        XCTAssertTrue(agreed.label.contains("Place to be agreed"), "how the place is settled: \(agreed.label)")
        XCTAssertTrue(waitUntil(agreed, holds: "label CONTAINS %@", "Around Berlin"),
                      "and roughly where, once the device has named his area: \(agreed.label)")
        XCTAssertTrue(labelled("from you").exists, "and how far the coach is, as the list shows it")
        XCTAssertFalse(app.buttons[CoachVenueIDs.coachMap].exists, "no pin stands for a venue that is none")
        XCTAssertFalse(app.buttons["Open in Maps"].exists, "and nothing leads to Maps")
    }

    /// From the coach's page: a free start of the coming week, the request's sheet, which says what stands for
    /// the place, and the page it turns into, which says the same of the session, closed by Done.
    @MainActor
    private func requestASessionOfTheCoachOnThePage(named coach: String) {
        let book = app.buttons[CoachIDs.book]
        XCTAssertTrue(book.waitForExistence(timeout: 5), "the page offers the booking")
        book.tap()
        XCTAssertTrue(app.navigationBars["Pick a time"].waitForExistence(timeout: 5), "Book a session opens the schedule")
        let proceed = app.buttons[CoachBookingIDs.proceed]
        XCTAssertTrue(proceed.waitForExistence(timeout: 5))
        chooseAFreeStartOfTheComingWeek(continuingWith: proceed)
        XCTAssertTrue(app.navigationBars["Request a session"].waitForExistence(timeout: 5), "Continue opens the request")
        XCTAssertTrue(labelled("Place to be agreed").waitForExistence(timeout: 5),
                      "the request says how the place is settled")
        app.buttons[CoachBookingIDs.submit].tap()
        passRequestSent(with: coach) { [self] in
            XCTAssertTrue(labelled("Place to be agreed").waitForExistence(timeout: 5), "the session's card says so too")
        }
    }

    /// The page of a session without a venue: the line in the place of "Where", over the conversation and the
    /// calendar, with neither a map nor the way there.
    @MainActor
    private func assertTheSessionsPageSaysThePlaceIsToBeAgreedAndOffersNoWayThere() {
        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 5), "the card opens the session's own page")
        let toAgree = app.descendants(matching: .any)[CoachVenueIDs.sessionPlaceToAgree]
        XCTAssertTrue(toAgree.waitForExistence(timeout: 5), "the page says that the place is to be agreed")
        XCTAssertTrue(toAgree.label.contains("Place to be agreed"), "in those words: \(toAgree.label)")
        let message = app.buttons[SessionPageIDs.message]
        XCTAssertTrue(message.waitForExistence(timeout: 5), "beside the way to the conversation")
        XCTAssertLessThan(toAgree.frame.minY, message.frame.minY, "right over it")
        XCTAssertEqual(toAgree.frame.minX, message.frame.minX, accuracy: 2, "and on the edge the page's blocks share")
        XCTAssertTrue(app.buttons[SessionPageIDs.calendar].exists, "the calendar stays: the time is settled")
        XCTAssertFalse(app.buttons[SessionPageIDs.directions].exists, "no way there is offered")
        XCTAssertFalse(app.buttons[SessionPageIDs.map].exists, "and no map stands for a place")
    }
}
