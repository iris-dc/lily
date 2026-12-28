import Foundation
import Testing
@testable import lily

/// Activity's past games come a page at a time, the latest first: the screen opens on the first page, and "Show
/// more" reads the next one only once it has shown every game held and the history names more.
@MainActor
struct ActivityPagingTests {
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

    /// `count` past games named `prefix-<n>`, the latest first.
    private func games(_ prefix: String, _ count: Int, before base: TimeInterval) -> [SportEvent] {
        (0..<count).map { .fixture(id: "\(prefix)-\($0)", startsAt: Date(timeIntervalSince1970: base - Double($0) * 60)) }
    }

    @Test func theScreenOpensOnTheFirstPageAlone() async {
        events.pagesByCursor = [nil: Page(items: games("a", 7, before: 10_000), nextCursor: "c-2")]
        let viewModel = makeViewModel()

        await viewModel.load()

        #expect(viewModel.activity?.events.count == 7 && viewModel.visibleGames.count == AppConfig.Activity.visibleBatch)
        #expect(events.requestedCursors == [nil] && events.requestedScopes == [.past])
        #expect(viewModel.hasMoreGames)
    }

    /// The fold grows through the games held without a request; the next page is read when the last of them shows.
    @Test func showMoreReadsTheNextPageOnceEveryGameHeldIsShown() async {
        events.pagesByCursor = [nil: Page(items: games("a", 7, before: 10_000), nextCursor: "c-2"),
                                "c-2": Page(items: games("b", 3, before: 5_000))]
        let viewModel = makeViewModel()
        await viewModel.load()

        await viewModel.readMoreGamesIfShown()
        #expect(events.requestedCursors == [nil], "five of seven shown: nothing is read ahead of the reader")

        viewModel.showMoreGames()
        await settle(until: { self.events.requestedCursors.count == 2 })
        await settle(until: { viewModel.activity?.events.count == 10 })

        let expected = games("a", 7, before: 10_000).map(\.id) + games("b", 3, before: 5_000).map(\.id)
        #expect(viewModel.activity?.events.map(\.id) == expected)
        #expect(viewModel.visibleGames.count == 10 && !viewModel.hasMoreGames, "the history's end offers nothing more")
        #expect(events.requestedCursors == [nil, "c-2"])
    }

    /// A game may come on two pages (its start moved), and a page may be empty and still name a next one.
    @Test func aRepeatIsDroppedAndAnEmptyPageKeepsTheOffer() async {
        events.pagesByCursor = [nil: Page(items: games("a", 2, before: 10_000), nextCursor: "c-2"),
                                "c-2": Page(items: [], nextCursor: "c-3"),
                                "c-3": Page(items: games("a", 1, before: 10_000) + games("b", 1, before: 5_000))]
        let viewModel = makeViewModel()
        await viewModel.load()

        await viewModel.readMoreGamesIfShown()
        #expect(viewModel.activity?.events.count == 2 && viewModel.hasMoreGames, "an empty page is not the end")
        await viewModel.readMoreGamesIfShown()

        #expect(viewModel.activity?.events.map(\.id) == ["a-0", "a-1", "b-0"] && !viewModel.hasMoreGames)
        #expect(events.requestedCursors == [nil, "c-2", "c-3"])
    }

    @Test func aFailedPageReachesThePopupAndKeepsTheHistoryAndTheOffer() async {
        events.pagesByCursor = [nil: Page(items: games("a", 2, before: 10_000), nextCursor: "c-2")]
        let viewModel = makeViewModel()
        await viewModel.load()
        events.result = .failure(.network)

        await viewModel.readMoreGamesIfShown()

        #expect(errorCenter.current?.error == .network && viewModel.activity?.events.count == 2)
        #expect(viewModel.hasMoreGames, "Show more asks again")
        #expect(logger.messages(in: .events, at: .warning).count == 1)
    }

    /// The screen reloads on every return from a game it opened. Over a history read past its first page the
    /// reload renews that page in place: the games of the later pages stay where they are, a game that began
    /// since comes on top, and the cursor stands, so "Show more" reads on from where the reader was.
    @Test func aReloadKeepsThePagesReadAndRenewsTheFirst() async {
        events.pagesByCursor = [nil: Page(items: games("a", 2, before: 10_000), nextCursor: "c-2"),
                                "c-2": Page(items: games("b", 2, before: 5_000), nextCursor: "c-3"),
                                "c-3": Page(items: games("c", 1, before: 1_000))]
        let viewModel = makeViewModel()
        await viewModel.load()
        await viewModel.readMoreGamesIfShown()
        #expect(viewModel.activity?.events.map(\.id) == ["a-0", "a-1", "b-0", "b-1"] && viewModel.hasMoreGames)

        let renamed = SportEvent.fixture(id: "a-1", title: "Renamed", startsAt: Date(timeIntervalSince1970: 10_000 - 60))
        let began = SportEvent.fixture(id: "n-0", startsAt: Date(timeIntervalSince1970: 20_000))
        let first = games("a", 1, before: 10_000)
        events.pagesByCursor[nil] = Page(items: [began] + first + [renamed], nextCursor: "c-2-moved")
        await viewModel.load()

        #expect(viewModel.activity?.events.map(\.id) == ["n-0", "a-0", "a-1", "b-0", "b-1"], "nothing read is dropped")
        #expect(viewModel.activity?.events.first { $0.id == "a-1" }?.title == "Renamed", "the first page is renewed")
        #expect(viewModel.hasMoreGames && events.requestedCursors == [nil, "c-2", nil])

        await viewModel.readMoreGamesIfShown()

        #expect(events.requestedCursors == [nil, "c-2", nil, "c-3"], "the history reads on from where it stood")
        #expect(viewModel.activity?.events.map(\.id) == ["n-0", "a-0", "a-1", "b-0", "b-1", "c-0"])
        viewModel.showMoreGames()
        #expect(viewModel.visibleGames.count == 6 && !viewModel.hasMoreGames, "the history's end offers nothing more")
    }

    /// A history that holds its first page alone is that page: a reload takes it as it reads now, a game that
    /// left it included, with its cursor.
    @Test func aReloadOfTheFirstPageAloneTakesItAsItReadsNow() async {
        events.pagesByCursor = [nil: Page(items: games("a", 3, before: 10_000), nextCursor: "c-2")]
        let viewModel = makeViewModel()
        await viewModel.load()

        events.pagesByCursor = [nil: Page(items: games("a", 2, before: 10_000), nextCursor: "c-2-moved"),
                                "c-2-moved": Page(items: games("b", 1, before: 5_000))]
        await viewModel.load()

        #expect(viewModel.activity?.events.map(\.id) == ["a-0", "a-1"] && viewModel.hasMoreGames)

        await viewModel.readMoreGamesIfShown()
        #expect(events.requestedCursors == [nil, nil, "c-2-moved"])
        #expect(viewModel.activity?.events.map(\.id) == ["a-0", "a-1", "b-0"])
    }

    /// A reload that fails over a history read past its first page keeps every page and the cursor.
    @Test func aFailedReloadKeepsThePagesRead() async {
        events.pagesByCursor = [nil: Page(items: games("a", 2, before: 10_000), nextCursor: "c-2"),
                                "c-2": Page(items: games("b", 2, before: 5_000), nextCursor: "c-3")]
        let viewModel = makeViewModel()
        await viewModel.load()
        await viewModel.readMoreGamesIfShown()
        events.result = .failure(.network)

        await viewModel.load()

        #expect(viewModel.activity?.events.count == 4 && viewModel.hasMoreGames && errorCenter.current?.error == .network)
    }
}
