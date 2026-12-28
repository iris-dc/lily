import Foundation

nonisolated extension AppError {
    /// Normalises any thrown error into an `AppError`. It filters no cancellation itself: the paths into the popup do
    /// (`isCancellation`), the `ErrorCenter` funnel through its callers.
    static func wrapping(_ error: any Error) -> AppError {
        if let appError = error as? AppError { return appError }
        if (error as? URLError) != nil { return .network }
        return .unknown
    }

    /// `TRY_AGAIN` in either shape: the write is safe to repeat as it is.
    var asksForAnotherTry: Bool {
        switch self {
        case .tryAgain, .tryAgainLater: true
        default: false
        }
    }

    /// The backend's 429, a moment's throttle or an account's allowance used up: a state the screen shows, logged
    /// at warning like every expected refusal.
    var isRateLimit: Bool {
        if case .rateLimited = self { true } else { false }
    }

    /// What the backend may answer to any write, whatever it writes: the caller's allowance used up, and a name
    /// or a description it will not take (a link where none may stand, a name the service keeps for itself).
    /// States the screen shows, never faults.
    var isRefusalOfAnyWrite: Bool {
        isRateLimit || self == .contentRejected
    }

    /// The caller left mid-request (screen dismissed, task cancelled): not a failure, never shown.
    static func isCancellation(_ error: any Error) -> Bool {
        Task.isCancelled || error is CancellationError || (error as? URLError)?.code == .cancelled
    }
}
