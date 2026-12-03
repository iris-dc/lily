import XCTest

/// Links in a message's words. A test declared in an extension is discovered by XCTest only when it is `@objc`.
extension LilyChatTests {
    /// A web address in a message is a link in its bubble. It is not tapped here: that would leave for the browser.
    @objc @MainActor
    func testAWebAddressInAMessageIsALink() {
        tapSignInWithApple()
        openRoom(MockIDs.runnersRow, titled: "Tempelhof Runners")
        enterMessage("Pitch map https://example.com/pitch")
        app.buttons["chat-send"].tap()

        XCTAssertTrue(app.links["https://example.com/pitch"].waitForExistence(timeout: 10),
                      "the address is a link in the bubble")
    }

    /// The app's own invite link, tapped in a message, opens its join sheet in the app: the system would send an
    /// app's own universal link to the browser.
    @objc @MainActor
    func testAnInviteLinkInAMessageOpensTheJoinSheet() {
        tapSignInWithApple()
        openRoom(MockIDs.runnersRow, titled: "Tempelhof Runners")
        let link = "https://api.iskra.red/join#MockMorningRunnersLink"
        enterMessage(link)
        app.buttons["chat-send"].tap()
        let sent = app.links[link]
        XCTAssertTrue(sent.waitForExistence(timeout: 10), "the invite link is a link in the bubble")
        sent.tap()

        XCTAssertTrue(app.buttons["join-chat-submit"].waitForExistence(timeout: 10), "the link opens the join sheet")
        XCTAssertTrue(app.staticTexts["Morning runners"].waitForExistence(timeout: 5))
    }
}
