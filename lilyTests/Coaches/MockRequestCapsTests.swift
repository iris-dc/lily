import Foundation
import Testing
@testable import lily

/// The mock's rules the backend's review added: an offer changed since it was shown, the day's cap on requests,
/// and how long a request that was declined or withdrawn stays on the lists.
@MainActor
struct MockRequestCapsTests {
    private let world = MockCoachWorld()
    private var mock: MockCoachRepository { world.mock }

    /// Judged after the offer is found and before the start: other minutes, another price, a price where the
    /// offer has none. A replay must carry the terms of its first send.
    @Test func anOfferChangedSinceItWasShownIsRefused() async throws {
        let start = CoachTime.instant("2026-12-07", "19:00")
        let marta = try await mock.coach(id: MockCoachFixtures.martaID)
        let lesson = try #require(marta.offer(id: MockCoachFixtures.martaPrivateLessonID))
        let longer = CoachOffer(id: lesson.id, name: lesson.name, minutes: 90, price: lesson.price)
        let dearer = CoachOffer(id: lesson.id, name: lesson.name, minutes: 60, price: Price(amount: 50, currencyCode: "EUR"))
        let free = CoachOffer(id: lesson.id, name: lesson.name, minutes: 60)
        for seen in [longer, dearer, free] {
            await #expect(throws: AppError.offerChanged) {
                try await mock.request(BookingRequest(coachID: MockCoachFixtures.martaID, offer: seen, startsAt: start))
            }
        }
        // A start nobody could take is still judged after the offer.
        await #expect(throws: AppError.offerChanged) {
            let taken = CoachTime.instant("2026-12-07", "17:00")
            _ = try await mock.request(BookingRequest(coachID: MockCoachFixtures.martaID, offer: longer, startsAt: taken))
        }

        let request = world.martaRequest("2026-12-07", "19:00")
        let booking = try await mock.request(request)
        #expect(booking.offer == lesson && request.describes(booking))
        #expect(try await mock.request(request) == booking, "a replay with the same terms is the stored booking")
        let other = BookingRequest(coachID: request.coachID,
                                   offer: dearer,
                                   startsAt: start,
                                   clientBookingId: request.clientBookingId)
        await #expect(throws: AppError.bookingAlreadyRequested) { try await mock.request(other) }
    }

    /// Twenty requests within a day, whatever became of them; the wait is until the oldest of them is a day old.
    /// The world starts with one of the day's twenty made: the caller's request with Marta, asked two hours ago.
    @Test func theDaysCapCountsCancelledRequestsToo() async throws {
        let madeInTheRun = AppConfig.Coaches.maxRequestsPerDay - 1
        for _ in 0..<madeInTheRun {
            let request = world.martaRequest("2026-12-08", "16:00")
            _ = try await mock.request(request)
            _ = try await mock.cancel(id: request.clientBookingId)
            world.clock.advance(by: .minute)
        }

        let refused = world.martaRequest("2026-12-08", "16:00")
        let untilTheOldestIsADayOld = TimeInterval.day - 2 * .hour - TimeInterval(madeInTheRun) * .minute
        await #expect(throws: AppError.rateLimited(retryAfter: untilTheOldestIsADayOld)) { try await mock.request(refused) }

        world.clock.advance(by: untilTheOldestIsADayOld + 1)
        _ = try await mock.request(world.martaRequest("2026-12-10", "20:00"))
    }

    /// A request declined, or withdrawn while it waited, leaves both lists and its own route a week later; a
    /// confirmed session that was cancelled stays.
    @Test func aDeclinedOrWithdrawnRequestLeavesAfterAWeek() async throws {
        let withdrawn = MockCoachFixtures.callerPendingBookingID
        let confirmed = MockCoachFixtures.callerUpcomingBookingID
        _ = try await mock.cancel(id: withdrawn)
        _ = try await mock.cancel(id: confirmed)

        world.clock.advance(by: AppConfig.Coaches.requestRetention - 1)
        #expect(try await mock.bookings(as: .booker).map(\.id).contains(withdrawn))
        world.clock.advance(by: 1)
        let listed = try await mock.bookings(as: .booker).map(\.id)
        #expect(!listed.contains(withdrawn) && listed.contains(confirmed))
        await #expect(throws: AppError.bookingNotFound) { try await mock.booking(id: withdrawn) }
        #expect(try await mock.booking(id: confirmed).status == .cancelled)

        let coaching = MockCoachWorld(callerIsCoach: true)
        _ = try await coaching.mock.decline(id: MockCoachFixtures.saraRequestID)
        coaching.clock.advance(by: AppConfig.Coaches.requestRetention)
        #expect(!(try await coaching.mock.bookings(as: .coach)).map(\.id).contains(MockCoachFixtures.saraRequestID))
    }

    /// What a conversation's request cards and a report of a review are judged by.
    @Test func theWorldAnswersTheOtherMocks() async throws {
        let coaching = MockCoachWorld(callerIsCoach: true)
        let piotr = MockCoachFixtures.personID("Piotr")
        #expect(coaching.mock.requests(with: piotr).map(\.id).last == MockCoachFixtures.piotrRequestID)
        #expect(coaching.mock.requests(with: piotr).count == 3, "his two earlier sessions and the request")
        #expect(coaching.mock.requests(with: MockCoachFixtures.martaID).count == 4, "the caller's own four with Marta")
        #expect(coaching.mock.requests(with: "nobody").isEmpty)

        let first = try #require(try await mock.reviews(coachID: MockCoachFixtures.martaID, cursor: nil).items.first)
        #expect(try mock.holdsReview(first.id, ofCoach: MockCoachFixtures.martaID))
        #expect(try !mock.holdsReview("gone", ofCoach: MockCoachFixtures.martaID))
        #expect(throws: AppError.coachNotFound) { try mock.holdsReview(first.id, ofCoach: "nobody") }

        let moderation = MockModerationRepository(logger: world.logger, reviews: mock)
        _ = try await moderation.report(ReportPayload(target: .review(first), reason: .spam))
        let gone = CoachReview.fixture(id: "gone", coachId: MockCoachFixtures.martaID)
        await #expect(throws: AppError.reviewNotFound) {
            try await moderation.report(ReportPayload(target: .review(gone), reason: .spam))
        }
    }
}
