import Foundation

/// What the event detail offers the caller. Decided in one place so the control and its tests agree.
nonisolated enum Participation: Equatable, Sendable {
    /// Guests see no control; a game that has started offers none either (nothing left to join or leave).
    case hidden
    case join
    case leave
    /// No spots left and the caller is not in, so there is nothing to do; never for a game that allows extras.
    case full
    /// The host is in for good; neither join nor leave applies.
    case hosting

    /// Whether the control is a button of its own (join, leave, the full notice's disabled one); without one the
    /// detail's bar gives the primary slot to the chat.
    var offersAction: Bool {
        switch self {
        case .join, .leave, .full: true
        case .hidden, .hosting: false
        }
    }

    init(event: SportEvent, userID: String?, now: Date = .now) {
        guard let userID else {
            self = .hidden
            return
        }
        if event.isHosted(by: userID) {
            self = .hosting
        } else if event.startsAt <= now {
            self = .hidden
        } else if event.participates {
            self = .leave
        } else if event.isFull {
            self = .full
        } else {
            self = .join
        }
    }
}
