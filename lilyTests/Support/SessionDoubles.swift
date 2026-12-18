import Foundation
@testable import lily

/// A `BookingRepository` over the scriptable fake whose read of one booking can be parked, and whose request for
/// one, and its writes about a new time. The answer is taken when the request is made and handed over when the
/// hold lifts, as a response that was on its way, so a test can act while a page's read or write is out and see
/// what an answer older than a write, or one that outlived its sheet, does.
@MainActor
final class HeldBookingRepository: BookingRepository, HoldsRequests {
    let fake: FakeBookingRepository
    /// Parks the read of one booking.
    let hold = RequestHold()
    /// Parks a request for a booking, which the fake has stored by then, as the backend commits before it answers.
    let requestHold = RequestHold()
    /// Parks a write about a new time (proposed, accepted, declined, withdrawn), stored by then as well.
    let proposalHold = RequestHold()

    init(_ fake: FakeBookingRepository) {
        self.fake = fake
    }

    func booking(id: String) async throws -> Booking {
        try await held(by: hold) { try await fake.booking(id: id) }
    }

    func request(_ request: BookingRequest) async throws -> Booking {
        try await held(by: requestHold) { try await fake.request(request) }
    }

    private func held(by hold: RequestHold, _ ask: () async throws -> Booking) async throws -> Booking {
        let answer: Result<Booking, any Error>
        do {
            answer = .success(try await ask())
        } catch {
            answer = .failure(error)
        }
        await hold.wait()
        return try answer.get()
    }

    func bookings(as role: BookingRole) async throws -> [Booking] {
        try await fake.bookings(as: role)
    }

    func approve(id: String, message: String?) async throws -> Booking {
        try await fake.approve(id: id, message: message)
    }

    func decline(id: String) async throws -> Booking {
        try await fake.decline(id: id)
    }

    func cancel(id: String) async throws -> Booking {
        try await fake.cancel(id: id)
    }

    func review(bookingID: String, _ draft: ReviewDraft) async throws -> CoachReview {
        try await fake.review(bookingID: bookingID, draft)
    }

    func propose(id: String, startsAt: Date) async throws -> Booking {
        try await held(by: proposalHold) { try await fake.propose(id: id, startsAt: startsAt) }
    }

    func acceptProposal(id: String, proposalID: String?) async throws -> Booking {
        try await held(by: proposalHold) { try await fake.acceptProposal(id: id, proposalID: proposalID) }
    }

    func declineProposal(id: String, proposalID: String?) async throws -> Booking {
        try await held(by: proposalHold) { try await fake.declineProposal(id: id, proposalID: proposalID) }
    }

    func withdrawProposal(id: String) async throws -> Booking {
        try await held(by: proposalHold) { try await fake.withdrawProposal(id: id) }
    }

    func saveNotes(id: String, _ draft: SessionNotesDraft) async throws -> Booking {
        try await fake.saveNotes(id: id, draft)
    }

    func removeNotes(id: String) async throws -> Booking {
        try await fake.removeNotes(id: id)
    }

    /// Parked by the fake's own hold for that read.
    func moveSlots(bookingID: String, from day: CalendarDay, days: Int) async throws -> CoachSlots {
        try await fake.moveSlots(bookingID: bookingID, from: day, days: days)
    }
}

/// Scriptable `RoomMessageSending`: every send is recorded with its room before it answers `result`; while
/// `holdsRequests`, a send parks until released.
@MainActor
final class FakeRoomMessageSender: RoomMessageSending, HoldsRequests {
    struct Sent: Equatable {
        let draft: MessageDraft
        let groupID: String
    }

    /// Whether the next sends go through; `false` is a failure the sender reported, answered as `failure`.
    var result = true
    /// What a send that does not go through failed with.
    var failure = AppError.network
    let hold = RequestHold()
    private(set) var sent: [Sent] = []

    func send(_ draft: MessageDraft, to group: SportGroup) async -> MessageSendOutcome {
        sent.append(Sent(draft: draft, groupID: group.id))
        await hold.wait()
        return result ? .sent : .failed(failure)
    }
}

