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
    /// The tab opens on the coach cards for a guest too, each card saying who and what. The way into coaching
    /// oneself stands first, as a card over the search field, and nowhere else while it does.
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
        XCTAssertTrue(coachPane(.find).isSelected, "the root opens on Find")
        XCTAssertEqual(coachPane(.mySessions).label, "My sessions", "and offers a guest My sessions too, counting nothing")
        XCTAssertFalse(coachPane(.coaching).exists, "nobody who is no coach is offered Coaching")
        let card = app.descendants(matching: .any)[CoachDoorIDs.card]
        XCTAssertTrue(card.waitForExistence(timeout: 5), "the way into coaching stands first, as a card")
        XCTAssertTrue(card.staticTexts["Are you a coach?"].exists, "which asks who it is for")
        XCTAssertLessThan(card.frame.minY, app.textFields[CoachIDs.search].frame.minY, "over the search field")

        // The cards are lazy: one below the fold is in the tree only once a scroll reached it.
        let daniel = app.buttons[CoachIDs.danielRow]
        scrollUntilHittable(daniel, maxSwipes: 8)
        XCTAssertTrue(daniel.label.contains("New"), "an unreviewed coach reads as new: \(daniel.label)")
        let doors = app.buttons.matching(identifier: CoachIDs.become)
        XCTAssertEqual(doors.count, 1, "while the card stands no row repeats the door under the list")
    }

    /// "Not now" puts the card away: the quiet row under the last coach is the way into coaching from then on. A
    /// guest who takes it is asked to sign in first.
    @MainActor
    func testNotNowPutsTheCardAwayForTheRowUnderTheList() {
        relaunchAsGuest()
        openCoachesTab()
        XCTAssertTrue(app.buttons[CoachIDs.lenaRow].waitForExistence(timeout: 10), "Find lists the coaches")
        let card = app.descendants(matching: .any)[CoachDoorIDs.card]
        XCTAssertTrue(card.waitForExistence(timeout: 5), "the way into coaching stands first, as a card")

        app.buttons[CoachDoorIDs.notNow].tap()
        XCTAssertTrue(card.waitForNonExistence(timeout: 5), "Not now puts the card away")
        let row = app.buttons[CoachIDs.become]
        scrollUntilHittable(row, maxSwipes: 8)
        XCTAssertTrue(row.label.contains("Coach on iskra"), "the quiet row under the list is the door now: \(row.label)")
        XCTAssertEqual(app.buttons.matching(identifier: CoachIDs.become).count, 1, "the only one")

        row.tap()
        XCTAssertTrue(app.buttons["Continue with Apple"].waitForExistence(timeout: 5), "a guest signs in before coaching")
        XCTAssertFalse(app.navigationBars[CoachDoorIDs.introTitle].exists, "the flow does not open for a guest")
    }

    /// A guest who takes the door signs in and goes straight on into the flow, without finding the door again.
    /// Cancelled on its first page, where nothing was typed, the flow closes without a question.
    @MainActor
    func testAGuestWhoSignsInAtTheDoorGoesStraightOnIntoTheFlow() {
        relaunchAsGuest()
        openCoachesTab()
        let start = app.buttons[CoachIDs.become]
        XCTAssertTrue(start.waitForExistence(timeout: 10), "the card offers a guest the way into coaching")
        start.tap()
        let apple = app.buttons["Continue with Apple"]
        XCTAssertTrue(apple.waitForExistence(timeout: 5), "a guest signs in before coaching")
        XCTAssertFalse(app.navigationBars[CoachDoorIDs.introTitle].exists, "the flow does not open for a guest")
        apple.tap()

        assertTheCoachFlowOpensOnItsFirstPage("the sign-in landed, and the flow opens by itself")
        cancelTheCoachFlowOnItsFirstPage()
        XCTAssertTrue(app.navigationBars["Coaches"].waitForExistence(timeout: 5), "back on the Coaches root")
        XCTAssertTrue(app.buttons[CoachIDs.become].waitForExistence(timeout: 5), "where the door still stands")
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
        XCTAssertTrue(app.buttons["active-filter-open"].label.contains("Tennis"), "and a section names what narrows it")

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

        // Marta works at a venue: the map that hands it to Maps stands under the prices.
        let map = app.buttons[CoachVenueIDs.coachMap]
        dragUpUntilExists(map)
        XCTAssertTrue(map.exists, "a coach with a venue shows the map that leads to Maps")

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
    func openMartasPage() {
        openCoachesTab()
        XCTAssertTrue(app.buttons[CoachIDs.lenaRow].waitForExistence(timeout: 10), "Find lists the coaches")
        // The cards are lazy: hers is in the tree only once a scroll reached it.
        tapAfterScrolling(app.buttons[CoachIDs.martaRow])
        XCTAssertTrue(app.navigationBars["Marta Kowalska"].waitForExistence(timeout: 5), "the card opens the coach's page")
    }
}
