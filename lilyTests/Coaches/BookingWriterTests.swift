import Foundation
import Testing
@testable import lily

/// The booking writes as every screen makes them: the app's write patterns, the key events in the log, the caller's
/// bookings and the change counter kept in step.
@MainActor
struct BookingWriterTests {
    private let harness = CoachHarness()
    private var writer: BookingWriter { harness.writer }
    private var repository: FakeBookingRepository { harness.bookings }
    private var store: MyBookingsStore { harness.myBookings }
    private var logger: SpyLogger { harness.logger }

    /// A booking the test user made, stored as the backend holds it.
    @discardableResult
    private func seedOwn(_ id: String = "b1", approved: Bool = false) -> Booking {
        let request = Booking.fixture(id: id)
        let booking = approved ? request.approving(at: request.createdAt) : request
        repository.stored[id] = booking
        return booking
    }

    /// A request someone else made of the test user as their coach.
    @discardableResult
    private func seedReceived(_ id: String = "r1") -> Booking {
        let booking = Booking.fixture(id: id, coach: .fixture(id: TestFixtures.user.id), bookerId: "u-piotr", bookerName: "Piotr")
        repository.stored[id] = booking
        return booking
    }

    @Test func aRequestLandsInTheCallersBookingsAndIsLogged() async throws {
        let request = BookingRequest.fixture()
        let booking = try #require(await writer.request(request))

        #expect(booking.id == request.clientBookingId && booking.status == .pending && repository.requests == [request])
        #expect(store.bookings == [booking] && harness.changes.version == 1 && harness.errorCenter.current == nil)
        let created = logger.messages(in: .coaches, at: .info).mentioning("Booking created", booking.id)
        #expect(created.count == 1 && created.mentioning("coach-1", booking.offer.id).count == 1, "ids only")
    }

    /// A lost race is repeated once under the same id.
    @Test func aRequestThatLostARaceIsSentAgainOnce() async {
        repository.transientErrors = [.tryAgain]
        let request = BookingRequest.fixture()

        #expect(await writer.request(request) != nil)
        #expect(repository.requests == [request, request] && harness.errorCenter.current == nil)
    }

    /// The backend commits before it answers: after a lost answer the booking is looked up under its id, and one
    /// that is there and the caller's is the answer, with no popup.
    @Test func aRequestWhoseAnswerWasLostIsLookedUp() async throws {
        repository.lostAnswerError = AppError.network
        let request = BookingRequest.fixture()

        let booking = try #require(await writer.request(request))
        #expect(repository.lookedUpIDs == [request.clientBookingId] && store.bookings == [booking])
        #expect(harness.errorCenter.current == nil)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "landed", request.clientBookingId) == 1)

        repository.writeError = AppError.bookingRequestFailed
        let lost = BookingRequest.fixture(clientBookingId: "b00c1e00-0000-4000-8000-000000000009")
        #expect(await writer.request(lost) == nil, "nothing under that id: it did not land")
        #expect(harness.errorCenter.current?.error == .bookingRequestFailed && store.bookings.count == 1)
    }

