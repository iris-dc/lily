import Foundation
import Testing
@testable import lily

/// The rules the coach and booking values carry: the rating's arithmetic, what a booking allows when, the draft's
/// limits and what a request or a review sends.
struct CoachModelTests {
    private static let start = CoachTime.instant("2026-12-08", "18:00")
    /// Seven offers, one too many: the first without a name, the third with one a character too long.
    private static let offerNames = ["  ", "Lesson", String(repeating: "n", count: 61)] + Array(repeating: "Lesson", count: 4)

    /// The mean to one decimal, halves up, as the backend computes it; the plan's fixtures are the table.
    private static let ratings: [(stars: [Int], average: Double)] = [
        ([0, 0, 0, 3, 35], 4.9), ([0, 0, 1, 2, 18], 4.8), ([0, 0, 0, 0, 12], 5.0), ([0, 1, 3, 7, 43], 4.7),
        ([0, 0, 1, 2, 6], 4.6), ([1, 0, 0, 0, 1], 3.0), ([0, 0, 0, 1, 1], 4.5), ([0, 0, 0, 3, 1], 4.3), ([0, 0, 0, 1, 3], 4.8),
    ]

    @Test(arguments: ratings)
    func aRatingIsTheMeanToOneDecimalHalfUp(testCase: (stars: [Int], average: Double)) {
        let rating = CoachRating(distribution: testCase.stars)
        #expect(rating.count == testCase.stars.reduce(0, +) && rating.average == testCase.average && rating.hasReviews)
    }

    @Test func aRatingWithoutReviewsHasNoAverageAndGrowsByOneReview() {
        #expect(CoachRating.none.average == nil && !CoachRating.none.hasReviews)
        #expect(CoachRating.none.distribution == [0, 0, 0, 0, 0] && CoachRating.none.share(of: 5) == 0)
        let rated = CoachRating.none.adding(stars: 4).adding(stars: 5).adding(stars: 5)
        #expect(rated == CoachRating(count: 3, average: 4.7, distribution: [0, 0, 0, 1, 2]))
        #expect(rated.share(of: 5) == 2.0 / 3.0 && rated.share(of: 1) == 0 && rated.share(of: 9) == 0)
        #expect(rated.adding(stars: 0) == rated && rated.adding(stars: 6) == rated, "stars off the scale change nothing")
    }

    @Test func anOfferKnowsItsPriceAndWhetherItsLengthIsValid() {
        #expect(CoachOffer.fixture(euros: nil).isFree && !CoachOffer.fixture().isFree && CoachOffer.fixture().priceAmount == 45)
        #expect(CoachOffer.fixture(minutes: 15).hasValidLength && CoachOffer.fixture(minutes: 240).hasValidLength)
        #expect(!CoachOffer.fixture(minutes: 50).hasValidLength && !CoachOffer.fixture(minutes: 255).hasValidLength)
        #expect(!CoachOffer.fixture(minutes: 0).hasValidLength)
        let id = CoachOffer.newID()
        #expect(TestFixtures.isBackendEventId(id) && id == id.lowercased(), "a lower-case UUID, as the backend expects")
    }

    /// A request ends its offer's length after its start, waits, and holds its time until its start.
    @Test func aRequestWaitsAndHoldsItsTimeUntilItsStart() {
        let request = Booking.fixture(offer: .fixture(minutes: 90), startsAt: Self.start, note: "Backhand")
        let before = Self.start - .hour

        #expect(request.status == .pending && request.endsAt == Self.start + 90 * .minute && request.note == "Backhand")
        #expect(request.canCancel(now: before) && request.canAnswer(now: before) && request.holdsTime(now: before))
        #expect(request.status(now: before) == .pending && !request.hasStarted(now: before))
        #expect(request.status(now: Self.start) == .expired, "a request unanswered at its start reads expired")
        #expect(!request.canCancel(now: Self.start) && !request.canAnswer(now: Self.start) && !request.holdsTime(now: Self.start))
    }

    @Test func anAnswerOrACancelMovesTheStatusAndStampsIt() {
        let request = Booking.fixture(startsAt: Self.start)
        let answered = Self.start - .day
        let approved = request.approving(at: answered)
        let declined = request.declining(at: answered)
        let cancelled = approved.cancelling(by: .coach)

        #expect(approved.status == .approved && approved.answeredAt == answered && approved.cancelledBy == nil)
        #expect(approved.canCancel(now: answered) && !approved.canAnswer(now: answered))
        #expect(approved.holdsTime(now: Self.start + .day), "a confirmed session keeps its time for good")
        #expect(!approved.canCancel(now: Self.start) && approved.status(now: Self.start + .day) == .approved)
        #expect(declined.status == .declined && !declined.canCancel(now: answered) && !declined.holdsTime(now: answered))
        #expect(cancelled.status == .cancelled && cancelled.cancelledBy == .coach && !cancelled.holdsTime(now: answered))
    }

