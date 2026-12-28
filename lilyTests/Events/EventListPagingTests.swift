import Foundation
import Testing
@testable import lily

/// Home's list of the caller's own games comes a page at a time: a load reads the first page, the last row showing
/// asks for the next (at once, or when the read it has to wait for settles), the end is the page that names no
/// next, and repeats go by id. What stands over a lagging answer is `EventListOwnWritesTests`.
@MainActor
struct EventListPagingTests {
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

    private func makeList(scope: EventScope = .joined, snapshots: (any ListSnapshotStore)? = nil) -> EventListViewModel {
        makeEventListViewModel(scope: scope,
                               repository: repository,
                               identity: identity,
                               errorCenter: errorCenter,
                               logger: logger,
                               now: { [clock] in clock.now },
                               snapshots: snapshots)
    }

    @Test func aLoadReadsTheFirstPageAlone() async {
        repository.pagesByCursor = [nil: Page(items: [game("e1", hoursAhead: 1), game("e2", hoursAhead: 2)], nextCursor: "c-2"),
                                    "c-2": Page(items: [game("e3", hoursAhead: 3)])]
        let list = makeList()

        await list.load()

        #expect(list.events.map(\.id) == ["e1", "e2"] && list.hasMore)
        #expect(repository.requestedCursors == [nil], "nothing is read ahead of the reader")
        #expect(repository.requestedScopes == [.joined] && repository.requestedPositions == [nil])
    }

    @Test func theLastRowShowingReadsTheNextPageUntilNoneIsNamed() async {
        repository.pagesByCursor = [nil: Page(items: [game("e1", hoursAhead: 1), game("e2", hoursAhead: 2)], nextCursor: "c-2"),
                                    "c-2": Page(items: [game("e3", hoursAhead: 3)], nextCursor: "c-3"),
                                    "c-3": Page(items: [game("e4", hoursAhead: 4)])]
        let list = makeList()
        await list.load()

        await list.loadMore()
        #expect(list.events.map(\.id) == ["e1", "e2", "e3"] && list.hasMore)
        await list.loadMore()
        #expect(list.events.map(\.id) == ["e1", "e2", "e3", "e4"] && !list.hasMore)
        await list.loadMore()

        #expect(repository.requestedCursors == [nil, "c-2", "c-3"], "the list's end asks for nothing")
        #expect(logger.messages(in: .events, at: .info).mentioning(["more events", "joined"]).count == 2)
    }

    /// A game whose start moved may come on two pages, and a page's rows land by their start.
    @Test func aRepeatIsDroppedAndTheOrderIsByStart() async {
        let second = [game("e3", hoursAhead: 3), game("e2", hoursAhead: 2), game("e4", hoursAhead: 4)]
        repository.pagesByCursor = [nil: Page(items: [game("e1", hoursAhead: 1), game("e3", hoursAhead: 3)], nextCursor: "c-2"),
                                    "c-2": Page(items: second)]
        let list = makeList()
        await list.load()

        await list.loadMore()

        #expect(list.events.map(\.id) == ["e1", "e2", "e3", "e4"])
    }

    /// A page may hold nothing and still name a next one (a deleted game's row): the ask reads on, within its
    /// budget, so the list neither ends early nor reads everything.
    @Test func anEmptyPageThatNamesANextOneIsFollowed() async {
        repository.pagesByCursor = [nil: Page(items: [], nextCursor: "c-2"),
                                    "c-2": Page(items: [], nextCursor: "c-3"),
                                    "c-3": Page(items: [game("e1", hoursAhead: 1)], nextCursor: "c-4")]
        let list = makeList()

        await list.load()

        #expect(list.events.map(\.id) == ["e1"] && list.hasMore)
        #expect(repository.requestedCursors == [nil, "c-2", "c-3"])
    }

