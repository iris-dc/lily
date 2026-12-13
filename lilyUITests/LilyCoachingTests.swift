import XCTest

/// The coach's own screens' identifiers, mirrored by hand from `AccessibilityIdentifiers+Coaches.swift`.
enum CoachingIDs {
    static let wizardSubmit = "coach-wizard-submit"
    /// The mock caller's own card on Find, once they are a coach.
    static let ownRow = "coach-row-mock-apple"
    static let name = "coach-name"
    static let headline = "coach-headline"
    static let placeName = "coach-place-name"
    static let offerAdd = "coach-offer-add"
    static let offerName = "coach-offer-name"
    static let offerLength = "coach-offer-length"
    static let offerLengthValue = "coach-offer-length-value"
    static let offerPrice = "coach-offer-price"
    static let offerSave = "coach-offer-save"
    static let offerRowPrefix = "coach-offer-row-"
    static let rules = "coach-rules"
    static let firstRule = "coach-rule-row-0"
    static let requests = "coaching-requests"
    static let noRequests = "coaching-no-requests"
    static let thisWeek = "coaching-this-week"
    static let later = "coaching-later"
    static let schedule = "coaching-schedule"
    static let offers = "coaching-offers"
    static let profile = "coaching-profile"
    static let requestPrefix = "coaching-request-"
    static let approvePrefix = "coaching-approve-"
    static let declinePrefix = "coaching-decline-"
    static let sessionPrefix = "coaching-session-"
    static let openHoursPrefix = "coach-hours-open-"
    static let closedHoursPrefix = "coach-hours-closed-"
    static let dayPrefix = "coach-day-"
    static let dayReset = "coach-day-reset"
    /// The mark of the hours the coach's grid leaves out, ending in the first time it skips.
    static let hoursGapPrefix = "coach-hours-gap-"
    static let weekNext = "coach-week-next"
    /// The mock world's two requests (`MockCoachFixtures`).
    static let piotrRequest = "b00c1e00-0000-4000-8000-000000000021"
    static let saraRequest = "b00c1e00-0000-4000-8000-000000000022"
}

/// The coach's side against the mock world: becoming a coach through the paged flow, and, as the mock coach
/// (`-mock-coach`), answering requests, changing a single day's hours and adding an offer.
final class LilyCoachingTests: LilyUITestCase {
    /// The way into coaching for someone who is no coach: the card that stands first on Find starts the paged
    /// flow. Its first page says how coaching works and asks nothing; then a sport, the name with a headline, an
    /// offer added on its page, a place from its suggestion, the offered hours, and the last look, which draws
    /// the card and the prices a player will find and sends the profile. An account without a name of its own
    /// cannot go on without one, nor under the name every account starts with. Sent, the flow stands on its
    /// end, which says it worked; its button closes the flow on the Coaching pane, which has no request yet, and
    /// Find lists the new coach under their name.
    @MainActor
    func testBecomingACoachLandsOnCoaching() {
        tapSignInWithApple()
        openCoachesTab()
        XCTAssertTrue(app.buttons[CoachIDs.lenaRow].waitForExistence(timeout: 10), "Find lists the coaches")
        XCTAssertTrue(app.descendants(matching: .any)[CoachDoorIDs.card].waitForExistence(timeout: 10),
                      "the way into coaching stands first, as a card")
        tapAfterScrolling(app.buttons[CoachIDs.become], direction: .down)
        assertTheCoachFlowOpensOnItsFirstPage("the card's start opens the flow")
        tapNext()

        let next = app.buttons["create-next"]
        fillSportAndAbout(next: next)
        fillOffersPlaceAndHours(next: next)
        tapNext()
        lookOverWhatPlayersWillSee()
        let submit = app.buttons[CoachingIDs.wizardSubmit]
        assertBecomesEnabled(submit, "a complete profile can be sent")
        submit.tap()

        leaveTheEndForCoaching()
        showCoachPane(.find)
        let own = app.buttons[CoachingIDs.ownRow]
        scrollUntilHittable(own, maxSwipes: 8)
        XCTAssertTrue(own.label.contains("Ada Lovelace"), "Find lists the coach under their name: \(own.label)")
        XCTAssertFalse(app.descendants(matching: .any)[CoachDoorIDs.card].exists, "and offers a coach no way into coaching")
    }

    /// The flow's last three steps that ask something: an offer added on its page, a place from its suggestion,
    /// the offered hours.
    @MainActor
    private func fillOffersPlaceAndHours(next: XCUIElement) {
        waitForWizardStep("What do you offer?")
        XCTAssertFalse(next.isEnabled, "a coach lists at least one offer")
        addOffer(named: "Lesson", price: "40")
        XCTAssertTrue(offerRow(named: "Lesson").waitForExistence(timeout: 5), "the saved offer is listed")
        tapNext()

        waitForWizardStep("Where do you coach?")
        enterPlaceAndPickSuggestion("Mauerpark", into: app.textFields[CoachingIDs.placeName])
        tapNext()

        waitForWizardStep("When do you coach?")
        XCTAssertTrue(app.buttons[CoachingIDs.firstRule].waitForExistence(timeout: 5), "a first rule is offered")
    }

