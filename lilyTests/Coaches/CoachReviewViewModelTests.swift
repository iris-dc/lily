import Foundation
import Testing
@testable import lily

/// The review sheet's model: the question, the form a star makes of it, the post and what closes the sheet.
@MainActor
struct CoachReviewViewModelTests {
    private let harness = CoachHarness()
    private let booking = Booking.reviewable(coach: .fixture(displayName: "Marta Kowalska"))
    private var repository: FakeBookingRepository { harness.bookings }
    private var presentedError: AppError? { harness.errorCenter.current?.error }

    init() {
        repository.stored[booking.id] = booking
        harness.myBookings.apply(booking)
    }

    private func makeViewModel(now: Date? = nil, in world: CoachHarness? = nil) -> CoachReviewViewModel {
        let world = world ?? harness
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CoachTime.berlin
        let format = SessionTimeFormat(locale: Locale(identifier: "en_GB"), calendar: calendar)
        return CoachReviewViewModel(booking: booking,
                                    writer: world.writer,
                                    bookings: world.myBookings,
                                    format: format,
                                    logger: world.logger,
                                    now: { now ?? booking.endsAt.addingTimeInterval(.hour) })
    }

    @Test func theQuestionNamesTheCoachAndTheSession() {
        let viewModel = makeViewModel()
        #expect(viewModel.title == "How was your session with Marta Kowalska?")
        #expect(viewModel.sessionLine.hasPrefix("Private lesson · Today, "))
        #expect(!viewModel.isWriting && !viewModel.canPost, "five empty stars: nothing to post yet")
    }

    /// The first star makes the sheet the form; a star can be changed as often as the caller likes.
    @Test func aStarMakesItTheForm() {
        let viewModel = makeViewModel()
        viewModel.rate(4)
        #expect(viewModel.isWriting && viewModel.stars == 4 && viewModel.canPost)
        viewModel.rate(5)
        #expect(viewModel.stars == 5)
        viewModel.rate(0)
        viewModel.rate(6)
        #expect(viewModel.stars == 5, "off the scale is no rating")
    }

    @Test func upToFourTagsAreChosenAndATextOverItsLimitIsNotPosted() async {
        let viewModel = makeViewModel()
        viewModel.rate(5)
        for tag in ReviewTag.known { viewModel.toggle(tag) }
        #expect(viewModel.draft.tags == Array(ReviewTag.known.prefix(4)) && !viewModel.isChosen(.friendly))
        viewModel.toggle(.punctual)
        viewModel.toggle(.friendly)
        #expect(viewModel.draft.tags == [.clearExplanations, .greatDrills, .goodValue, .friendly])

        viewModel.text = String(repeating: "x", count: AppConfig.Coaches.reviewTextMaxLength + 1)
        #expect(viewModel.isTextTooLong && !viewModel.canPost)
        await viewModel.post()
        #expect(repository.reviews.isEmpty && !viewModel.isDone)
    }

    /// The post goes through the writer: the session is reviewed in the caller's bookings, every coaches screen is
    /// told, and the sheet is done.
    @Test func aPostedReviewMarksTheSessionAndClosesTheSheet() async throws {
        let viewModel = makeViewModel()
        viewModel.rate(5)
        viewModel.toggle(.greatDrills)
        viewModel.text = "  Booking again.  "
        let version = harness.changes.version

        await viewModel.post()

        let sent = try #require(repository.reviews.first)
        #expect(sent.bookingID == booking.id && sent.draft.stars == 5 && sent.draft.tags == [.greatDrills])
        #expect(sent.draft.trimmedText == "Booking again.")
        #expect(viewModel.isDone && !viewModel.isPosting && presentedError == nil)
        #expect(harness.myBookings.booking(id: booking.id)?.reviewed == true)
        #expect(!harness.myBookings.bookings.contains { $0.canReview })
        #expect(harness.changes.version > version, "the coach's page and the lists behind read again")
    }

    /// A lost answer is settled by the booking, which says the review landed; a repeat is the backend's stored
    /// review again.
    @Test func aRepeatAfterALostAnswerIsHarmless() async {
        let viewModel = makeViewModel()
        viewModel.rate(4)
        repository.lostAnswerError = AppError.network

        await viewModel.post()
        #expect(viewModel.isDone && presentedError == nil && repository.reviews.count == 1)
        await viewModel.post()
        #expect(repository.reviews.count == 2 && harness.myBookings.booking(id: booking.id)?.reviewed == true)
    }

    /// `REVIEW_NOT_ALLOWED`: the popup says why, the session read again can no longer be reviewed, the sheet closes.
    @Test func aSessionThatCanNoLongerBeReviewedClosesTheSheet() async {
        let viewModel = makeViewModel()
        viewModel.rate(3)
        repository.stored[booking.id] = booking.markingReviewed()
        repository.writeError = AppError.reviewNotAllowed

        await viewModel.post()
        #expect(presentedError == .reviewNotAllowed && viewModel.isDone)
        #expect(harness.myBookings.booking(id: booking.id)?.canReview == false)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "can no longer be reviewed") == 1)
    }

    /// Any other failure is the popup's to tell; the sheet stays with what was written for another try.
    @Test func anotherFailureKeepsTheSheet() async {
        let viewModel = makeViewModel()
        viewModel.rate(5)
        viewModel.text = "Great"
        repository.writeError = AppError.reviewFailed
        repository.lookupError = AppError.network

        await viewModel.post()
        #expect(presentedError == .reviewFailed && !viewModel.isDone && viewModel.text == "Great" && viewModel.canPost)

        repository.writeError = nil
        repository.lookupError = nil
        await viewModel.post()
        #expect(viewModel.isDone && repository.reviews.count == 2)
    }

    /// The caller's bookings never answered (the session's page was opened from a notice), so the store holds
    /// no copy of the session: that says nothing of whether it can be reviewed, and a post that failed keeps
    /// the sheet and what was typed.
    @Test func aFailureWithNoCopyInTheStoreKeepsTheSheet() async {
        let bare = CoachHarness()
        bare.bookings.stored[booking.id] = booking
        let viewModel = makeViewModel(in: bare)
        viewModel.rate(5)
        viewModel.text = "Great"
        bare.bookings.writeError = AppError.network
        bare.bookings.lookupError = AppError.network

        await viewModel.post()

        #expect(bare.myBookings.booking(id: booking.id) == nil && bare.errorCenter.current?.error == .network)
        #expect(!viewModel.isDone && viewModel.text == "Great" && viewModel.canPost)
        #expect(bare.logger.count(in: .coaches, at: .info, mentioning: "can no longer be reviewed") == 0)
    }
}
