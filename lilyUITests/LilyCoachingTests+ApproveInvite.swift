import XCTest

/// Approving a request as the mock coach: the invitation that goes with the approval, from the Coaching pane and
/// from a session's page. The mock coach keeps a usual text (`MockCoachFixtures.callerInvitation`) and coaches at
/// Tennisplätze Monbijoupark. A test in an extension is discovered only when `@objc`.
extension LilyCoachingTests {
    private static let usualText = "We meet at the clubhouse door. Bring water and flat shoes."

    /// Approve on a request's card opens the invitation: who asks, and a field that starts with a line written
    /// for the person and goes on with the coach's usual text. Sent as it stands, the request leaves "To
    /// answer" and stands with the confirmed sessions.
    @objc @MainActor
    func testTheCoachApprovesWithThePrefilledInvitation() {
        openCoaching()
        let piotr = app.descendants(matching: .any)[CoachingIDs.requestPrefix + CoachingIDs.piotrRequest]
        XCTAssertTrue(piotr.waitForExistence(timeout: 10), "Piotr's request waits")
        tapAfterScrolling(app.buttons[CoachingIDs.approvePrefix + CoachingIDs.piotrRequest])

        XCTAssertTrue(app.navigationBars[ApproveInviteIDs.title].waitForExistence(timeout: 10), "Approve opens the invitation")
        let summary = app.descendants(matching: .any)[ApproveInviteIDs.summary]
        XCTAssertTrue(summary.waitForExistence(timeout: 5), "which says who asks for what and when")
        XCTAssertTrue(summary.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Piotr")).firstMatch.exists,
                      "by name")
        let text = invitationField.value as? String ?? ""
        XCTAssertTrue(text.hasPrefix("Hi Piotr, see you on "), "the field opens on a line written for the person: \(text)")
        XCTAssertTrue(text.contains("Tennisplätze Monbijoupark"), "which names the place: \(text)")
        XCTAssertTrue(text.hasSuffix(Self.usualText), "and goes on with the coach's usual text: \(text)")
        XCTAssertFalse(app.switches[ApproveInviteIDs.saveUsual].exists, "a usual text as it is stored needs no keeping")
        XCTAssertTrue(app.buttons[ApproveInviteIDs.send].isEnabled, "it can be sent as it stands")

        approveOnTheInvitation()
        XCTAssertTrue(piotr.waitForNonExistence(timeout: 10), "an approved request is no longer one to answer")
        let count = app.staticTexts[CoachingPaneIDs.requestsCount]
        XCTAssertTrue(waitUntil(count, holds: "label == %@", "3"),
                      "and the count follows: Sara's request, the pack Piotr asks for and Felix's new time still wait")
        let confirmed = app.descendants(matching: .any)[CoachingIDs.sessionPrefix + CoachingIDs.piotrRequest]
        scrollUntilHittable(confirmed, maxSwipes: 6)
        XCTAssertTrue(confirmed.exists, "it stands with the confirmed sessions")
    }

    /// Approve on a request's own page opens the same invitation; approved without a message, the page reads
    /// Confirmed and offers no answer, and behind it the request has left "To answer".
    @objc @MainActor
    func testARequestIsApprovedWithoutAMessageFromItsPage() {
        openCoaching()
        tapAfterScrolling(app.buttons[CoachingPaneIDs.openPrefix + CoachingIDs.piotrRequest])
        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 10), "a request's card opens its session")
        let approve = app.buttons[SessionPageIDs.approve]
        XCTAssertTrue(approve.waitForExistence(timeout: 10), "where the coach answers it")
        tapAfterScrolling(approve)

        approveOnTheInvitation(sendingTheMessage: false)
        XCTAssertTrue(approve.waitForNonExistence(timeout: 10), "approved, the page offers no answer any more")
        let status = app.descendants(matching: .any)[SessionPageIDs.status]
        XCTAssertTrue(waitUntil(status, holds: "label == %@", "Confirmed"), "and says so: \(status.label)")

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.descendants(matching: .any)[CoachingIDs.requests].waitForExistence(timeout: 10),
                      "Back returns to the pane")
        let piotr = app.descendants(matching: .any)[CoachingIDs.requestPrefix + CoachingIDs.piotrRequest]
        XCTAssertTrue(piotr.waitForNonExistence(timeout: 10), "where the request has left To answer")
        XCTAssertTrue(waitUntil(app.staticTexts[CoachingPaneIDs.requestsCount], holds: "label == %@", "3"),
                      "and what still waits is counted: Sara's request, the pack Piotr asks for and Felix's new time")
    }

    /// Words of the coach's own, added to the usual text, can be kept: the switch appears with them, and with
    /// it on the next invitation opens on the text as it was sent.
    @objc @MainActor
    func testATextOfTheCoachsOwnIsKeptForTheNextInvitation() {
        openCoaching()
        tapAfterScrolling(app.buttons[CoachingIDs.approvePrefix + CoachingIDs.piotrRequest])
        let field = invitationField
        XCTAssertTrue(field.waitForExistence(timeout: 10), "Approve opens the invitation")
        let keep = app.switches[ApproveInviteIDs.saveUsual]
        XCTAssertFalse(keep.exists, "nothing new to keep yet")

        // A text view's text ends on its last line, which is where the tap puts the cursor.
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.9)).tap()
        XCTAssertTrue(waitForKeyboardFocus(field), "the field takes the keyboard")
        field.typeText(" Court 3 is ours.")
        XCTAssertTrue(keep.waitForExistence(timeout: 5), "words of the coach's own can be kept as their usual text")
        // A Toggle flips at its trailing end (a middle tap lands on the label); the drags lower the keyboard.
        dragUpUntilHittable(keep)
        keep.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        XCTAssertTrue(waitUntil(keep, holds: "value == '1'"), "the switch reads \(String(describing: keep.value))")
        approveOnTheInvitation()

        tapAfterScrolling(app.buttons[CoachingIDs.approvePrefix + CoachingIDs.saraRequest])
        let next = invitationField.value as? String ?? ""
        XCTAssertTrue(next.hasPrefix("Hi Sara, see you on "), "the next invitation greets the next person: \(next)")
        XCTAssertTrue(next.contains("Court 3 is ours."), "and goes on with the text that was kept: \(next)")
        XCTAssertFalse(keep.exists, "which is the stored one now")
    }
}
