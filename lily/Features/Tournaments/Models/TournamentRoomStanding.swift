import Foundation

/// Where a player stands to the room of a tournament once registration is over. Until then the room goes with the
/// entry; after it the room is left and come back to on its own, the entry and the matches untouched.
nonisolated enum TournamentRoomStanding: Equatable, Sendable {
    /// In the room, or nothing says otherwise.
    case member
    /// Out of it and free to come back: they left by themselves, or nothing tells how they came to be out.
    case left
    /// They were taken out, and a return was refused: the way back is the organiser's to give, not theirs.
    case removed
}

/// What a detail knows of the room beyond what Mine holds: the caller's standing as the room last answered it or as
/// a write on this screen left it, and, for the organiser, the players they took out of it.
nonisolated struct TournamentRoomState: Equatable, Sendable {
    /// `nil` until the room was asked or the caller left, came back or was refused on this screen.
    var read: TournamentRoomStanding?
    /// The organiser's own removals from the chat that still stand, the latest first, as the backend last listed
    /// them and as this screen's removals and undos changed them since; `nil` until it listed them or one was
    /// made here. The detail's roster cannot say who is out of the chat, so this is what offers the way back
    /// and what stops a second removal.
    var removals: [RoomRemoval]?
    /// The last ask for that list failed: a screen with none to show says so and offers another try.
    var removalsUnavailable = false
    /// The caller left the chat on a detail reached from that chat: the screen closes with it, as a chat's info does.
    var closesScreen = false

    /// What the room answered. It says "out" for a departure and for a removal alike, and nothing of an organiser
    /// who let the caller back, so a removal learnt here stays until the reader asks again themselves: the return
    /// is then theirs to try once more, and a removal that still stands refuses it again.
    mutating func note(holdsCaller: Bool, askedByReader: Bool = false) {
        if holdsCaller {
            read = .member
        } else if read != .removed || askedByReader {
            read = .left
        }
    }

    /// The removal of `userID` that stands, if the organiser made one.
    func removal(of userID: String) -> RoomRemoval? {
        removals?.first { $0.userId == userID }
    }

    /// The backend's list replaces what the screen held: it is the truth of who is out by the organiser's hand.
    mutating func note(removals listed: [RoomRemoval]) {
        removals = listed.latestFirst
        removalsUnavailable = false
    }

    /// A removal made on this screen stands at once, before any list names it; one the list holds already keeps
    /// its own moment.
    mutating func noteRemoved(_ member: EntryMember, at moment: Date) {
        guard removal(of: member.userId) == nil else { return }
        let made = RoomRemoval(userId: member.userId, displayName: member.displayName, leftAt: moment)
        removals = ((removals ?? []) + [made]).latestFirst
    }

    /// An undo that landed: the person is out by a departure of their own from now on, and no removal's.
    mutating func noteLetBack(_ userID: String) {
        removals?.removeAll { $0.userId == userID }
    }
}

nonisolated extension Tournament {
    /// Whether the room is `userID`'s own to leave and to come back to: a player's, once registration is over. The
    /// organiser holds the room for as long as the tournament stands, and while registration is open a player's
    /// room goes with their entry.
    func hasRoomOfItsOwn(for userID: String?) -> Bool {
        userID != nil && hasEntered && !isOrganized(by: userID) && status.isPastRegistration
    }
}
