import XCTest

/// Group chats against the mock repositories: starting one from the Chats tab's compose button (a name and at least
/// two of the people the caller knows), the owner's side of its info screen (add people, rename, remove a member,
/// delete for everyone) and a member's (leave), with Chats following each without a refresh; the invite links are in
/// `+Invites`. The caller is a member of the fixture chat "Friday padel"; ids mirror `MockGroupChatFixtures` and the
/// mock users, identifiers `AccessibilityIdentifiers+GroupChats`.
final class LilyGroupChatTests: LilyUITestCase {
    private let martaPick = "people-pick-mock-user-marta"
    private let jonasPick = "people-pick-mock-user-jonas"
    private let aikoPick = "people-pick-mock-user-aiko"
    /// What a chat that found its room gone by asking the backend would show; held open by `-hold-popups`.
    private static let notFoundPopup = "Group not found"

    /// The Chats row of a chat made in the run, whose id is the draft's and so unknown here: found by its name.
    @MainActor
    func chatsRow(named name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'group-row-' AND label CONTAINS %@", name)).firstMatch
    }

    /// Signs in, opens the compose sheet, picks Marta and Jonas, names the chat and creates it; ends in the open chat.
    /// The people are picked before the name is typed, while no keyboard covers the list.
    @MainActor
    func createChat(named name: String) {
        tapSignInWithApple()
        openChatsTab()
        let compose = app.buttons["chats-new-chat"]
        XCTAssertTrue(compose.waitForExistence(timeout: 10), "a signed-in caller may start a chat")
        compose.tap()

        let create = app.buttons["new-chat-create"]
        let marta = app.buttons[martaPick]
        XCTAssertTrue(marta.waitForExistence(timeout: 10), "the picker lists the people the caller knows")
        XCTAssertFalse(create.isEnabled, "nothing to create yet")
        XCTAssertTrue(labelled("Pick at least 2 people").exists)
        scrollUntilHittable(marta)
        marta.tap()
        XCTAssertTrue(waitUntil(marta, holds: "isSelected == true"), "a tap picks the person")
        XCTAssertTrue(labelled("Pick at least 2 people").exists, "one person is not a group chat")
        let jonas = app.buttons[jonasPick]
        scrollUntilHittable(jonas)
        jonas.tap()
        XCTAssertTrue(labelled("Give the chat a name of at least 3 characters").waitForExistence(timeout: 5),
                      "with the people picked, the name is what is missing")
        XCTAssertFalse(create.isEnabled, "the chat still needs its name")

        enter(name, into: app.textFields["new-chat-name"])
        XCTAssertTrue(labelled("2 picked").waitForExistence(timeout: 5))
        assertBecomesEnabled(create, "a name and two people make a chat")
        create.tap()
        XCTAssertTrue(app.navigationBars[name].waitForExistence(timeout: 10), "the created chat opens")
        XCTAssertTrue(app.descendants(matching: .any)["chat-composer"].waitForExistence(timeout: 10))
    }

    /// Opens the info screen from the open chat's info button.
    @MainActor
    func openInfo() {
        let info = app.buttons["chat-title"]
        XCTAssertTrue(info.waitForExistence(timeout: 10))
        info.tap()
        XCTAssertTrue(app.buttons["group-chat-more"].waitForExistence(timeout: 10), "the info screen manages the chat")
    }

    /// The chat is a room on Chats, first because it is the newest, and never one of Home's groups.
    @MainActor
    func testCreatingAGroupChatOpensItAndListsItOnChats() {
        createChat(named: "Sunday five")

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Chats"].waitForExistence(timeout: 5))
        let row = chatsRow(named: "Sunday five")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Chats lists the new chat")
        XCTAssertTrue(row.label.contains("Group chat · 3 members"), "the row says what it is: \(row.label)")
        let rooms = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'group-row-'"))
        XCTAssertEqual(rooms.firstMatch.identifier, row.identifier, "the newest room comes first")

        openHomeTab()
        selectHomeSegment("Groups")
        XCTAssertTrue(app.buttons[MockIDs.kickersRow].waitForExistence(timeout: 10))
        XCTAssertFalse(labelled("Sunday five").exists, "a chat is no group on Home")
    }

