import Foundation
import Testing
@testable import lily

/// The refusals a booking write expects: told once, logged at warning, never repeated or looked up, and where the
/// refusal says the screen was stale, settled by the booking as it now stands. And the two places where the mock's
/// bookings follow the backend's rules for a cancel and for a coach who is gone.
@MainActor
struct BookingRefusalTests {
    private let harness = CoachHarness()
    private var writer: BookingWriter { harness.writer }
    private var repository: FakeBookingRepository { harness.bookings }
    private var logger: SpyLogger { harness.logger }

    nonisolated private static let expected: [AppError] = [
        .slotUnavailable, .offerChanged, .offerNotFound, .coachNotFound,
        .bookingLimit, .cannotBookSelf, .rateLimited(retryAfter: 5400),
    ]

    /// The day's cap answers a `429` with hours to wait: one send, one popup, no lookup.
    @Test func aRequestOverTheDaysCapIsToldOnceAndNeverRepeated() async {
        repository.writeError = AppError.rateLimited(retryAfter: 5400)

        #expect(await writer.request(.fixture()) == nil)

        #expect(repository.requests.count == 1 && repository.lookedUpIDs.isEmpty)
        #expect(harness.errorCenter.current?.error == .rateLimited(retryAfter: 5400))
        #expect(logger.count(in: .ui, at: .info, mentioning: "Presenting error") == 1)
    }

    @Test(arguments: expected)
    func aRefusalTheScreenExpectsIsLoggedAsAWarning(refusal: AppError) async {
        repository.writeError = refusal

        #expect(await writer.request(.fixture()) == nil)

        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Create failed for booking") == 1)
        #expect(logger.count(in: .coaches, at: .error, mentioning: "Create failed for booking") == 0)
    }

    /// The answer and the look for the booking are both lost: the request may stand and hold the coach's time,
    /// so the lists and the grid are told to read again, as the pack writer tells them for the same case.
    @Test(arguments: [AppError.network, .bookingRequestFailed])
    func anUnknownOutcomeLeavesTheListsStale(lost: AppError) async {
        repository.lostAnswerError = lost
        repository.lookupError = AppError.network

        #expect(await writer.request(.fixture()) == nil)

        #expect(harness.changes.version == 1 && harness.errorCenter.current?.error == lost)
        #expect(repository.stored.count == 1, "it landed, and nobody here learnt it")
    }

    @Test func aFaultIsStillLoggedAsAnError() async {
        repository.writeError = AppError.unknown

        #expect(await writer.request(.fixture()) == nil)

        #expect(logger.count(in: .coaches, at: .error, mentioning: "Create failed for booking") == 1)
    }

    /// The coach's account went while the row still offered Rate: the refusal reads the booking back, which no
    /// longer can be reviewed, so the row and the prompt stop offering it.
    @Test func aReviewRefusedBecauseTheCoachIsGoneTakesTheBookingAsItNowStands() async {
        let session = Booking.reviewable(id: "b1")
        harness.myBookings.apply(session)
        let gone = Booking.fixture(id: "b1", startsAt: session.startsAt).withCoachGone()
            .approving(at: session.startsAt - .day)
            .read(by: .booker, now: session.endsAt + .hour)
        repository.stored["b1"] = gone
        repository.writeError = AppError.coachNotFound

        #expect(await writer.review(session, ReviewDraft(stars: 5)) == false)

        #expect(harness.errorCenter.current?.error == .coachNotFound && repository.lookedUpIDs == ["b1"])
        #expect(harness.myBookings.bookings.first?.isCoachDeleted == true)
        #expect(!harness.myBookings.bookings.contains { $0.canReview })
        #expect(logger.count(in: .coaches, at: .error, mentioning: "Reviewing booking b1") == 0)
    }

    /// As Laurel: a cancel is no answer, and a session with a coach whose account is gone cannot be reviewed.
    @Test func theMocksBookingsFollowTheBackendOnACancelAndOnACoachWhoIsGone() {
        let request = Booking.fixture(id: "b2")
        let answered = request.startsAt - .day
        #expect(request.cancelling(by: .booker).answeredAt == nil, "a withdrawn request was never answered")
        #expect(request.approving(at: answered).cancelling(by: .coach).answeredAt == answered, "the approval's stays")

        let finished = request.approving(at: answered)
        let after = finished.endsAt + .hour
        #expect(finished.read(by: .booker, now: after).canReview)
        let withGoneCoach = Booking.fixture(id: "b3").withCoachGone().approving(at: answered)
        #expect(!withGoneCoach.read(by: .booker, now: after).canReview)
    }
}
