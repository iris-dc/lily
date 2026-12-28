import Foundation
import Testing
@testable import lily

/// The mock's review rules: only after a session, once, inside the window, and the rating follows by the backend's
/// arithmetic.
@MainActor
struct MockReviewRulesTests {
    private let world = MockCoachWorld()
    private var mock: MockCoachRepository { world.mock }
    private let finishedID = MockCoachFixtures.callerFinishedBookingID
    private let marta = MockCoachFixtures.martaID

    /// The review is the newest on the coach's page, the booking is reviewed, and the rating moves once.
    @Test func aReviewJoinsThePageAndMovesTheRating() async throws {
        let draft = ReviewDraft(stars: 1, tags: [.punctual], text: "  Not for me.  ")
        let review = try await mock.review(bookingID: finishedID, draft)

        #expect(review.coachId == marta && review.isMine && review.stars == 1)
        #expect(review.tags == [.punctual] && review.text == "Not for me." && review.offerName == "Private lesson")
        #expect(review.createdAt == MockCoachWorld.start)
        let page = try await mock.reviews(coachID: marta, cursor: nil)
        #expect(page.items.first == review && page.items[1].authorName == "Piotr", "newest first")
        #expect(page.items.filter { $0.isMine } == [review], "nobody else's review is the caller's")
        let rating = try await mock.coach(id: marta).rating
        #expect(rating == CoachRating(count: 39, average: 4.8, distribution: [1, 0, 0, 3, 35]), "188 stars over 39 reviews")
        let booking = try await mock.booking(id: finishedID)
        #expect(booking.reviewed && !booking.canReview)
        #expect(world.logger.count(in: .coaches, at: .info, mentioning: "review posted", finishedID, marta) == 1)
    }

    /// A repeat answers the stored review, whatever it says now, and the rating does not move again.
    @Test func aRepeatAnswersTheStoredReview() async throws {
        let first = try await mock.review(bookingID: finishedID, ReviewDraft(stars: 5, text: "Great"))
        let again = try await mock.review(bookingID: finishedID, ReviewDraft(stars: 2))

        #expect(again == first)
        #expect(try await mock.coach(id: marta).rating.count == 39)
        let newest = try await mock.reviews(coachID: marta, cursor: nil).items
        #expect(newest.filter { $0.isMine }.count == 1)
    }

    /// Like the backend, which names no review a guest's: signed out, the caller's review reads as anyone's.
    @Test func aGuestReadsNoReviewAsTheirOwn() async throws {
        let review = try await mock.review(bookingID: finishedID, ReviewDraft(stars: 5, text: "Great"))
        world.identity.currentUserID = nil

        let page = try await mock.reviews(coachID: marta, cursor: nil)
        let read = try #require(page.items.first)
        #expect(read.id == review.id && read.text == "Great" && read.mine == nil)
        #expect(!page.items.contains { $0.isMine })

        world.identity.currentUserID = TestFixtures.user.id
        #expect(try await mock.reviews(coachID: marta, cursor: nil).items.first == review, "theirs again once signed in")
    }

    /// Not approved, not over, or past the window: no review. A draft the validation refuses is a bare 400.
    @Test func aSessionThatCannotBeReviewedIsRefused() async throws {
        await #expect(throws: AppError.reviewNotAllowed) {
            try await mock.review(bookingID: MockCoachFixtures.callerPendingBookingID, ReviewDraft(stars: 5))
        }
        await #expect(throws: AppError.reviewNotAllowed) {
            try await mock.review(bookingID: MockCoachFixtures.callerUpcomingBookingID, ReviewDraft(stars: 5))
        }
        await #expect(throws: AppError.reviewFailed) { try await mock.review(bookingID: finishedID, ReviewDraft()) }
        await #expect(throws: AppError.reviewFailed) { try await mock.review(bookingID: finishedID, ReviewDraft(stars: 6)) }
        await #expect(throws: AppError.bookingNotFound) { try await mock.review(bookingID: "nothing", ReviewDraft(stars: 5)) }

        world.clock.now = CoachTime.instant("2026-12-05", "19:00") + AppConfig.Coaches.reviewWindow
        #expect(try await mock.booking(id: finishedID).canReview, "the window's last moment")
        world.clock.advance(by: 1)
        #expect(try await mock.booking(id: finishedID).canReview == false)
        await #expect(throws: AppError.reviewNotAllowed) { try await mock.review(bookingID: finishedID, ReviewDraft(stars: 5)) }
        #expect(try await mock.coach(id: marta).rating.count == 38, "nothing was posted")
    }

    /// A session becomes reviewable when it ends: the confirmed one with Aylin, an hour after its start.
    @Test func aConfirmedSessionOpensForReviewWhenItEnds() async throws {
        let upcoming = MockCoachFixtures.callerUpcomingBookingID
        world.clock.now = CoachTime.instant("2026-12-12", "09:59")
        #expect(try await mock.booking(id: upcoming).canReview == false)
        world.clock.now = CoachTime.instant("2026-12-12", "10:00")
        #expect(try await mock.booking(id: upcoming).canReview)

        let review = try await mock.review(bookingID: upcoming, ReviewDraft(stars: 4))
        #expect(review.offerName == "Running form check" && review.text == nil && review.tags.isEmpty)
        let rating = try await mock.coach(id: MockCoachFixtures.aylinID).rating
        #expect(rating == CoachRating(count: 13, average: 4.9, distribution: [0, 0, 0, 1, 12]))
    }
}
