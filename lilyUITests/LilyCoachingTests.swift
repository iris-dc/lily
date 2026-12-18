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

/// The Coaching pane as the mock coach (`-mock-coach`): what is to answer and how a request is answered, the
/// invitation that approves one, the pane's order and its cards, a session's page with a new time and its notes,
/// the recent sessions, and the cards a session or a pack leaves in a conversation and the inbox. What a coach
/// sets up is walked in `LilyCoachSetupTests`: two classes, so that each fits a CI shard (`UI_SHARDS` in
/// `scripts/ci.sh`).
final class LilyCoachingTests: LilyUITestCase {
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
}
