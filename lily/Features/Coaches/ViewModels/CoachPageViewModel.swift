import Foundation
import Observation

/// A coach's page: the coach as the list that opened it holds them, then as the backend answers, with the newest
/// reviews beside. Decides what the pinned bar offers (the chat, the booking) and opens the direct conversation,
/// whose chat the view pushes on the page's own stack. Every appearance reads both again, so the page is right on
/// the way back from a booking or a review; what it already shows stays while the request runs and when it fails.
@Observable
final class CoachPageViewModel {
    let destination: CoachDestination
    private(set) var coach: Coach?
    /// Nothing to show and the read failed: the screen offers a retry.
    private(set) var loadFailed = false
    /// The coach is gone (deleted, suspended): the page closes.
    private(set) var isGone = false
    /// The first page of reviews, newest first; the page draws `shownReviews` of them.
    private(set) var reviews: [CoachReview] = []
    private(set) var hasLoadedReviews = false
    /// The reviews were asked for and never answered: the section offers a retry where the spinner stood.
    private(set) var reviewsFailed = false
    private(set) var isStartingConversation = false
    /// The conversation whose chat the view pushes; SwiftUI clears it when the reader comes back.
    var openedConversation: SportGroup?
    private var reviewsCursor: String?
    private var hasRecordedView = false
    private var hasLoggedOpen = false

    private let repository: any CoachRepository
    private let bookings: any BookingsStore
    private let identity: any IdentityProvider
    private let conversations: any ConversationStarting
    private let changes: ChangeTracker
    private let errorCenter: ErrorCenter
    private let recorder: any InteractionRecorder
    private let logger: any Logging
    private let now: () -> Date
    /// The coach as just read, for the list behind the page.
    private let onChange: @MainActor (Coach) -> Void

    init(destination: CoachDestination,
         repository: any CoachRepository,
         bookings: any BookingsStore,
         identity: any IdentityProvider,
         conversations: any ConversationStarting,
         changes: ChangeTracker,
         errorCenter: ErrorCenter,
         recorder: any InteractionRecorder,
         logger: any Logging,
         now: @escaping () -> Date = { .now },
         onChange: @escaping @MainActor (Coach) -> Void = { _ in }) {
        self.destination = destination
        self.repository = repository
        self.bookings = bookings
        self.identity = identity
        self.conversations = conversations
        self.changes = changes
        self.errorCenter = errorCenter
        self.recorder = recorder
        self.logger = logger
        self.now = now
        self.onChange = onChange
        coach = destination.preview
    }

    var coachID: String { destination.id }

    /// The name the bar is titled with; nothing until a coach opened by id alone has answered.
    var title: String { coach?.shownName ?? "" }

    var isOwnPage: Bool { identity.currentUserID == coachID }

    /// Anyone may write to a coach but the coach themselves; a guest is asked to sign in first. Without the chat
    /// feature there is no conversation to open.
    var chat: CoachPageOffer {
        guard AppConfig.FeatureFlags.chat, let coach, !coach.isDeleted, !isOwnPage else { return .none }
        return offerForCaller
    }

    /// A session can be asked of a coach who takes bookings, by anyone but themselves; a guest signs in first.
    var booking: CoachPageOffer {
        guard let coach, coach.listed, !coach.isDeleted, !isOwnPage else { return .none }
        return offerForCaller
    }

    /// The caller's finished session with this coach that is still to be reviewed: while there is one the page
    /// offers "Write a review".
    var sessionToReview: Booking? { bookings.bookingToReview(coachID: coachID) }

    /// A review may be reported by anyone signed in but its author.
    func canReport(_ review: CoachReview) -> Bool {
        guard let userID = identity.currentUserID else { return false }
        return review.authorId != userID
    }

    /// The newest reviews the page itself shows; the rest is behind "See all reviews".
    var shownReviews: [CoachReview] { Array(reviews.prefix(AppConfig.Coaches.pageReviewCount)) }

    /// Where "See all reviews" leads, with what is already loaded; `nil` while the page shows every review.
    var reviewsDestination: CoachReviewsDestination? {
        guard let coach, hasLoadedReviews, coach.rating.count > shownReviews.count else { return nil }
        return CoachReviewsDestination(coach: coach, loaded: reviews, nextCursor: reviewsCursor)
    }

    /// Reads the coach and the first page of reviews side by side. One popup at most: the coach's failure speaks
    /// for both. A coach who is gone is not asked for again: the page is closing, and the change it recorded
    /// starts the view's task once more.
    func load() async {
        guard !isGone else { return }
        logOpenOnce()
        async let coachRead = attempt { try await self.repository.coach(id: self.coachID) }
        async let reviewsRead = attempt { try await self.repository.reviews(coachID: self.coachID, cursor: nil) }
        let (coachResult, reviewsResult) = await (coachRead, reviewsRead)
        let coachAnswered = apply(coachResult)
        apply(reviewsResult, reporting: coachAnswered)
    }

    /// One `coach_viewed` per screen instance, once the coach answered: a page that is gone was not viewed, and a
    /// coach looking at their own page is no visitor.
    private func recordViewedOnce() {
        guard !hasRecordedView, !isOwnPage else { return }
        hasRecordedView = true
        recorder.record(.coachViewed(coachID: coachID, at: now()))
    }

    /// Opens (or reopens) the direct conversation with the coach; the chat is pushed on this stack, so Back returns
    /// to the page.
    func message() async {
        guard chat == .open, !isStartingConversation else { return }
        isStartingConversation = true
        defer { isStartingConversation = false }
        if let conversation = await conversations.start(with: coachID) { openedConversation = conversation }
    }

    private var offerForCaller: CoachPageOffer {
        identity.currentUserID == nil ? .signIn : .open
    }

    private func attempt<Value>(_ read: () async throws -> Value) async -> Result<Value, any Error> {
        do {
            return .success(try await read())
        } catch {
            return .failure(error)
        }
    }

    /// Answers whether the coach was read. A coach who is gone closes the page and tells the lists; any other
    /// failure keeps what is on screen.
    private func apply(_ result: Result<Coach, any Error>) -> Bool {
        switch result {
        case .success(let loaded):
            coach = loaded
            loadFailed = false
            onChange(loaded)
            recordViewedOnce()
            logger.info(.coaches, "Loaded coach \(coachID)")
            return true
        case .failure(let error):
            guard !AppError.isCancellation(error) else { return false }
            if error as? AppError == .coachNotFound {
                logger.warning(.coaches, "Coach \(coachID) is gone; the page closes")
                isGone = true
                changes.recordChange()
            } else {
                logger.error(.coaches, "Loading coach \(coachID) failed: \(error)")
                if coach == nil { loadFailed = true }
            }
            errorCenter.report(error)
            return false
        }
    }

    private func apply(_ result: Result<Page<CoachReview>, any Error>, reporting: Bool) {
        switch result {
        case .success(let page):
            reviews = page.items
            reviewsCursor = page.nextCursor
            hasLoadedReviews = true
            reviewsFailed = false
        case .failure(let error):
            guard !AppError.isCancellation(error) else { return }
            logger.error(.coaches, "Loading reviews of coach \(coachID) failed: \(error)")
            reviewsFailed = !hasLoadedReviews
            if reporting { errorCenter.report(error) }
        }
    }

    /// One line per screen instance, however often the view's task restarts.
    private func logOpenOnce() {
        guard !hasLoggedOpen else { return }
        hasLoggedOpen = true
        logger.info(.coaches, "Coach \(coachID) opened")
    }
}