    /// Adds Aiko from the info screen's bar; the picker leaves out who is already in.
    @MainActor
    private func addAiko() {
        app.buttons["group-chat-add-people"].tap()
        let aiko = app.buttons[aikoPick]
        XCTAssertTrue(aiko.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons[martaPick].exists, "a member is not offered again")
        aiko.tap()
        let add = app.buttons["add-people-submit"]
        assertBecomesEnabled(add, "a picked person can be added")
        add.tap()
        XCTAssertTrue(app.buttons[MockIDs.aikoMemberRow].waitForExistence(timeout: 10), "the roster shows who was added")
        XCTAssertTrue(labelled("Group chat · 4 members").waitForExistence(timeout: 10))
    }

    /// Renames the chat from the info screen's menu.
    @MainActor
    private func rename(to newName: String) {
        app.buttons["group-chat-more"].tap()
        let rename = app.buttons["group-chat-rename"]
        XCTAssertTrue(rename.waitForExistence(timeout: 5), "the owner may rename")
        rename.tap()
        let name = app.textFields["rename-chat-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 10))
        replaceText(in: name, with: newName)
        let save = app.buttons["rename-chat-save"]
        assertBecomesEnabled(save, "a new name can be saved")
        save.tap()
        XCTAssertTrue(app.navigationBars[newName].waitForExistence(timeout: 10), "the screen takes the new name")
    }

    /// `-hold-popups` keeps a popup up, so a chat that closed through a failed load would still show it at the end.
    @MainActor
    func testTheOwnerAddsRenamesRemovesAndDeletes() {
        relaunch(appending: "-hold-popups")
        createChat(named: "Sunday five")
        openInfo()
        XCTAssertTrue(labelled("Group chat · 3 members").waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons[MockIDs.martaMemberRow].waitForExistence(timeout: 10), "the picked people are in")

        addAiko()
        rename(to: "Sunday six")

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.descendants(matching: .any)["chat-composer"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.navigationBars["Sunday six"].waitForExistence(timeout: 5), "the chat behind follows the rename")
        XCTAssertTrue(labelled("4 members").waitForExistence(timeout: 5), "and counts who was added")
        openInfo()

        let jonas = app.buttons[MockIDs.jonasMemberRow]
        let remove = app.buttons["Remove"]
        openContextMenu(on: jonas, until: remove)
        remove.tap()
        confirm("Remove")
        XCTAssertTrue(jonas.waitForNonExistence(timeout: 10), "the row is gone")
        XCTAssertTrue(labelled("Group chat · 3 members").waitForExistence(timeout: 10))

        app.buttons["group-chat-more"].tap()
        let delete = app.buttons["group-chat-delete"]
        XCTAssertTrue(delete.waitForExistence(timeout: 5), "the owner may delete")
        delete.tap()
        confirm("Delete chat")
        XCTAssertTrue(app.navigationBars["Chats"].waitForExistence(timeout: 10), "the info screen and the chat under it close")
        XCTAssertTrue(chatsRow(named: "Sunday six").waitForNonExistence(timeout: 10), "Chats drops the chat")
        XCTAssertFalse(labelled(Self.notFoundPopup).exists, "the chat closed knowing it ended, not through a failed load")
    }

    /// A member has no rename and no delete; leaving closes the info screen and the chat under it.
    @MainActor
    func testAMemberLeavesTheChat() {
        relaunch(appending: "-hold-popups")
        tapSignInWithApple()
        openRoom(MockIDs.fridayPadelRow, titled: "Friday padel")
        openInfo()
        XCTAssertTrue(labelled("Group chat · 4 members").waitForExistence(timeout: 10))

        app.buttons["group-chat-more"].tap()
        let leave = app.buttons["group-chat-leave"]
        XCTAssertTrue(leave.waitForExistence(timeout: 5), "a member may leave")
        XCTAssertFalse(app.buttons["group-chat-rename"].exists, "renaming is the owner's")
        XCTAssertFalse(app.buttons["group-chat-delete"].exists, "deleting is the owner's")
        leave.tap()
        confirm("Leave chat")

        XCTAssertTrue(app.navigationBars["Chats"].waitForExistence(timeout: 10), "back on the list, not in a chat they left")
        XCTAssertTrue(app.buttons[MockIDs.fridayPadelRow].waitForNonExistence(timeout: 10), "Chats drops the chat")
        XCTAssertFalse(labelled(Self.notFoundPopup).exists, "the chat closed knowing it ended, not through a failed load")
    }
}
