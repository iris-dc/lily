import SwiftUI
import Testing
@testable import lily

@MainActor
struct TournamentOpenerTests {
    private let tournaments = FakeTournamentRepository()
    private let navigation = AppNavigation()
    private let logger = SpyLogger()
    private let cache: InMemoryTournamentDetailCache
    private let errorCenter: ErrorCenter
    private let opener: TournamentOpener

    init() {
        errorCenter = ErrorCenter(logger: logger)
        cache = InMemoryTournamentDetailCache(logger: logger)
        opener = TournamentOpener(tournaments: tournaments,
                                  navigation: navigation,
                                  places: ShellPlaceKeeper(over: navigation, logger: logger),
                                  cache: cache,
                                  errorCenter: errorCenter,
                                  logger: logger)
    }

    @Test func aKnownTournamentIsFetchedForItsNameAndPushedOnTheChatsStack() async {
        tournaments.details["t1"] = .fixture(tournament: .fixture(id: "t1", name: "Kickers Cup"))

        let opened = await opener.open(tournamentID: "t1", matchID: "r01p002", from: "a test")

        #expect(opened && tournaments.fetchedIDs == ["t1"])
        #expect(navigation.selectedTab == .chat && navigation.chatPath.count == 1)
    }

    /// The detail fetched for the name is the pushed screen's first frame: kept, so the screen draws its entries
    /// and matches at once. One that could not be opened leaves nothing behind.
    @Test func theFetchedDetailIsKeptForTheScreenItOpens() async {
        let entries = [TournamentEntry.fixture(id: "e1"), TournamentEntry.fixture(id: "e2", seed: 2)]
        tournaments.details["t1"] = .fixture(tournament: .fixture(id: "t1", name: "Kickers Cup"), entries: entries)

        await opener.open(tournamentID: "t1", matchID: nil, from: "a test")
        await opener.open(tournamentID: "gone", matchID: nil, from: "a test")

        #expect(cache.detail(id: "t1")?.entries.map(\.id) == ["e1", "e2"])
        #expect(cache.detail(id: "gone") == nil)
    }

    @Test func aGoneTournamentReachesThePopupWithOneWarning() async {
        let opened = await opener.open(tournamentID: "t1", matchID: nil, from: "a notification")

        #expect(!opened && navigation.chatPath.isEmpty)
        #expect(errorCenter.current?.error == .tournamentNotFound)
        let reason = "\(AppError.tournamentNotFound)"
        #expect(logger.count(in: .tournaments, at: .warning) == 1)
        #expect(logger.hasLine(in: .tournaments, at: .warning, mentioning: "t1", "a notification", reason))
    }

    @Test func aCancelledOpenReportsNothing() async {
        tournaments.thrownError = CancellationError()

        let opened = await opener.open(tournamentID: "t1", matchID: nil, from: "a notification")

        #expect(!opened && navigation.chatPath.isEmpty && errorCenter.current == nil)
        #expect(logger.messages(in: .tournaments, at: .warning).isEmpty)
    }
}
