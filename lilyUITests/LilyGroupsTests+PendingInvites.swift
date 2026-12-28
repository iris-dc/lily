import XCTest

/// A group's invites that nobody answered yet. In its own file because `LilyGroupsTests.swift` is at SwiftLint's
/// size limits.
extension LilyGroupsTests {
    /// The owner's page of invites nobody answered yet, pushed from the group's menu: empty before any invite, a row
    /// per invite after (who, sent by whom, until when), and Withdraw, which asks in a centered alert and takes the
    /// row out.
    @objc @MainActor
    func testAnOwnerSeesAndWithdrawsAPendingInvite() {
        tapSignInWithApple()
        openFromHome(app.buttons[MockIDs.padelRow], segment: "Groups")
        openPendingInvites()
        XCTAssertTrue(app.staticTexts["No pending invites"].waitForExistence(timeout: 10), "nothing was sent yet")
        app.navigationBars.buttons.firstMatch.tap()

        let invite = app.buttons["group-invite"]
        XCTAssertTrue(invite.waitForExistence(timeout: 5))
        invite.tap()
        let send = app.buttons["invite-send-mock-user-marta"]
        XCTAssertTrue(send.waitForExistence(timeout: 10))
        send.tap()
        let sent = app.buttons.matching(identifier: "invite-send-mock-user-marta")
            .matching(NSPredicate(format: "label == %@", "Invited")).firstMatch
        XCTAssertTrue(sent.waitForExistence(timeout: 10), "the invite went out")
        app.buttons["Done"].tap()
        XCTAssertTrue(app.navigationBars["Invite people"].waitForNonExistence(timeout: 5))

        openPendingInvites()
        let row = app.descendants(matching: .any)[MockIDs.martaPendingInvite]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Marta's invite is pending")
        XCTAssertTrue(row.staticTexts["Marta"].exists)
        XCTAssertTrue(row.staticTexts["Invited by You"].exists, "the row says who sent it")
        let until = row.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Until ")).firstMatch
        XCTAssertTrue(until.exists, "and until when it stands")
        XCTAssertGreaterThan(until.frame.minY, row.staticTexts["Invited by You"].frame.maxY - 1, "on a line of its own")
        app.buttons[MockIDs.martaInviteWithdraw].tap()
        let question = app.alerts.firstMatch
        XCTAssertTrue(question.waitForExistence(timeout: 5), "the withdrawal asks first")
        XCTAssertTrue(question.staticTexts["Withdraw the invite for Marta?"].exists)
        confirm("Withdraw")

        XCTAssertTrue(row.waitForNonExistence(timeout: 10), "the row is gone")
        XCTAssertTrue(app.staticTexts["No pending invites"].waitForExistence(timeout: 5), "and the page says so")
    }

    /// The group's menu, then its Pending invites item, which only the owner and the admins are offered.
    @MainActor
    private func openPendingInvites() {
        let more = app.buttons["group-more"]
        XCTAssertTrue(more.waitForExistence(timeout: 10))
        more.tap()
        let item = app.buttons["group-pending-invites"]
        XCTAssertTrue(item.waitForExistence(timeout: 5), "the owner manages the group's invites")
        item.tap()
        XCTAssertTrue(app.navigationBars["Pending invites"].waitForExistence(timeout: 10), "the item pushes the page")
    }
}
