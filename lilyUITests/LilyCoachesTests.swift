import XCTest

/// The coaches screens' identifiers and the mock world's coaches, mirrored by hand from
/// `AccessibilityIdentifiers+Coaches.swift` and `MockCoachFixtures` (the test target cannot import the app).
enum CoachIDs {
    static let search = "coaches-search"
    static let filter = "coaches-filter"
    static let become = "coach-become"
    static let filterSubmit = "coach-filter-submit"
    static let stats = "coach-stats"
    static let prices = "coach-prices"
    static let reviewsSeeAll = "coach-reviews-see-all"
    static let chat = "coach-action-chat"
    static let book = "coach-action-book"
    /// The nearest coach to the mock position, so the first card of the list.
    static let lenaRow = "coach-row-mock-coach-lena"
    static let martaRow = "coach-row-mock-coach-marta"
    /// The second nearest, so the second card.
    static let tomaszRow = "coach-row-mock-coach-tomasz"
    static let jonasRow = "coach-row-mock-coach-jonas"
    static let danielRow = "coach-row-mock-coach-daniel"
    static let martaFirstReview = "coach-review-mock-coach-marta-review-001"
}

/// The Coaches tab against the mock world: Find with its search and filter, a coach's page with its prices and
/// reviews, and what the pinned bar does for a guest and for a signed-in caller.
final class LilyCoachesTests: LilyUITestCase {
    /// The tab opens on the coach cards for a guest too, each card saying who and what; under the last one stands
    /// the way into coaching oneself.
    @MainActor
    func testTheCoachesTabOpensWithCoachesAndTheWayIntoCoaching() {
        relaunchAsGuest()
        openCoachesTab()

        let lena = app.buttons[CoachIDs.lenaRow]
        XCTAssertTrue(lena.waitForExistence(timeout: 10), "Find lists the mock world's coaches, the nearest first")
        XCTAssertTrue(lena.label.contains("Lena Fischer"), "the card names the coach: \(lena.label)")
        XCTAssertTrue(lena.label.contains("Swimming"), "the card names the sport: \(lena.label)")
        XCTAssertTrue(lena.label.contains("9 reviews"), "the card counts the reviews: \(lena.label)")
        XCTAssertEqual(lena.label.components(separatedBy: "Rating").count, 2, "and says the rating once: \(lena.label)")
        XCTAssertTrue(lena.label.contains("Next free"), "the card says when the coach is free: \(lena.label)")
        let segment = app.segmentedControls["coaches-segment"]
        XCTAssertTrue(segment.buttons["Find"].isSelected, "the root opens on Find")
        XCTAssertTrue(segment.buttons["My sessions"].exists, "and offers a guest My sessions too")

        // The cards are lazy: one below the fold is in the tree only once a scroll reached it.
        let daniel = app.buttons[CoachIDs.danielRow]
        scrollUntilHittable(daniel, maxSwipes: 8)
        XCTAssertTrue(daniel.label.contains("New"), "an unreviewed coach reads as new: \(daniel.label)")
        let become = app.buttons[CoachIDs.become]
        scrollUntilHittable(become, maxSwipes: 8)
        XCTAssertFalse(segment.buttons["Coaching"].exists, "nobody who is no coach is offered Coaching")
        become.tap()
        XCTAssertTrue(app.buttons["Continue with Apple"].waitForExistence(timeout: 5), "a guest signs in before coaching")
        XCTAssertFalse(app.navigationBars["What do you coach?"].exists, "the flow does not open for a guest")
    }

    /// The search narrows the loaded list on the device; a search nobody answers offers the way back.
    @MainActor
    func testSearchNarrowsTheListAndOffersTheWayBack() {
        relaunchAsGuest()
        openCoachesTab()
        let lena = app.buttons[CoachIDs.lenaRow]
        XCTAssertTrue(lena.waitForExistence(timeout: 10))

        let search = app.textFields[CoachIDs.search]
        enter("goalkeeper", into: search)
        XCTAssertTrue(lena.waitForNonExistence(timeout: 5), "a coach the search does not name leaves the list")
        XCTAssertTrue(app.buttons[CoachIDs.jonasRow].waitForExistence(timeout: 5), "the headline answers the search")

        replaceText(in: search, with: "nobody by that name")
        let showAll = app.buttons["Show all coaches"]
        XCTAssertTrue(showAll.waitForExistence(timeout: 5), "a search nobody answers offers the way out")
        XCTAssertTrue(app.staticTexts["No coach matches"].exists)
        showAll.tap()
        XCTAssertTrue(lena.waitForExistence(timeout: 5), "lifting the search brings every coach back")
    }

