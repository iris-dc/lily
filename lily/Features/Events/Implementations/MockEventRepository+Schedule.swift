import Foundation

#if DEBUG
/// The times the backend takes on a create and on an edit. Anything else it answers with a bare
/// `VALIDATION_FAILED`, each route's own fallback here.
extension MockEventRepository {
    /// A new game's times: a start ahead of now, a set finish after it, and both in the backend's window.
    func hasTimesInWindow(_ draft: EventDraft) -> Bool {
        let now = now
        guard draft.startsAt > now, Self.finishesAfterStart(draft) else { return false }
        return [draft.startsAt, draft.endsAt].compactMap(\.self).allSatisfy { InstantWindow.backend.admits($0, now: now) }
    }

    /// A set finish lies after the start at the second the backend stores.
    static func finishesAfterStart(_ draft: EventDraft) -> Bool {
        draft.endsAt.map { $0 > draft.startsAt && !InstantWindow.isSameSecond($0, draft.startsAt) } ?? true
    }

    /// An edit's times against the stored ones. A start sent back as it is stored stands whatever day it has
    /// become, so a game that began still takes a new title or place; its start moves no more (`EVENT_STARTED`, as
    /// the app's repository restates it for an edit). Before it began, a new start lies ahead of now in the window.
    /// The finish is kept as stored or lies in the window.
    func requireEditedSchedule(_ draft: EventDraft, of event: SportEvent) throws {
        let now = now
        if !InstantWindow.isKept(draft.startsAt, stored: event.startsAt) {
            guard event.startsAt > now else { throw AppError.overtaken(.eventBegan) }
            guard draft.startsAt > now, InstantWindow.backend.admits(draft.startsAt, now: now) else {
                throw AppError.eventUpdateFailed
            }
        }
        guard InstantWindow.backend.admits(draft.endsAt, keeping: event.endsAt, now: now) else {
            throw AppError.eventUpdateFailed
        }
    }

    /// Like the backend: an event's start moves `maxStartMovesPerDay` times within a day; the next move waits
    /// until the oldest of them is a day old, and an edit that keeps the start is never held to it.
    func requireStartMoveAllowed(_ draft: EventDraft, of event: SportEvent) throws {
        guard !InstantWindow.isKept(draft.startsAt, stored: event.startsAt) else { return }
        let counted = countedStartMoves(of: event.id)
        guard counted.count >= AppConfig.Events.maxStartMovesPerDay, let oldest = counted.first else { return }
        logger.info(.events, "Mock event \(event.id) had its start moved \(counted.count) times within a day; refused")
        throw AppError.startMovesSpent(retryAfter: .day - now.timeIntervalSince(oldest))
    }

    /// Counts a landed edit's move, as the backend's write does.
    func noteStartMove(from stored: Date, by draft: EventDraft, of eventID: String) {
        guard !InstantWindow.isKept(draft.startsAt, stored: stored) else { return }
        startMoves[eventID] = countedStartMoves(of: eventID) + [now]
    }

    /// The moves of the last day, oldest first.
    private func countedStartMoves(of eventID: String) -> [Date] {
        let now = now
        return (startMoves[eventID] ?? []).filter { now.timeIntervalSince($0) < .day }
    }
}
#endif