    /// The earlier sending under this id landed with another note, and this one's answer is lost as well. The
    /// booking the look finds is not this request: the caller is told what the backend tells the same resend,
    /// their bookings are read again, and nothing counts as sent.
    @Test func aLookedUpBookingWithOtherDetailsIsNoReplay() async {
        let id = "b00c1e00-0000-4000-8000-000000000001"
        repository.stored[id] = Booking.fixture(id: id, note: "First note")
        repository.writeError = AppError.network

        #expect(await writer.request(.fixture(note: "Changed my mind")) == nil)

        #expect(repository.lookedUpIDs == [id] && harness.errorCenter.current?.error == .bookingAlreadyRequested)
        #expect(repository.listedRoles == [.booker] && store.bookings.map(\.note) == ["First note"])
        #expect(logger.count(in: .coaches, at: .info, mentioning: "landed") == 0, "it is no replay")
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "earlier sending", id) == 1)
    }

    /// A start that was just taken is reported, and the grids behind are told to reload.
    @Test func aTakenStartIsReportedAndInvalidatesTheGrid() async {
        repository.writeError = AppError.slotUnavailable

        #expect(await writer.request(.fixture()) == nil)
        #expect(harness.errorCenter.current?.error == .slotUnavailable && harness.changes.version == 1)
        #expect(repository.lookedUpIDs.isEmpty && store.bookings.isEmpty, "a refusal is never looked up")
    }

    /// The id was sent before with other details: the earlier request stands, the caller is told, and their
    /// bookings are read again so My sessions shows it.
    @Test func aReusedIdIsReportedAndTheBookingsAreReadAgain() async {
        seedOwn("b00c1e00-0000-4000-8000-000000000001")
        repository.writeError = AppError.bookingAlreadyRequested

        #expect(await writer.request(.fixture(note: "Changed my mind")) == nil)
        #expect(harness.errorCenter.current?.error == .bookingAlreadyRequested)
        #expect(repository.listedRoles == [.booker] && store.bookings.count == 1)
    }

    @Test func aGuestWritesNothing() async {
        harness.identity.currentUserID = nil
        let booking = seedOwn()

        #expect(await writer.request(.fixture()) == nil)
        #expect(await writer.cancel(booking) == nil)
        #expect(await writer.approve(booking) == nil)
        #expect(await writer.decline(booking) == nil)
        #expect(await writer.review(booking, ReviewDraft(stars: 5)) == false)
        #expect(repository.requests.isEmpty && repository.cancelledIDs.isEmpty && repository.reviews.isEmpty)
    }

    /// The booker's cancel: the answer replaces the booking in their list and the event is logged with its side.
    @Test func aCancelUpdatesTheCallersBookingsAndIsLogged() async throws {
        let booking = seedOwn(approved: true)
        await store.reload()

        let cancelled = try #require(await writer.cancel(booking))
        #expect(cancelled.status == .cancelled && cancelled.cancelledBy == .booker && repository.cancelledIDs == ["b1"])
        #expect(store.bookings == [cancelled] && harness.changes.version == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Booking b1 cancelled by the booker") == 1)
    }

    /// The coach's answers: nothing of the coach's is in the booker's list, so the siblings alone are told.
    @Test func theCoachsAnswersTellTheSiblings() async throws {
        let first = seedReceived("r1")
        let second = seedReceived("r2")
        repository.cancellingSide = .coach

        let approved = try #require(await writer.approve(first))
        let declined = try #require(await writer.decline(second))
        let cancelled = try #require(await writer.cancel(approved))

        #expect(approved.status == .approved && declined.status == .declined && cancelled.cancelledBy == .coach)
        #expect(repository.approvedIDs == ["r1"] && repository.declinedIDs == ["r2"] && repository.cancelledIDs == ["r1"])
        #expect(store.bookings.isEmpty && harness.changes.version == 3)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Booking r1 approved") == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Booking r2 declined") == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Booking r1 cancelled by the coach") == 1)
    }

    @Test func anAnswerThatLostARaceIsRepeatedOnce() async {
        let booking = seedReceived()
        repository.transientErrors = [.tryAgain]

        #expect(await writer.approve(booking)?.status == .approved)
        #expect(repository.approvedIDs == ["r1", "r1"] && harness.errorCenter.current == nil)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "lost a race") == 1)
    }

    /// An answer that was lost is read off the booking: landed, it is the answer and nothing is reported.
    @Test func anAnswerThatWasLostIsReadBack() async throws {
        let booking = seedReceived()
        repository.lostAnswerError = AppError.bookingActionFailed

        let approved = try #require(await writer.approve(booking))
        #expect(approved.status == .approved && repository.lookedUpIDs == ["r1"] && harness.errorCenter.current == nil)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "landed despite") == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Booking r1 approved") == 1, "counted once")

        repository.writeError = AppError.network
        #expect(await writer.decline(seedReceived("r2")) == nil, "the read-back shows it still pending")
        #expect(harness.errorCenter.current?.error == .network)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "declined") == 0)
    }

    /// A refusal that says the screen was stale is read back too, so the caller's list agrees with the backend
    /// before the popup; it is logged at warning, as a state the screen expects.
    @Test func aRefusalAStaleScreenEarnedShowsTheFreshBooking() async {
        let stale = seedOwn()
        await store.reload()
        repository.stored["b1"] = stale.declining(at: .now)
        repository.writeError = AppError.bookingNotActive

        #expect(await writer.cancel(stale) == nil)
        #expect(store.bookings.first?.status == .declined && harness.errorCenter.current?.error == .bookingNotActive)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Cancelling booking b1 failed") == 1)
        #expect(logger.count(in: .coaches, at: .error) == 0)
    }

    /// A fault is logged at error and read back only when it leaves the outcome unknown.
    @Test func aRefusalThatSaysNothingAboutTheBookingIsNotReadBack() async {
        let booking = seedReceived()
        repository.writeError = AppError.notYourBooking

        #expect(await writer.approve(booking) == nil)
        #expect(repository.lookedUpIDs.isEmpty && harness.errorCenter.current?.error == .notYourBooking)
        #expect(harness.changes.version == 0)
    }

    /// A review posted: the booking leaves the prompt, the coach's rating behind changed, the event is logged.
    @Test func aReviewMarksTheBookingAndIsLogged() async {
        let session = Booking.reviewable(id: "b1")
        repository.stored["b1"] = session
        await store.reload()
        let draft = ReviewDraft(stars: 4, tags: [.punctual], text: "Good")

        #expect(await writer.review(session, draft))
        #expect(repository.reviews.count == 1 && repository.reviews[0].bookingID == "b1" && repository.reviews[0].draft == draft)
        #expect(store.bookings.first?.reviewed == true && store.bookings.first?.canReview == false)
        #expect(harness.changes.version == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Review posted for booking b1", "coach-1") == 1)
        #expect(!logger.hasLine(in: .coaches, mentioning: "stars"), "ids only: a rating is not for the log")
    }

    /// A review whose answer was lost is read off the booking; one the backend refuses takes the booking's fresh
    /// state, so the prompt stops asking.
    @Test func aLostOrRefusedReviewIsSettledByTheBooking() async {
        let session = Booking.reviewable(id: "b1")
        repository.stored["b1"] = session
        await store.reload()
        repository.lostAnswerError = AppError.reviewFailed

        #expect(await writer.review(session, ReviewDraft(stars: 5)))
        #expect(harness.errorCenter.current == nil && store.bookings.first?.reviewed == true)

        let other = Booking.reviewable(id: "b2")
        repository.stored["b2"] = other.read(by: .booker, now: .distantFuture)
        store.apply(other)
        repository.writeError = AppError.reviewNotAllowed
        #expect(await writer.review(other, ReviewDraft(stars: 5)) == false)
        #expect(harness.errorCenter.current?.error == .reviewNotAllowed && !store.bookings.contains { $0.canReview })
    }
}
