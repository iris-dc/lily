import XCTest

/// The group reached through a game's "Hosted in" card: fetched by its reference, whose name titles the screen
/// meanwhile. In an extension file so the test class stays under the type-body limit, like the tab bar's.
extension LilyGroupsTests {
    /// "Sunset 5-a-side" is hosted in Kreuzberg Kickers, a public group the caller is in: the card pushes the group's
    /// detail, which arrives whole (its cards and a member's bar), and Back returns to the game.
    @MainActor
    func testTheHostedInCardOpensTheGroupsDetail() {
        tapSignInWithApple()
        let sunset = card(containing: "Sunset 5-a-side")
        XCTAssertTrue(sunset.waitForExistence(timeout: 10))
        sunset.tap()
        let hosted = app.buttons["event-hosted-group"]
        tapAfterScrolling(hosted, "the game's detail must name the hosting group")

        XCTAssertTrue(app.navigationBars["Kreuzberg Kickers"].waitForExistence(timeout: 10),
                      "the reference's name titles the screen, then the group's own")
        XCTAssertTrue(app.buttons["group-open-chat"].waitForExistence(timeout: 10),
                      "a member's bar comes with the detail")
        XCTAssertTrue(app.buttons["group-create-event"].waitForExistence(timeout: 5), "with every button of it")

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(hosted.waitForExistence(timeout: 5), "Back returns to the game")
    }
}
