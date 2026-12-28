import Foundation

/// One row of `GET /api/groups/{id}/invites`: an invite into the group that nobody answered yet, as its owner and
/// admins see it. `id` is the invitee's inbox item; `inviterName` is absent once the sender's account is gone.
nonisolated struct PendingInvite: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let groupId: String
    let inviteeUserId: String
    let inviteeName: String
    let inviterUserId: String
    let inviterName: String?
    let createdAt: Date
    let expiresAt: Date

    /// Who sent it and until when it stands, a line each ("Invited by Noor", "Until 1 Jan 2027"): on one line beside
    /// the row's button the date was cut short. The sender is left out once gone.
    func captions(formattingDatesWith format: Date.FormatStyle) -> [String] {
        let until = AppBranding.Events.until(expiresAt.formatted(format))
        guard let inviterName else { return [until] }
        return [AppBranding.Groups.PendingInvites.invitedBy(name: inviterName), until]
    }
}
