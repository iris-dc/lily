import XCTest

/// A group chat's invite link on the API's host (`AppConfig.AssociatedLinks.formerHost`), where links are in
/// people's hands: the app writes none there and opens each one as it opens the site's. The token mirrors
/// `MockGroupChatFixtures`: "Morning runners" is a chat the caller is not in. A test in an extension is discovered
/// only when `@objc`.
extension LilyGroupChatTests {
    private static let runnersLinkOnTheFormerHost = "https://api.iskra.red/join#MockMorningRunnersLink"

    /// A guest is asked to sign in first, and the join sheet that follows names the link's chat.
    @objc @MainActor
    func testAnInviteLinkOnTheFormerHostOpensTheJoinSheet() {
        relaunch(appendingArguments: ["-start-as-guest", "-open-url", Self.runnersLinkOnTheFormerHost])

        let apple = app.buttons["Continue with Apple"]
        XCTAssertTrue(apple.waitForExistence(timeout: 20), "a guest is asked to sign in first")
        apple.tap()

        let join = app.buttons["join-chat-submit"]
        XCTAssertTrue(join.waitForExistence(timeout: 20), "the join sheet follows the sign-in")
        XCTAssertTrue(app.staticTexts["Morning runners"].waitForExistence(timeout: 5), "and names the link's chat")
        XCTAssertEqual(join.label, "Join chat")
    }
}
