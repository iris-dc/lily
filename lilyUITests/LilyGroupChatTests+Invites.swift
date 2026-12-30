import XCTest

/// A group chat's invite link against the mock repositories: the sheet on the info screen (the link, Copy, the
/// owner's reset) and the join a link opens. A UI test cannot tap a universal link, so the app is launched with
/// `-open-url` (`AppConfig.LaunchArguments.openURL`), which hands the link over the same way. The tokens mirror
/// `MockGroupChatFixtures`: "Morning runners" is a chat of three the caller is not in.
extension LilyGroupChatTests {
    private static let linkPrefix = "https://iskra.red/join#"
    private static let fridayPadelLink = linkPrefix + "MockFridayPadelInvite1"
    private static let runnersLink = linkPrefix + "MockMorningRunnersLink"
    /// Well formed, and held by no chat.
    private static let deadLink = linkPrefix + "MockDeadInviteLink0000"
    private static let runnersRow = "group-row-mock-chat-runners"

    /// Launches again as if the link had opened the app: with the session the last launch left, or fresh with `extra`.
    @MainActor
    private func relaunch(opening link: String, keepingSession: Bool, extra: [String] = []) {
        let arguments = Self.launchArguments.filter { !keepingSession || $0 != "-reset-session" }
        relaunch(withArguments: arguments + extra + ["-open-url", link])
    }

    /// Signs in, so the session is stored, and launches again with the link.
    @MainActor
    private func relaunchSignedIn(opening link: String) {
        tapSignInWithApple()
        openChatsTab()
        relaunch(opening: link, keepingSession: true)
    }

    /// Opens the invite link sheet from the info screen's bar and answers the link it shows.
    @MainActor
    private func openInviteLinkSheet() -> XCUIElement {
        let action = app.buttons["group-chat-invite-link"]
        XCTAssertTrue(action.waitForExistence(timeout: 10), "every member reaches the chat's invite link")
        action.tap()
        let link = app.staticTexts["invite-link-value"]
        XCTAssertTrue(link.waitForExistence(timeout: 10), "the sheet shows the link")
        return link
    }

