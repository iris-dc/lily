import Foundation
import Observation

/// A coach's page: the coach as the list that opened it holds them, else as the session's cache does, then as the
/// backend answers, with the newest reviews beside. An opener that holds no copy hands over what it knows of the
/// coach, which the header draws until a coach is held; the cache is read whenever the coach is, so one fetched
/// ahead while the page is open shows at once. Decides what the pinned bar offers (the chat, the booking) and
/// opens the direct conversation, which goes on the tab's path over the page while the page still stands for the
/// caller who asked (`PlaceKeeping`). Every appearance reads both again, so the page is right on the way back
/// from a booking or a review; what it already shows stays while the request runs and when it fails.
@Observable
final class CoachPageViewModel {
    let destination: CoachDestination
    /// The page's own copy of the coach: what its read answered, or what the page was drawing when its read
    /// failed or found the coach gone; `nil` until then.
    private var own: Coach?
    /// The page's own read failed and none has been sent since.
    private var readFailed = false
    /// How many of the page's reads are out: a retry starts none beside one.
    private var readsOut = 0
    /// The coach is gone (deleted, suspended): the page closes.
    private(set) var isGone = false
    /// The first page of reviews, newest first; the page draws `shownReviews` of them.
    private(set) var reviews: [CoachReview] = []
    private(set) var hasLoadedReviews = false
    /// The reviews were asked for and never answered: the section offers a retry where the cards were awaited.
    private(set) var reviewsFailed = false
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
    /// The coaches read this session, or fetched ahead: what the page draws until its own read answers, kept
    /// current here.
    private let cache: any CoachCache
    /// The coach as just read, for the list behind the page.
    private let onChange: @MainActor (Coach) -> Void
    /// Where the conversation with the coach goes: a page on the tab's path, so the path says what covers this one.
    private let onConversation: (SportGroup) -> Void
    /// Whether a conversation that was waited for may still open: for the caller who asked, over this page.
    private let places: any PlaceKeeping
    /// Roughly where a coach without a venue works, in words, as the reader's device names it (`+Area`).
    let area: CoachPageArea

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
         cache: any CoachCache = NoOpCoachCache(),
         geocoder: any GeocodingService,
         onChange: @escaping @MainActor (Coach) -> Void = { _ in },
         places: (any PlaceKeeping)? = nil,
         onConversation: @escaping (SportGroup) -> Void = { _ in }) {
        self.onConversation = onConversation
        self.places = places ?? NoPlace(logger: logger)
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
        self.cache = cache
        area = CoachPageArea(geocoder: geocoder, cache: cache, logger: logger)
        self.onChange = onChange
    }

    var coachID: String { destination.id }

    /// The coach on screen: as this page read them, else the opener's copy, else the session's cache's, which the
    /// fetch-ahead may fill while the page is open.
    var coach: Coach? { own ?? destination.preview ?? cache.coach(id: coachID) }

    /// Nothing to show and the read failed: the screen offers a retry.
    var loadFailed: Bool { readFailed && coach == nil }

    /// The name the bar is titled with: the coach's, else the one the opener knew; nothing until a coach opened
    /// by id alone has answered.
    var title: String { coach?.displayName ?? destination.intro?.shownName ?? "" }

    /// What the opener knew of the coach, for the header while no coach is held.
    var intro: CoachIntro? { coach == nil ? destination.intro : nil }

    /// How far the page has come, as its fades are keyed: waiting with no coach to draw, the coach on screen, or
    /// the retry of a read that failed with none.
    var state: ListState { ListState(isInitialLoad: !loadFailed, isEmpty: coach == nil, loadFailed: loadFailed) }

    var isOwnPage: Bool { identity.currentUserID == coachID }

    /// The link to this page, for the bar's share: once a coach is on screen, so a page that turns out to be
    /// nobody's hands out nothing.
    var shareLink: URL? {
        coach.flatMap { CoachShareLink(coachID: $0.id).url }
    }

    /// What the bar's share does. With a coach on screen it follows who the page is of and whose it is, never how
    /// far the load has come: from the opener's copy to the backend's answer it is one value, so the bar's item
    /// stands unchanged under a finger while the page settles. Until a coach is on screen it is awaited, and a
    /// page that will have nobody to pass on (a first read that failed, a coach who is gone) offers none.
    var share: CoachPageShare {
        if let link = shareLink { return isOwnPage ? .sheet : .link(.coachPage(link, coachID: coachID)) }
        return coach == nil && !readFailed && !isGone ? .awaited : .none
    }

    /// Anyone may write to a coach but the coach themselves; a guest is asked to sign in first. Without the chat
    /// feature there is no conversation to open.
    var chat: CoachPageOffer {
        guard AppConfig.FeatureFlags.chat, coach != nil, !isOwnPage else { return .none }
        return offerForCaller
    }

    /// A session can be asked of a coach who takes bookings, by anyone but themselves; a guest signs in first.
    var booking: CoachPageOffer {
        guard let coach, coach.takesBookings, !isOwnPage else { return .none }
        return offerForCaller
    }

    /// A pack is asked of whom a session is, by the same people: the rows of an offer's packs lead on to "Get a
    /// pack", for a guest after the sign-in, and are plain lines where no booking is offered.
    var packs: CoachPageOffer { booking }

    /// The caller's finished session with this coach that is still to be reviewed: while there is one the page
    /// offers "Write a review".
    var sessionToReview: Booking? { bookings.bookingToReview(coachID: coachID) }

    func canReport(_ review: CoachReview) -> Bool {
        review.canBeReported(by: identity.currentUserID)
    }

    /// A photo may be reported by anyone signed in but the coach.
    var canReportPhotos: Bool { identity.currentUserID != nil && !isOwnPage }

    /// The photo in the coach's circle is their profile photo: reported by the same people, while there is one.
    var avatarReportTarget: ReportTarget? {
        canReportPhotos && coach?.avatar != nil ? .avatar(of: coachID) : nil
    }

    /// The newest reviews the page itself shows; the rest is behind "See all reviews".
    var shownReviews: [CoachReview] { Array(reviews.prefix(AppConfig.Coaches.pageReviewCount)) }

    /// Where "See all reviews" leads, with what is already loaded; `nil` while the page shows every review. A
    /// first page that names a next one has more behind it whatever the count says: the backend may answer a
    /// short page, and the count is one review a person.
    var reviewsDestination: CoachReviewsDestination? {
        let hasMore = reviewsCursor != nil || (coach?.rating.count ?? 0) > shownReviews.count
        guard let coach, hasLoadedReviews, hasMore else { return nil }
        return CoachReviewsDestination(coach: coach, loaded: reviews, nextCursor: reviewsCursor)
    }

    /// Reads the coach and the first page of reviews side by side. One popup at most: the coach's failure speaks
    /// for both. What failed last time is awaited again while the reads are out, so a retry shows as a wait. A
    /// coach who is gone is not asked for again: the page is closing, and the change it recorded starts the
    /// view's task once more.
    func load() async {
        guard !isGone else { return }
        logOpenOnce()
        readsOut += 1
        defer { readsOut -= 1 }
        (readFailed, reviewsFailed) = (false, false)
        async let coachRead = attempt { try await self.repository.coach(id: self.coachID) }
        async let reviewsRead = attempt { try await self.repository.reviews(coachID: self.coachID, cursor: nil) }
        let (coachResult, reviewsResult) = await (coachRead, reviewsRead)
        let coachAnswered = apply(coachResult)
        apply(reviewsResult, reporting: coachAnswered)
    }

    /// "Try again", of the page or of its reviews: nothing while a read is out, whose answer is the one awaited.
    func retry() async {
        guard readsOut == 0 else { return }
        await load()
    }

    /// One `coach_viewed` per screen instance, once the coach answered: a page that is gone was not viewed, and a
    /// coach looking at their own page is no visitor.
    private func recordViewedOnce() {
        guard !hasRecordedView, !isOwnPage else { return }
        hasRecordedView = true
        recorder.record(.coachViewed(coachID: coachID, at: now()))
    }

    /// Opens (or reopens) the direct conversation with the coach and hands it on to be pushed over the page, so
    /// Back returns here. The starter opens one at a time, so a second tap while one is opening is dropped there.
    /// A conversation that answers after the page was left, or after the caller's session, opens nothing.
    func message() async {
        guard chat == .open else { return }
        let asked = places.stand()
        guard let conversation = await conversations.start(with: coachID),
              places.stillStands(asked, orDrop: "The conversation with coach \(coachID)") else { return }
        onConversation(conversation)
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
        case .success(let answer):
            own = answer
            readFailed = false
            cache.store(answer)
            onChange(answer)
            recordViewedOnce()
            logger.info(.coaches, "Loaded coach \(coachID)")
            return true
        case .failure(let error):
            guard !AppError.isCancellation(error) else { return false }
            if error as? AppError == .coachNotFound {
                logger.warning(.coaches, "Coach \(coachID) is gone; the page closes")
                isGone = true
                // The page closes on what it draws; only the cache lets the coach go.
                own = coach
                cache.remove(id: coachID)
                changes.recordChange()
            } else {
                logger.error(.coaches, "Loading coach \(coachID) failed: \(error)")
                readFailed = true
                // What the page draws from the cache is its own from here on: the cache letting the coach go, or
                // the session's sweep, takes nothing off the screen.
                own = coach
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

    /// A guest asked for what only a signed-in caller gets; the page raises the sign-in sheet for it.
    func noteGuestAsk(_ ask: CoachGuestAsk) {
        logger.info(.auth, "Guest asked to \(ask.rawValue) on a coach's page; showing sign-in")
    }

    /// One line per screen instance, however often the view's task restarts, and what an opener without a copy
    /// found in the cache.
    private func logOpenOnce() {
        guard !hasLoggedOpen else { return }
        hasLoggedOpen = true
        logger.info(.coaches, "Coach \(coachID) opened")
        guard destination.preview == nil else { return }
        if coach != nil {
            logger.debug(.cache, "Coach \(coachID) opens on the cached coach")
        } else {
            logger.debug(.cache, "Coach \(coachID) opens with no cached coach; header known: \(destination.intro != nil)")
        }
    }
}
