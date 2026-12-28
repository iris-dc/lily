import XCTest

/// The organiser's correction of a result that stands, in the match sheet.
extension LilyTournamentTests {
    /// The organiser records 3–1 in the started Kickers Cup's only first-round match, and its winner stands in
    /// the semi-final. Opened again, the match shows that score with "Correct result" held until the score differs;
    /// 1–3 corrects it, and the other team takes the place in the semi-final.
    @MainActor
    func testOrganizerCorrectsARecordedResult() {
        tapSignInWithApple()
        openKickersCup()
        startKickersCup()
        pickSection("Matches")
        openMatch("r01p002")
        enter("3", into: app.textFields["match-score-a"])
        enter("1", into: app.textFields["match-score-b"])
        app.buttons["match-record"].tap()
        XCTAssertTrue(app.navigationBars["Match"].waitForNonExistence(timeout: 10), "the sheet closes once recorded")
        let semiFinal = app.buttons["match-r02p001"]
        scrollUntilHittable(semiFinal)
        XCTAssertTrue(semiFinal.label.contains("Hasenheide United"), "the winner moved on: \(semiFinal.label)")

        openMatch("r01p002")
        let correct = app.buttons["match-correct"]
        XCTAssertTrue(correct.waitForExistence(timeout: 5), "a result that stands offers its correction")
        XCTAssertFalse(correct.isEnabled, "the score that stands is nothing to correct")
        XCTAssertTrue(labelled("You can correct this result. The tournament's chat will show the change.").exists,
                      "the sheet says what a correction does")
        XCTAssertFalse(app.buttons["match-record"].exists, "a decided match takes no second record")
        XCTAssertTrue(app.buttons["match-walkover"].exists, "a walkover may replace the score")
        replaceText(in: app.textFields["match-score-a"], with: "1")
        replaceText(in: app.textFields["match-score-b"], with: "3")
        assertBecomesEnabled(correct, "another score is a correction")
        correct.tap()

        XCTAssertTrue(app.navigationBars["Match"].waitForNonExistence(timeout: 10), "the sheet closes once corrected")
        scrollUntilHittable(semiFinal)
        XCTAssertTrue(semiFinal.label.contains("Late Bloomers"), "the other team took the place: \(semiFinal.label)")
        XCTAssertFalse(semiFinal.label.contains("Hasenheide United"), "and the first winner left it: \(semiFinal.label)")
    }
}
