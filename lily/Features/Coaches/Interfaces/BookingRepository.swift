import Foundation

/// Bookings boundary: asking a coach for a session, both sides' lists, the answers and the review. Every write
/// answers what the backend now holds, and a repeat of a write that already landed answers it again. Failures arrive
/// as `AppError`, ready for the popup.
protocol BookingRepository {
    /// Asks for a session; the answer is pending and holds its time. Repeating a request with the same
    /// `clientBookingId` and the same details answers the stored booking; other details under that id are
    /// `.bookingAlreadyRequested`.
    func request(_ request: BookingRequest) async throws -> Booking
    /// The caller's bookings on one side from `AppConfig.Coaches.bookingsLookback` before now onwards, by start.
    /// The coach's side carries `sessionsTogether`, and throws `.coachNotFound` for someone who is no coach.
    func bookings(as role: BookingRole) async throws -> [Booking]
    /// One booking, for its two parties alone; throws `.bookingNotFound` otherwise.
    func booking(id: String) async throws -> Booking
    /// The coach confirms a request before its start.
    func approve(id: String) async throws -> Booking
    /// The coach turns a request down before its start; the time is free again.
    func decline(id: String) async throws -> Booking
    /// Either side cancels a request or a confirmed session before its start; the time is free again.
    func cancel(id: String) async throws -> Booking
    /// The booker reviews an approved session that ended, once, inside the review window.
    func review(bookingID: String, _ draft: ReviewDraft) async throws -> CoachReview
}
