import Foundation
import Observation

/// The caller's own history on Profile: the games they joined that have started (`EventScope.past`), the finished
/// tournaments among their rooms (`.mine` keeps them; a cancelled one is no history, as on a profile's shared lists)
/// and, in a build with coaches, their finished coach sessions on both sides (`SessionHistoryReading`). The two
/// lists land in one state and the sessions are read beside them, so the screen has one wait and one retry for all
/// of it.
@Observable
final class ActivityViewModel {
    enum State: Equatable {
        case loading
        case loaded(Activity)
        /// The popup said what went wrong; the screen offers to try again.
        case failed
    }

    /// What the screen shows, already reduced to the rows' summaries, each list the latest start first.
    nonisolated struct Activity: Equatable, Sendable {
        let events: [EventSummary]
        let tournaments: [TournamentSummary]
    }

    private(set) var state: State = .loading
    /// The rows each section shows; "Show more" grows one by a batch, "Show less" folds it back to the first.
    private var gamesFold = ListFold(batch: AppConfig.Activity.visibleBatch)
    private var tournamentsFold = ListFold(batch: AppConfig.Activity.visibleBatch)
    private var sessionsFold = ListFold(batch: AppConfig.Activity.visibleBatch)
    /// The past games come a page at a time, the latest first: the cursor of the next page, `nil` once the history
    /// was read to its end. "Show more" reads on from it when it has shown every game held.
    private var pastCursor: String?
    private var isReadingMoreGames = false
    /// Whether a page after the first was read into the history on screen: a reload then keeps those pages.
    private var holdsLaterPages = false

    private let events: any EventRepository
    private let tournaments: any TournamentRepository
    /// The caller's finished coach sessions; `nil` in a build without coaches, which has no such section.
    private let sessionHistory: (any SessionHistoryReading)?
    private let errorCenter: ErrorCenter
    private let logger: any Logging
    private let now: () -> Date
    private var hasLoggedOpen = false

    init(events: any EventRepository,
         tournaments: any TournamentRepository,
         sessions: (any SessionHistoryReading)? = nil,
         errorCenter: ErrorCenter,
         logger: any Logging,
         now: @escaping () -> Date = { .now }) {
        self.events = events
        self.tournaments = tournaments
        sessionHistory = sessions
        self.errorCenter = errorCenter
        self.logger = logger
        self.now = now
    }

    var activity: Activity? {
        if case .loaded(let activity) = state { return activity }
        return nil
    }

    /// The state without its lists: what the screen's fade runs on, so a history reloaded in place, or folded and
    /// unfolded, is no new phase.
    var phase: LoadPhase {
        switch state {
        case .loading: .waiting
        case .loaded: .arrived
        case .failed: .failed
        }
    }

    /// The moment the rows are read at: a game's row says "Ended" or "Started" by it.
    var moment: Date { now() }

    /// The finished coach sessions as they read now, the ones the caller took and the ones they gave, the latest
    /// first; read off the lists behind them, so a booking that changes elsewhere shows here as it stands.
    var sessions: [ActivitySession] { sessionHistory?.sessions(now: now()) ?? [] }

    /// The latest rows up to the visible count: long lists open folded so a year of games is not one endless wall.
    var visibleGames: [EventSummary] { gamesFold.visible(of: activity?.events ?? []) }
    var visibleTournaments: [TournamentSummary] { tournamentsFold.visible(of: activity?.tournaments ?? []) }
    var visibleSessions: [ActivitySession] { sessionsFold.visible(of: sessions) }
    var hasMoreGames: Bool { gamesFold.hasMore(of: activity?.events.count ?? 0) || (gamesFold.isOpen && pastCursor != nil) }
    var hasMoreTournaments: Bool { tournamentsFold.hasMore(of: activity?.tournaments.count ?? 0) }
    var hasMoreSessions: Bool { sessionsFold.hasMore(of: sessions.count) }

    /// A section grown past the first batch offers the way back; folding returns it to the latest few.
    var canShowLessGames: Bool { gamesFold.canShowLess }
    var canShowLessTournaments: Bool { tournamentsFold.canShowLess }
    var canShowLessSessions: Bool { sessionsFold.canShowLess }

    /// Shows the next batch; once every game held is shown and the history goes on, its next page is read.
    func showMoreGames() {
        gamesFold.showMore()
        Task { [weak self] in await self?.readMoreGamesIfShown() }
    }
    func showMoreTournaments() { tournamentsFold.showMore() }
    func showMoreSessions() { sessionsFold.showMore() }
    func showLessGames() { gamesFold.showLess() }
    func showLessTournaments() { tournamentsFold.showLess() }
    func showLessSessions() { sessionsFold.showLess() }