    /// What a read adds for each side: the booker may review an approved session that ended, inside the window;
    /// the coach sees how often they have met.
    @Test func aReadJudgesExpiryReviewAndSessionsTogetherPerSide() {
        let session = Booking.fixture(startsAt: Self.start).approving(at: Self.start - .day)
        let after = session.endsAt
        let late = session.endsAt + AppConfig.Coaches.reviewWindow

        #expect(!session.read(by: .booker, now: Self.start).canReview, "not over yet")
        #expect(session.read(by: .booker, now: after).canReview && session.read(by: .booker, now: late).canReview)
        #expect(!session.read(by: .booker, now: late + 1).canReview, "the window passed")
        #expect(!session.read(by: .coach, now: after).canReview, "only the person who booked reviews")
        #expect(!session.markingReviewed().read(by: .booker, now: after).canReview && session.markingReviewed().reviewed)
        #expect(!Booking.fixture(startsAt: Self.start).read(by: .booker, now: after).canReview, "never approved")
        #expect(Booking.fixture(startsAt: Self.start).read(by: .booker, now: after).status == .expired)
        #expect(session.read(by: .coach, now: after, sessionsTogether: 2).sessionsTogether == 2)
        #expect(session.read(by: .booker, now: after, sessionsTogether: 2).sessionsTogether == nil)
        #expect(session.read(by: .coach, now: after, sessionsTogether: 0).isNewClient)
    }

    /// The mock stores the caller under a marker and hands out the signed-in id.
    @Test func theMarkerIsSwappedForTheCallerOnTheWayOut() {
        let own = Coach.fixture(id: "marker")
        let asked = Booking.fixture(coach: .fixture(id: "coach-2"), bookerId: "marker")
        let received = Booking.fixture(coach: own, bookerId: "u-9")

        #expect(own.replacingUser("marker", with: "u-1").id == "u-1" && own.replacingUser("marker", with: nil).id == "marker")
        #expect(Coach.fixture().replacingUser("marker", with: "u-1").id == "coach-1")
        #expect(asked.replacingUser("marker", with: "u-1").bookerId == "u-1")
        #expect(asked.replacingUser("marker", with: "u-1").coachId == "coach-2")
        #expect(received.replacingUser("marker", with: "u-1").coachId == "u-1")
        #expect(received.replacingUser("marker", with: nil) == received)
        let review = CoachReview.fixture().replacingAuthor("u-2", with: "marker")
        #expect(review.replacingAuthor("marker", with: "u-1").authorId == "u-1")
        #expect(review.replacingAuthor("marker", with: nil) == review)
    }

    @Test func aCoachsCopiesKeepWhatTheyDoNotChange() {
        let coach = Coach.fixture(rating: CoachRating(distribution: [0, 0, 0, 0, 2]), sessionCount: 1, weeklyHours: [.fixture()])
        let read = coach.read(nextFreeAt: Self.start, includingHours: false)

        #expect(read.nextFreeAt == Self.start && read.weeklyHours == nil && read.rating == coach.rating)
        #expect(coach.read(nextFreeAt: nil, includingHours: true).weeklyHours == [.fixture()])
        #expect(coach.countingSessions(1).sessionCount == 2 && coach.countingSessions(-5).sessionCount == 0)
        #expect(coach.rated(coach.rating.adding(stars: 3)).rating.count == 3)
        #expect(coach.distance(from: nil) == nil && coach.distance(from: AppConfig.Location.mockCenter)?.value == 0)
    }

