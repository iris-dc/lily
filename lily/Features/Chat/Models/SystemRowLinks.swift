import Foundation

/// What a system row points at and what it changes: the repositories that answer the game behind an `event_created`
/// row and the tournament behind a tournament row, and the change counters the lists behind the chat reload on when
/// such a row arrives live.
struct SystemRowLinks {
    let events: any EventRepository
    let tournaments: any TournamentRepository
    let eventChanges: ChangeTracker
    let tournamentChanges: ChangeTracker
    let coachChanges: ChangeTracker

    /// A row announcing a game created elsewhere, a tournament's progress, a session asked of a coach and what
    /// became of it, or what became of a pack of sessions means the segments and lists behind this screen must
    /// reload (the coaches' lists and the packs read the same counter); a text message changes nothing.
    func recordChange(for kind: MessageKind) {
        if kind == .eventCreated {
            eventChanges.recordChange()
        } else if kind.isTournamentNote {
            tournamentChanges.recordChange()
        } else if kind.isCoachingNote {
            coachChanges.recordChange()
        }
    }
}