    /// Loads the lists together, and reloads them on retry and on every return from a page a row opened; a
    /// history already on screen stays while the requests run and when one fails, as a profile keeps its shared
    /// lists. A first load shows nothing until all of it is read, so its one retry reads everything.
    func load() async {
        logOpenOnce()
        if activity == nil { state = .loading }
        async let pastGames = events.page(of: .past, after: nil)
        async let mine = tournaments.tournaments(in: .mine, near: nil)
        async let coaching: Void = loadSessions()
        let loaded: Activity
        do {
            let firstPage = try await pastGames
            let fresh = Self.reduce(games: firstPage.items, rooms: try await mine)
            loaded = taking(fresh, next: firstPage.nextCursor)
        } catch {
            fail(error, reading: "history", under: .events)
            return
        }
        // A history on screen takes the lists that answered, whatever becomes of the sessions' read.
        let isShown = activity != nil
        if isShown { state = .loaded(loaded) }
        do {
            try await coaching
            if !isShown { state = .loaded(loaded) }
        } catch {
            fail(error, reading: "the history's sessions", under: .coaches)
        }
    }

    /// The first page as it lands. Over a history whose later pages were read it renews the games it names and
    /// adds the ones that began since, while the rest and the cursor stay: the reader who comes back from a game
    /// far down the list finds it there. Any other history is the page itself, from its start.
    private func taking(_ fresh: Activity, next cursor: String?) -> Activity {
        guard holdsLaterPages, let held = activity else {
            pastCursor = cursor
            return fresh
        }
        let renewed = Set(fresh.events.map(\.id))
        let rest = held.events.filter { !renewed.contains($0.id) }
        return Activity(events: (fresh.events + rest).sorted { $0.startsAt > $1.startsAt }, tournaments: fresh.tournaments)
    }

    /// The next page of past games, read once "Show more" has shown every game held and the history names more:
    /// never ahead of the reader, so a year of games costs the pages somebody asked to see. A page may be empty
    /// and still name a next one, and a game may come twice (its start moved): repeats go by id, and the end is
    /// the page that names no next. A failure reaches the popup and keeps what is shown and the cursor.
    func readMoreGamesIfShown() async {
        guard let cursor = pastCursor, !isReadingMoreGames, let shown = activity,
              !gamesFold.hasMore(of: shown.events.count) else { return }
        isReadingMoreGames = true
        defer { isReadingMoreGames = false }
        do {
            let page = try await events.page(of: .past, after: cursor)
            // A reload meanwhile started the history over: this page continues one that is gone.
            guard pastCursor == cursor, let current = activity else { return }
            let held = Set(current.events.map(\.id))
            let more = page.items.filter { !held.contains($0.id) }.map { EventSummary($0) }
            state = .loaded(Activity(events: (current.events + more).sorted { $0.startsAt > $1.startsAt },
                                     tournaments: current.tournaments))
            pastCursor = page.nextCursor
            holdsLaterPages = true
            logger.info(.events, "Activity read \(more.count) more past games; more remain: \(pastCursor != nil)")
        } catch {
            fail(error, reading: "more of the history", under: .events)
        }
    }

    /// A read failed: logged under the category of what was read and told once, with the retry offered where
    /// nothing is on screen. A cancelled read is quiet and leaves the screen as it was.
    private func fail(_ error: any Error, reading what: String, under category: LogCategory) {
        guard !AppError.isCancellation(error) else { return }
        logger.warning(category, "Loading \(what) failed: \(error)")
        if activity == nil { state = .failed }
        errorCenter.report(error)
    }

    /// A session's row was tapped: its own page shows on the Coaches tab.
    func open(_ session: ActivitySession) async {
        await sessionHistory?.open(session)
    }

    /// What stands behind the sessions is read while the lists load; nothing in a build without coaches.
    private func loadSessions() async throws {
        try await sessionHistory?.load()
    }

    /// The games come past already, the latest first; sorting again costs nothing and frees the screen from trusting
    /// the order. Mine holds every status, so the finished tournaments are picked out here.
    nonisolated private static func reduce(games: [SportEvent], rooms: [Tournament]) -> Activity {
        Activity(events: games.sorted { $0.startsAt > $1.startsAt }.map { EventSummary($0) },
                 tournaments: rooms.filter { $0.status == .completed }
                     .sorted { $0.startsAt > $1.startsAt }
                     .map { TournamentSummary($0) })
    }

    /// One line per screen instance, however often the view's task restarts.
    private func logOpenOnce() {
        guard !hasLoggedOpen else { return }
        hasLoggedOpen = true
        logger.info(.events, "Activity opened")
    }
}