    /// The filter's sport narrows the list, its submit says how many coaches match, and Reset lifts it.
    @MainActor
    func testTheFilterNarrowsTheListAndResetLiftsIt() {
        relaunchAsGuest()
        openCoachesTab()
        let lena = app.buttons[CoachIDs.lenaRow]
        XCTAssertTrue(lena.waitForExistence(timeout: 10))

        let filter = app.buttons[CoachIDs.filter]
        XCTAssertEqual(filter.value as? String, "Off", "nothing narrows the list at first")
        filter.tap()
        XCTAssertTrue(app.navigationBars["Filters"].waitForExistence(timeout: 5))
        let submit = app.buttons[CoachIDs.filterSubmit]
        XCTAssertTrue(waitUntil(submit, holds: "label == %@", "Show 6 coaches"), "the submit counts the coaches: \(submit.label)")

        app.buttons["filter-type-tennis"].tap()
        XCTAssertTrue(waitUntil(submit, holds: "label == %@", "Show 1 coach"), "one coach teaches tennis: \(submit.label)")
        submit.tap()

        XCTAssertTrue(lena.waitForNonExistence(timeout: 5), "the swimming coach is filtered out")
        XCTAssertTrue(app.buttons[CoachIDs.martaRow].waitForExistence(timeout: 5), "the tennis coach stays")
        XCTAssertEqual(filter.value as? String, "On", "the button says the list is narrowed")
        XCTAssertTrue(app.staticTexts["filter-line-text"].label.contains("Tennis"), "and a line names what narrows it")

        filter.tap()
        // The line under the sheet has a Reset of its own; this is the sheet's.
        let reset = app.navigationBars["Filters"].buttons["Reset"]
        XCTAssertTrue(reset.waitForExistence(timeout: 5), "an active filter offers Reset")
        reset.tap()
        XCTAssertTrue(waitUntil(submit, holds: "label == %@", "Show 6 coaches"), "Reset brings every coach back: \(submit.label)")
        submit.tap()
        XCTAssertTrue(lena.waitForExistence(timeout: 5), "every coach is listed again")
    }

    /// A coach's page shows the numbers, one price per offer and the newest reviews, and leads on to all of them.
    @MainActor
    func testACoachsPageShowsPricesAndReviews() {
        relaunchAsGuest()
        openMartasPage()
        XCTAssertTrue(app.descendants(matching: .any)[CoachIDs.stats].waitForExistence(timeout: 5), "the stats row")
        XCTAssertFalse(app.tabBars.buttons["Coaches"].isHittable, "the page hides the tab bar")

        let prices = app.descendants(matching: .any)[CoachIDs.prices]
        dragUpUntilExists(prices)
        dragToMiddle(prices)
        for offer in ["Private lesson", "Extended session", "Junior lesson"] {
            XCTAssertTrue(labelled(offer).exists, "the prices list \(offer)")
        }
        XCTAssertTrue(app.staticTexts["Paid on the spot"].exists, "the prices say how they are paid")

        let seeAll = app.buttons[CoachIDs.reviewsSeeAll]
        dragUpUntilExists(seeAll, maxDrags: 8)
        scrollUntilHittable(seeAll, maxSwipes: 4)
        XCTAssertTrue(labelled("Fixed my serve toss in one session.").exists, "the newest review is on the page")
        XCTAssertTrue(labelled("Clear explanations").exists, "a review shows its tags")
        seeAll.tap()

        XCTAssertTrue(app.navigationBars["Reviews"].waitForExistence(timeout: 5), "See all pushes the list of reviews")
        XCTAssertTrue(app.descendants(matching: .any)[CoachIDs.martaFirstReview].waitForExistence(timeout: 5))
    }

    /// A guest sees both actions; either one asks them to sign in first.
    @MainActor
    func testAGuestsBookASessionAsksToSignIn() {
        relaunchAsGuest()
        openMartasPage()

        let book = app.buttons[CoachIDs.book]
        XCTAssertTrue(book.waitForExistence(timeout: 5), "a guest is offered the booking")
        XCTAssertTrue(app.buttons[CoachIDs.chat].exists, "and the chat circle")
        book.tap()

        XCTAssertTrue(app.buttons["Continue with Apple"].waitForExistence(timeout: 5), "the sign-in sheet opens")
        XCTAssertFalse(app.navigationBars["Pick a time"].exists, "nothing is pushed for a guest")
    }

    /// Signed in, "Book a session" leads on and the chat circle opens the conversation with the coach in place.
    @MainActor
    func testASignedInCallerReachesTheBookingAndTheCoachsChat() {
        tapSignInWithApple()
        openMartasPage()

        let book = app.buttons[CoachIDs.book]
        XCTAssertTrue(book.waitForExistence(timeout: 5))
        book.tap()
        XCTAssertTrue(app.navigationBars["Pick a time"].waitForExistence(timeout: 5), "the schedule is pushed")
        app.navigationBars.buttons.firstMatch.tap()

        let chat = app.buttons[CoachIDs.chat]
        XCTAssertTrue(chat.waitForExistence(timeout: 5))
        waitUntilHittableAndStill(chat)
        chat.tap()
        XCTAssertTrue(app.descendants(matching: .any)["chat-composer"].waitForExistence(timeout: 10),
                      "the chat circle opens the conversation with the coach")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(book.waitForExistence(timeout: 5), "Back returns to the coach's page")
    }

    /// Opens the Coaches tab and Marta's page from her card.
    @MainActor
    private func openMartasPage() {
        openCoachesTab()
        XCTAssertTrue(app.buttons[CoachIDs.lenaRow].waitForExistence(timeout: 10), "Find lists the coaches")
        // The cards are lazy: hers is in the tree only once a scroll reached it.
        tapAfterScrolling(app.buttons[CoachIDs.martaRow])
        XCTAssertTrue(app.navigationBars["Marta Kowalska"].waitForExistence(timeout: 5), "the card opens the coach's page")
    }
}
