import Foundation
import Testing
@testable import lily

/// The mock's lapse, by Laurel's rule: from the second its start passes, a request that still waited reads
/// `expired` to both of its sides, on every read of it; the coach can no longer answer it (`409
/// BOOKING_STARTED`) and neither side can call it off (`409 BOOKING_NOT_ACTIVE`). The world stores nothing of
/// a lapse: the request stays as it was asked, and no refusal changes it.
@MainActor
struct MockLapseRulesTests {
    private typealias Fixtures = MockCoachFixtures

    /// The caller's request to Marta and Piotr's to the caller, which wait for the same hour.
    private func waiting(in world: MockCoachWorld) throws -> (own: Booking, clients: Booking) {
        let own = try #require(world.mock.storedBookings[Fixtures.callerPendingBookingID])
        let clients = try #require(world.mock.storedBookings[Fixtures.piotrRequestID])
        try #require(own.startsAt == clients.startsAt && own.status == .pending && clients.status == .pending)
        return (own, clients)
    }

    @Test func aRequestReadsExpiredToBothSidesFromTheSecondItsStartPasses() async throws {
        let world = MockCoachWorld(callerIsCoach: true)
        let mock = world.mock
        let (own, clients) = try waiting(in: world)

        world.clock.now = own.startsAt - 1
        #expect(try await mock.booking(id: own.id).status == .pending, "to its last second it waits")
        #expect(try await mock.booking(id: clients.id).status == .pending)

        world.clock.now = own.startsAt
        let asBooker = try await mock.booking(id: own.id)
        let asCoach = try await mock.booking(id: clients.id)
        #expect(asBooker.status == .expired && asCoach.status == .expired, "to the person who asked and to the coach")
        #expect(!asBooker.canCancel(now: world.clock.now) && !asCoach.canAnswer(now: world.clock.now))
        let taken = try await mock.bookings(as: .booker)
        let given = try await mock.bookings(as: .coach)
        #expect(taken.first { $0.id == own.id }?.status == .expired, "in the booker's list")
        #expect(given.first { $0.id == clients.id }?.status == .expired, "in the coach's list")

        #expect(mock.storedBookings[own.id] == own && mock.storedBookings[clients.id] == clients, "nothing is stored")
    }

    @Test func aLapsedRequestIsNeitherAnsweredNorCalledOff() async throws {
        let world = MockCoachWorld(callerIsCoach: true)
        let mock = world.mock
        let (own, clients) = try waiting(in: world)
        world.clock.now = own.startsAt

        await #expect(throws: AppError.bookingStarted) { try await mock.approve(id: clients.id, message: nil) }
        await #expect(throws: AppError.bookingStarted) { try await mock.approve(id: clients.id, message: "See you there") }
        await #expect(throws: AppError.bookingStarted) { try await mock.decline(id: clients.id) }
        await #expect(throws: AppError.bookingNotActive, "the booker's withdrawal") { try await mock.cancel(id: own.id) }
        await #expect(throws: AppError.bookingNotActive, "the coach's cancel") { try await mock.cancel(id: clients.id) }

        #expect(mock.storedBookings[own.id] == own && mock.storedBookings[clients.id] == clients, "a refusal changes nothing")
        #expect(mock.withdrawnAt.isEmpty && mock.sentInvitations[clients.id] == nil)
        #expect(try await mock.booking(id: own.id).status == .expired, "and it still reads expired")
        let rows = MockBookingRows(booking: own, invitation: nil, ended: []).postings(at: world.clock.now)
        #expect(rows.map { $0.row.name } == ["request", "expired"], "told as a lapse, never as a withdrawal")
    }

    /// A day on the same holds: the lapse is no moment that passes.
    @Test func theLapseHoldsHoweverLateItIsRead() async throws {
        let world = MockCoachWorld(callerIsCoach: true)
        let mock = world.mock
        let (own, clients) = try waiting(in: world)
        world.clock.now = own.startsAt + .day

        #expect(try await mock.booking(id: own.id).status == .expired)
        await #expect(throws: AppError.bookingNotActive) { try await mock.cancel(id: own.id) }
        await #expect(throws: AppError.bookingStarted) { try await mock.decline(id: clients.id) }
    }
}