    /// The owner sees the link in full, hands it to the system's share, copies it and resets it to another; a
    /// member sees the link and no reset.
    @MainActor
    func testTheOwnerResetsTheInviteLinkAndAMemberOnlySharesIt() {
        createChat(named: "Sunday five")
        openInfo()
        let link = openInviteLinkSheet()
        let first = link.label
        XCTAssertTrue(first.hasPrefix(Self.linkPrefix) && first.count == Self.linkPrefix.count + 22, "the whole link: \(first)")
        XCTAssertTrue(labelled("Anyone with the link can join this chat.").exists)
        let share = app.buttons["invite-link-share"]
        XCTAssertTrue(share.exists, "the link can be passed on")
        share.tap()
        assertTheSystemShareIsUp("one tap on Share raises the system's share")
        closeTheSystemShare()
        XCTAssertTrue(link.waitForExistence(timeout: 5), "over the sheet, which stands")

        let copy = app.buttons["invite-link-copy"]
        copy.tap()
        XCTAssertTrue(waitUntil(copy, holds: "label == %@", "Copied"), "the button confirms the copy in place")

        let reset = app.buttons["invite-link-reset"]
        XCTAssertTrue(reset.waitForExistence(timeout: 5), "the owner may reset the link")
        reset.tap()
        XCTAssertTrue(labelled("Reset the invite link?").waitForExistence(timeout: 5))
        let whatEnds = "Every link to this chat stops working."
        XCTAssertTrue(app.alerts.firstMatch.staticTexts[whatEnds].exists, "the question says a reset ends every link")
        confirm("Reset link")
        XCTAssertTrue(waitUntil(link, holds: "label != %@", first, timeout: 10), "the reset shows another link")
        XCTAssertTrue(link.label.hasPrefix(Self.linkPrefix))
        app.buttons["invite-link-done"].tap()
        XCTAssertTrue(link.waitForNonExistence(timeout: 5))

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.descendants(matching: .any)["chat-composer"].waitForExistence(timeout: 10))
        app.navigationBars.buttons.firstMatch.tap()
        openRoom(MockIDs.fridayPadelRow, titled: "Friday padel")
        openInfo()
        let asked = openInviteLinkSheet().label
        XCTAssertTrue(asked.hasPrefix(Self.linkPrefix) && asked.count == Self.linkPrefix.count + 22, "a member reads a link")
        XCTAssertNotEqual(asked, Self.fridayPadelLink, "one made for this ask, never a link somebody else was answered")
        XCTAssertTrue(app.buttons["invite-link-copy"].exists)
        XCTAssertFalse(app.buttons["invite-link-reset"].exists, "resetting is the owner's")
    }

    /// The link alone joins nothing: the sheet names the chat and asks; the tap joins, and the chat opens and is
    /// listed on Chats.
    @MainActor
    func testAnInviteLinkOpensTheJoinSheetAndJoiningOpensTheChat() {
        relaunchSignedIn(opening: Self.runnersLink)

        let join = app.buttons["join-chat-submit"]
        XCTAssertTrue(join.waitForExistence(timeout: 20), "the link opens the join sheet over the shell")
        XCTAssertTrue(app.staticTexts["Morning runners"].waitForExistence(timeout: 5))
        XCTAssertTrue(labelled("Group chat · 3 members").exists)
        XCTAssertEqual(join.label, "Join chat")
        join.tap()

        XCTAssertTrue(app.navigationBars["Morning runners"].waitForExistence(timeout: 10), "the joined chat opens")
        XCTAssertTrue(app.descendants(matching: .any)["chat-composer"].waitForExistence(timeout: 10))
        XCTAssertTrue(join.waitForNonExistence(timeout: 5), "the sheet closed")
        app.navigationBars.buttons.firstMatch.tap()
        let row = app.buttons[Self.runnersRow]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Chats lists the joined chat")
        XCTAssertTrue(row.label.contains("Group chat · 4 members"), "the caller counts: \(row.label)")
    }

    /// A guest is asked to sign in first; the link is kept, and the join sheet follows the sign-in.
    @MainActor
    func testAGuestSignsInFirstAndTheJoinSheetFollows() {
        relaunch(opening: Self.runnersLink, keepingSession: false, extra: ["-start-as-guest"])

        let apple = app.buttons["Continue with Apple"]
        XCTAssertTrue(apple.waitForExistence(timeout: 20), "a guest is asked to sign in first")
        let join = app.buttons["join-chat-submit"]
        XCTAssertFalse(join.exists, "nothing is offered before the sign-in")
        apple.tap()

        XCTAssertTrue(join.waitForExistence(timeout: 20), "the join sheet follows the sign-in")
        XCTAssertTrue(app.staticTexts["Morning runners"].waitForExistence(timeout: 5))
        join.tap()
        XCTAssertTrue(app.navigationBars["Morning runners"].waitForExistence(timeout: 10), "the joined chat opens")
    }

    /// Closing the sign-in drops the link: a later sign-in is not followed by a join nobody asked for any more.
    @MainActor
    func testClosingTheSignInDropsTheInviteLink() {
        relaunch(opening: Self.runnersLink, keepingSession: false, extra: ["-start-as-guest"])
        let close = app.buttons["sign-in-close"]
        XCTAssertTrue(close.waitForExistence(timeout: 20), "a guest is asked to sign in first")
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 5))

        openHomeTab()
        tapSignInWithApple()
        openChatsTab()
        XCTAssertTrue(app.buttons[MockIDs.fridayPadelRow].waitForExistence(timeout: 10), "signed in, on Chats")
        XCTAssertFalse(app.buttons["join-chat-submit"].exists, "the dropped link asks for nothing")
        XCTAssertFalse(app.buttons[Self.runnersRow].exists)
    }

    /// A link that was reset, or whose chat is gone, says so and closes; nothing is joined.
    @MainActor
    func testADeadInviteLinkSaysItNoLongerWorks() {
        relaunchSignedIn(opening: Self.deadLink)

        let dead = app.descendants(matching: .any)["join-chat-dead"]
        XCTAssertTrue(dead.waitForExistence(timeout: 20), "the sheet says the link is dead")
        XCTAssertTrue(labelled("This invite link no longer works").exists)
        XCTAssertFalse(app.buttons["join-chat-submit"].exists, "there is nothing to join")
        app.buttons["Close"].firstMatch.tap()

        XCTAssertTrue(dead.waitForNonExistence(timeout: 5), "Close closes the sheet")
        openChatsTab()
        XCTAssertTrue(app.buttons[MockIDs.fridayPadelRow].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons[Self.runnersRow].exists)
    }
}
