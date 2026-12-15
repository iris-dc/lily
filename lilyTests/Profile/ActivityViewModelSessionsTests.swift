import Foundation
import Testing
@testable import lily

/// Activity's third section: the finished coach sessions, read with the games and the tournaments, folded like
/// them, absent without the coaches feature, and each row the way to its session's page.
@MainActor
struct ActivityViewModelSessionsTests {
    private static let moment = Date(timeIntervalSince1970: 1_800_100_000)

    private let events = FakeEventRepository()
    private let tournaments = FakeTournamentRepository()
    private let history = FakeSessionHistory()
    private let logger = SpyLogger()
    private let errorCenter: ErrorCenter

    init() {
        errorCenter = ErrorCenter(logger: logger)
    }

    private func makeViewModel(sessions: (any SessionHistoryReading)?) -> ActivityViewModel {
        ActivityViewModel(events: events,
                          tournaments: tournaments,
                          sessions: sessions,
                          errorCenter: errorCenter,
                          logger: logger,
                          now: { Self.moment })
    }

    @Test func theSessionsAreReadWithTheListsAndShownAsTheyStandNow() async {
        history.listed = [.fixture(id: "b1"), .fixture(id: "b2", role: .coach)]
        let viewModel = makeViewModel(sessions: history)

        await viewModel.load()

        #expect(viewModel.phase == .arrived && history.loadCount == 1)
        #expect(viewModel.sessions == history.listed && viewModel.visibleSessions == history.listed)
        #expect(history.momentsAsked.last == Self.moment, "judged by the view model's clock")

        history.listed = []
        #expect(viewModel.sessions.isEmpty, "read off the history, not kept from the load: no section is left behind")
    }

    /// A build without coaches has no history of sessions: nothing is listed, nothing folds, and the two lists
    /// load as before.
    @Test func withoutCoachesThereAreNoSessions() async {
        events.result = .success([.fixture(id: "g-1")])
        let viewModel = makeViewModel(sessions: nil)

        await viewModel.load()
        await viewModel.open(.fixture())

        #expect(viewModel.phase == .arrived && viewModel.activity?.events.count == 1)
        #expect(viewModel.sessions.isEmpty && !viewModel.hasMoreSessions && !viewModel.canShowLessSessions)
        #expect(history.loadCount == 0 && history.opened.isEmpty)
    }

    /// A history of sessions that could not be read is the screen's to tell, like a list's: the popup says why,
    /// a first load offers the retry, and the line is logged under the bookings' category.
    @Test func aFailedReadOfTheSessionsIsToldAndRetriedLikeTheLists() async {
        events.result = .success([.fixture(id: "g-1")])
        history.loadError = AppError.bookingsUnavailable
        let viewModel = makeViewModel(sessions: history)

        await viewModel.load()
        #expect(viewModel.state == .failed && errorCenter.current?.error == .bookingsUnavailable)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "sessions failed") == 1)
        #expect(logger.messages(in: .events, at: .warning).isEmpty, "the lists answered")

        history.loadError = nil
        await viewModel.load()
        #expect(viewModel.phase == .arrived && history.loadCount == 2, "Try again reads everything again")
    }

    /// A reload that fails on the sessions alone keeps the games and tournaments that answered: the history on
    /// screen takes them, and the failure is told once.
    @Test func aReloadThatFailsOnTheSessionsKeepsTheListsThatAnswered() async {
        events.result = .success([.fixture(id: "g-1")])
        let viewModel = makeViewModel(sessions: history)
        await viewModel.load()

        events.result = .success([.fixture(id: "g-1"), .fixture(id: "g-2")])
        history.loadError = AppError.network
        await viewModel.load()

        #expect(viewModel.phase == .arrived && viewModel.activity?.events.count == 2, "the fresh list is on screen")
        #expect(errorCenter.current?.error == .network)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "sessions failed") == 1)
        #expect(logger.count(in: .ui, at: .info, mentioning: "Presenting error") == 1, "told once")
        #expect(logger.messages(in: .events, at: .warning).isEmpty, "and not as the lists' failure")
    }

    /// The lists themselves failing beside the sessions is one failure, the lists': told once, under their category.
    @Test func aFailedListBesideFailedSessionsIsToldOnce() async {
        events.result = .failure(.network)
        history.loadError = AppError.bookingsUnavailable
        let viewModel = makeViewModel(sessions: history)

        await viewModel.load()

        #expect(viewModel.state == .failed && errorCenter.current?.error == .network)
        #expect(logger.count(in: .ui, at: .info, mentioning: "Presenting error") == 1)
        #expect(logger.messages(in: .events, at: .warning).count == 1 && logger.messages(in: .coaches, at: .warning).isEmpty)
    }

    @Test func aCancelledReadOfTheSessionsIsQuiet() async {
        history.loadError = CancellationError()
        let viewModel = makeViewModel(sessions: history)

        await viewModel.load()

        #expect(viewModel.state == .loading && errorCenter.current == nil)
    }

    /// The section opens at the latest five and grows by five, and folds back, as the two beside it do.
    @Test func theSessionsFoldLikeTheOtherSections() async {
        history.listed = (0..<12).map { .fixture(id: "b-\($0)") }
        let viewModel = makeViewModel(sessions: history)
        await viewModel.load()

        let first = viewModel.visibleSessions.map(\.id)
        #expect(first == ["b-0", "b-1", "b-2", "b-3", "b-4"])
        #expect(viewModel.hasMoreSessions && !viewModel.canShowLessSessions && !viewModel.canShowLessGames)
        viewModel.showMoreSessions()
        #expect(viewModel.visibleSessions.count == 10 && viewModel.hasMoreSessions && viewModel.canShowLessSessions)
        viewModel.showMoreSessions()
        #expect(viewModel.visibleSessions.count == 12 && !viewModel.hasMoreSessions)
        viewModel.showLessSessions()
        #expect(viewModel.visibleSessions.count == 5 && viewModel.hasMoreSessions && !viewModel.canShowLessSessions)
        #expect(viewModel.phase == .arrived, "folding is no new phase")
    }

    @Test func aRowOpensItsSessionThroughTheHistory() async {
        let session = ActivitySession.fixture(id: "b7", role: .coach)
        let viewModel = makeViewModel(sessions: history)

        await viewModel.open(session)

        #expect(history.opened == [session])
    }

    /// The profile's link row says what Activity holds: the sessions only where the build has coaches.
    @Test func theLinkRowNamesTheSessionsOnlyInABuildWithCoaches() {
        #expect(AppBranding.Activity.rowSubtitle(coaches: true) != AppBranding.Activity.rowSubtitle(coaches: false))
        #expect(AppBranding.Activity.rowSubtitle(coaches: true).contains("sessions"))
        #expect(!AppBranding.Activity.rowSubtitle(coaches: false).contains("sessions"))
        #expect(AppBranding.Activity.rowSubtitle() == AppBranding.Activity.rowSubtitle(coaches: AppConfig.FeatureFlags.coaches))
    }
}
