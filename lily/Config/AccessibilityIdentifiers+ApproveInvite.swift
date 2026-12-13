import Foundation

/// Identifiers of the sheet a coach approves a request on; a UI test that reads one mirrors the literal by hand.
nonisolated extension AccessibilityIdentifiers {
    /// Who asks for what and when, the invitation's field, the switch that keeps it as the usual text, and the
    /// two approvals.
    static let approveInviteSummary = "approve-invite-summary"
    static let approveInviteText = "approve-invite-text"
    static let approveInviteSaveUsual = "approve-invite-save-usual"
    static let approveInviteSend = "approve-invite-send"
    static let approveInviteWithoutMessage = "approve-invite-without-message"
}
