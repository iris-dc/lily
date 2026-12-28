import Foundation
import Testing
@testable import lily

/// A coach's page: what it shows while it loads and after, what its bar offers to whom, and what opening it records.
@MainActor
struct CoachPageViewModelTests {
    private let repository = FakeCoachRepository()
    private let bookings = SpyBookingsStore()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let conversations = FakeConversationStarter()
    private let changes = ChangeTracker()
    private let logger = SpyLogger()
    private let recorder = SpyInteractionRecorder()
    private let read = Recorded<Coach>()
    private let opened = Recorded<SportGroup>()
    private let navigation = AppNavigation()
    private let errorCenter: ErrorCenter
    private let listed = Coach.fixture()
    private let fresh = Coach.fixture(rating: CoachRating(distribution: [0, 0, 0, 1, 5]), sessionCount: 12)

    init() {
        errorCenter = ErrorCenter(logger: logger)
        repository.coaches = ["coach-1": fresh]
    }

    private var presentedError: AppError? { errorCenter.current?.error }

    private func makeViewModel(_ destination: CoachDestination? = nil) -> CoachPageViewModel {
        CoachPageViewModel(destination: destination ?? CoachDestination(coach: listed),
                           repository: repository,
                           bookings: bookings,
                           identity: identity,
                           conversations: conversations,
                           changes: changes,
                           errorCenter: errorCenter,
                           recorder: recorder,
                           logger: logger,
                           now: { CoachListHarness.now },
                           geocoder: MockGeocodingService(),
                           onChange: read.record,
                           places: ShellPlaceKeeper(over: navigation, identity: identity, logger: logger),
                           onConversation: opened.record)
    }

    private static func reviews(_ count: Int) -> [CoachReview] {
        (1...count).map { .fixture(id: "review-\($0)") }
    }

    /// The list's copy shows on the first frame; the read replaces it and goes back to the list behind the page.
    @Test func theOpenersCoachShowsAtOnceAndTheReadReplacesIt() async {
        let viewModel = makeViewModel()
        #expect(viewModel.coach == listed && viewModel.title == "Marta Kowalska" && !viewModel.loadFailed)

        await viewModel.load()
        await viewModel.load()

        #expect(viewModel.coach == fresh && read.values == [fresh, fresh])
        #expect(repository.fetchedIDs == ["coach-1", "coach-1"] && repository.reviewCursors.count == 2)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "coach-1", "opened") == 1)
    }

    /// Opened by id alone there is nothing to show until the read answers; a failure offers the retry.
    @Test func aCoachOpenedByIdAloneLoadsOrOffersARetry() async {
        repository.error = .network
        let viewModel = makeViewModel(CoachDestination(id: "coach-1"))
        #expect(viewModel.coach == nil && viewModel.title.isEmpty)

        await viewModel.load()
        #expect(viewModel.coach == nil && viewModel.loadFailed && presentedError == .network)
        #expect(logger.count(in: .ui, at: .info, mentioning: "Presenting error") == 1, "one popup for the page, not one per read")

        repository.error = nil
        await viewModel.load()
        #expect(viewModel.coach == fresh && !viewModel.loadFailed)
    }

    /// "Try again" shows as the wait it is, not as the failure it follows, and a second tap while its read is out
    /// starts no other read.
    @Test func aRetryWaitsAgainAndASecondTapStartsNoOtherRead() async {
        repository.coachError = .network
        let viewModel = makeViewModel(CoachDestination(id: "coach-1"))
        await viewModel.load()
        #expect(viewModel.state == .failed)

        repository.coachHold.isEnabled = true
        let retry = Task { await viewModel.retry() }
        await settle(until: { repository.coachHold.isHolding })
        #expect(viewModel.state == .loading && !viewModel.loadFailed)
        await viewModel.retry()
        #expect(repository.fetchedIDs == ["coach-1", "coach-1"], "the page's read and one retry")

        repository.coachError = nil
        repository.coachHold.release()
        await retry.value
        #expect(viewModel.coach == fresh && viewModel.state == .content)
    }