    /// The draft mirrors the backend's limits, so one that passes never earns a 400.
    @Test func aDraftNamesEveryRuleItBreaks() {
        #expect(CoachDraft.fixture().issues.isEmpty)
        #expect(CoachDraft().issues == [.typesMissing, .headlineMissing, .offersMissing, .placeNameMissing, .coordinateMissing])

        var draft = CoachDraft.fixture()
        draft.types = [.tennis, .padel, .squash, .golf]
        draft.headline = String(repeating: "a", count: 81)
        draft.about = String(repeating: "b", count: 1001)
        draft.locationName = String(repeating: "c", count: 121)
        #expect(draft.issues == [.tooManyTypes, .headlineTooLong, .aboutTooLong, .placeNameTooLong])

        draft = .fixture()
        draft.offers = (0..<7).map { index in
            CoachOffer.fixture(id: "offer-\(index)", name: Self.offerNames[index], minutes: index == 1 ? 50 : 60)
        }
        draft.weeklyHours = Array(repeating: .fixture(), count: 15) + [.fixture(days: [9])]
        #expect(draft.issues == [.tooManyOffers, .offerNameMissing, .offerNameTooLong, .offerLengthInvalid, .hoursInvalid,
                                 .tooManyHoursRules])
        #expect(Set(CoachDraft.Issue.allCases).count == 20, "the route's seventeen and the name's three")
    }

    @Test func aDraftStartsFromTheStoredCoachAndKnowsWhenItWasSaved() {
        let stored = Coach.fixture(id: "u-1").saving(.fixture(), at: AppConfig.Location.mockCenter)
        var draft = CoachDraft(coach: stored)
        #expect(draft.displayName.isEmpty, "the name is the profile's to give, not the stored coach's")
        draft.displayName = TestFixtures.displayName

        #expect(draft == .fixture() && draft.matches(stored), "an edit starts from what is stored")
        #expect(CoachDraft(coach: .fixture()).weeklyHours.isEmpty, "a coach read without hours has none to edit")
        draft.headline = "  Club coach for adults  "
        #expect(draft.matches(stored), "stored trimmed")
        draft.listed = false
        #expect(!draft.matches(stored) && draft.matches(stored.saving(draft, at: AppConfig.Location.mockCenter)))
        #expect(!CoachDraft.fixture(coordinate: nil).matches(stored))
        #expect(CoachDraft().timeZone == TimeZone.current.identifier)
    }

    /// One sheet is one request: its id stays whatever is edited, so a repeat can never book twice.
    @Test func aRequestKeepsItsIdAndSendsItsNoteTrimmed() {
        var request = BookingRequest(coachID: "coach-1", offerID: "o1", startsAt: Self.start)
        let id = request.clientBookingId
        request.note = "  Backhand  "
        request.startsAt = Self.start + .hour

        #expect(request.clientBookingId == id && TestFixtures.isBackendEventId(id) && id == id.lowercased())
        #expect(request.trimmedNote == "Backhand" && BookingRequest.fixture(note: " \n ").trimmedNote == nil)
        #expect(!request.isNoteTooLong && BookingRequest.fixture(note: String(repeating: "n", count: 501)).isNoteTooLong)
        #expect(BookingRequest(coachID: "c", offerID: "o", startsAt: Self.start).clientBookingId != id)
    }

    @Test func aRequestRecognisesItsStoredBooking() {
        let request = BookingRequest.fixture(startsAt: Self.start, note: " Backhand ")
        let stored = Booking.fixture(startsAt: Self.start, note: "Backhand")

        #expect(request.describes(stored))
        #expect(!request.describes(.fixture(startsAt: Self.start + .hour, note: "Backhand")), "another start")
        #expect(!request.describes(.fixture(startsAt: Self.start)), "another note")
        #expect(!request.describes(.fixture(coach: .fixture(id: "coach-2"), startsAt: Self.start, note: "Backhand")))
    }

    @Test func aReviewNeedsStarsAndTakesUpToFourTags() {
        var draft = ReviewDraft()
        #expect(!draft.isValid, "no stars chosen yet")
        draft.stars = 5
        ReviewTag.known.forEach { draft.toggle($0) }
        #expect(draft.isValid)
        #expect(draft.tags == [.clearExplanations, .punctual, .greatDrills, .goodValue], "the fifth finds no room")
        draft.toggle(.punctual)
        #expect(draft.tags == [.clearExplanations, .greatDrills, .goodValue])
        draft.text = String(repeating: "t", count: 601)
        #expect(draft.isTextTooLong && !draft.isValid)
        #expect(!ReviewDraft(stars: 6).isValid && !ReviewDraft(stars: 5, tags: [.punctual, .punctual]).isValid)
        #expect(ReviewDraft(stars: 4, text: "  ").trimmedText == nil)
        let stored = CoachReview.fixture(stars: 4, tags: [.punctual], text: "Good")
        #expect(ReviewDraft(stars: 4, tags: [.punctual], text: " Good ").describes(stored))
        #expect(!ReviewDraft(stars: 5).describes(stored))
    }

    /// The copy the data layer's own kinds read; a name this build does not know shows as it came.
    @Test func statusesAndTagsHaveNamesOfTheirOwn() {
        let statuses = BookingStatus.known.map(\.displayName)
        #expect(statuses == ["Waiting for approval", "Confirmed", "Declined", "Cancelled", "Expired"])
        #expect(ReviewTag.known.map(\.displayName) == ["Clear explanations", "Punctual", "Great drills", "Good value", "Friendly",
                                                       "Motivating"])
        #expect(ReviewTag.unknown("great_with_kids").displayName == "great_with_kids")
    }
}