/// A session's page over the fakes the bookings store and the booking writer run on, wired as the composition
/// root wires it: the page reads through a repository whose reads can be held, the writer writes to the fake
/// behind it, and both count their changes on one tracker.
@MainActor
struct SessionPageHarness {
    /// The fixture session's start, an hour long.
    static let start = Date(timeIntervalSince1970: 1_800_000_000)
    /// The other person of the bookings the caller coaches.
    static let clientID = "u-2"

    let coaches = CoachHarness()
    let conversations = FakeConversationStarter()
    /// The conversations a page handed on to be pushed over it.
    let opened = Recorded<SportGroup>()
    /// The pages of free starts a page handed on to be pushed over it.
    let newTimes = Recorded<NewTimeDestination>()
    /// Stands a day before the fixture session unless a test moves it.
    let clock = DateClock(start - .day)
    let reads: HeldBookingRepository

    init() {
        reads = HeldBookingRepository(coaches.bookings)
    }

    var repository: FakeBookingRepository { coaches.bookings }
    var navigation: AppNavigation { coaches.navigation }
    var presentedError: AppError? { coaches.errorCenter.current?.error }

    /// A booking the caller made with the fixture coach, stored as the backend would hold it.
    @discardableResult
    func seed(_ id: String = "session", approved: Bool = false, startsIn offset: TimeInterval = 0) -> Booking {
        store(Booking.fixture(id: id, startsAt: Self.start + offset), approved: approved)
    }

    /// A booking someone made with the caller as their coach.
    @discardableResult
    func seedAsCoach(_ id: String = "request", approved: Bool = false) -> Booking {
        repository.cancellingSide = .coach
        let request = Booking.fixture(id: id,
                                      coach: .fixture(id: TestFixtures.user.id, displayName: TestFixtures.displayName),
                                      bookerId: Self.clientID,
                                      bookerName: "Piotr",
                                      startsAt: Self.start)
        return store(request, approved: approved)
    }

    /// A confirmed session with a new time waiting, a day after its own, proposed by `side`: the caller's own
    /// booking, or with `coached` one the caller coaches.
    @discardableResult
    func seedProposed(by side: BookingRole, coached: Bool = false) -> Booking {
        let session = coached ? seedAsCoach(approved: true) : seed(approved: true)
        let proposed = session.proposed(by: side)
        repository.stored[proposed.id] = proposed
        return proposed
    }

    /// A booking writer over the repository whose writes about a new time can be parked (`reads.proposalHold`),
    /// on the stores and the counter the harness's own writer shares.
    func makeHeldWriter() -> BookingWriter {
        BookingWriter(repository: reads,
                      store: coaches.myBookings,
                      changes: coaches.changes,
                      identity: coaches.identity,
                      errorCenter: coaches.errorCenter,
                      logger: coaches.logger,
                      tryAgainDelay: .zero)
    }

    /// The page for `booking`, opened on the opener's copy of it unless `starting` is false; it writes through
    /// the harness's writer unless a test hands in another.
    func makeViewModel(for booking: Booking,
                       role: BookingRole = .booker,
                       starting: Bool = true,
                       writer: (any BookingWriting)? = nil) -> SessionPageViewModel {
        SessionPageViewModel(destination: SessionDestination(bookingID: booking.id, role: role),
                             starting: starting ? booking : nil,
                             repository: reads,
                             writer: writer ?? coaches.writer,
                             messaging: SessionMessenger(conversations: conversations, logger: coaches.logger, chatIsOn: true),
                             identity: coaches.identity,
                             changes: coaches.changes,
                             words: coaches.words,
                             errorCenter: coaches.errorCenter,
                             logger: coaches.logger,
                             now: { [clock] in clock.now },
                             places: coaches.places,
                             onConversation: opened.record,
                             onNewTime: newTimes.record)
    }

    private func store(_ request: Booking, approved: Bool) -> Booking {
        let booking = approved ? request.approving(at: Self.start - 2 * .day) : request
        repository.stored[booking.id] = booking
        return booking
    }
}
