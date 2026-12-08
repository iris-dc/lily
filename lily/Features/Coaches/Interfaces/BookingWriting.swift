import Foundation

/// The booking writes every coaching screen shares, each run the way the app runs a write: a `TRY_AGAIN` repeated
/// once, an answer that was lost read back before anything is reported, the key event logged with ids only, the
/// caller's bookings and every sibling screen told of the change, and a failure reported to the shared popup. A
/// screen keeps its own busy flag and acts on the answer.
protocol BookingWriting {
    /// Asks a coach for a session. Answers the pending booking, or `nil` after a failure, which was reported.
    func request(_ request: BookingRequest) async -> Booking?
    /// Either side cancels a request or a confirmed session before its start. Answers the booking as it now stands,
    /// or `nil` after a failure, which was reported.
    func cancel(_ booking: Booking) async -> Booking?
    /// The coach confirms a request.
    func approve(_ booking: Booking) async -> Booking?
    /// The coach turns a request down.
    func decline(_ booking: Booking) async -> Booking?
    /// The booker reviews a finished session; answers whether the review is posted, a failure having been reported.
    func review(_ booking: Booking, _ draft: ReviewDraft) async -> Bool
}
