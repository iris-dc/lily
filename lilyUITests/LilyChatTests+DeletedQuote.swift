import XCTest

/// What a deleted message said is shown nowhere. In its own file because `LilyChatTests.swift` is at SwiftLint's
/// file-length limit.
extension LilyChatTests {
    /// The caller answers their own line and then deletes it: the answer's quote reads "Message deleted" in place
    /// of the words, as the line's own bubble does.
    @objc @MainActor
    func testDeletingAQuotedMessageTakesItsWordsOutOfTheQuote() {
        tapSignInWithApple()
        openRoom(MockIDs.kickersRow, titled: "Kreuzberg Kickers")
        let original = "Who brings the bibs"
        enterMessage(original)
        app.buttons["chat-send"].tap()
        // The first in the transcript's order: once the line is quoted, the quote holds the same words below it.
        let line = app.staticTexts.matching(NSPredicate(format: "label == %@", original)).firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: 10), "the line shows as a bubble")

        let reply = app.buttons["Reply"]
        openContextMenu(on: line, until: reply)
        reply.tap()
        XCTAssertTrue(app.descendants(matching: .any)["chat-reply-preview"].waitForExistence(timeout: 5))
        enterMessage("I do")
        app.buttons["chat-send"].tap()
        let quotes = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'message-quote-'"))
        let quoted = quotes.matching(NSPredicate(format: "label CONTAINS %@", original)).firstMatch
        XCTAssertTrue(quoted.waitForExistence(timeout: 10), "the answer quotes the line")

        // The line's own bubble, not the copy inside the quote.
        let delete = app.buttons["Delete"]
        openContextMenu(on: line, until: delete)
        delete.tap()

        let gone = quotes.matching(NSPredicate(format: "label CONTAINS %@", "Message deleted")).firstMatch
        XCTAssertTrue(gone.waitForExistence(timeout: 10), "the quote says the message was deleted")
        XCTAssertTrue(quoted.waitForNonExistence(timeout: 5), "and no longer what it said")
        XCTAssertTrue(line.waitForNonExistence(timeout: 5), "the line itself is a tombstone")
        XCTAssertTrue(app.staticTexts["I do"].exists, "the answer stays")
    }
}
