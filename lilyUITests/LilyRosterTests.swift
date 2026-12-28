import XCTest

/// The group detail's roster, leave and report against the mock repositories: the owner's row actions (a promotion at
/// once, a removal after confirming), a plain member's rows without actions, a leave that takes the group off Home and
/// Chats without a refresh, a guest's Tournaments segment on a public group, and a member's report of the group. The
/// caller is a plain member of Kreuzberg Kickers and the owner of Sunday Padel Crew (Tom admin, Ines and Luca members,
/// Priya banned, 6 members); ids mirror `MockGroupFixtures`, identifiers `AccessibilityIdentifiers(+Groups|Moderation)`.
final class LilyRosterTests: LilyUITestCase {
    /// `MockInboxFixtures.inviteID`: Noor's invite into Climbing Buddies.
    private static let climbingInviteID = "01J8MOCKNB0000000000000004"

    /// A public group's detail stays after the leave, offering Join; Home and Chats drop the group at once, because
    /// the detail's write to Mine is what both draw.
    @MainActor
    func testLeavingAGroupFromTheDetailRemovesItFromHome() {
        tapSignInWithApple()
        openFromHome(app.buttons[MockIDs.kickersRow], segment: "Groups")
        let more = app.buttons["group-more"]
        XCTAssertTrue(more.waitForExistence(timeout: 10))
        more.tap()
        let leave = app.buttons["group-leave"]
        XCTAssertTrue(leave.waitForExistence(timeout: 5), "a member may leave")
        leave.tap()
        confirm("Leave group")
        XCTAssertTrue(app.buttons["group-join"].waitForExistence(timeout: 10), "a public group's detail stays, offering Join")

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Home"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons[MockIDs.kickersRow].waitForNonExistence(timeout: 10), "Home drops the group without a refresh")
        openChatsTab()
        XCTAssertTrue(app.buttons[MockIDs.kickersRow].waitForNonExistence(timeout: 10), "its room leaves Chats with it")
    }

    /// Climbing Buddies is private and entered by Noor's invite. Leaving it says what goes with it (its events
    /// follow the membership), and once the caller is out the detail has nothing left to show and closes.
    @MainActor
    func testLeavingAPrivateGroupSaysWhatGoesWithItAndClosesItsDetail() {
        tapSignInWithApple()
        openInbox()
        let accept = app.buttons["inbox-accept-\(Self.climbingInviteID)"]
        XCTAssertTrue(accept.waitForExistence(timeout: 10), "Noor's invite into Climbing Buddies waits in the inbox")
        tapAfterScrolling(accept, direction: .down)
        XCTAssertTrue(app.navigationBars["Climbing Buddies"].waitForExistence(timeout: 10), "the accept opens its chat")
        // The chat and the inbox under it hide the tab bar: back to the Chats root, where it stands.
        let chats = app.navigationBars["Chats"]
        for _ in 0..<3 where !chats.exists {
            app.navigationBars.buttons.firstMatch.tap()
            _ = chats.waitForExistence(timeout: 3)
        }
        XCTAssertTrue(chats.exists, "back on the Chats root")

        openFromHome(app.buttons[MockIDs.climbingRow], segment: "Groups")
        let more = app.buttons["group-more"]
        XCTAssertTrue(more.waitForExistence(timeout: 10))
        more.tap()
        let leave = app.buttons["group-leave"]
        XCTAssertTrue(leave.waitForExistence(timeout: 5), "a member may leave")
        XCTAssertFalse(app.buttons["group-pending-invites"].exists, "a plain member manages no invites")
        leave.tap()
        let question = app.alerts.firstMatch
        XCTAssertTrue(question.waitForExistence(timeout: 5), "leaving asks first")
        let whatGoes = "You'll leave its events and tournaments, and the ones you host or run in it will be cancelled."
        XCTAssertTrue(question.staticTexts[whatGoes].exists, "the question says what goes with a private group")
        confirm("Leave group")

        XCTAssertTrue(app.navigationBars["Home"].waitForExistence(timeout: 10),
                      "a private group's detail closes behind the caller")
        XCTAssertTrue(app.buttons[MockIDs.climbingRow].waitForNonExistence(timeout: 10), "Home drops the group")
    }

    @MainActor
    func testAnOwnerPromotesAMemberFromTheRosterMenu() {
        tapSignInWithApple()
        openFromHome(app.buttons[MockIDs.padelRow], segment: "Groups")
        openMembers()
        let makeAdmin = app.buttons["Make admin"]
        openContextMenu(on: app.buttons[MockIDs.inesMemberRow], until: makeAdmin)
        makeAdmin.tap()

        let promoted = app.buttons.matching(identifier: MockIDs.inesMemberRow)
            .matching(NSPredicate(format: "label CONTAINS %@", "Admin")).firstMatch
        XCTAssertTrue(promoted.waitForExistence(timeout: 10), "the row wears the Admin badge")
    }

