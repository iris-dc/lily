import XCTest

/// Session packs on the booking side, mirrored by hand from `AccessibilityIdentifiers+PlayerPacks.swift`, with the
/// mock world's packs (`MockCoachFixtures+Packs`).
enum PlayerPackIDs {
    /// Marta's private lesson lists a pack of five and a pack of ten.
    static let martaPackOfFive = "coach-page-pack-6d617274-0000-4000-8000-000000000001-5"
    static let martaPackOfTen = "coach-page-pack-6d617274-0000-4000-8000-000000000001-10"
    static let requestSummary = "pack-request-summary"
    static let requestTerms = "pack-request-terms"
    static let requestSubmit = "pack-request-submit"
    static let sentSummary = "pack-request-sent-summary"
    static let sentStatus = "pack-request-sent-status"
    static let section = "my-packs"
    static let linesPrefix = "my-pack-lines-"
    static let bookPrefix = "my-pack-book-"
    static let closePrefix = "my-pack-close-"
    static let withdrawPrefix = "my-pack-withdraw-"
    /// The caller's approved pack of five private lessons with Marta: three taken, two left.
    static let activePack = "9ac4e700-0000-4000-8000-000000000001"
    /// The caller's request for five running form checks, which waits for Aylin.
    static let pendingPack = "9ac4e700-0000-4000-8000-000000000002"
    static let requestPack = "coach-request-pack"
    static let paySingly = "coach-request-pay-singly"
    /// "From your pack of 5" as a session's card says it: the fact keeps to one line, so its spaces do not break.
    static let sessionLine = "From\u{00A0}your\u{00A0}pack\u{00A0}of\u{00A0}5"
}

/// An offer's packs on a coach's page and the sheet that asks for one, against the mock world. A test in an
/// extension is discovered only when `@objc`.
extension LilyCoachesTests {
    /// Marta's private lesson lists its packs under its price, each with what it saves. A signed-in player taps
    /// the pack of ten: "Get a pack" names the coach, what is asked for and the three things to know, "Ask for
    /// this pack" turns the sheet into "Request sent", and Done closes it over My sessions, where the request
    /// waits under "My packs" beside the ones the player already had.
    @objc @MainActor
    func testAPlayerAsksForAPackOfTenAndItWaitsUnderMyPacks() {
        tapSignInWithApple()
        openMartasPage()
        let ten = app.buttons[PlayerPackIDs.martaPackOfTen]
        dragUpUntilExists(ten, maxDrags: 6)
        dragToMiddle(ten)
        XCTAssertTrue(ten.label.contains("Pack of 10"), "the row names the pack: \(ten.label)")
        XCTAssertTrue(ten.label.contains("400") && ten.label.contains("save 11"), "its price and what it saves: \(ten.label)")
        XCTAssertTrue(app.buttons[PlayerPackIDs.martaPackOfFive].label.contains("Pack of 5"), "the pack of five stands beside it")
        ten.tap()

        XCTAssertTrue(app.navigationBars["Get a pack"].waitForExistence(timeout: 5), "the row opens the sheet")
        let summary = app.descendants(matching: .any)[PlayerPackIDs.requestSummary]
        XCTAssertTrue(summary.waitForExistence(timeout: 5))
        for fact in ["Marta Kowalska", "Private lesson", "10 sessions for"] {
            XCTAssertTrue(summary.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", fact)).firstMatch.exists,
                          "the sheet says \(fact)")
        }
        let terms = app.descendants(matching: .any)[PlayerPackIDs.requestTerms]
        XCTAssertTrue(terms.waitForExistence(timeout: 5), "the things to know stand under the summary")
        for term in ["Marta Kowalska approves", "pay the coach directly", "goes back into the pack"] {
            XCTAssertTrue(terms.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", term)).firstMatch.exists,
                          "the sheet says: \(term)")
        }
        let submit = app.buttons[PlayerPackIDs.requestSubmit]
        XCTAssertEqual(submit.label, "Ask for this pack")
        submit.tap()

        passPackRequestSent(with: "Marta Kowalska", sessions: 10)

        let section = app.descendants(matching: .any)[PlayerPackIDs.section]
        XCTAssertTrue(section.waitForExistence(timeout: 10), "where the caller's packs stand")
        let asked = NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@",
                                PlayerPackIDs.linesPrefix,
                                "10 sessions for")
        let request = app.descendants(matching: .any).matching(asked).firstMatch
        XCTAssertTrue(request.waitForExistence(timeout: 10), "the request waits under My packs")
        XCTAssertTrue(waitUntil(request, holds: "isHittable == true", timeout: 10), "in sight, with no scroll")
        XCTAssertTrue(request.label.contains("Marta Kowalska") && request.label.contains("Private lesson"),
                      "naming its coach and its offer: \(request.label)")
        XCTAssertTrue(labelled("Waiting for Marta").exists, "and whose answer it waits for")
        let withdrawals = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", PlayerPackIDs.withdrawPrefix))
        XCTAssertEqual(withdrawals.count, 2, "it can be taken back, as the request that waited before it can")
    }

    /// A pack request that goes through turns its sheet into "Request sent": the title, the line that `coach`
    /// approves each pack, and the pack as a card that waits. My sessions stands under the sheet before Done
    /// is tapped, the coach's page gone; then Done closes the sheet, which leaves over it.
    @MainActor
    private func passPackRequestSent(with coach: String, sessions: Int) {
        XCTAssertTrue(app.staticTexts["Request sent"].waitForExistence(timeout: 10),
                      "the sheet turns into the page that says the request was sent")
        XCTAssertTrue(app.buttons[PlayerPackIDs.requestSubmit].waitForNonExistence(timeout: 5), "the form is gone from it")
        XCTAssertTrue(labelled("\(coach) approves").waitForExistence(timeout: 5), "and what comes next")
        let summary = app.descendants(matching: .any)[PlayerPackIDs.sentSummary]
        XCTAssertTrue(summary.waitForExistence(timeout: 5), "the pack stands on it as a card")
        for fact in [coach, "\(sessions) sessions for"] {
            XCTAssertTrue(summary.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", fact)).firstMatch.exists,
                          "which says \(fact)")
        }
        let status = app.descendants(matching: .any)[PlayerPackIDs.sentStatus]
        XCTAssertTrue(status.waitForExistence(timeout: 5), "and says how the request stands")
        XCTAssertEqual(status.label, "Waiting for approval")

        let done = app.buttons[RequestSentIDs.done]
        XCTAssertTrue(done.waitForExistence(timeout: 5), "the page ends in Done")
        assertMySessionsStandsUnderTheSheet(leaving: coach)
        XCTAssertTrue(done.exists, "while the sheet still stands")
        done.tap()
        XCTAssertTrue(done.waitForNonExistence(timeout: 10), "Done closes the sheet")
        XCTAssertTrue(coachPanes.waitForExistence(timeout: 10), "over the tab's root")
        assertCoachPaneIsShown(.mySessions, "with My sessions showing")
    }
}
