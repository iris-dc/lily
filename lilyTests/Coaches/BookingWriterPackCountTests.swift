import Foundation
import Testing
@testable import lily

/// A write on a pack's session moves that pack's count in the caller's packs with it, on whichever side they
/// hold the pack, and costs that side no read: a request, a cancel and a decline that the write's own sending
/// answered. The fake packs boundary counts nothing, so a count that moved was moved by the write and a read
/// would put it back. What a write cannot know to be its own doing is in `BookingWriterPackReplayTests`.
@MainActor
struct BookingWriterPackCountTests {
    /// Before the fixture session's start, so a request for it still waits.
    nonisolated private static let now = Date(timeIntervalSince1970: 1_799_900_000)

    private let harness = CoachHarness()
    private let packRepository = FakePackRepository()
    private let packs: MyPacksStore
    private let writer: BookingWriter

    init() {
        packs = MyPacksStore(repository: packRepository,
                             identity: harness.identity,
                             changes: harness.changes,
                             errorCenter: harness.errorCenter,
                             logger: harness.logger,
                             now: { Self.now })
        writer = BookingWriter(repository: harness.bookings,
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

    /// The caller's approved pack with the fixture coach as the backend last counted it, read into the store.
    private func loadPack(used: Int) async {
        packRepository.stored["p-1"] = .active(id: "p-1", used: used)
        await packs.loadIfStale(as: .booker)
    }

    /// A request for the fixture session from that pack.
    private func requestFromPack() -> BookingRequest {
        bookings.packSizes = ["p-1": 5]
        var request = BookingRequest.fixture()
        request.packID = "p-1"
        return request
    }

    /// The session asked for is one fewer left at once, with no read; the same request answered again is the
    /// same session.
    @Test func aSessionAskedFromAPackIsOneFewerLeftAtOnce() async throws {
        await loadPack(used: 3)
        let request = requestFromPack()

        let booking = try #require(await writer.request(request))
        #expect(booking.packId == "p-1" && held?.used == 4 && held?.remaining == 1)
        await packs.loadIfStale(as: .booker)
        #expect(packRepository.listedRoles == [.booker], "the side is not read again for its own booking")

        #expect(await writer.request(request) != nil)
        #expect(held?.used == 4 && harness.errorCenter.current == nil, "answered again: no second session")
    }

    /// The side is fresh for the write's own change alone: one it had not read before is still owed a read.
    @Test func aChangeMadeElsewhereStillEarnsARead() async throws {
        await loadPack(used: 3)
        harness.changes.recordChange()

        _ = try #require(await writer.request(requestFromPack()))
        #expect(held?.used == 4)
        await packs.loadIfStale(as: .booker)
        #expect(packRepository.listedRoles == [.booker, .booker])
    }

    /// The caller's lists were read while the request was out: they hold the session already, counted in its
    /// pack. The answer that arrives after them adds nothing.
    @Test func aSessionTheListsReadWhileTheRequestWasOutIsNotCountedTwice() async throws {
        let request = requestFromPack()
        let landed = Booking.fixture(id: request.clientBookingId).takenFromPack(id: "p-1", sessions: 5)
        bookings.stored[landed.id] = landed
        await harness.myBookings.loadIfStale()
        await loadPack(used: 4)

        _ = try #require(await writer.request(request))
        #expect(held?.used == 4 && harness.myBookings.bookings.count == 1)
    }

    @Test func aCancelledSessionIsBackInThePack() async throws {
        let session = Booking.fixture().takenFromPack(id: "p-1", sessions: 5)
        bookings.stored[session.id] = session
        await loadPack(used: 4)

        let cancelled = try #require(await writer.cancel(session))
        #expect(cancelled.status == .cancelled && held?.used == 3 && held?.remaining == 2)
        await packs.loadIfStale(as: .booker)
        #expect(packRepository.listedRoles == [.booker])
    }

    /// On the coach's side: an approval leaves the count, since the request counted already; a decline gives the
    /// session back to the client's pack.
    @Test func theCoachsAnswersMoveTheClientsPack() async throws {
        let coach = Coach.fixture(id: TestFixtures.user.id)
        let first = Booking.fixture(coach: coach, bookerId: "u-mia").takenFromPack(id: "p-9", sessions: 5)
        let second = Booking.fixture(id: "b-2", coach: coach, bookerId: "u-mia").takenFromPack(id: "p-9", sessions: 5)
        bookings.stored = [first.id: first, second.id: second]
        packRepository.stored["p-9"] = .active(id: "p-9", coach: coach, bookerId: "u-mia", used: 2)
        await packs.loadIfStale(as: .coach)

        #expect(await writer.approve(first)?.status == .approved)
        #expect(packs.pack(id: "p-9")?.used == 2)
        #expect(await writer.decline(second)?.status == .declined)
        #expect(packs.pack(id: "p-9")?.used == 1 && packs.packs(as: .booker).isEmpty)
        await packs.loadIfStale(as: .coach)
        #expect(packRepository.listedRoles == [.coach], "two changes, both its own")
    }

    /// A write the backend refused because the booking had moved reads it back. What was read says how the
    /// booking stands, not since when, and the packs' list is read apart from the bookings': here it was read
    /// after the coach declined, so the session is back in the pack already. Nothing is given back twice, and
    /// the side reads again for the change.
    @Test func aRefusedWriteThatReadTheBookingBackLeavesThePackToItsNextRead() async {
        let seen = Booking.fixture().takenFromPack(id: "p-1", sessions: 5)
        bookings.stored[seen.id] = seen.declining(at: Self.now)
        await loadPack(used: 3)
        bookings.writeError = AppError.bookingNotPending

        #expect(await writer.cancel(seen) == nil)
        #expect(harness.errorCenter.current?.error == .bookingNotPending && held?.used == 3)
        await packs.loadIfStale(as: .booker)
        #expect(packRepository.listedRoles == [.booker, .booker], "the booking that was read back is a change to read for")
    }

    /// A session asked for by itself, or one of a pack the side does not hold, moves nothing, and the packs
    /// are read again as after any change to a booking.
    @Test func aSessionOfNoPackTheSideHoldsLeavesThePacksToTheirNextRead() async throws {
        await loadPack(used: 3)

        _ = try #require(await writer.request(.fixture()))
        bookings.packSizes = ["p-2": 5]
        var elsewhere = BookingRequest.fixture(clientBookingId: "b-2")
        elsewhere.packID = "p-2"
        _ = try #require(await writer.request(elsewhere))

        #expect(held?.used == 3 && packs.packs(as: .booker).count == 1)
        await packs.loadIfStale(as: .booker)
        #expect(packRepository.listedRoles == [.booker, .booker])
    }

    /// A request whose start has passed holds no session, as the backend counts: a cancel of it gives nothing
    /// back twice.
    @Test func aSessionCountsAsTheBackendCountsIt() async {
        let pack = SessionPack.active(id: "p-1", used: 2)
        packRepository.stored["p-1"] = pack
        await packs.loadIfStale(as: .booker)
        let expired = Booking.fixture(startsAt: Self.now - .hour).takenFromPack(id: "p-1", sessions: 5)
        let answers = packs.listAnswers(as: .booker)

        let version = harness.changes.version
        packs.countSession(expired.cancelling(by: .booker), was: expired, sentAfter: answers, recordedAfter: version)
        #expect(held?.used == 2, "neither holds a session")
        packs.countSession(expired, was: nil, sentAfter: answers, recordedAfter: harness.changes.version)
        #expect(held?.used == 2)

        harness.identity.currentUserID = nil
        let session = Booking.fixture().takenFromPack(id: "p-1", sessions: 5)
        packs.countSession(session, was: nil, sentAfter: answers, recordedAfter: harness.changes.version)
        #expect(held?.used == 2, "a guest holds no pack")
    }
}
