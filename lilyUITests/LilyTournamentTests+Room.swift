import XCTest

/// The chat of a tournament past registration: a player's leave and way back, and the organiser's removal. The
/// identifiers mirror `AccessibilityIdentifiers+Tournaments`; the mock world is `MockTournamentRepository+Room`.
extension LilyTournamentTests {
    /// The caller plays Tuesday Table Tennis, which is under way. From its chat the info button leads to the
    /// tournament, whose menu offers "Leave chat"; the confirmation says what stays. Leaving closes the detail and
    /// the chat under it, as a group chat's leave does, and Chats drops the room. The tournament is still on Home
    /// with the caller in, and "Rejoin chat" stands where the chat was, never a chat that would not open.
    @MainActor
    func testAPlayerLeavesTheChatOfAStartedTournamentAndKeepsTheirPlace() {
        relaunch(appending: "-hold-popups")
        tapSignInWithApple()
        chatsRow(MockIDs.tableTennisRoomRow).tap()
        XCTAssertTrue(app.navigationBars["Tuesday Table Tennis"].waitForExistence(timeout: 10), "the row opens the room")
        let info = app.buttons["chat-title"]
        XCTAssertTrue(info.waitForExistence(timeout: 5))
        info.tap()
        XCTAssertTrue(app.descendants(matching: .any)["people-row"].waitForExistence(timeout: 10),
                      "the info button leads to the tournament")

        leaveTournamentChat()

        XCTAssertTrue(app.navigationBars["Chats"].waitForExistence(timeout: 10), "the detail and the chat under it close")
        XCTAssertTrue(app.buttons[MockIDs.tableTennisRoomRow].waitForNonExistence(timeout: 10), "Chats drops the room")
        XCTAssertFalse(labelled("Chat unavailable").exists, "the chat closed knowing it was left, not through a failed load")

        openTableTennis()
        XCTAssertTrue(app.buttons["tournament-rejoin-chat"].waitForExistence(timeout: 10),
                      "the way back stands where the chat was")
        XCTAssertFalse(app.buttons["tournament-action-chat"].exists, "no chat is offered that would not open")
    }

    /// Leaving from the tournament's own page keeps the page up with the caller still in, and puts "Rejoin chat"
    /// where "Open chat" was. Rejoining brings the chat back: it opens in place, and Chats lists the room again.
    @MainActor
    func testRejoiningTheChatOfAStartedTournamentBringsItBack() {
        tapSignInWithApple()
        openTableTennis()
        let chat = app.buttons["tournament-action-chat"]
        XCTAssertTrue(chat.waitForExistence(timeout: 10), "a player in the chat may open it")

        leaveTournamentChat()

        let rejoin = app.buttons["tournament-rejoin-chat"]
        XCTAssertTrue(rejoin.waitForExistence(timeout: 10), "the way back takes the chat's place")
        XCTAssertTrue(chat.waitForNonExistence(timeout: 5), "no chat is offered that would not open")
        XCTAssertTrue(app.staticTexts["You're in"].waitForExistence(timeout: 5), "the caller still plays")

        rejoin.tap()
        XCTAssertTrue(chat.waitForExistence(timeout: 10), "back in, the chat is theirs to open")
        XCTAssertTrue(rejoin.waitForNonExistence(timeout: 5), "and the way back is gone")
        chat.tap()
        XCTAssertTrue(app.descendants(matching: .any)["chat-composer"].waitForExistence(timeout: 10), "the room opens")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.descendants(matching: .any)["people-row"].waitForExistence(timeout: 10),
                      "Back returns to the tournament")