    /// A request is approved on the invitation's sheet and stands with the confirmed sessions; another is
    /// declined after the confirmation and is gone. The heading and the pane's title count each answer down
    /// from four, the two requests, the pack Piotr asks for and the new time Felix proposed, to the pack's
    /// request and that proposal, which the pane cannot answer.
    @MainActor
    func testARequestIsApprovedAndAnotherDeclined() {
        openCoaching()
        let piotr = app.descendants(matching: .any)[CoachingIDs.requestPrefix + CoachingIDs.piotrRequest]
        XCTAssertTrue(piotr.waitForExistence(timeout: 10), "Piotr's request waits")
        XCTAssertTrue(labelled("Second session, still the serve").exists || piotr.label.contains("serve"),
                      "the card carries the note")
        let count = app.staticTexts[CoachingPaneIDs.requestsCount]
        XCTAssertTrue(waitUntil(count, holds: "label == %@", "4"),
                      "the heading counts what waits: two requests, a pack asked for and a new time: \(count.label)")
        assertCoachPane(.coaching, counts: 4, "and so does the pane's title")

        let approve = app.buttons[CoachingIDs.approvePrefix + CoachingIDs.piotrRequest]
        scrollUntilHittable(approve, maxSwipes: 4)
        approve.tap()
        approveOnTheInvitation()
        XCTAssertTrue(piotr.waitForNonExistence(timeout: 10), "an approved request is no longer one to answer")
        XCTAssertTrue(waitUntil(count, holds: "label == %@", "3"), "and the count follows")
        assertCoachPane(.coaching, counts: 3, "in the pane's title too")
        let confirmed = app.descendants(matching: .any)[CoachingIDs.sessionPrefix + CoachingIDs.piotrRequest]
        scrollUntilHittable(confirmed, maxSwipes: 6)
        XCTAssertTrue(confirmed.exists, "it stands with the confirmed sessions")

        let sara = app.descendants(matching: .any)[CoachingIDs.requestPrefix + CoachingIDs.saraRequest]
        let decline = app.buttons[CoachingIDs.declinePrefix + CoachingIDs.saraRequest]
        scrollUntilHittable(decline, direction: .down, maxSwipes: 6)
        decline.tap()
        confirm("Keep request")
        XCTAssertTrue(sara.waitForExistence(timeout: 5), "kept: the request stays")
        decline.tap()
        confirm("Decline")
        XCTAssertTrue(sara.waitForNonExistence(timeout: 10), "a declined request is gone")
        XCTAssertTrue(waitUntil(count, holds: "label == %@", "2"), "which leaves two things to answer")
        assertCoachPane(.coaching, counts: 2, "as the pane's title says")
        XCTAssertTrue(app.descendants(matching: .any)[CoachingPackIDs.requestPrefix + CoachingPackIDs.piotrRequest].exists,
                      "the pack Piotr asks for, which has answers of its own")
        XCTAssertTrue(app.buttons[CoachingPaneIDs.proposalPrefix + CoachingPaneIDs.felixSession].exists,
                      "and the new time Felix proposed, which is answered on his session's page")
        XCTAssertFalse(app.staticTexts[CoachingIDs.noRequests].exists, "so the pane does not say that nothing waits")
    }

    /// On the schedule a tap closes an open half hour of one date, which marks the day; resetting the day brings
    /// the general hours back.
    @MainActor
    func testAHalfHourIsClosedAndTheDayReset() {
        openCoaching()
        tapAfterScrolling(app.buttons[CoachingIDs.schedule])
        XCTAssertTrue(app.navigationBars["Schedule"].waitForExistence(timeout: 5), "the chip opens the schedule")
        XCTAssertTrue(app.descendants(matching: .any)[CoachingIDs.rules].waitForExistence(timeout: 5),
                      "general availability stands on top")
        // The coming week: every half hour in it is ahead, whatever day and hour the test runs at.
        tapAfterScrolling(app.buttons[CoachingIDs.weekNext])

        let open = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", CoachingIDs.openHoursPrefix)).firstMatch
        XCTAssertTrue(open.waitForExistence(timeout: 10), "the week shows the open half hours")
        // To the middle by its frame: the rows scroll under the pinned week header and the bar, where a cell
        // still counts as hittable and a tap lands on what covers it.
        dragToMiddle(open)
        let cell = open.identifier.replacingOccurrences(of: CoachingIDs.openHoursPrefix, with: "")
        let column = String(cell.prefix(1))
        open.tap()
        let closed = app.buttons[CoachingIDs.closedHoursPrefix + cell]
        XCTAssertTrue(closed.waitForExistence(timeout: 10), "the tapped half hour is closed on that date")

        let day = app.buttons[CoachingIDs.dayPrefix + column]
        XCTAssertTrue(day.waitForExistence(timeout: 5), "the changed day's date offers its menu")
        XCTAssertTrue(day.label.contains("Changed day"), "and says the day is changed: \(day.label)")
        day.tap()
        let reset = app.buttons[CoachingIDs.dayReset]
        XCTAssertTrue(reset.waitForExistence(timeout: 5), "the menu offers the reset")
        reset.tap()
        XCTAssertTrue(app.buttons[CoachingIDs.openHoursPrefix + cell].waitForExistence(timeout: 10),
                      "reset, the day has its general hours again")
    }

