import Foundation

/// How the detail of a game reads the failure of a join or a leave.
nonisolated extension AppError {
    /// Refusals (the 409s) that mean the event changed under the caller: the event read again shows why.
    var isParticipationConflict: Bool {
        switch self {
        case .eventFull, .alreadyJoined, .notAParticipant, .hostCannotLeave, .tryAgain, .tryAgainLater: true
        default: false
        }
    }

    /// Everything the backend answers a join or a leave with that the screen shows as a state of the game: a
    /// conflict, the host's removal of the caller, a game that is no longer there. None is a fault, and the last
    /// two leave nothing to read back.
    var isParticipationRefusal: Bool {
        isParticipationConflict || self == .eventRemoval(.removedByHost) || self == .eventNotFound
    }
}
