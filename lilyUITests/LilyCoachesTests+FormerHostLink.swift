import XCTest

/// A coach's share link on the API's host (`AppConfig.AssociatedLinks.formerHost`), where links are in people's
/// hands: the app writes none there and opens each one as it opens the site's. A test in an extension is
/// discovered only when `@objc`.
extension LilyCoachesTests {
    private static let martaLinkOnTheFormerHost = "https://api.iskra.red/coach/mock-coach-marta"

    /// The link opens that coach's page on the Coaches tab, for a guest too, with the page's own link to pass on.
    @objc @MainActor
    func testACoachLinkOnTheFormerHostOpensThatCoachsPage() {
        relaunch(appendingArguments: ["-start-as-guest", "-open-url", Self.martaLinkOnTheFormerHost])

        XCTAssertTrue(app.navigationBars["Marta Kowalska"].waitForExistence(timeout: 10), "the link opens the coach's page")
        XCTAssertTrue(app.descendants(matching: .any)[CoachIDs.stats].waitForExistence(timeout: 10), "read as any page is")
        XCTAssertTrue(app.buttons[CoachContactIDs.pageShare].waitForExistence(timeout: 5), "with its own link to pass on")
    }
}
