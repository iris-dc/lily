import Foundation

/// `BookingWriting` over the booking writer that also keeps what a write answered for the caller as the booking's
/// coach. The writer puts a booking the caller booked into their bookings; one they coach has no store to go to,
/// only the change counter, so the Coaching pane behind the screen that wrote would show its older copy until it
/// had read its list again. Every write goes on to the writer unchanged; its answer is kept in `answers` with
/// the count the write moved the counter to. A write that was refused answers nothing here, and the pane reads
/// its list as before.
final class CoachSideBookingWriter: BookingWriting {
    private let writer: any BookingWriting
    private let answers: any CoachSideAnswers
    private let identity: any IdentityProvider
    private let changes: ChangeTracker

    init(writer: any BookingWriting, answers: any CoachSideAnswers, identity: any IdentityProvider, changes: ChangeTracker) {
        self.writer = writer
        self.answers = answers
        self.identity = identity
        self.changes = changes
    }

    /// A request is the booker's own: their bookings take it.
    func request(_ request: BookingRequest) async -> Booking? {
        await writer.request(request)
    }

    func cancel(_ booking: Booking) async -> Booking? {
        kept(await writer.cancel(booking))
    }

    func approve(_ booking: Booking, message: String?) async -> Booking? {
        kept(await writer.approve(booking, message: message))
    }

    func decline(_ booking: Booking) async -> Booking? {
        kept(await writer.decline(booking))
    }

    /// A review is the booker's alone.
    func review(_ booking: Booking, _ draft: ReviewDraft) async -> Bool {
        await writer.review(booking, draft)
    }

    func propose(_ booking: Booking, startsAt: Date) async -> Booking? {
        kept(await writer.propose(booking, startsAt: startsAt))
    }

    func acceptProposal(_ booking: Booking) async -> Booking? {
        kept(await writer.acceptProposal(booking))
    }

    func declineProposal(_ booking: Booking) async -> Booking? {
        kept(await writer.declineProposal(booking))
    }

    func withdrawProposal(_ booking: Booking) async -> Booking? {
        kept(await writer.withdrawProposal(booking))
    }

    func saveNotes(_ booking: Booking, _ draft: SessionNotesDraft) async -> Booking? {
        kept(await writer.saveNotes(booking, draft))
    }

    func removeNotes(_ booking: Booking) async -> Booking? {
        kept(await writer.removeNotes(booking))
    }

    /// Hands `answer` on, kept first when the caller is the booking's coach.
    private func kept(_ answer: Booking?) -> Booking? {
        if let answer, answer.role(of: identity.currentUserID) == .coach {
            answers.keep(answer, at: changes.version)
        }
        return answer
    }
}
