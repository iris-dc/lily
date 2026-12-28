import Foundation

/// Events boundary. Join and leave return the event as the server now sees it, so screens show the real count.
protocol EventRepository {
    /// `position` lets the backend order `.upcoming` by relevance for the caller; it is sent rounded to about a
    /// kilometre and only for that scope. `nil` (unknown or `.joined`) keeps the backend's default order.
    /// The caller's own lists (`.joined`, `.past`) are paged: this answers their first page alone, and the lists
    /// themselves read through `page(of:after:)`.
    func events(in scope: EventScope, near position: Coordinate?) async throws -> [SportEvent]
    /// One page of the caller's own games: `.joined` from now on, soonest first, or `.past`, latest first. `cursor`
    /// is the `nextCursor` of the page before, `nil` for the first page. A page may hold fewer games than a full
    /// one, none even, and still name a next page, and a game whose start moved may come on two: the list ends
    /// where a page names no next. A scope that is not paged answers its whole list as the one page.
    func page(of scope: EventScope, after cursor: String?) async throws -> Page<SportEvent>
    /// One event as the server sees it now; throws `AppError.eventNotFound` when it is gone.
    func event(id: String) async throws -> SportEvent
    /// Who is in, the host first, then by join time; for signed-in callers who may read the event (guests see the count only).
    func participants(eventId: String) async throws -> [EventParticipant]
    /// Throws `AppError.eventRemoval(.removedByHost)` for somebody the host took out, until the host invites them back.
    func join(eventId: String) async throws -> SportEvent
    func leave(eventId: String) async throws -> SportEvent
    /// The host takes one person out of their own game, who cannot join again unless the host invites them; answers
    /// the event as the host now sees it. A repeat for somebody this host already removed answers the event as it
    /// is; somebody who is simply not in is `AppError.eventRemoval(.alreadyOut)`, and nobody is taken out of a
    /// game that has begun (`AppError.eventRemoval(.gameBegan)`).
    func removeParticipant(eventId: String, userId: String) async throws -> SportEvent
    /// Creates the event for the caller, who hosts it and is its first participant; answers the event as stored.
    /// Repeating a create with the same `EventDraft.clientId` answers the same event instead of a second one.
    func create(_ draft: EventDraft) async throws -> SportEvent
    /// Replaces every editable field of the caller's own event with the draft; the answer is the event as stored.
    func update(id: String, _ draft: EventDraft) async throws -> SportEvent
}
