import Foundation

/// An action of the tournament detail waiting for the caller's word, with the words the dialog uses: cancelling,
/// leaving and removing an entry or a player are destructive; starting draws the matches and closes registration for
/// good. Leaving the chat of a started tournament and taking a player out of it say what stays: the place in the
/// tournament and the matches. Letting a player back says what it does not do: nobody is put back or told.
nonisolated enum TournamentConfirmation: Hashable, Identifiable, Sendable {
    case cancel
    case leave
    case start
    case removeEntry(TournamentEntry)
    case removePlayer(EntryMember, entryID: String)
    /// The caller leaves the chat of a tournament past registration.
    case leaveRoom
    /// The organiser takes a player out of that chat, until they let them back.
    case removeFromRoom(EntryMember)
    /// The organiser takes that removal back: the player may rejoin by themselves.
    case letBackIntoRoom(RoomRemoval)

    var id: Self { self }

    private typealias Copy = AppBranding.Tournaments

    func title(name: String) -> String {
        switch self {
        case .cancel: Copy.cancelConfirmation(name: name)
        case .leave: Copy.leaveConfirmation(name: name)
        case .start: Copy.startConfirmationTitle(name: name)
        case .removeEntry(let entry): Copy.removeEntryConfirmation(name: entry.name)
        case .removePlayer(let member, _): Copy.removePlayerConfirmation(name: member.displayName)
        case .leaveRoom: Copy.Room.leaveConfirmation
        case .removeFromRoom(let member): Copy.Room.removeConfirmation(name: member.displayName)
        case .letBackIntoRoom(let removal): Copy.Room.letBackConfirmation(name: removal.displayName)
        }
    }

    /// The line under the title: the start names the entries that are in ("4 of 8 teams"), the chat's say what
    /// the person keeps, or how they come back.
    func message(entries: String) -> String? {
        switch self {
        case .start: Copy.startConfirmationMessage(entries: entries)
        case .leaveRoom: Copy.Room.leaveMessage
        case .removeFromRoom: Copy.Room.removeMessage
        case .letBackIntoRoom: Copy.Room.letBackMessage
        case .cancel, .leave, .removeEntry, .removePlayer: nil
        }
    }

    var buttonTitle: String {
        switch self {
        case .cancel: Copy.cancel
        case .leave: Copy.leave
        case .start: Copy.start
        case .removeEntry: Copy.removeEntry
        case .removePlayer: Copy.removeFromTeam
        case .leaveRoom: Copy.Room.leave
        case .removeFromRoom: Copy.Room.remove
        case .letBackIntoRoom: Copy.Room.letBack
        }
    }

    var isDestructive: Bool {
        switch self {
        case .start, .letBackIntoRoom: false
        case .cancel, .leave, .removeEntry, .removePlayer, .leaveRoom, .removeFromRoom: true
        }
    }
}
