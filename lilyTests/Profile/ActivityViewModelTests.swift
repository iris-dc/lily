import Foundation
import Testing
@testable import lily

@MainActor
struct ActivityViewModelTests {
    private let events = FakeEventRepository()
    private let tournaments = FakeTournamentRepository()
    private let logger = SpyLogger()
    private let errorCenter: ErrorCenter

    init() {
        errorCenter = ErrorCenter(logger: logger)
    }

    private func makeViewModel() -> ActivityViewModel {
        ActivityViewModel(events: events, tournaments: tournaments, errorCenter: errorCenter, logger: logger)
    }

    @Test func loadReducesBothListsToSummariesLatestFirst() async {
        events.result = .success([.fixture(id: "g-1", title: "Older", startsAt: Date(timeIntervalSince1970: 1_000)),
                                  .fixture(id: "g-2", title: "Newer", startsAt: Date(timeIntervalSince1970: 2_000))])
        tournaments.result = .success([
            .fixture(id: "t-done", status: .completed, startsAt: Date(timeIntervalSince1970: 500)),
            .fixture(id: "t-open", status: .registration),
            .fixture(id: "t-cancelled", status: .cancelled),
            .fixture(id: "t-running", status: .inProgress),
        ])
        let viewModel = makeViewModel()

        await viewModel.load()

        #expect(viewModel.activity?.events.map(\.id) == ["g-2", "g-1"])
        #expect(viewModel.activity?.tournaments.map(\.id) == ["t-done"], "only a completed tournament is history")
    }

    @Test func loadAsksForPastGamesWithoutAPositionAndForMine() async {
        let viewModel = makeViewModel()

        await viewModel.load()

        #expect(events.requestedScopes == [.past] && events.requestedPositions == [nil])
        #expect(tournaments.requestedScopes == [.mine] && tournaments.requestedPositions == [nil])
    }

    @Test func aFailedLoadReachesThePopupAndOffersARetry() async {
        events.result = .failure(.eventsUnavailable)
        let viewModel = makeViewModel()

        await viewModel.load()

        #expect(viewModel.state == .failed)
        #expect(errorCenter.current?.error == .eventsUnavailable)
        // A refusal the screen expects (it shows the retry) logs at warning, not error.
        #expect(logger.messages(in: .events, at: .warning).count == 1)
    }

    /// The view's task restarts on the way back from a pushed game: the history on screen stays while the reload
    /// runs and when it fails, and the popup says why.
    @Test func aReloadKeepsTheHistory() async {
        events.result = .success([.fixture(id: "g-1")])
        let viewModel = makeViewModel()
        await viewModel.load()
        events.holdsRequests = true
        let reload = Task { await viewModel.load() }
        await settle(until: { events.requestedScopes.count == 2 })
        #expect(viewModel.activity?.events.map(\.id) == ["g-1"], "no wait over a history already on screen")

        events.result = .failure(.network)
        events.releaseRequests()
        await reload.value

        #expect(viewModel.activity?.events.map(\.id) == ["g-1"])
        #expect(errorCenter.current?.error == .network)
    }

    @Test func cancellationNeitherFailsTheScreenNorReports() async {
        events.thrownError = CancellationError()
        let viewModel = makeViewModel()

        await viewModel.load()

        #expect(viewModel.state == .loading)
        #expect(errorCenter.current == nil)
    }

    /// The screen fades on the phase, never on the lists: the first answer and a failure are new phases; a history
    /// reloaded with other rows is not, neither while its request is out nor once it answered, and neither is one
    /// unfolded, so the rows on screen keep their place.
    @Test func thePhaseFollowsTheStateWithoutTheLists() async {
        events.result = .success([.fixture(id: "g-1")])
        let viewModel = makeViewModel()
        #expect(viewModel.phase == .waiting)

        await viewModel.load()
        #expect(viewModel.phase == .arrived)

        events.result = .success([.fixture(id: "g-1"), .fixture(id: "g-2")])
        events.holdsRequests = true
        let reload = Task { await viewModel.load() }
        await settle(until: { events.requestedScopes.count == 2 })
        #expect(viewModel.phase == .arrived, "a reload is no new phase while its request is out")
        events.releaseRequests()
        await reload.value
        viewModel.showMoreGames()
        #expect(viewModel.activity?.events.count == 2 && viewModel.phase == .arrived, "nor once it answered or unfolded")

        events.result = .failure(.eventsUnavailable)
        let failing = makeViewModel()
        await failing.load()
        #expect(failing.phase == .failed)
    }

    @Test func theOpenIsLoggedOncePerScreen() async {
        let viewModel = makeViewModel()

        await viewModel.load()
        await viewModel.load()

        #expect(logger.messages(in: .events, at: .info).mentioning("Activity opened").count == 1)
    }

