import Foundation
import Observation

/// Every review of a coach, newest first, a page at a time. It starts from the reviews the coach's page had already
/// loaded, so the list opens on content and the first request is the page after them; pull-to-refresh starts over,
/// and so does a change to anything of coaches (a review just posted), each reading the coach again too, so the
/// average and its bars are those of the reviews listed.
@Observable
final class CoachReviewsViewModel {
    private(set) var coach: Coach
    private(set) var reviews: [CoachReview]
    private(set) var isLoadingMore = false
    private var nextCursor: String?
    /// Bumped by a refresh: a page still out belongs to the list as it was and is dropped.
    private var generation = 0
    /// The coach-changes version the list on screen is good for; the page handed its reviews over at this one.
    private var version: Int

    private let repository: any CoachRepository
    private let identity: any IdentityProvider
    private let changes: ChangeTracker
    private let errorCenter: ErrorCenter
    private let logger: any Logging

    init(destination: CoachReviewsDestination,
         repository: any CoachRepository,
         identity: any IdentityProvider,
         changes: ChangeTracker,
         errorCenter: ErrorCenter,
         logger: any Logging) {
        coach = destination.coach
        reviews = destination.loaded
        nextCursor = destination.nextCursor
        self.repository = repository
        self.identity = identity
        self.changes = changes
        self.errorCenter = errorCenter
        self.logger = logger
        version = changes.version
    }

    /// A review may be reported by anyone signed in but its author.
    func canReport(_ review: CoachReview) -> Bool {
        guard let userID = identity.currentUserID else { return false }
        return review.authorId != userID
    }

    /// Run on every appearance and every change to anything of coaches: the list starts over only when something
    /// changed since it was last read.
    func refreshIfStale() async {
        guard version != changes.version else { return }
        await refresh()
    }

    /// One request at a time, and none once the last page is in.
    var canLoadMore: Bool { nextCursor != nil && !isLoadingMore }

    /// The next page, appended without repeating a review two pages both carry.
    func loadMore() async {
        guard let cursor = nextCursor, canLoadMore else { return }
        isLoadingMore = true
        defer { isLoadingMore = false }
        let asked = generation
        do {
            let page = try await repository.reviews(coachID: coach.id, cursor: cursor)
            guard asked == generation else { return }
            let known = Set(reviews.map(\.id))
            reviews += page.items.filter { !known.contains($0.id) }
            nextCursor = page.nextCursor
            logger.debug(.coaches, "Reviews page appended for coach \(coach.id): \(page.items.count) reviews")
        } catch {
            report(error, of: "Paging the reviews")
        }
    }

    /// Pull-to-refresh: the first page again, in place of everything held, and the coach with it for the rating.
    func refresh() async {
        generation += 1
        let asked = generation
        let asOf = changes.version
        do {
            async let coachRead = repository.coach(id: coach.id)
            async let pageRead = repository.reviews(coachID: coach.id, cursor: nil)
            let (fresh, page) = try await (coachRead, pageRead)
            guard asked == generation else { return }
            coach = fresh
            reviews = page.items
            nextCursor = page.nextCursor
            version = asOf
            logger.debug(.coaches, "Reviews of coach \(coach.id) refreshed: \(page.items.count) reviews")
        } catch {
            report(error, of: "Refreshing the reviews")
        }
    }

    private func report(_ error: any Error, of what: String) {
        guard !AppError.isCancellation(error) else { return }
        logger.error(.coaches, "\(what) of coach \(coach.id) failed: \(error)")
        errorCenter.report(error)
    }
}
