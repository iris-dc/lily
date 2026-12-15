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

    /// The finished coach sessions as they read now, the ones the caller took and the ones they gave, the latest
    /// first; read off the lists behind them, so a booking that changes elsewhere shows here as it stands.
    var sessions: [ActivitySession] { sessionHistory?.sessions(now: now()) ?? [] }

    /// The latest rows up to the visible count: long lists open folded so a year of games is not one endless wall.
    var visibleGames: [EventSummary] { gamesFold.visible(of: activity?.events ?? []) }
    var visibleTournaments: [TournamentSummary] { tournamentsFold.visible(of: activity?.tournaments ?? []) }
    var visibleSessions: [ActivitySession] { sessionsFold.visible(of: sessions) }
    var hasMoreGames: Bool { gamesFold.hasMore(of: activity?.events.count ?? 0) }
    var hasMoreTournaments: Bool { tournamentsFold.hasMore(of: activity?.tournaments.count ?? 0) }
    var hasMoreSessions: Bool { sessionsFold.hasMore(of: sessions.count) }

    /// A section grown past the first batch offers the way back; folding returns it to the latest few.
    var canShowLessGames: Bool { gamesFold.canShowLess }
    var canShowLessTournaments: Bool { tournamentsFold.canShowLess }
    var canShowLessSessions: Bool { sessionsFold.canShowLess }

    func showMoreGames() { gamesFold.showMore() }
    func showMoreTournaments() { tournamentsFold.showMore() }
    func showMoreSessions() { sessionsFold.showMore() }
    func showLessGames() { gamesFold.showLess() }
    func showLessTournaments() { tournamentsFold.showLess() }
    func showLessSessions() { sessionsFold.showLess() }

    /// Loads the lists together, or reloads them on retry; a history already on screen stays while the requests
    /// run and when one fails, as a profile keeps its shared lists. A first load shows nothing until all of it is
    /// read, so its one retry reads everything.
    func load() async {
        logOpenOnce()
        if activity == nil { state = .loading }
        async let pastGames = events.events(in: .past, near: nil)
        async let mine = tournaments.tournaments(in: .mine, near: nil)
        async let coaching: Void = loadSessions()
        let loaded: Activity
        do {
            loaded = Self.reduce(games: try await pastGames, rooms: try await mine)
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
