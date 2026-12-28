import XCTest

/// What a bubble offers beyond a reply, against the mock repositories: another member's sender is blocked from
/// the line's long press, the caller's own line is deleted, a line that did not go is sent again by a tap and
/// deleted from its menu, and a long room reads the page before its newest as it is scrolled up. A class of its
/// own, so the chat's walks fit two CI shards (`UI_SHARDS` in `scripts/ci.sh`). The lines mirror
/// `MockChatFixtures`: Kreuzberg Kickers ends with Marta's "Weather looks fine for once.", Jonas's "Famous last
/// words." and the caller's "Ha. See you Thursday."; identifiers mirror `AccessibilityIdentifiers+Groups`.
final class LilyChatBubbleTests: LilyUITestCase {
    private static let martasLine = "Weather looks fine for once."
    private static let jonasLine = "Famous last words."
    private static let ownLine = "Ha. See you Thursday."
    /// The mock chat fails a line that starts so, as a lost connection would (`AppConfig.Chat.mockFailingPrefix`).
    private static let lineThatDoesNotGo = "!fail Sunday loop?"
    /// Another member's bubble of the page before the newest in a room `-mock-chat-replies` made 300 lines deep:
    /// `MockChatFixtures.messageID` for the Kickers' rows 200 to 249, the newest page being rows 250 to 299.
    private static let pageBeforeTheNewest = "message-01J8MOCKKI00000000000002[0-4][0-9]"

    /// Signs in, opens the Kickers' room and answers `text`'s line once the room shows it.
    @MainActor
    private func lineInTheKickersRoom(_ text: String) -> XCUIElement {
        tapSignInWithApple()
        openRoom(MockIDs.kickersRow, titled: "Kreuzberg Kickers")
        let line = app.staticTexts[text]
        XCTAssertTrue(line.waitForExistence(timeout: 10), "the room opens on its newest lines")
        return line
    }

    /// The shared popup says a send failed; a swipe up takes it away, so the next one can be told from it.
    @MainActor
    private func dismissTheOfflinePopup(_ message: String) {
        let popup = labelled("You're offline")
        XCTAssertTrue(popup.waitForExistence(timeout: 10), message)
        waitUntilHittableAndStill(popup)
        popup.swipeUp()
        XCTAssertTrue(popup.waitForNonExistence(timeout: 5), "a swipe up dismisses the popup")
    }

    /// The block asks first and names the sender; confirmed, their lines leave the room and nobody else's do.
    @MainActor
    func testBlockingALinesSenderHidesTheirLines() {
        let line = lineInTheKickersRoom(Self.jonasLine)
        let block = app.buttons["message-block"]
        openContextMenu(on: line, until: block)
        block.tap()
        assertTheBlockIsAsked(about: "Jonas")
        confirm("Block")

        XCTAssertTrue(line.waitForNonExistence(timeout: 10), "the blocked sender's line leaves the room")
        XCTAssertTrue(app.staticTexts[Self.martasLine].exists, "another member's line stays")
        XCTAssertTrue(app.staticTexts[Self.ownLine].exists, "and so does the caller's own")
    }

    /// Nobody blocks themselves: the caller's own line offers Delete, which leaves the placeholder.
    @MainActor
    func testTheCallersOwnLineIsDeletedAndLeavesItsPlaceholder() {
        let line = lineInTheKickersRoom(Self.ownLine)
        let delete = app.buttons["Delete"]
        openContextMenu(on: line, until: delete)
        XCTAssertFalse(app.buttons["message-block"].exists, "nobody blocks themselves")
        delete.tap()

        XCTAssertTrue(labelled("Message deleted").waitForExistence(timeout: 10), "the line's place says it was deleted")
        XCTAssertTrue(line.waitForNonExistence(timeout: 5), "and its words are gone")
    }

    /// The popup is held open for the run, so each failed send is seen as its own popup: the first for the send,
    /// the second for the tap that sends the bubble again. The bubble keeps its words and its hint between them,
    /// and its menu's Delete takes it out of the room. A bubble that can be sent again is a button: a tap on
    /// its words acts, so the words are found among the buttons, not the static texts.
    @MainActor
    func testALineThatDidNotGoIsSentAgainByATapAndDeletedFromItsMenu() {
        relaunch(appending: "-hold-popups")
        tapSignInWithApple()
        openRoom(MockIDs.runnersRow, titled: "Tempelhof Runners")
        enterMessage(Self.lineThatDoesNotGo)
        app.buttons["chat-send"].tap()
        let bubble = app.buttons[Self.lineThatDoesNotGo]
        let hint = app.staticTexts["Not sent. Tap to retry."]
        XCTAssertTrue(hint.waitForExistence(timeout: 10), "the bubble says it did not go")
        XCTAssertTrue(bubble.waitForExistence(timeout: 5), "and keeps its words")
        dismissTheOfflinePopup("the failed send reaches the popup")

        bubble.tap()
        dismissTheOfflinePopup("a tap on the bubble sends it again, which fails again")
        XCTAssertTrue(hint.waitForExistence(timeout: 10), "and leaves the bubble failed once more")

        let delete = app.buttons["Delete"]
        openContextMenu(on: bubble, until: delete)
        XCTAssertTrue(app.buttons["Retry"].exists, "the menu offers the retry beside the delete")
        delete.tap()
        XCTAssertTrue(bubble.waitForNonExistence(timeout: 5), "a deleted bubble leaves the room")
        XCTAssertFalse(hint.exists, "with its hint")
    }

    /// A row is in the tree only once its page was read and the scroll came near it, so a bubble of the page
    /// before the newest proves the read. Any of that page's bubbles will do: a swipe may carry past a single one.
    @MainActor
    func testScrollingUpALongRoomReadsThePageBeforeTheNewest() {
        relaunch(appending: "-mock-chat-replies")
        tapSignInWithApple()
        openRoom(MockIDs.kickersRow, titled: "Kreuzberg Kickers")
        XCTAssertTrue(app.descendants(matching: .any)["chat-composer"].waitForExistence(timeout: 10), "the room is up")
        let older = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier MATCHES %@", Self.pageBeforeTheNewest)).firstMatch

        var swipes = 0
        while !older.exists && swipes < 16 {
            app.swipeDown()
            swipes += 1
        }
        XCTAssertTrue(older.exists, "the page before the newest never came, after \(swipes) swipes")
    }
}
