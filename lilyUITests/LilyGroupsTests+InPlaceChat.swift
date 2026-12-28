import XCTest

/// What a chat opened in place links to. The chat is pushed by an item binding on the stack its opener stands on,
/// and everything it leads to (a sender's profile, the group's info) is a value link: this walk is what says those
/// links resolve there. In an extension file so the test class stays under the type-body limit.
extension LilyGroupsTests {
    @MainActor
    func testTheInfoButtonAndASendersNameWorkInAChatOpenedInPlace() {
        tapSignInWithApple()
        openFromHome(app.buttons[MockIDs.kickersRow], segment: "Groups")
        let openChat = app.buttons["group-open-chat"]
        XCTAssertTrue(openChat.waitForExistence(timeout: 5), "a member may open the chat")
        openChat.tap()
        let composer = app.descendants(matching: .any)["chat-composer"]
        XCTAssertTrue(composer.waitForExistence(timeout: 10), "the room opens in place")

        let sender = app.buttons["Marta"].firstMatch
        XCTAssertTrue(sender.waitForExistence(timeout: 10), "Marta wrote in the room")
        sender.tap()
        XCTAssertTrue(app.staticTexts["Groups in common"].waitForExistence(timeout: 10), "a sender's name opens the profile")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(composer.waitForExistence(timeout: 10), "Back returns to the room")

        let info = app.buttons["chat-title"]
        XCTAssertTrue(info.waitForExistence(timeout: 5))
        info.tap()
        XCTAssertTrue(app.buttons["group-invite"].waitForExistence(timeout: 10), "the info button opens the group's screen")
        XCTAssertFalse(app.buttons["group-open-chat"].exists, "reached from its chat, the group offers no way back in")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(composer.waitForExistence(timeout: 10), "Back returns to the room")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(openChat.waitForExistence(timeout: 5), "and Back again to the group's detail the room was opened from")
    }

    /// On the Chats tab a group's detail is reached through its chat's info button, so that is where a member
    /// leaves: the chat under the detail closes on the way back, knowing its room ended here. `-hold-popups` keeps
    /// a popup up, so a chat that closed by asking for a room that is no longer the caller's would still show its
    /// refusal at the end.
    @MainActor
    func testLeavingFromTheChatsInfoShowsNoRefusal() {
        relaunch(appending: "-hold-popups")
        tapSignInWithApple()
        openRoom(MockIDs.kickersRow, titled: "Kreuzberg Kickers")
        app.buttons["chat-title"].tap()
        let more = app.buttons["group-more"]
        XCTAssertTrue(more.waitForExistence(timeout: 10), "the group's screen opens over its chat")
        more.tap()
        let leave = app.buttons["group-leave"]
        XCTAssertTrue(leave.waitForExistence(timeout: 5), "a member may leave")
        leave.tap()
        confirm("Leave group")
        XCTAssertTrue(app.buttons["group-join"].waitForExistence(timeout: 10), "a public group's detail stays, offering Join")

        app.navigationBars.buttons.firstMatch.tap()

        XCTAssertTrue(app.navigationBars["Chats"].waitForExistence(timeout: 10), "the chat under the detail closed with it")
        XCTAssertTrue(app.buttons[MockIDs.kickersRow].waitForNonExistence(timeout: 10), "Chats drops the room")
        XCTAssertFalse(labelled("Not a member").exists || labelled("Group not found").exists,
                       "the chat closed knowing its room ended, not through a refused load")
    }
}