    @Test func oneAskCostsAtMostItsBudgetOfRequests() async {
        let cursors = (2...9).map { "c-\($0)" }
        repository.pagesByCursor = [nil: Page(items: [], nextCursor: "c-2")]
        for (cursor, next) in zip(cursors, cursors.dropFirst()) {
            repository.pagesByCursor[cursor] = Page(items: [], nextCursor: next)
        }
        let list = makeList()

        await list.load()

        #expect(repository.requestedCursors.count == AppConfig.Events.pageRequestsPerAsk)
        #expect(list.events.isEmpty && list.hasMore)
    }

    /// A reload starts the list over from its first page; what was read past it is asked for again on demand.
    @Test func aReloadStartsOverAndAPageAskedBeforeItIsDropped() async {
        repository.pagesByCursor = [nil: Page(items: [game("e1", hoursAhead: 1)], nextCursor: "c-2"),
                                    "c-2": Page(items: [game("e2", hoursAhead: 2)])]
        let list = makeList()
        await list.load()
        repository.holdsRequests = true
        let more = Task { await list.loadMore() }
        await settle(until: { repository.isHolding })
        repository.pagesByCursor[nil] = Page(items: [game("e0", hoursAhead: 0.5)], nextCursor: "c-new")
        let reload = Task { await list.load() }
        await settle(until: { repository.requestedCursors.count == 3 })
        repository.releaseRequests()
        await more.value
        await reload.value

        #expect(list.events.map(\.id) == ["e0"], "the page of the list that was read again is not appended")
        #expect(list.paging.nextCursor == "c-new" && !list.paging.isLoadingMore)
    }

    /// The last row shows while a load is out: over a snapshot's first frame, which names no next page, or over a
    /// list that is being read again. The row does not show a second time by itself, so the ask is made when the
    /// load settles, once.
    @Test func anAskMadeWhileALoadIsOutIsMadeWhenItSettles() async {
        repository.pagesByCursor = [nil: Page(items: [game("e1", hoursAhead: 1)], nextCursor: "c-2"),
                                    "c-2": Page(items: [game("e2", hoursAhead: 2)], nextCursor: "c-3")]
        let list = makeList()
        repository.holdsRequests = true
        let load = Task { await list.load() }
        await settle(until: { repository.isHolding })

        await list.loadMore()
        await list.loadMore()
        #expect(repository.requestedCursors == [nil] && list.paging.owesNextPage, "nothing is asked over a load")
        repository.holdsRequests = false
        repository.releaseRequests()
        await load.value

        #expect(list.events.map(\.id) == ["e1", "e2"] && repository.requestedCursors == [nil, "c-2"])
        #expect(list.hasMore && !list.paging.owesNextPage, "one page for the row that showed, not the list")
    }

    /// A page asked before a reload is still out when the last row of the new list shows: it continues a list
    /// that is gone, so the new list's page is asked for once it has settled.
    @Test func anAskMadeWhileAPageOfTheOldListIsOutIsMadeWhenItSettles() async {
        repository.pagesByCursor = [nil: Page(items: [game("e1", hoursAhead: 1)], nextCursor: "c-2"),
                                    "c-2": Page(items: [game("e2", hoursAhead: 2)])]
        let list = makeList()
        await list.load()
        repository.holdsRequests = true
        let more = Task { await list.loadMore() }
        await settle(until: { repository.isHolding })
        repository.holdsRequests = false
        repository.pagesByCursor = [nil: Page(items: [game("e0", hoursAhead: 0.5)], nextCursor: "c-new"),
                                    "c-new": Page(items: [game("e3", hoursAhead: 3)])]
        await list.load()

        await list.loadMore()
        #expect(list.paging.owesNextPage && repository.requestedCursors == [nil, "c-2", nil])
        repository.releaseRequests()
        await more.value

        #expect(list.events.map(\.id) == ["e0", "e3"] && repository.requestedCursors == [nil, "c-2", nil, "c-new"])
        #expect(!list.hasMore && !list.paging.isLoadingMore && !list.paging.owesNextPage)
    }