    @Test func aFailedReloadKeepsThePageOnScreen() async {
        repository.error = .network
        let viewModel = makeViewModel()

        await viewModel.load()

        #expect(viewModel.coach == listed && !viewModel.loadFailed && !viewModel.isGone && presentedError == .network)
        #expect(read.values.isEmpty)
    }

    /// Deleted or suspended meanwhile: the page closes, the popup says why and the lists reload.
    @Test func aCoachWhoIsGoneClosesThePageAndTellsTheLists() async {
        repository.coaches = [:]
        let viewModel = makeViewModel()

        await viewModel.load()

        #expect(viewModel.isGone && presentedError == .coachNotFound && changes.version == 1)
    }

    /// The page draws the newest few and hands everything it loaded to the list of all reviews.
    @Test func thePageShowsTheNewestReviewsAndHandsTheRestOn() async throws {
        let loaded = Self.reviews(6)
        repository.reviewPages = [Page(items: loaded, nextCursor: "next")]
        let viewModel = makeViewModel()
        #expect(!viewModel.hasLoadedReviews && viewModel.reviewsDestination == nil)

        await viewModel.load()

        #expect(viewModel.hasLoadedReviews && viewModel.shownReviews == Array(loaded.prefix(AppConfig.Coaches.pageReviewCount)))
        let destination = try #require(viewModel.reviewsDestination)
        #expect(destination == CoachReviewsDestination(coach: fresh, loaded: loaded, nextCursor: "next"))
    }

    @Test func aPageThatShowsEveryReviewOffersNoList() async {
        repository.coaches = ["coach-1": .fixture(rating: CoachRating(distribution: [0, 0, 0, 0, 2]))]
        repository.reviewPages = [Page(items: Self.reviews(2))]
        let viewModel = makeViewModel()

        await viewModel.load()

        #expect(viewModel.shownReviews.count == 2 && viewModel.reviewsDestination == nil)
    }

    /// The reviews failing beside a coach that answered is reported; the coach stays.
    @Test func reviewsThatFailBesideTheCoachAreReported() async {
        repository.reviewsError = .coachesUnavailable
        let viewModel = makeViewModel()

        await viewModel.load()

        #expect(viewModel.coach == fresh && !viewModel.hasLoadedReviews && presentedError == .coachesUnavailable)
        #expect(logger.hasLine(in: .coaches, at: .error, mentioning: "reviews", "coach-1"))
        #expect(viewModel.reviewsFailed, "the section offers a retry instead of waiting for a request that is not out")

        repository.reviewsError = nil
        repository.reviewPages = [Page(items: Self.reviews(2), nextCursor: nil)]
        await viewModel.load()
        #expect(viewModel.hasLoadedReviews && !viewModel.reviewsFailed && viewModel.shownReviews.count == 2)
    }

    @Test func aSignedInCallerIsOfferedTheChatAndTheBooking() {
        let viewModel = makeViewModel()

        #expect(viewModel.chat == .open && viewModel.booking == .open && !viewModel.isOwnPage)
    }

    /// A guest sees both and is asked to sign in first.
    @Test func aGuestIsAskedToSignInForBoth() async {
        identity.currentUserID = nil
        let viewModel = makeViewModel()

        #expect(viewModel.chat == .signIn && viewModel.booking == .signIn)
        await viewModel.message()
        #expect(conversations.startedWith.isEmpty && opened.values.isEmpty)
    }

    /// Nobody books or writes to themselves.
    @Test func theCallersOwnPageOffersNeither() {
        identity.currentUserID = "coach-1"
        let viewModel = makeViewModel()

        #expect(viewModel.isOwnPage && viewModel.chat == .none && viewModel.booking == .none)
    }

    /// A photo may be reported by anyone signed in but the coach; the one in the circle only while there is one.
    @Test func aPhotoIsReportedBySomeoneSignedInWhoIsNotTheCoach() async {
        let viewModel = makeViewModel()
        await viewModel.load()
        #expect(viewModel.canReportPhotos && viewModel.avatarReportTarget == nil, "initials are nothing to report")
        repository.coaches["coach-1"] = fresh.holding([], avatar: .fixture())
        await viewModel.load()
        #expect(viewModel.avatarReportTarget == .avatar(of: "coach-1"), "the circle holds the account's photo")
        identity.currentUserID = "coach-1"
        #expect(!viewModel.canReportPhotos && viewModel.avatarReportTarget == nil, "nobody reports their own photo")
        identity.currentUserID = nil
        #expect(!viewModel.canReportPhotos, "a guest has nobody to report as")
    }