        // The detail hides the tab bar, so Chats is reached by its shortcut.
        let room = app.buttons[MockIDs.tableTennisRoomRow]
        selectTabByShortcut(TabShortcut.chats, until: room)
        XCTAssertTrue(room.label.contains("Tournament"), "Chats lists the room again: \(room.label)")
    }

    /// The caller organises the Kickers Cup and starts it. On the Teams list a long press on a player then offers
    /// "Remove from chat"; the confirmation names the player and says what they keep, and the player stays in
    /// their team's roster: the removal is from the chat, not from the tournament.
    @MainActor
    func testOrganizerRemovesAPlayerFromTheChatOfAStartedTournament() {
        relaunch(appending: "-hold-popups")
        tapSignInWithApple()
        openKickersCup()
        startKickersCup()
        let entries = app.buttons["people-row"]
        scrollUntilHittable(entries)
        entries.tap()
        XCTAssertTrue(app.navigationBars["Teams"].waitForExistence(timeout: 10), "the roster opens")

        let jonas = app.descendants(matching: .any)[MockIDs.jonasRow]
        let remove = app.buttons["tournament-remove-from-chat"]
        openContextMenu(on: jonas, until: remove)
        remove.tap()
        XCTAssertTrue(app.staticTexts["Remove Jonas from the chat?"].waitForExistence(timeout: 5),
                      "the confirmation names the player")
        XCTAssertTrue(labelled("They stay in the tournament and keep their matches").exists, "and says what they keep")
        confirm("Remove from chat")

        XCTAssertTrue(app.alerts.firstMatch.waitForNonExistence(timeout: 10), "the removal went through")
        XCTAssertTrue(jonas.waitForExistence(timeout: 5), "the player stays in the team: the chat is all they left")
        XCTAssertFalse(labelled("Couldn't update the tournament").exists, "nothing was refused")
    }

    /// Leaves the chat from the detail's menu, through the confirmation that names the chat and says what stays.
    @MainActor
    func leaveTournamentChat() {
        let more = app.buttons["tournament-more"]
        XCTAssertTrue(more.waitForExistence(timeout: 10), "a player's detail has its menu")
        more.tap()
        let leave = app.buttons["tournament-leave-chat"]
        XCTAssertTrue(leave.waitForExistence(timeout: 5), "a player of a started tournament may leave its chat")
        leave.tap()
        XCTAssertTrue(app.staticTexts["Leave this tournament's chat?"].waitForExistence(timeout: 5),
                      "the confirmation names the chat, not the tournament")
        XCTAssertTrue(labelled("You stay in the tournament and keep your matches").exists, "and says what stays")
        confirm("Leave chat")
    }
}

/// The organiser's way back for a player they took out of the chat.
extension LilyTournamentTests {
    /// The caller organises the Kickers Cup, starts it and takes Jonas out of its chat. The detail's menu then
    /// lists him under "Removed from chat" with when he went; "Let back" asks first and says that he rejoins by
    /// himself and is not told; after it the list is empty, and on the Teams list his long press offers the
    /// removal again.
    @MainActor
    func testOrganizerLetsARemovedPlayerBackIntoTheChat() {
        relaunch(appending: "-hold-popups")
        tapSignInWithApple()
        openKickersCup()
        startKickersCup()
        let entries = app.buttons["people-row"]
        scrollUntilHittable(entries)
        entries.tap()
        XCTAssertTrue(app.navigationBars["Teams"].waitForExistence(timeout: 10), "the roster opens")
        let jonas = app.descendants(matching: .any)[MockIDs.jonasRow]
        let remove = app.buttons["tournament-remove-from-chat"]
        openContextMenu(on: jonas, until: remove)
        remove.tap()
        confirm("Remove from chat")
        XCTAssertTrue(app.alerts.firstMatch.waitForNonExistence(timeout: 10), "the removal went through")
        app.navigationBars.buttons.firstMatch.tap()

        let more = app.buttons["tournament-more"]
        XCTAssertTrue(more.waitForExistence(timeout: 10), "back on the detail")
        more.tap()
        let removals = app.buttons["tournament-chat-removals"]
        XCTAssertTrue(removals.waitForExistence(timeout: 5), "the organiser's menu lists who they took out")
        removals.tap()
        XCTAssertTrue(app.navigationBars["Removed from chat"].waitForExistence(timeout: 10), "the list opens")
        let row = app.descendants(matching: .any)["tournament-chat-removal-\(MockIDs.jonasUserID)"]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Jonas is on it")
        XCTAssertTrue(labelled("Removed ").exists, "with when he went out of the chat")

        app.buttons["tournament-chat-removal-let-back-\(MockIDs.jonasUserID)"].tap()
        XCTAssertTrue(app.staticTexts["Let Jonas back into the chat?"].waitForExistence(timeout: 5),
                      "the question names the player")
        XCTAssertTrue(labelled("They can rejoin the chat themselves").exists, "and says how he comes back")
        confirm("Let back")

        XCTAssertTrue(labelled("Nobody is removed").waitForExistence(timeout: 10), "the removal no longer stands")
        XCTAssertTrue(row.waitForNonExistence(timeout: 5), "and its row is gone")
        XCTAssertFalse(labelled("Couldn't update the tournament").exists, "nothing was refused")

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(entries.waitForExistence(timeout: 10), "back on the detail")
        scrollUntilHittable(entries)
        entries.tap()
        XCTAssertTrue(app.navigationBars["Teams"].waitForExistence(timeout: 10))
        openContextMenu(on: jonas, until: remove)
    }
}
