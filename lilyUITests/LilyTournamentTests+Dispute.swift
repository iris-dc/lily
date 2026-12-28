import XCTest

/// The reported-against side's other answer to a score: the dispute, which hands the match to the organiser.
extension LilyTournamentTests {
    /// Jonas reported his win over the caller in Tuesday Table Tennis (`MockTournamentFixtures.tableTennisReport`,
    /// match r02p003). Disputed, the sheet closes and the match's row says so; opened again, the sheet says the
    /// organiser decides and offers neither answer a second time.
    @MainActor
    func testDisputingAReportedResultHandsTheMatchToTheOrganiser() {
        tapSignInWithApple()
        openTableTennis()
        pickSection("Matches")
        openMatch("r02p003")
        XCTAssertTrue(labelled("Jonas reported 3–2").waitForExistence(timeout: 5), "the other side's report is named")
        let dispute = app.buttons["match-dispute"]
        XCTAssertTrue(dispute.waitForExistence(timeout: 5), "the side it was reported against may dispute it")
        dispute.tap()
        XCTAssertTrue(app.navigationBars["Match"].waitForNonExistence(timeout: 10), "the sheet closes once disputed")

        let row = app.buttons["match-r02p003"]
        scrollUntilHittable(row)
        XCTAssertTrue(waitUntil(row, holds: "label CONTAINS %@", "Disputed"), "the row carries the dispute: \(row.label)")
        XCTAssertFalse(row.label.contains("Reported"), "and the report no longer stands: \(row.label)")

        openMatch("r02p003")
        XCTAssertTrue(labelled("Disputed. The organiser decides.").waitForExistence(timeout: 5), "the sheet says who decides")
        XCTAssertFalse(app.buttons["match-confirm"].exists, "a disputed report is nobody's to confirm")
        XCTAssertFalse(dispute.exists, "or to dispute again")
    }
}