    /// A coach who paused takes no bookings and can still be written to.
    @Test func aPausedCoachOffersTheChatAlone() {
        let viewModel = makeViewModel(CoachDestination(coach: .fixture(listed: false)))

        #expect(viewModel.booking == .none && viewModel.chat == .open)
    }

    @Test func nothingIsOfferedBeforeThereIsACoach() {
        let viewModel = makeViewModel(CoachDestination(id: "coach-1"))

        #expect(viewModel.chat == .none && viewModel.booking == .none)
    }

    /// One `coach_viewed` per screen instance, carrying the id alone, once the coach answered.
    @Test func openingThePageIsRecordedOnce() async {
        let viewModel = makeViewModel()
        #expect(recorder.interactions.isEmpty)

        await viewModel.load()
        await viewModel.load()

        #expect(recorder.interactions == [.coachViewed(coachID: "coach-1", at: CoachListHarness.now)])
    }

    /// A page that turned out gone was not viewed, and a coach on their own page is no visitor.
    @Test func aPageThatIsGoneAndTheCallersOwnPageAreNotRecorded() async {
        repository.coaches = [:]
        await makeViewModel().load()
        #expect(recorder.interactions.isEmpty)

        repository.coaches = [TestFixtures.user.id: .fixture(id: TestFixtures.user.id)]
        let own = makeViewModel(CoachDestination(id: TestFixtures.user.id))
        await own.load()
        #expect(own.coach != nil && own.isOwnPage && recorder.interactions.isEmpty)
    }

    /// The chat is pushed over the page by whoever owns the stack, so the view model only hands the conversation on.
    @Test func theChatCircleOpensTheConversationWithTheCoach() async {
        let viewModel = makeViewModel()

        await viewModel.message()

        #expect(conversations.startedWith == ["coach-1"] && opened.values == [.conversationFixture()])
    }

    /// A start that failed was reported by the starter, which also drops a second tap while one is opening
    /// (`ConversationStarterTests`).
    @Test func aConversationThatFailedToStartOpensNothing() async {
        conversations.result = nil
        let viewModel = makeViewModel()

        await viewModel.message()

        #expect(conversations.startedWith == ["coach-1"] && opened.values.isEmpty)
    }

    /// "Write a review" is offered while the caller's bookings hold a finished session with this coach that is
    /// still to be reviewed; a session with another coach, or one reviewed since, offers nothing.
    @Test func thePageOffersAReviewWhileASessionWithTheCoachIsStillToBeReviewed() {
        let viewModel = makeViewModel()
        #expect(viewModel.sessionToReview == nil)

        let elsewhere = Booking.reviewable(id: "b-other", coach: .fixture(id: "coach-2"))
        let here = Booking.reviewable(id: "b-here", coach: listed)
        bookings.bookings = [elsewhere, here]
        #expect(viewModel.sessionToReview == here)

        bookings.apply(here.markingReviewed())
        #expect(viewModel.sessionToReview == nil)
    }

    /// Anyone signed in may report a review but its author; a guest has nobody to report as.
    @Test func aReviewIsReportedByAnyoneSignedInButItsAuthor() {
        let viewModel = makeViewModel()
        let own = CoachReview.fixture(id: "r-own", mine: true)
        let other = CoachReview.fixture(id: "r-other")
        #expect(viewModel.canReport(other) && !viewModel.canReport(own))
        #expect(viewModel.canReport(.fixture(id: "r-said", mine: false)))

        identity.currentUserID = nil
        #expect(!viewModel.canReport(other) && !viewModel.canReport(own))
        #expect(ReportTarget.review(other) == ReportTarget(kind: .review, id: "coach-1/r-other", groupID: nil))
    }
}
