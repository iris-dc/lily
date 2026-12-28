import Foundation

/// The invites into a group that nobody answered yet, for its owner and admins: listed, and withdrawn one person at
/// a time. Failures arrive as `AppError`, ready for the popup; anyone below an admin is refused (`FORBIDDEN`).
protocol PendingInviteRepository {
    /// Newest first, never paged; an invite whose invitee's account is gone is left out. `nil` from a backend that
    /// does not serve the list yet.
    func pendingInvites(groupID: String) async throws -> [PendingInvite]?
    /// Ends the invite pending for the person where it stands; nothing pending for them is no failure.
    func withdrawInvite(groupID: String, userID: String) async throws
}
