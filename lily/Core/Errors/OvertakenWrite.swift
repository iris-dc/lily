import Foundation

/// A write the screen offered on what it knew and the backend refused because that has changed since. Each is a
/// state the screen catches up with, never a fault.
nonisolated enum OvertakenWrite: Equatable, Sendable, CaseIterable {
    /// `USER_NOT_FOUND` on an invite or on the people of a group chat: the caller shares no group, tournament, chat
    /// or event with the person any more, or the account is gone. The backend tells the two apart for nobody.
    case personOutOfReach
    /// `TRY_AGAIN` on a confirmation that named its score: the report standing is another one now.
    case reportChanged
    /// `LATER_MATCH_PLAYED` on a correction that would change a match's winner: the next match was played on it.
    case laterMatchPlayed
    /// `EVENT_STARTED` on an edit: the event began, so its start stays where it is.
    case eventBegan
}
