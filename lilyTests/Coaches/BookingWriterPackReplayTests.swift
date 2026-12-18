import Foundation
import Testing
@testable import lily

/// What a write on a pack's session cannot know to be its own doing leaves the pack's count alone and its side
/// to be read: a booking answered again after nobody learnt what became of the first sending, one answered
/// while a list of the packs was taken in, and one answered as the other side left it. The packs' lists are
/// read apart from the bookings', so the list may count such a session already. The fake packs boundary counts
/// nothing: a test sets what the backend would answer.
@MainActor
struct BookingWriterPackReplayTests {
    /// Before the fixture session's start, so a request for it still waits.
    nonisolated private static let now = Date(timeIntervalSince1970: 1_799_900_000)

    private let harness = CoachHarness()
    private let packRepository = FakePackRepository()
    private let writes: HeldBookingRepository
    private let packs: MyPacksStore
    private let writer: BookingWriter

    init() {
        writes = HeldBookingRepository(harness.bookings)
        packs = MyPacksStore(repository: packRepository,
                             identity: harness.identity,
                             changes: harness.changes,
                             errorCenter: harness.errorCenter,
                             logger: harness.logger,
                             now: { Self.now })
        writer = BookingWriter(repository: writes,
                               store: harness.myBookings,
                               packs: packs,
                               changes: harness.changes,
                               identity: harness.identity,
                               errorCenter: harness.errorCenter,
                               logger: harness.logger,
                               tryAgainDelay: .zero)
    }

    private var bookings: FakeBookingRepository { harness.bookings }
    private var held: SessionPack? { packs.pack(id: "p-1") }

    /// The caller's approved pack as the backend counts it from now on, read into the store.
    private func readPack(used: Int) async {
        packRepository.stored["p-1"] = .active(id: "p-1", used: used)
        await packs.reload(as: .booker)
    }

    private func requestFromPack() -> BookingRequest {
        bookings.packSizes = ["p-1": 5]
        var request = BookingRequest.fixture()
        request.packID = "p-1"
        return request
    }

    /// The side is read once more, for the change the write recorded.
    private func expectTheSideReadsAgain(after reads: Int) async {
        await packs.loadIfStale(as: .booker)
        #expect(packRepository.listedRoles.count == reads + 1, "the write's change is one the side reads for")
    }

    /// The request landed with its answer and the look for it both lost, and the caller's packs were read
    /// since: they count the session. Sent again under its id, the request is answered again, and the pack is
    /// not counted down a second time. The booking is in hand from then on: a cancel of it is the writer's
    /// own doing again, and gives the session back at once.
    @Test func aRequestAnsweredAgainAfterThePacksWereReadIsNotCountedTwice() async throws {
        await readPack(used: 3)
        let request = requestFromPack()
        bookings.lostAnswerError = AppError.network
        bookings.lookupError = AppError.network
        #expect(await writer.request(request) == nil && bookings.stored[request.clientBookingId] != nil)
        bookings.lookupError = nil
        await readPack(used: 4)

        let booking = try #require(await writer.request(request))
        #expect(held?.used == 4 && held?.remaining == 1, "the list had it already")
        await expectTheSideReadsAgain(after: 2)

        #expect(await writer.cancel(booking) != nil && held?.used == 3)
        await packs.loadIfStale(as: .booker)
        #expect(packRepository.listedRoles.count == 3, "its own change costs the side no read")
    }

    /// A list of the packs is taken in while the request is out: it may hold the session or not. The answer
    /// counts nothing on top of it.
    @Test func aListTakenInWhileTheRequestWasOutIsNotCountedOnTopOf() async {
        await readPack(used: 3)
        writes.requestHold.isEnabled = true
        let request = requestFromPack()
        let send = Task { await writer.request(request) }
        await settle { writes.requestHold.isHolding }
        await readPack(used: 4)
        writes.requestHold.release()

        #expect(await send.value != nil && held?.used == 4)
        await expectTheSideReadsAgain(after: 2)
    }

    /// The coach cancelled the session and the caller's packs were read since, while the card on screen still
    /// offered Cancel. The backend answers the booking as the coach left it: that is not this write's doing,
    /// and the session is not given back a second time.
    @Test func aCancelAnsweredAsTheOtherSideLeftItGivesNothingBackTwice() async throws {
        let session = Booking.fixture().takenFromPack(id: "p-1", sessions: 5)
        bookings.stored[session.id] = session.cancelling(by: .coach)
        bookings.cancellingSide = .coach
        await readPack(used: 3)

        let answered = try #require(await writer.cancel(session))
        #expect(answered.cancelledBy == .coach && held?.used == 3)
        await expectTheSideReadsAgain(after: 1)
    }

    /// A cancel landed with its answer and the read-back both lost, and the packs were read since. Sent again,
    /// it is answered as cancelled already: the session went back with the first sending, not with this one.
    @Test func aCancelAnsweredAgainAfterNobodyLearntItsOutcomeGivesNothingBackTwice() async throws {
        let session = Booking.fixture().takenFromPack(id: "p-1", sessions: 5)
        bookings.stored[session.id] = session
        await readPack(used: 4)
        bookings.lostAnswerError = AppError.network
        bookings.lookupError = AppError.network
        #expect(await writer.cancel(session) == nil && bookings.stored[session.id]?.status == .cancelled)
        bookings.lookupError = nil
        await readPack(used: 3)

        let answered = try #require(await writer.cancel(session))
        #expect(answered.status == .cancelled && held?.used == 3)
        await expectTheSideReadsAgain(after: 2)
    }
}
