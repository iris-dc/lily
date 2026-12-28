import Foundation

/// Who may do what on the event detail besides the join/leave control (`Participation`), decided in one place so the
/// pinned bar and its tests agree; the tournament's `TournamentPermissions` pattern. Guests get nothing. The host and
/// every participant open the room's chat (while the flag is on) and invite while the event has not started; a join
/// after the start stays the backend's to allow, so only the invites close. In a private group's game only the
/// group's members invite: a guest (somebody outside the group who came by an invite) plays and chats. A detail
/// reached from the room's own chat (`.fromChat`) offers no Open chat: the path would only cycle.
nonisolated struct EventPermissions: Equatable, Sendable {
    let canOpenChat: Bool
    let canInvite: Bool
}

/// The rule itself; in an extension so the memberwise init above stays synthesized.
nonisolated extension EventPermissions {
    init(event: SportEvent,
         userID: String?,
         now: Date,
         chatEnabled: Bool,
         context: GroupDetailContext = .standalone,
         isGuest: Bool = false) {
        // The room's members: the host and everyone who joined; from the room's own chat there is no chat to open.
        let isInvolved = userID != nil && (event.isHosted(by: userID) || event.participates)
        self.init(canOpenChat: chatEnabled && isInvolved && context == .standalone,
                  canInvite: isInvolved && !isGuest && event.startsAt > now)
    }
}
