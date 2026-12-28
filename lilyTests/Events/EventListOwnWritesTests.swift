import Foundation
import Testing
@testable import lily

/// The backend's index of a person's games follows a write a moment late. For a short while a game the caller
/// just joined, made or left stands over what Home's list reads: over a first page and a later one, and whether
/// the list took the write itself or was told of one made on another screen.
@MainActor
struct EventListOwnWritesTests {
    private let repository = FakeEventRepository()
    private let identity = FakeIdentityProvider(currentUserID: "u-1")
    private let logger = SpyLogger()
    private let clock = DateClock(Date(timeIntervalSince1970: 1_800_000_000))
    private let errorCenter: ErrorCenter

    init() {
        errorCenter = ErrorCenter(logger: logger)
    }

    private func game(_ id: String, hoursAhead: Double, isJoined: Bool = true) -> SportEvent {
        .fixture(id: id, startsAt: clock.now.addingTimeInterval(hoursAhead * .hour), isJoined: isJoined)
    }

    private func makeList() -> EventListViewModel {
        makeEventListViewModel(scope: .joined,
                               repository: repository,
                               identity: identity,
                               errorCenter: errorCenter,
                               logger: logger,
                               now: { [clock] in clock.now })
    }

    /// The backend's index of a person's games follows a write a moment late: a game just joined stays in the
    /// list over an answer that lacks it, one just left stays out of an answer that still holds it, and after
    /// the grace the answer is taken as it is.
    @Test func aGameJustWrittenStandsOverAnAnswerThatLagsIt() async {
        let (held, joined) = (game("e1", hoursAhead: 1), game("e2", hoursAhead: 2))
        repository.pagesByCursor = [nil: Page(items: [held])]
        let list = makeList()
        await list.load()

        list.replace(joined)
        await list.load()
        #expect(list.events.map(\.id) == ["e1", "e2"], "the join is not lost to a list read right after it")

        repository.pagesByCursor = [nil: Page(items: [held, joined])]
        list.replace(game("e1", hoursAhead: 1, isJoined: false))
        await list.load()
        #expect(list.events.map(\.id) == ["e2"], "the leave is not undone by a list read right after it")

        clock.advance(by: AppConfig.Events.ownWriteGrace + 1)
        await list.load()
        #expect(list.events.map(\.id) == ["e1", "e2"], "past the grace the backend's word stands")
    }

    /// A join made on a detail opened from Explore, Chats, a profile or the Coaches tab is told to Home's list,
    /// not put into it: the list reads again on the tracker and holds the game over an answer that lacks it.
    @Test func aGameWrittenOnAnotherScreenStandsOverAnAnswerThatLagsIt() async {
        repository.pagesByCursor = [nil: Page(items: [game("e1", hoursAhead: 1)])]
        let list = makeList()
        await list.load()

        list.noteOwnWrite(game("e2", hoursAhead: 2))
        #expect(list.events.map(\.id) == ["e1"], "told, not shown: the list's next read shows it")
        await list.load()

        #expect(list.events.map(\.id) == ["e1", "e2"])
        #expect(logger.count(in: .cache, at: .debug, mentioning: "Event e2 kept in scope", "lags the caller's join") == 1)
    }

    /// The caller's games are those whose start is not past, so an answer lacks a game that began on purpose: a
    /// write on one (its host's edit, made from the history) puts nothing back.
    @Test func aGameThatBeganIsNotPutBackOverAnAnswerThatLacksIt() async {
        repository.pagesByCursor = [nil: Page(items: [game("e1", hoursAhead: 1)])]
        let list = makeList()
        await list.load()

        list.noteOwnWrite(game("e2", hoursAhead: -2))
        await list.load()

        #expect(list.events.map(\.id) == ["e1"])
        #expect(logger.count(in: .cache, at: .debug, mentioning: "Event e2 kept in scope") == 0)
    }

    /// A game that starts this very moment is still ahead, as on the backend (`startsAt >= now`).
    @Test func aGameStartingNowIsStillPutBack() async {
        repository.pagesByCursor = [nil: Page(items: [game("e1", hoursAhead: 1)])]
        let list = makeList()
        await list.load()

        list.noteOwnWrite(game("e0", hoursAhead: 0))
        await list.load()

        #expect(list.events.map(\.id) == ["e0", "e1"])
    }

    /// A game left a moment ago that stands on a later page does not come back with that page.
    @Test func aGameJustLeftDoesNotComeBackWithALaterPage() async {
        repository.pagesByCursor = [nil: Page(items: [game("e1", hoursAhead: 1)], nextCursor: "c-2"),
                                    "c-2": Page(items: [game("e2", hoursAhead: 2), game("e3", hoursAhead: 3)])]
        let list = makeList()
        await list.load()
        list.noteOwnWrite(game("e2", hoursAhead: 2, isJoined: false))

        await list.loadMore()

        #expect(list.events.map(\.id) == ["e1", "e3"])
    }

    /// Another scope keeps no writes: Explore's order is the backend's, and a group's list is whole.
    @Test(arguments: [EventScope.upcoming, .group(id: "g")])
    func onlyTheCallersOwnGamesKeepAWrite(scope: EventScope) {
        let list = makeEventListViewModel(scope: scope,
                                          repository: repository,
                                          identity: identity,
                                          errorCenter: errorCenter,
                                          logger: logger,
                                          now: { [clock] in clock.now })

        list.noteOwnWrite(game("e2", hoursAhead: 2))

        #expect(list.paging.ownWrites.isEmpty)
    }
}
