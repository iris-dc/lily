import XCTest

/// Where the inbox rests when it opens. In its own file because `LilyChatTests.swift` is at SwiftLint's file-length
/// limit; a test declared in an extension is discovered by XCTest only when it is `@objc`.
extension LilyChatTests {
    private static let largestType = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]

    /// The most room the newest card's last button leaves under it when the list rests on its end: the card's foot,
    /// the list's margin and the window's bottom inset come to about 70 pt at every type size, and a list that
    /// stopped a bar's height short of its end leaves far more.
    private static let roomUnderTheLastButton: CGFloat = 100

    /// The inbox opens on its newest card, with nothing scrolled: on its longest mock list (`-mock-deleted-user`),
    /// and at the largest type size, where every card is taller than the screen. An off-screen card is in the tree
    /// all the same, so the walk asks where the newest card's last button rests, never whether it exists.
    @objc @MainActor
    func testTheInboxOpensOnItsNewestCard() {
        relaunch(appending: "-mock-deleted-user")
        tapSignInWithApple()
        openInbox()
        assertRestsOnItsEnd("at the default type size")
        XCTAssertTrue(isOnScreenAndHittable(labelled("Friday 5-a-side was cancelled")), "the cards before the newest in view")

        app.terminate()
        app.launchArguments = Self.launchArguments + Self.largestType
        app.launch()
        tapSignInWithApple()
        openInbox()
        assertRestsOnItsEnd("at the largest type size")
    }

    /// The event invite is the newest fixture (`MockInboxFixtures.eventInviteID`) and Decline its last line.
    @MainActor
    private func assertRestsOnItsEnd(_ size: String) {
        let decline = app.buttons["inbox-decline-01J8MOCKNB0000000000000007"]
        XCTAssertTrue(decline.waitForExistence(timeout: 10), "the newest card is an open invite \(size)")
        waitUntilHittableAndStill(decline)
        XCTAssertLessThan(app.frame.maxY - decline.frame.maxY,
                          Self.roomUnderTheLastButton,
                          "the inbox rests on its end \(size), not short of it")
    }
}
