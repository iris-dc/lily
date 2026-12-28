import XCTest

/// "Restore purchases" on the plans, over the mock store, which holds nothing the caller bought.
extension LilyPremiumTests {
    /// The popup is held open for the run: a restore that finds nothing says so above the offer, makes nobody a
    /// member and leaves the plans where they were.
    @MainActor
    func testRestoringWithNothingBoughtSaysSoAndKeepsThePlans() {
        relaunch(appending: "-hold-popups")
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        openProfileSheet()
        let card = app.buttons["profile-premium"]
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        card.tap()
        let buy = app.buttons["premium-buy"]
        XCTAssertTrue(buy.waitForExistence(timeout: 10), "the card leads to the plans")

        tapAfterScrolling(app.buttons["premium-restore"], "the plans offer to restore purchases")
        let popup = labelled("Nothing to restore")
        XCTAssertTrue(popup.waitForExistence(timeout: 10), "a restore that finds nothing says so")
        waitUntilHittableAndStill(popup)
        XCTAssertTrue(popup.isHittable, "above the offer, not behind it")
        XCTAssertFalse(app.descendants(matching: .any)["premium-welcome"].exists, "nobody is welcomed as a member")
        XCTAssertTrue(buy.exists, "the plans stay")
    }
}