    /// The same row showing twice while its own page is out is one ask.
    @Test func aSecondAskWhileTheListsOwnPageIsOutIsThatPages() async {
        repository.pagesByCursor = [nil: Page(items: [game("e1", hoursAhead: 1)], nextCursor: "c-2"),
                                    "c-2": Page(items: [game("e2", hoursAhead: 2)], nextCursor: "c-3")]
        let list = makeList()
        await list.load()
        repository.holdsRequests = true
        let more = Task { await list.loadMore() }
        await settle(until: { repository.isHolding })

        await list.loadMore()
        repository.holdsRequests = false
        repository.releaseRequests()
        await more.value

        #expect(repository.requestedCursors == [nil, "c-2"] && !list.paging.owesNextPage)
    }

    /// Home's count line names a total only: a list with more to read has none to name.
    @Test func theListNamesATotalOnlyOnceItIsReadToItsEnd() async {
        repository.pagesByCursor = [nil: Page(items: [game("e1", hoursAhead: 1), game("e2", hoursAhead: 2)], nextCursor: "c-2"),
                                    "c-2": Page(items: [game("e3", hoursAhead: 3)])]
        let list = makeList()
        await list.load()
        #expect(list.totalCount == nil, "two rows read so far are no total")

        await list.loadMore()

        #expect(list.totalCount == 3)
    }

    @Test func aFailedPageReachesThePopupAndKeepsTheListAndItsCursor() async {
        repository.pagesByCursor = [nil: Page(items: [game("e1", hoursAhead: 1)], nextCursor: "c-2")]
        let list = makeList()
        await list.load()
        repository.result = .failure(.network)

        await list.loadMore()

        #expect(errorCenter.current?.error == .network && list.events.map(\.id) == ["e1"])
        #expect(list.hasMore && !list.paging.isLoadingMore && !list.loadFailed, "the row showing again asks again")
        #expect(logger.messages(in: .events, at: .error).count == 1)
    }

    /// The snapshot is what the list held, pages and all, and the next launch's first frame; the load behind it
    /// reads the first page.
    @Test func theSnapshotKeepsWhatWasReadAndTheNextLoadStartsOver() async {
        let snapshots = InMemoryListSnapshotStore()
        repository.pagesByCursor = [nil: Page(items: [game("e1", hoursAhead: 1)], nextCursor: "c-2"),
                                    "c-2": Page(items: [game("e2", hoursAhead: 2)])]
        let first = makeList(snapshots: snapshots)
        await first.load()
        await first.loadMore()

        let next = makeList(snapshots: snapshots)
        #expect(next.events.map(\.id) == ["e1", "e2"] && !next.hasMore, "a first frame from disk, no cursor from it")
        await next.load()

        #expect(next.events.map(\.id) == ["e1"] && next.hasMore)
    }

    /// Explore and a group's games are whole lists: one request, no cursor, nothing more to ask for.
    @Test(arguments: [EventScope.upcoming, .group(id: "g")])
    func aWholeListIsReadAsBefore(scope: EventScope) async {
        repository.result = .success([game("e1", hoursAhead: 1, isJoined: false)])
        let list = makeList(scope: scope)

        await list.load()
        await list.loadMore()

        #expect(list.events.map(\.id) == ["e1"] && !list.hasMore)
        #expect(repository.requestedCursors.isEmpty && repository.requestedScopes == [scope])
    }

    @Test func clearingForgetsThePagesAndTheWrites() async {
        repository.pagesByCursor = [nil: Page(items: [game("e1", hoursAhead: 1)], nextCursor: "c-2")]
        let list = makeList()
        await list.load()
        list.replace(game("e9", hoursAhead: 9))

        list.clear()

        #expect(!list.hasMore && list.paging.ownWrites.isEmpty && list.events.isEmpty)
    }
}
