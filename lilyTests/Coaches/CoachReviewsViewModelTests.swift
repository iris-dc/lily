import Foundation
import Testing
@testable import lily

/// The list of all of a coach's reviews: it continues from what the page loaded, a page at a time.
@MainActor
struct CoachReviewsViewModelTests {
    private let repository = FakeCoachRepository()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let changes = ChangeTracker()
    private let logger = SpyLogger()
    private let errorCenter: ErrorCenter
    private let coach = Coach.fixture(rating: CoachRating(distribution: [0, 0, 0, 2, 5]))

    init() {
        errorCenter = ErrorCenter(logger: logger)
        repository.coaches = [coach.id: coach]
    }

    private static func reviews(_ ids: String...) -> [CoachReview] {
        ids.map { .fixture(id: $0) }
    }

    private func makeViewModel(loaded: [CoachReview], nextCursor: String?) -> CoachReviewsViewModel {
        CoachReviewsViewModel(destination: CoachReviewsDestination(coach: coach, loaded: loaded, nextCursor: nextCursor),
                              repository: repository,
                              identity: identity,
                              changes: changes,
                              errorCenter: errorCenter,
                              logger: logger)
    }

    /// The page's reviews are the first frame, and the first request is for what comes after them.
    @Test func itStartsFromWhatThePageLoadedAndAsksForTheNextPage() async {
        repository.reviewPages = [Page(items: Self.reviews("c", "d"), nextCursor: "after-d")]
        let viewModel = makeViewModel(loaded: Self.reviews("a", "b"), nextCursor: "after-b")
        #expect(viewModel.reviews.map(\.id) == ["a", "b"] && viewModel.canLoadMore && repository.reviewCursors.isEmpty)

        await viewModel.loadMore()

        #expect(repository.reviewCursors == ["after-b"])
        #expect(viewModel.reviews.map(\.id) == ["a", "b", "c", "d"] && viewModel.canLoadMore && !viewModel.isLoadingMore)
    }

    /// A review two pages both carry (one posted between them shifts the cut) shows once.
    @Test func aReviewTwoPagesCarryShowsOnceAndTheLastPageEndsThePaging() async {
        repository.reviewPages = [Page(items: Self.reviews("b", "c"))]
        let viewModel = makeViewModel(loaded: Self.reviews("a", "b"), nextCursor: "after-b")

        await viewModel.loadMore()
        await viewModel.loadMore()

        #expect(viewModel.reviews.map(\.id) == ["a", "b", "c"] && !viewModel.canLoadMore)
        #expect(repository.reviewCursors.count == 1, "nothing is asked once the last page is in")
    }

    @Test func everythingLoadedAsksNothing() async {
        let viewModel = makeViewModel(loaded: Self.reviews("a"), nextCursor: nil)

        await viewModel.loadMore()

        #expect(!viewModel.canLoadMore && repository.reviewCursors.isEmpty)
    }

    /// Pull-to-refresh starts over from the first page.
    @Test func aRefreshStartsOver() async {
        repository.reviewPages = [Page(items: Self.reviews("new", "a"), nextCursor: "after-a")]
        let viewModel = makeViewModel(loaded: Self.reviews("a", "b"), nextCursor: nil)

        await viewModel.refresh()

        #expect(repository.reviewCursors == [nil])
        #expect(viewModel.reviews.map(\.id) == ["new", "a"] && viewModel.canLoadMore)
    }

    @Test func aFailedPageKeepsTheListAndReachesThePopup() async {
        repository.error = .coachesUnavailable
        let viewModel = makeViewModel(loaded: Self.reviews("a"), nextCursor: "after-a")

        await viewModel.loadMore()
        await viewModel.refresh()

        #expect(viewModel.reviews.map(\.id) == ["a"] && viewModel.canLoadMore && !viewModel.isLoadingMore)
        #expect(errorCenter.current?.error == .coachesUnavailable)
        #expect(logger.count(in: .coaches, at: .error, mentioning: "coach-1") == 2)
    }

    /// A refresh reads the coach with the first page, so the average and its bars are those of the reviews listed.
    @Test func aRefreshBringsTheCoachsRatingToo() async {
        let viewModel = makeViewModel(loaded: Self.reviews("r3", "r2"), nextCursor: nil)
        let rated = Coach.fixture(rating: CoachRating(distribution: [0, 0, 0, 2, 6]))
        repository.coaches = [coach.id: rated]
        repository.reviewPages = [Page(items: Self.reviews("r4", "r3", "r2"))]

        await viewModel.refresh()
        #expect(viewModel.coach.rating == rated.rating && viewModel.reviews.map(\.id) == ["r4", "r3", "r2"])
        #expect(repository.fetchedIDs == [coach.id])
    }

    /// A review posted while the list is open (the counter moved) starts it over; without a change nothing is read.
    @Test func theListStartsOverOnlyWhenSomethingOfCoachesChanged() async {
        let viewModel = makeViewModel(loaded: Self.reviews("r2"), nextCursor: nil)
        repository.coaches = [coach.id: coach]

        await viewModel.refreshIfStale()
        #expect(repository.reviewCursors.isEmpty && repository.fetchedIDs.isEmpty)

        changes.recordChange()
        repository.reviewPages = [Page(items: Self.reviews("r3", "r2"))]
        await viewModel.refreshIfStale()
        await viewModel.refreshIfStale()
        #expect(viewModel.reviews.map(\.id) == ["r3", "r2"] && repository.reviewCursors.count == 1)
    }

    /// A failed refresh keeps the list and the rating, and stays stale for the next occasion.
    @Test func aFailedRefreshKeepsTheListAndTriesAgainNextTime() async {
        let viewModel = makeViewModel(loaded: Self.reviews("r2"), nextCursor: nil)
        changes.recordChange()
        repository.error = .network

        await viewModel.refreshIfStale()
        #expect(viewModel.reviews.map(\.id) == ["r2"] && errorCenter.current?.error == .network)

        repository.error = nil
        repository.coaches = [coach.id: coach]
        repository.reviewPages = [Page(items: Self.reviews("r3", "r2"))]
        await viewModel.refreshIfStale()
        #expect(viewModel.reviews.count == 2)
    }

    @Test func aReviewIsReportedByAnyoneSignedInButItsAuthor() {
        let viewModel = makeViewModel(loaded: [], nextCursor: nil)
        #expect(viewModel.canReport(.fixture(id: "r1", authorId: "u-piotr")))
        #expect(!viewModel.canReport(.fixture(id: "r2", authorId: TestFixtures.user.id)))
        identity.currentUserID = nil
        #expect(!viewModel.canReport(.fixture(id: "r1", authorId: "u-piotr")))
    }
}
