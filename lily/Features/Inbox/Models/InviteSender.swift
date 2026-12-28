import Foundation

/// Who sent an invite: the person an invite card's menu reports or blocks. The id doubles as the confirmation
/// alert's item identity.
nonisolated struct InviteSender: Hashable, Identifiable, Sendable {
    let id: String
    let name: String
}

nonisolated extension InboxItem {
    /// The sender of an invite into a group, a tournament or a game; `nil` for every other item.
    var inviteSender: InviteSender? {
        if let invite { return InviteSender(id: invite.inviterUserId, name: invite.inviterName) }
        if let tournamentInvite {
            return InviteSender(id: tournamentInvite.inviterUserId, name: tournamentInvite.inviterName)
        }
        if let eventInvite { return InviteSender(id: eventInvite.inviterUserId, name: eventInvite.inviterName) }
        return nil
    }

    /// Whose item this is, as the backend judges a block: an invite's sender, the other side of a booking or of
    /// a pack; `nil` for what the app itself wrote (a reminder, a cancelled game).
    var counterpartUserID: String? {
        if let booking { return booking.recipientRole == .coach ? booking.bookerId : booking.coachId }
        if let pack { return pack.recipientRole == .coach ? pack.bookerId : pack.coachId }
        return inviteSender?.id
    }
}
