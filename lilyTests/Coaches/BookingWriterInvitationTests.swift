import Foundation
import Testing
@testable import lily

/// An approval with the coach's message through the booking writer: the message goes with the write as every
/// write goes, and never into the log.
@MainActor
struct BookingWriterInvitationTests {
    private static let message = "See you at the clubhouse door."

    private let harness = CoachHarness()
    private var writer: BookingWriter { harness.writer }
    private var repository: FakeBookingRepository { harness.bookings }
    private var logger: SpyLogger { harness.logger }

    /// A request someone else made of the test user as their coach.
    @discardableResult
    private func seedReceived(_ id: String = "r1") -> Booking {
        let booking = Booking.fixture(id: id, coach: .fixture(id: TestFixtures.user.id), bookerId: "u-piotr", bookerName: "Piotr")
        repository.stored[id] = booking
        return booking
    }

    @Test func anApprovalCarriesItsMessageTrimmedAndABlankOneAsNone() async throws {
        let approved = try #require(await writer.approve(seedReceived("r1"), message: "  \(Self.message)\n"))
        let blank = await writer.approve(seedReceived("r2"), message: "  ")
        let none = await writer.approve(seedReceived("r3"), message: nil)

        #expect(approved.status == .approved && blank?.status == .approved && none?.status == .approved)
        #expect(repository.approvedIDs == ["r1", "r2", "r3"] && repository.approvalMessages == [Self.message, nil, nil])
        #expect(harness.changes.version == 3 && harness.errorCenter.current == nil)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Booking r1 approved with a message") == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "approved without a message") == 2)
        #expect(!logger.entries.contains { $0.message.contains("clubhouse") }, "ids only: the text is not for the log")
    }

    /// A lost race repeats the approval as it was sent; the backend sends the message once, with the approval
    /// that lands.
    @Test func aLostRaceRepeatsTheApprovalWithItsMessage() async {
        let booking = seedReceived()
        repository.transientErrors = [.tryAgain]

        #expect(await writer.approve(booking, message: Self.message)?.status == .approved)
        #expect(repository.approvalMessages == [Self.message, Self.message] && harness.errorCenter.current == nil)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Booking r1 approved") == 1, "counted once")
    }

    /// The backend commits before it answers: an approval whose answer was lost is read off the booking, and
    /// nothing is sent a second time.
    @Test func anApprovalWhoseAnswerWasLostIsReadBack() async throws {
        let booking = seedReceived()
        repository.lostAnswerError = AppError.network

        let approved = try #require(await writer.approve(booking, message: Self.message))

        #expect(approved.status == .approved && repository.lookedUpIDs == ["r1"] && harness.errorCenter.current == nil)
        #expect(repository.approvalMessages == [Self.message])
        #expect(logger.count(in: .coaches, at: .info, mentioning: "landed despite") == 1)
    }

    /// A refusal that says nothing of the request (one write too many) approves nothing: the popup says why,
    /// and it is a state the sheet expects, logged at warning and never read back. The message itself is never
    /// a reason: it is stored as written.
    @Test func aRefusalThatIsNoNewsOfTheRequestApprovesNothing() async {
        let booking = seedReceived()
        let refusal = AppError.rateLimited(retryAfter: 60)
        repository.writeError = refusal

        #expect(await writer.approve(booking, message: Self.message) == nil)

        #expect(harness.errorCenter.current?.error == refusal && repository.lookedUpIDs.isEmpty)
        #expect(repository.stored["r1"]?.status == .pending && harness.changes.version == 0)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Approving booking r1 failed") == 1)
        #expect(logger.count(in: .coaches, at: .error) == 0)
        #expect(refusal.isBookingRefusal && !refusal.saysTheBookingMoved)
        // A link in a request's note or a review's text is refused the same way.
        #expect(AppError.contentRejected.isBookingRefusal && !AppError.contentRejected.saysTheBookingMoved)
    }

    /// The request was withdrawn meanwhile: the refusal is reported and the booking read back, so the screens
    /// behind show it as it stands.
    @Test func anApprovalOfARequestThatMovedIsReportedAndTheBookingReadBack() async {
        let booking = seedReceived()
        repository.stored["r1"] = booking.cancelling(by: .booker)
        repository.writeError = AppError.bookingNotPending

        #expect(await writer.approve(booking, message: Self.message) == nil)

        #expect(harness.errorCenter.current?.error == .bookingNotPending && repository.lookedUpIDs == ["r1"])
        #expect(harness.changes.version == 1, "the siblings are told of the booking as it stands")
        #expect(logger.count(in: .coaches, at: .info, mentioning: "approved") == 0)
    }
}
