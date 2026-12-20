import Foundation

nonisolated extension AppError {
    /// Normalises any thrown error into an `AppError`. It filters no cancellation itself: the paths into the popup do
    /// (`isCancellation`), the `ErrorCenter` funnel through its callers.
    static func wrapping(_ error: any Error) -> AppError {
        if let appError = error as? AppError { return appError }
        if (error as? URLError) != nil { return .network }
        return .unknown
    }

    /// The caller left mid-request (screen dismissed, task cancelled): not a failure, never shown.
    static func isCancellation(_ error: any Error) -> Bool {
        Task.isCancelled || error is CancellationError || (error as? URLError)?.code == .cancelled
    }
}
