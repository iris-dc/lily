import Foundation
import Testing
@testable import lily

/// The row a mock conversation carries for a request that reached its start unanswered, as the backend posts
/// it: in the name of the person who asked, at the start, once. The world runs no timer: the lapse is met by
/// the first read of the conversation after the start, on the world's own clock.
@MainActor
struct MockChatRepositoryLapseRowTests {
    private static let caller = TestFixtures.user.id
    private typealias Fixtures = MockCoachFixtures

    /// The caller's request waits for Marta until its Tuesday evening; from that second on the conversation
    /// carries the row, however often it is read.
    @Test func aRequestThatReachesItsStartUnansweredEarnsItsRowOnce() async throws {
        let talk = MockConversations()
        let request = try #require(talk.world.mock.storedBookings[Fixtures.callerPendingBookingID])
        let before = try await talk.rows(with: Fixtures.martaID)
        #expect(!before.contains { $0.booking?.event == .expired }, "a request that waits has no such row")

        talk.world.clock.now = request.startsAt - 1
        let stillWaiting = try await talk.rows(with: Fixtures.martaID)
        #expect(stillWaiting == before, "to its last second it waits")

        talk.world.clock.now = request.startsAt
        let after = try await talk.rows(with: Fixtures.martaID)
        #expect(after.count == before.count + 1 && Array(after.dropLast()) == before)
        let lapsed = try #require(after.last)
        #expect(lapsed.kind == .bookingUpdate && lapsed.isSystem && lapsed.text == nil && lapsed.isUnprompted)
        #expect(lapsed.senderUserId == Self.caller, "it stands in the name of the person who asked")
        #expect(lapsed.sentAt == request.startsAt, "at the start it reached")
        let card = try #require(lapsed.booking)
        #expect(card.event == .expired && card.bookingId == request.id && card.offerName == request.offer.name)
        #expect(card.startsAt == request.startsAt && card.minutes == request.offer.minutes)
        #expect(card.place == nil && card.cancelledBy == nil && card.proposedStartsAt == nil)
        #expect(lapsed.bookingSide(of: Self.caller) == .booker)
        #expect(talk.world.logger.count(in: .chat, at: .debug, mentioning: "Mock expired row added") == 1)

        talk.world.clock.advance(by: .day)
        let later = try await talk.rows(with: Fixtures.martaID)
        #expect(later == after, "once, however often the conversation is read")
    }

    /// A client's request that the caller left unanswered stands in the client's name, and the caller reads it
    /// as its coach.
    @Test func aClientsRequestThatLapsedStandsInTheClientsNameForTheCoach() async throws {
        let talk = MockConversations(callerIsCoach: true)
        let request = try #require(talk.world.mock.storedBookings[Fixtures.piotrRequestID])
        talk.world.clock.now = request.startsAt

        let rows = try await talk.rows(with: request.bookerId)
        let lapsed = try #require(rows.last)
        #expect(lapsed.booking?.event == .expired && lapsed.booking?.bookingId == request.id)
        #expect(lapsed.senderUserId == request.bookerId && lapsed.senderName == request.bookerName)
        #expect(lapsed.bookingSide(of: Self.caller) == .coach, "the caller reads it as the coach")
        #expect(rows.count(where: { $0.booking?.event == .expired }) == 1)
    }

    /// Only a request that still waits lapses: one that was answered or taken back before its start earns no
    /// such row however late it is read, and a proposed time that waited with the request goes with it.
    @Test func onlyARequestThatStillWaitsEarnsTheRow() throws {
        let world = MockCoachWorld()
        let request = try #require(world.mock.storedBookings[Fixtures.callerPendingBookingID])
        let late = request.startsAt + .day
        func names(_ booking: Booking, at moment: Date) -> [String] {
            MockBookingRows(booking: booking, invitation: nil, ended: []).postings(at: moment).map { $0.row.name }
        }

        #expect(names(request, at: request.startsAt - 1) == ["request"])
        #expect(names(request, at: request.startsAt) == ["request", "expired"])
        #expect(names(request.approving(at: world.clock.now), at: late) == ["request", "approved"])
        #expect(names(request.declining(at: world.clock.now), at: late) == ["request", "declined"])
        #expect(names(request.cancelling(by: .booker), at: late) == ["request", "withdrawn"], "taken back, it never lapsed")
        #expect(names(request.cancelling(by: .coach), at: late) == ["request", "cancelled"])

        let moved = request.proposing(.fixture(startsAt: request.startsAt - .hour, for: request, by: .coach))
        #expect(names(moved, at: late) == ["request", "time_proposed", "expired"])

        let posting = try #require(MockBookingRows(booking: request, invitation: nil, ended: []).postings(at: late).last)
        #expect(posting.key == "\(request.id)#expired" && posting.at == request.startsAt)
        #expect(posting.row.actor(of: request) == .booker && posting.row.kind == .bookingUpdate)
        #expect(posting.payload?.event == .expired && posting.payload?.startsAt == request.startsAt)
    }
}