    /// The mock wiring end to end: the fixtures' past games arrive as summaries, the latest first; no tournament has
    /// finished in the mock, so its history section says none yet.
    @Test func theMockWiringServesThePastFixtures() async {
        let viewModel = makePreviewDependencies().makeActivityViewModel()

        await viewModel.load()

        #expect(viewModel.activity?.events.map(\.id) == ["mock-event-past-0", "mock-event-past-1", "mock-event-past-2"])
        #expect(viewModel.activity?.tournaments.isEmpty == true)
    }

    /// Long lists open folded: the latest five show, and each "Show more" reveals another five.
    @Test func sectionsShowTheLatestFiveAndGrowByFive() async {
        events.result = .success((0..<12).map {
            .fixture(id: "g-\($0)", startsAt: Date(timeIntervalSince1970: Double(1_000 - $0)))
        })
        tournaments.result = .success((0..<7).map {
            .fixture(id: "t-\($0)", status: .completed, startsAt: Date(timeIntervalSince1970: Double(1_000 - $0)))
        })
        let viewModel = makeViewModel()

        await viewModel.load()

        #expect(viewModel.visibleGames.map(\.id) == ["g-0", "g-1", "g-2", "g-3", "g-4"])
        #expect(viewModel.hasMoreGames && viewModel.hasMoreTournaments)
        #expect(!viewModel.canShowLessGames && !viewModel.canShowLessTournaments, "nothing to fold yet")
        viewModel.showMoreGames()
        #expect(viewModel.visibleGames.count == 10 && viewModel.hasMoreGames && viewModel.canShowLessGames)
        viewModel.showMoreGames()
        #expect(viewModel.visibleGames.count == 12 && !viewModel.hasMoreGames)
        viewModel.showLessGames()
        #expect(viewModel.visibleGames.count == 5 && viewModel.hasMoreGames && !viewModel.canShowLessGames)
        viewModel.showMoreTournaments()
        #expect(viewModel.visibleTournaments.count == 7 && !viewModel.hasMoreTournaments)
        #expect(viewModel.canShowLessTournaments)
        viewModel.showLessTournaments()
        #expect(viewModel.visibleTournaments.count == 5 && !viewModel.canShowLessTournaments)
    }

    /// A history row is led by what is known of the game, so the row still reads type, date, place. The history
    /// lists a game from its start: it reads "Started" until its finish has passed or, with no finish, until a
    /// day after it began, and "Ended" from then on.
    @Test func aHistoryRowSaysEndedOnlyOnceTheGameIsOver() {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let open = EventSummary(id: "e", title: "Thursday futsal", type: .football, startsAt: start, locationName: "Hall")
        var timed = open
        timed.endsAt = start.addingTimeInterval(2 * .hour)
        let (started, ended) = (AppBranding.Events.started, AppBranding.Events.ended)
        func caption(_ summary: EventSummary, hoursIn: Double) -> String {
            summary.historyCaption(at: start.addingTimeInterval(hoursIn * .hour))
        }

        #expect(caption(open, hoursIn: 1) == started + AppBranding.Events.captionSeparator + open.caption)
        #expect(caption(open, hoursIn: 23).hasPrefix(started), "nothing says a game with no finish is over yet")
        #expect(caption(open, hoursIn: 24) == ended + AppBranding.Events.captionSeparator + open.caption)
        #expect(caption(timed, hoursIn: 1).hasPrefix(started), "its finish lies ahead")
        #expect(caption(timed, hoursIn: 2).hasPrefix(ended), "its finish has come")
    }

    /// The history's rows are made of whole games and keep the finish; a profile's rows have none to keep.
    @Test func aRowOfTheHistoryKeepsTheGamesFinish() async {
        let finish = Date(timeIntervalSince1970: 1_800_007_200)
        events.result = .success([SportEvent(id: "g-1",
                                             title: "t",
                                             type: .tennis,
                                             startsAt: finish.addingTimeInterval(-2 * .hour),
                                             endsAt: finish,
                                             location: EventLocation(name: "l", coordinate: AppConfig.Location.mockCenter),
                                             capacity: 4,
                                             participantCount: 1,
                                             hostName: "h")])
        let viewModel = makeViewModel()

        await viewModel.load()

        #expect(viewModel.visibleGames.map(\.endsAt) == [finish])
    }

    @Test func aShortSectionShowsWholeWithNothingMoreToReveal() async {
        events.result = .success([.fixture(id: "g-1")])
        let viewModel = makeViewModel()

        await viewModel.load()

        #expect(viewModel.visibleGames.count == 1 && !viewModel.hasMoreGames && !viewModel.hasMoreTournaments)
    }
}