    /// The header shows the group the backend answered, so the count follows the removal without a reload.
    @MainActor
    func testAnOwnerRemovesAMemberAfterConfirming() {
        tapSignInWithApple()
        openFromHome(app.buttons[MockIDs.padelRow], segment: "Groups")
        XCTAssertTrue(labelled("6 members").waitForExistence(timeout: 10), "the header counts the roster before the removal")
        openMembers()
        let luca = app.buttons[MockIDs.lucaMemberRow]
        let remove = app.buttons["Remove"]
        openContextMenu(on: luca, until: remove)
        remove.tap()
        confirm("Remove")

        XCTAssertTrue(luca.waitForNonExistence(timeout: 10), "the row is gone")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(labelled("5 members").waitForExistence(timeout: 10), "back on the detail, the header counts one fewer")
    }

    /// A plain member's long press on a row offers nothing: no menu is attached where the caller has no action, so
    /// the press is a tap and opens the person's profile. Pressed up to three times, since a slow runner can turn a
    /// press into a scroll.
    @MainActor
    func testAPlainMemberGetsNoActionsOnTheRoster() {
        tapSignInWithApple()
        openFromHome(app.buttons[MockIDs.kickersRow], segment: "Groups")
        openMembers()
        let dev = app.buttons[MockIDs.devMemberRow]
        scrollUntilHittable(dev)
        let profile = app.navigationBars["Dev"]
        var presses = 0
        while !profile.exists && presses < 3 {
            dev.press(forDuration: 1)
            XCTAssertFalse(app.buttons["Remove"].waitForExistence(timeout: 2), "a plain member removes nobody")
            XCTAssertFalse(app.buttons["Make admin"].exists)
            XCTAssertFalse(app.buttons["Ban"].exists)
            _ = profile.waitForExistence(timeout: 5)
            presses += 1
        }
        XCTAssertTrue(profile.exists, "without a menu the press is a tap: the profile opens and nothing lifts")
    }

    /// A public group's tournaments are open to anyone, so a guest gets the Events | Tournaments picker without Members.
    @MainActor
    func testAGuestSeesTheTournamentsSegmentOfAPublicGroup() {
        relaunchAsGuest()
        // Kickers heads the carousel's second column, which peeks in at the right edge far enough to tap.
        let kickers = app.buttons[MockIDs.kickersRow]
        XCTAssertTrue(kickers.waitForExistence(timeout: 10))
        kickers.tap()

        let picker = app.segmentedControls["group-section"]
        XCTAssertTrue(picker.waitForExistence(timeout: 10), "a public group offers a guest Events | Tournaments")
        XCTAssertFalse(app.buttons["people-row"].exists, "the roster is for signed-in callers")
        picker.buttons["Tournaments"].tap()
        XCTAssertTrue(app.buttons[MockIDs.kickersCupRow].waitForExistence(timeout: 10), "the segment lists the Kickers Cup")
    }

    /// A member's menu offers Report group; Send waits for a reason, the sheet thanks the caller and Done returns to the detail.
    @MainActor
    func testReportingAGroupThanksTheUser() {
        tapSignInWithApple()
        openFromHome(app.buttons[MockIDs.kickersRow], segment: "Groups")
        let more = app.buttons["group-more"]
        XCTAssertTrue(more.waitForExistence(timeout: 10))
        more.tap()
        let report = app.buttons["group-report"]
        XCTAssertTrue(report.waitForExistence(timeout: 5), "a member may report the group")
        report.tap()
        XCTAssertTrue(app.descendants(matching: .any)["report-comment"].waitForExistence(timeout: 10), "the report sheet opened")

        let submit = app.buttons["report-submit"]
        XCTAssertTrue(submit.waitForExistence(timeout: 5))
        XCTAssertFalse(submit.isEnabled, "Send waits for a reason")
        labelled("Spam").tap()
        assertBecomesEnabled(submit, "a picked reason enables Send")
        submit.tap()

        XCTAssertTrue(labelled("Thanks, we'll look into it").waitForExistence(timeout: 10), "the sheet thanks the caller")
        app.buttons["report-done"].tap()
        XCTAssertTrue(more.waitForExistence(timeout: 5), "Done returns to the detail")
    }

    // MARK: - Helpers

    @MainActor
    private func openMembers() {
        let members = app.buttons["people-row"]
        XCTAssertTrue(members.waitForExistence(timeout: 10))
        members.tap()
    }
}
