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
    /// The coach confirms a request, with the message that goes to the person who booked or with none.
    func approve(_ booking: Booking, message: String?) async -> Booking?
    /// The coach turns a request down.
    func decline(_ booking: Booking) async -> Booking?
    /// The booker reviews a finished session; answers whether the review is posted, a failure having been reported.
    func review(_ booking: Booking, _ draft: ReviewDraft) async -> Bool
    /// Proposes `startsAt` as the session's new start. Answers the booking with its proposal, also when this
    /// very proposal stood already (sent again after its answer was lost), or `nil` after a failure, which was
    /// reported; the screen that offered the start then reads its starts again.
    func propose(_ booking: Booking, startsAt: Date) async -> Booking?
    /// The side that did not propose takes the new time `booking` carries, and no other: one that was replaced
    /// meanwhile is refused, reported and read back. Answers the booking at that time.
    func acceptProposal(_ booking: Booking) async -> Booking?
    /// The side that did not propose keeps the session's time, turning down the proposal `booking` carries and
    /// no other. Answers the booking without the proposal.
    func declineProposal(_ booking: Booking) async -> Booking?
    /// The side that proposed takes its proposal back. Answers the booking without it as it now stands: at its
    /// own time, or at the proposed one when the other side's accept came first.
    func withdrawProposal(_ booking: Booking) async -> Booking?
    /// The coach writes or edits the notes of a finished session. Answers the booking with the notes as stored.
    func saveNotes(_ booking: Booking, _ draft: SessionNotesDraft) async -> Booking?
    /// The coach takes the notes of a session down. Answers the booking without them.
    func removeNotes(_ booking: Booking) async -> Booking?
}
