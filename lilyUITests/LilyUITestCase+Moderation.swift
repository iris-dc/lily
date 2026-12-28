import XCTest

/// The report sheet, raised from a profile or an invite's card, and the block's question, raised from those and
/// from a bubble. Identifiers mirror `AccessibilityIdentifiers+Moderation`, the words `AppBranding.Moderation`.
extension LilyUITestCase {
    /// The report sheet, from its title to Done.
    @MainActor
    func sendTheReport(titled title: String) {
        XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 10), "the report sheet opens under its title")
        let submit = app.buttons["report-submit"]
        labelled("Harassment or hate").tap()
        assertBecomesEnabled(submit, "a picked reason enables Send")
        submit.tap()
        XCTAssertTrue(labelled("Thanks, we'll look into it").waitForExistence(timeout: 10), "the sheet thanks the caller")
        app.buttons["report-done"].tap()
        XCTAssertTrue(app.navigationBars[title].waitForNonExistence(timeout: 5), "Done closes the sheet")
    }

    /// A block is a centered question that names the person and says what it does.
    @MainActor
    func assertTheBlockIsAsked(about name: String) {
        let question = app.alerts.firstMatch
        XCTAssertTrue(question.waitForExistence(timeout: 5), "the block asks first")
        XCTAssertTrue(question.staticTexts["Block \(name)?"].exists, "the question names the person")
        XCTAssertTrue(question.staticTexts["People you block disappear from your chats."].exists)
    }
}