    /// The grid draws the hours that hold something; the hours it leaves out are one mark, which draws them as
    /// rows to open when it is tapped. The rows stand in the device's zone, so the walk names no time: it takes
    /// the first mark and reads the time its identifier carries.
    @MainActor
    func testAGapOnTheGridDrawsItsHoursToOpen() {
        openCoaching()
        tapAfterScrolling(app.buttons[CoachingIDs.schedule])
        XCTAssertTrue(app.navigationBars["Schedule"].waitForExistence(timeout: 5), "the chip opens the schedule")
        tapAfterScrolling(app.buttons[CoachingIDs.weekNext])
        let gaps = NSPredicate(format: "identifier BEGINSWITH %@", CoachingIDs.hoursGapPrefix)
        let firstGap = app.buttons.matching(gaps).firstMatch
        dragUpUntilExists(firstGap, maxDrags: 8)
        // Held by its own identifier from here: once its hours are drawn, the first mark is another one.
        let gapID = firstGap.identifier
        let gap = app.buttons[gapID]
        let time = gapID.replacingOccurrences(of: CoachingIDs.hoursGapPrefix, with: "")
        XCTAssertFalse(hoursCell(CoachingIDs.closedHoursPrefix, at: time).exists, "an hour nobody has is no row")
        dragToMiddle(gap)
        XCTAssertTrue(gap.label.hasPrefix("Show "), "the mark offers the hours it stands for: \(gap.label)")
        gap.tap()

        let drawn = hoursCell(CoachingIDs.closedHoursPrefix, at: time)
        XCTAssertTrue(drawn.waitForExistence(timeout: 5), "the mark's first hour is drawn as a row")
        XCTAssertTrue(gap.waitForNonExistence(timeout: 5), "in the mark's place")
        let cell = drawn.identifier.replacingOccurrences(of: CoachingIDs.closedHoursPrefix, with: "")
        let closed = app.buttons[CoachingIDs.closedHoursPrefix + cell]
        dragToMiddle(closed)
        closed.tap()
        XCTAssertTrue(app.buttons[CoachingIDs.openHoursPrefix + cell].waitForExistence(timeout: 10),
                      "and a tap opens it on its date")
    }

    /// The Offers page lists the coach's offers; one added there is saved and listed.
    @MainActor
    func testAnOfferIsAdded() {
        openCoaching()
        tapAfterScrolling(app.buttons[CoachingIDs.offers])
        XCTAssertTrue(app.navigationBars["Offers"].waitForExistence(timeout: 5), "the chip opens the offers")
        XCTAssertTrue(offerRow(named: "Lesson").waitForExistence(timeout: 5), "the coach's offer is listed")

        addOffer(named: "Doubles clinic", price: "25")
        XCTAssertTrue(app.navigationBars["Offers"].waitForExistence(timeout: 10), "a saved offer returns to the list")
        XCTAssertTrue(offerRow(named: "Doubles clinic").waitForExistence(timeout: 10), "the new offer is listed")
    }

    /// Signs in as the mock coach and shows the Coaching pane. The pane's title carries the number of things
    /// that wait for the coach's answer once they are read ("Coaching · 4"), so the segment is found by the pane.
    @MainActor
    func openCoaching() {
        relaunch(appending: "-mock-coach")
        tapSignInWithApple()
        openCoachesTab()
        showCoachPane(.coaching)
        XCTAssertTrue(app.descendants(matching: .any)[CoachingIDs.requests].waitForExistence(timeout: 10),
                      "the pane opens on what is to answer")
    }

    /// Opens the editor of a new offer from the list on screen, fills it and saves it.
    @MainActor
    private func addOffer(named name: String, price: String) {
        tapAfterScrolling(app.buttons[CoachingIDs.offerAdd])
        XCTAssertTrue(app.navigationBars["New offer"].waitForExistence(timeout: 5), "Add offer opens the editor")
        let save = app.buttons[CoachingIDs.offerSave]
        XCTAssertFalse(save.isEnabled, "an offer without a name cannot be saved")
        enter(name, into: app.textFields[CoachingIDs.offerName])
        XCTAssertTrue(app.sliders[CoachingIDs.offerLength].exists, "the length is a slider")
        enter(price, into: app.textFields[CoachingIDs.offerPrice])
        assertBecomesEnabled(save, "a named offer can be saved")
        save.tap()
    }

    /// The first cell in one state at a time of day, spelled as identifiers end, whichever day's column it stands in.
    @MainActor
    private func hoursCell(_ prefix: String, at time: String) -> XCUIElement {
        let cells = NSPredicate(format: "identifier BEGINSWITH %@ AND identifier ENDSWITH %@", prefix, "-" + time)
        return app.buttons.matching(cells).firstMatch
    }

    @MainActor
    private func offerRow(named name: String) -> XCUIElement {
        let rows = NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", CoachingIDs.offerRowPrefix, name)
        return app.buttons.matching(rows).firstMatch
    }
}
