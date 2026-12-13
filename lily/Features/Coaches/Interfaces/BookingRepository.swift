import Foundation

/// Bookings boundary: asking a coach for a session, both sides' lists, the answers, a new time and the starts it
/// may take, the notes and the review. Every write answers what the backend now holds, and a repeat of a write
/// that already landed answers it again, a second proposal excepted, which the booking read back settles.
/// Failures arrive as `AppError`, ready for the popup.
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
    /// The coach confirms a request before its start. With a `message` the person who booked gets it in the
    /// conversation of the two, after the confirmation; a blank one counts as none, and a repeat of an approval
    /// that landed sends nothing more. A message the word filter refuses is `.contentRejected`, and nothing is
    /// approved.
    func approve(id: String, message: String?) async throws -> Booking
    /// The coach turns a request down before its start; the time is free again.
    func decline(id: String) async throws -> Booking
    /// Either side cancels a request or a confirmed session before its start; the time is free again.
    func cancel(id: String) async throws -> Booking
    /// The booker reviews an approved session that ended, once, inside the review window.
    func review(bookingID: String, _ draft: ReviewDraft) async throws -> CoachReview
    /// Proposes another start for the session, which keeps its length: either side of a confirmed session, the
    /// coach of a request, before the start and one proposal at a time. The time must be a start of the coach's
    /// hours that nobody else holds (`moveSlots` lists them): the booking's own half hours do not count, no lead
    /// is owed, and a coach who paused may still move the sessions they have. It is held until it is answered.
    /// A second proposal is `.proposalExists`, a time that cannot be had `.slotUnavailable`.
    func propose(id: String, startsAt: Date) async throws -> Booking
    /// The side that did not propose takes the new time: the session moves to it, and a request is approved by
    /// it. `proposalID` names the proposal the caller saw, so a newer one is never taken unseen: when another
    /// stands in its place, or none is left to accept, it is `.proposalNotFound` and nothing moves. A repeat
    /// after it landed answers the booking again.
    func acceptProposal(id: String, proposalID: String?) async throws -> Booking
    /// The side that did not propose keeps the session's time. `proposalID` names the proposal the caller saw:
    /// another one standing in its place is `.proposalNotFound`; with none standing the booking is answered
    /// again, whatever the call names.
    func declineProposal(id: String, proposalID: String?) async throws -> Booking
    /// The side that proposed takes its proposal back. With none standing the booking is answered again as it
    /// stands, which is at the proposed time when the other side accepted it first.
    func withdrawProposal(id: String) async throws -> Booking
    /// The coach writes, or replaces, the notes of a confirmed session that ended; `.bookingNotEnded` before,
    /// and `.bookingNotActive` for a booking that is no confirmed session or whose booker's account is gone.
    func saveNotes(id: String, _ draft: SessionNotesDraft) async throws -> Booking
    /// The coach takes the notes down, and nobody is told; a repeat with none answers the booking again.
    func removeNotes(id: String) async throws -> Booking
    /// The starts the booking could move to over `days` dates (1 to 14) from `day`, both in the coach's zone,
    /// for its two parties: the coach's hours for the booking's own length, with the half hours the booking
    /// itself holds free and no lead owed, whether or not the coach still takes new requests.
    func moveSlots(bookingID: String, from day: CalendarDay, days: Int) async throws -> CoachSlots
}
