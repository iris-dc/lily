import Foundation

/// Who may do what on the tournament detail besides the matches (`MatchActions`) and the entry control
/// (`TournamentParticipation`), decided in one place so the menu, the header and the entries segment agree. Guests get
/// nothing. The organiser edits and cancels until the tournament is over, removes entries and is offered Start while
/// registration is open; the organiser and every entrant chat (while the flag is on) and invite until the deadline;
/// anyone signed in but the organiser reports; anyone signed in and not yet in may
/// join a team while registration is open, whatever the entry count, because joining a team adds no entry. A detail
/// reached from the room's own chat (`.fromChat`) offers no Open chat: the path would only cycle. Once registration
/// is over the room is a player's own to leave and to come back to, their entry untouched, and the organiser's to
/// take a player out of and to let them back into: a player who is out of it is offered no chat, and the way back
/// only where the chat was.
nonisolated struct TournamentPermissions: Equatable, Sendable {
    let canEdit: Bool
    let canCancel: Bool
    let canRemoveEntries: Bool
    let canOpenChat: Bool
    let canInvite: Bool
    let canReport: Bool
    /// Entries are members-level information, like a roster: shown to signed-in callers only.
    let showsEntries: Bool
    /// Start is offered to the organiser while registration is open, and enabled once enough entries are in.
    let showsStart: Bool
    let canStart: Bool
    /// Why Start is disabled, for the menu item's subtitle; `nil` while it is enabled or not offered.
    let startBlockedReason: String?
    let canJoinTeams: Bool
    /// A player in the room of a tournament past registration may leave its chat and keep their matches.
    let canLeaveRoom: Bool
    /// A player who is out of that room and was not taken out by the organiser may come back.
    let canRejoinRoom: Bool
    /// The organiser takes players out of that room, sees whom they took out and lets them back.
    let canRemoveFromRoom: Bool

    static let none = TournamentPermissions(canEdit: false,
                                            canCancel: false,
                                            canRemoveEntries: false,
                                            canOpenChat: false,
                                            canInvite: false,
                                            canReport: false,
                                            showsEntries: false,
                                            showsStart: false,
                                            canStart: false,
                                            startBlockedReason: nil,
                                            canJoinTeams: false,
                                            canLeaveRoom: false,
                                            canRejoinRoom: false,
                                            canRemoveFromRoom: false)

    /// Chat and invite live in the pinned bar, so the menu shows only when one of its own items does; the
    /// organiser's list of the players they took out of the chat is one, also once the tournament is over.
    var showsMenu: Bool { showsStart || canEdit || canCancel || canReport || canLeaveRoom || canRemoveFromRoom }
}

/// The rule itself; in an extension so the memberwise init above stays synthesized.
nonisolated extension TournamentPermissions {
    /// `room` is where the caller stands to the room; it is read only where the room is their own to leave
    /// (`Tournament.hasRoomOfItsOwn`), since anywhere else the room goes with the entry or the organiser's role.
    init(tournament: Tournament,
         userID: String?,
         now: Date,
         chatEnabled: Bool,
         context: GroupDetailContext = .standalone,
         room: TournamentRoomStanding = .member) {
        let role = TournamentRole(tournament: tournament, userID: userID)
        let signedIn = userID != nil
        let open = tournament.isRegistrationOpen(now: now)
        // The room's members: the organiser and every player in; from the room's own chat there is no chat to open.
        let isInvolved = role.isOrganizer || tournament.hasEntered
        let ownsRoom = chatEnabled && tournament.hasRoomOfItsOwn(for: userID)
        let isInRoom = isInvolved && (!ownsRoom || room == .member)
        let canEdit = role.isOrganizer && !tournament.status.isOver
        let showsStart = role.isOrganizer && tournament.status == .registration
        let startBlockedReason: String? = showsStart && !tournament.canStart
            ? AppBranding.Tournaments.startNeeds(tournament.format.minimumEntriesToStart, teamSize: tournament.teamSize)
            : nil
        self.init(canEdit: canEdit,
                  canCancel: canEdit,
                  canRemoveEntries: role.isOrganizer && tournament.status == .registration,
                  canOpenChat: chatEnabled && isInRoom && context == .standalone,
                  canInvite: isInvolved && open,
                  canReport: signedIn && !role.isOrganizer,
                  showsEntries: signedIn,
                  showsStart: showsStart,
                  canStart: showsStart && tournament.canStart,
                  startBlockedReason: startBlockedReason,
                  canJoinTeams: signedIn && !tournament.hasEntered && open && tournament.isTeam,
                  canLeaveRoom: ownsRoom && room == .member,
                  canRejoinRoom: ownsRoom && room == .left && context == .standalone,
                  canRemoveFromRoom: chatEnabled && role.isOrganizer && tournament.status.isPastRegistration)
    }
}
