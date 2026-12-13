import Foundation

/// What a session's page offers in its grid, in the order it stands there. The grid takes as many as there are,
/// two to a row. The raw value names the action in its button's identifier.
nonisolated enum SessionAction: String, CaseIterable, Identifiable, Sendable {
    case message
    case directions
    case calendar
    /// Another start for the session, proposed to the other side.
    case newTime = "new-time"

    var id: String { rawValue }
}

nonisolated extension [SessionAction] {
    /// The grid's rows, `perRow` actions to each in order; what is left over stands in a last, shorter row.
    func rows(of perRow: Int) -> [[SessionAction]] {
        guard perRow > 0 else { return [] }
        return stride(from: 0, to: count, by: perRow).map { Array(self[$0..<Swift.min($0 + perRow, count)]) }
    }
}

/// The way out at a session page's foot.
nonisolated enum SessionCancel: Equatable, Sendable {
    /// A request the coach has not answered: withdrawn at the tap, since the coach gets no notice of it.
    case request
    /// A confirmed session: the other side is told and the time is freed, so it asks first.
    case session
}

/// A write that cannot be taken back, waiting for the caller's word.
nonisolated enum SessionConfirmation: String, Identifiable, Sendable {
    case cancelSession
    case declineRequest
    /// Turning down the new time the other side proposed.
    case declineProposal
    /// Taking back the new time the caller proposed.
    case withdrawProposal

    var id: String { rawValue }
}

nonisolated extension Booking {
    /// The grid's actions for the side `role` is on at `now`: the conversation whenever one can be offered, the
    /// way there and the calendar only while the session can still take place, and a new time for whoever may
    /// propose one.
    func sessionActions(as role: BookingRole, now: Date, offersChat: Bool) -> [SessionAction] {
        var actions: [SessionAction] = offersChat ? [.message] : []
        if !isOver(now: now) { actions += [.directions, .calendar] }
        if canPropose(as: role, now: now) { actions.append(.newTime) }
        return actions
    }

    /// What `role`'s side may call off before the start: either side a confirmed session, the person who booked
    /// their unanswered request. A coach answers a request instead.
    func sessionCancel(for role: BookingRole, now: Date) -> SessionCancel? {
        guard canCancel(now: now) else { return nil }
        if status == .approved { return .session }
        return role == .coach ? nil : .request
    }

    /// Whether the page offers Approve and Decline: to the coach, while the request can still be answered.
    func isAnswerable(by role: BookingRole, now: Date) -> Bool {
        role == .coach && canAnswer(now: now)
    }
}
