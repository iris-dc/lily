import Foundation
@testable import lily

/// A `BookingWriting` over another whose save and removal of the notes can be parked between their sending and
/// their answer, so a test can act while the write is out; every draft asked to be saved and every booking
/// whose notes were asked to be removed is recorded first. Every other write is the wrapped writer's.
@MainActor
final class HeldNotesWriter: BookingWriting, HoldsRequests {
    let hold = RequestHold()
    /// The drafts asked to be saved, in order, landed or not.
    private(set) var savedDrafts: [SessionNotesDraft] = []
    /// The bookings whose notes were asked to be removed, by id and in order, landed or not.
    private(set) var removedIDs: [String] = []
    private let writer: any BookingWriting

    init(_ writer: any BookingWriting) {
        self.writer = writer
    }

    func saveNotes(_ booking: Booking, _ draft: SessionNotesDraft) async -> Booking? {
        savedDrafts.append(draft)
        await hold.wait()
        return await writer.saveNotes(booking, draft)
    }

    func removeNotes(_ booking: Booking) async -> Booking? {
        removedIDs.append(booking.id)
        await hold.wait()
        return await writer.removeNotes(booking)
    }

    func request(_ request: BookingRequest) async -> Booking? { await writer.request(request) }

    func cancel(_ booking: Booking) async -> Booking? { await writer.cancel(booking) }

    func approve(_ booking: Booking, message: String?) async -> Booking? {
        await writer.approve(booking, message: message)
    }

    func decline(_ booking: Booking) async -> Booking? { await writer.decline(booking) }

    func review(_ booking: Booking, _ draft: ReviewDraft) async -> Bool { await writer.review(booking, draft) }

    func propose(_ booking: Booking, startsAt: Date) async -> Booking? {
        await writer.propose(booking, startsAt: startsAt)
    }

    func acceptProposal(_ booking: Booking) async -> Booking? { await writer.acceptProposal(booking) }

    func declineProposal(_ booking: Booking) async -> Booking? { await writer.declineProposal(booking) }

    func withdrawProposal(_ booking: Booking) async -> Booking? { await writer.withdrawProposal(booking) }
}

/// The notes' sheet over the fakes the booking writer runs on: the real writer behind one whose save and removal
/// can be held, the bookings boundary scripted, and what the sheet hands to the section that raised it recorded.
@MainActor
struct SessionNotesHarness {
    /// What a coach writes in the suites: blanks around the summary, which are not sent.
    static let draft = SessionNotesDraft(summary: "  We worked on the serve toss. ", homework: "Fifty tosses a day.")
    /// Who booked every seeded session.
    static let clientID = "u-piotr"

    let coaches = CoachHarness()
    let writer: HeldNotesWriter
    /// What a sheet handed on of each write that landed, a save or a removal, in order.
    let written = Recorded<SessionNotesWrite>()

    init() {
        writer = HeldNotesWriter(coaches.writer)
    }

    var repository: FakeBookingRepository { coaches.bookings }
    var logger: SpyLogger { coaches.logger }
    var presentedError: AppError? { coaches.errorCenter.current?.error }
    /// The bookings the sheets' writes answered, in order.
    var answers: [Booking] { written.values.map(\.answer) }

    /// A confirmed session someone booked with the test user as their coach, stored as the backend holds it;
    /// with `notes`, written an hour after it ended.
    @discardableResult
    func seedCoached(_ id: String = "c1", notes: SessionNotesDraft? = nil) -> Booking {
        let request = Booking.fixture(id: id,
                                      coach: .fixture(id: TestFixtures.user.id),
                                      bookerId: Self.clientID,
                                      bookerName: "Piotr")
        let session = request.approving(at: request.createdAt)
        let stored = notes.map { session.writingNotes($0, at: session.endsAt + .hour) } ?? session
        repository.stored[id] = stored
        return stored
    }

    /// The sheet for `booking`, as the section that raises it makes it.
    func makeViewModel(for booking: Booking) -> SessionNotesViewModel {
        SessionNotesViewModel(booking: booking, writer: writer, logger: logger, onWritten: written.record)
    }
}
