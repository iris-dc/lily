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
    /// The mock world's two requests and its confirmed session (`MockCoachFixtures`).
    static let piotrRequest = "b00c1e00-0000-4000-8000-000000000021"
    static let saraRequest = "b00c1e00-0000-4000-8000-000000000022"
}

/// The coach's side against the mock world: becoming a coach through the paged flow, and, as the mock coach
/// (`-mock-coach`), answering requests, changing a single day's hours and adding an offer.
final class LilyCoachingTests: LilyUITestCase {
    /// The way into coaching for someone who is no coach: the paged flow from the card under Find's list, a sport,
    /// the name with a headline, an offer added on its page, a place from its suggestion and the offered hours.
    /// An account without a name of its own cannot go on without one, nor under the name every account starts
    /// with. Sent, the flow closes on the Coaching pane, which has no request yet, and Find lists the new coach
    /// under their name.
    @MainActor
    func testBecomingACoachLandsOnCoaching() {
        tapSignInWithApple()
        openCoachesTab()
        XCTAssertTrue(app.buttons[CoachIDs.lenaRow].waitForExistence(timeout: 10), "Find lists the coaches")
        tapAfterScrolling(app.buttons[CoachIDs.become])

        waitForWizardStep("What do you coach?")
        let next = app.buttons["create-next"]
        XCTAssertFalse(next.isEnabled, "no sport, no way on")
        app.buttons["interest-tennis"].tap()
        tapNext()

        waitForWizardStep("About you")
        let name = app.textFields[CoachingIDs.name]
        XCTAssertTrue(waitForKeyboardFocus(name), "an account without a name starts in the name field")
        enter("Club coach, beginners welcome", into: app.textFields[CoachingIDs.headline])
        XCTAssertFalse(next.isEnabled, "no name, no way on")
        XCTAssertTrue(labelled("Enter your name").waitForExistence(timeout: 5), "the step says what it waits for")
        enter("Player", into: name)
        XCTAssertTrue(labelled("Choose a name other players will see").waitForExistence(timeout: 5),
                      "the name every account starts with is nobody's own")
        XCTAssertFalse(next.isEnabled, "and no way on either")
        replaceText(in: name, with: "Ada Lovelace")
        tapNext()

        fillOffersPlaceAndHours(next: next)
        let submit = app.buttons[CoachingIDs.wizardSubmit]
        assertBecomesEnabled(submit, "a complete profile can be sent")
        submit.tap()

        let segment = app.segmentedControls[CoachBookingIDs.segment]
        XCTAssertTrue(segment.waitForExistence(timeout: 10), "the flow closes on the tab's root")
        XCTAssertTrue(waitUntil(segment.buttons["Coaching"], holds: "isSelected == true"), "with Coaching showing")
        XCTAssertTrue(app.descendants(matching: .any)[CoachingIDs.noRequests].waitForExistence(timeout: 10),
                      "a new coach has no request yet")
        XCTAssertTrue(app.buttons[CoachingIDs.schedule].exists, "and the way to the schedule")
        segment.buttons["Find"].tap()
        let own = app.buttons[CoachingIDs.ownRow]
        scrollUntilHittable(own, maxSwipes: 8)
        XCTAssertTrue(own.label.contains("Ada Lovelace"), "Find lists the coach under their name: \(own.label)")
    }

    /// The flow's last three steps: an offer added on its page, a place from its suggestion, the offered hours.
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

    /// A request is approved and stands with the confirmed sessions; another is declined after the confirmation
    /// and is gone.
    @MainActor
    func testARequestIsApprovedAndAnotherDeclined() {
        openCoaching()
        let piotr = app.descendants(matching: .any)[CoachingIDs.requestPrefix + CoachingIDs.piotrRequest]
        XCTAssertTrue(piotr.waitForExistence(timeout: 10), "Piotr's request waits")
        XCTAssertTrue(labelled("Second session, still the serve").exists || piotr.label.contains("serve"),
                      "the card carries the note")
        XCTAssertTrue(app.staticTexts["Requests (2)"].exists, "the section counts the requests")

        let approve = app.buttons[CoachingIDs.approvePrefix + CoachingIDs.piotrRequest]
        scrollUntilHittable(approve, maxSwipes: 4)
        approve.tap()
        XCTAssertTrue(piotr.waitForNonExistence(timeout: 10), "an approved request is no longer one to answer")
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
        XCTAssertTrue(app.descendants(matching: .any)[CoachingIDs.noRequests].waitForExistence(timeout: 5),
                      "and nothing waits any more")
    }

    /// On the schedule a tap closes an open half hour of one date, which marks the day; resetting the day brings
    /// the general hours back.
    @MainActor
    func testAHalfHourIsClosedAndTheDayReset() {
        openCoaching()
        tapAfterScrolling(app.buttons[CoachingIDs.schedule])
        XCTAssertTrue(app.navigationBars["Schedule"].waitForExistence(timeout: 5), "the row opens the schedule")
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
        XCTAssertTrue(app.navigationBars["Schedule"].waitForExistence(timeout: 5), "the row opens the schedule")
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
        XCTAssertTrue(app.navigationBars["Offers"].waitForExistence(timeout: 5), "the row opens the offers")
        XCTAssertTrue(offerRow(named: "Lesson").waitForExistence(timeout: 5), "the coach's offer is listed")

        addOffer(named: "Doubles clinic", price: "25")
        XCTAssertTrue(app.navigationBars["Offers"].waitForExistence(timeout: 10), "a saved offer returns to the list")
        XCTAssertTrue(offerRow(named: "Doubles clinic").waitForExistence(timeout: 10), "the new offer is listed")
    }

    /// Signs in as the mock coach and shows the Coaching pane.
    @MainActor
    private func openCoaching() {
        relaunch(appending: "-mock-coach")
        tapSignInWithApple()
        openCoachesTab()
        let segment = app.segmentedControls[CoachBookingIDs.segment]
        XCTAssertTrue(segment.waitForExistence(timeout: 10), "the root offers its panes")
        let coaching = segment.buttons["Coaching"]
        XCTAssertTrue(coaching.waitForExistence(timeout: 10), "a coach is offered Coaching")
        coaching.tap()
        XCTAssertTrue(app.descendants(matching: .any)[CoachingIDs.requests].waitForExistence(timeout: 10),
                      "the pane opens on the requests")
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
