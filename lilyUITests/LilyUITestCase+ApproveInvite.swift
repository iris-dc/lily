import XCTest

/// The sheet a coach approves a request on, mirrored by hand from `AccessibilityIdentifiers+ApproveInvite.swift`,
/// with its title.
enum ApproveInviteIDs {
    static let title = "Approve and invite"
    static let summary = "approve-invite-summary"
    static let text = "approve-invite-text"
    static let saveUsual = "approve-invite-save-usual"
    static let send = "approve-invite-send"
    static let withoutMessage = "approve-invite-without-message"
}

/// What every walk that taps Approve shares: the tap raises the invitation's sheet, and one of its two buttons
/// approves.
extension LilyUITestCase {
    /// The step after a tap on Approve, on a card of the Coaching pane or on a session's page: the invitation's
    /// sheet opens, one of its buttons approves ("Approve and send" with the text it opened on, or "Approve
    /// without a message"), and the sheet closes.
    @MainActor
    func approveOnTheInvitation(sendingTheMessage sends: Bool = true) {
        let sheet = app.navigationBars[ApproveInviteIDs.title]
        XCTAssertTrue(sheet.waitForExistence(timeout: 10), "Approve opens the invitation")
        let approval = app.buttons[sends ? ApproveInviteIDs.send : ApproveInviteIDs.withoutMessage]
        tapAfterScrolling(approval, "the invitation's sheet offers both approvals")
        XCTAssertTrue(sheet.waitForNonExistence(timeout: 10), "an approval closes the sheet")
    }

    /// The invitation's field, which a growing field exposes as a text view.
    @MainActor
    var invitationField: XCUIElement {
        let view = app.textViews[ApproveInviteIDs.text]
        return view.waitForExistence(timeout: 5) ? view : app.textFields[ApproveInviteIDs.text]
    }
}
