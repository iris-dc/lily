import Foundation
import Testing
@testable import lily

/// The mock keeps two rules the backend added: one side proposes at most three new times for one booking within
/// a day, whatever became of them, and a coach's rating counts one review per person, the newest.
@MainActor
struct MockCoachBackendCapsTests {
    private let world = MockCoachWorld()
    private let coaching = MockCoachWorld(callerIsCoach: true)
    private let mia = MockCoachFixtures.miaSessionID
    private let marta = MockCoachFixtures.martaID
    private let finishedID = MockCoachFixtures.callerFinishedBookingID

    /// Propose and take back, three times: the fourth is refused with the wait until the first is a day old, and
    /// nothing is held or changed by it. A day after the first, one more goes through.
    @Test func aFourthNewTimeInADayIsRefusedWithItsWait() async throws {
        let mock = coaching.mock
        let hours = ["18:00", "19:00", "20:00"]
        for hour in hours {
            _ = try await mock.propose(id: mia, startsAt: CoachTime.instant("2026-12-07", hour))
            _ = try await mock.withdrawProposal(id: mia)
            coaching.clock.advance(by: .hour)
        }
        let before = try await mock.booking(id: mia)

        await #expect(throws: AppError.rateLimited(retryAfter: 21 * .hour)) {
            try await mock.propose(id: mia, startsAt: CoachTime.instant("2026-12-08", "18:00"))
        }
        #expect(try await mock.booking(id: mia) == before && before.proposal == nil)
        #expect(AppConfig.Coaches.maxProposalsPerDay == 3)

        coaching.clock.advance(by: 21 * .hour)
        let proposed = try await mock.propose(id: mia, startsAt: CoachTime.instant("2026-12-09", "18:00"))
        #expect(proposed.proposal != nil)
    }

    /// A time that could not be proposed at all (taken, or no new time) does not count against the day.
    @Test func aProposalTheCalendarRefusesCountsNothing() async throws {
        let mock = coaching.mock
        let booking = try await mock.booking(id: mia)
        for _ in 0..<5 {
            await #expect(throws: AppError.bookingActionFailed) { try await mock.propose(id: mia, startsAt: booking.startsAt) }
        }
        _ = try await mock.propose(id: mia, startsAt: CoachTime.instant("2026-12-07", "18:00"))
    }

    /// The caller reviews Marta, then a later session with her: the later review takes the earlier one's place in
    /// the list and its stars in the rating, the count stays, and the first session's review still answers itself.
    @Test func aLaterReviewOfTheSameCoachReplacesTheEarlierOneInTheRating() async throws {
        let mock = world.mock
        let first = try await mock.review(bookingID: finishedID, ReviewDraft(stars: 5, text: "Great"))
        #expect(try await mock.coach(id: marta).rating == CoachRating(count: 39, average: 4.9, distribution: [0, 0, 0, 3, 36]))

        let finished = try #require(mock.storedBookings[finishedID])
        let coach = try #require(mock.storedCoaches[marta])
        let later = Booking(id: "later-session",
                            coach: coach,
                            bookerId: finished.bookerId,
                            bookerName: finished.bookerName,
                            offer: finished.offer,
                            startsAt: finished.startsAt.addingTimeInterval(.hour),
                            createdAt: finished.createdAt)
        mock.storedBookings[later.id] = later.approving(at: finished.createdAt)

        let second = try await mock.review(bookingID: later.id, ReviewDraft(stars: 1, text: "Changed my mind"))

        let rating = try await mock.coach(id: marta).rating
        #expect(rating == CoachRating(count: 39, average: 4.8, distribution: [1, 0, 0, 3, 35]), "one review a person")
        let mine = try await mock.reviews(coachID: marta, cursor: nil).items.filter(\.isMine)
        #expect(mine == [second], "the earlier one is listed no more")
        #expect(try await mock.review(bookingID: finishedID, ReviewDraft(stars: 3)) == first, "its repeat answers itself")
        #expect(try await mock.booking(id: finishedID).reviewed)
    }

    @Test func aRatingWithOneReviewFewerIsTheBackendsArithmetic() {
        let rating = CoachRating(distribution: [1, 0, 0, 3, 35])
        #expect(rating.removing(stars: 1) == CoachRating(distribution: [0, 0, 0, 3, 35]))
        #expect(rating.removing(stars: 2) == rating && rating.removing(stars: 9) == rating, "nothing to take")
    }
}
