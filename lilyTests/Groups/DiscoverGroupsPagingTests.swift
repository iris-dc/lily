import Foundation
import Testing
@testable import lily

/// A page is the list's end only when it carries no cursor. The backend filters a page after cutting it, so with a
/// type chosen a page may come back short, or empty, with matching groups still behind its cursor.
@MainActor
struct DiscoverGroupsPagingTests {
    private let harness = GroupHarness()

    private func makeViewModel() -> DiscoverGroupsViewModel {
        harness.makeDiscoverGroupsViewModel()
    }

    private func page(_ ids: [String], then cursor: String?) -> Page<SportGroup> {
        Page(items: ids.map { .fixture(id: $0) }, nextCursor: cursor)
    }

    @Test func anEmptyPageWithACursorAsksForTheNextOne() async {
        harness.repository.result = .success([])
        harness.repository.nextCursor = "c1"
        harness.repository.pagesByCursor = ["c1": page(["tennis"], then: nil)]
        let viewModel = makeViewModel()

        await viewModel.search()

        #expect(harness.repository.requestedCursors == [nil, "c1"])
        #expect(viewModel.groups.map(\.id) == ["tennis"])
        #expect(!viewModel.nothingMatched && !viewModel.canLookFurther && !viewModel.canLoadMore)
    }

    /// The pages in between are never drawn: the screen goes from what it showed to the first page with groups.
    @Test func theListKeepsWhatItShowsWhileEmptyPagesAreFollowed() async {
        harness.repository.result = .success([.fixture(id: "before")])
        let viewModel = makeViewModel()
        await viewModel.search()

        harness.repository.result = .success([])
        harness.repository.nextCursor = "c1"
        harness.repository.pagesByCursor = ["c1": page(["after"], then: nil)]
        harness.repository.holdsRequests = true
        let refresh = Task { await viewModel.search() }
        await settle(until: { harness.repository.requestedCursors.count == 2 })
        harness.repository.releaseRequests()
        harness.repository.holdsRequests = true
        await settle(until: { harness.repository.requestedCursors.count == 3 })

        #expect(viewModel.groups.map(\.id) == ["before"] && viewModel.isLoading && !viewModel.nothingMatched)

        harness.repository.releaseRequests()
        await refresh.value
        #expect(viewModel.groups.map(\.id) == ["after"])
    }

    @Test func aPageThatAddsNothingKeepsPaging() async {
        harness.repository.result = .success([.fixture(id: "a"), .fixture(id: "b")])
        harness.repository.nextCursor = "c1"
        harness.repository.pagesByCursor = ["c1": page(["a", "b"], then: "c2"), "c2": page(["c"], then: nil)]
        let viewModel = makeViewModel()
        await viewModel.search()

        await viewModel.loadMore()

        #expect(harness.repository.requestedCursors == [nil, "c1", "c2"])
        #expect(viewModel.groups.map(\.id) == ["a", "b", "c"])
        #expect(!viewModel.canLoadMore && !viewModel.canLookFurther)
    }

    @Test func nothingMatchedIsSaidAtTheListsEndAlone() async {
        harness.repository.result = .success([])
        harness.repository.nextCursor = "c1"
        harness.repository.pagesByCursor = ["c1": page([], then: nil)]
        let viewModel = makeViewModel()

        await viewModel.search()

        #expect(harness.repository.requestedCursors == [nil, "c1"])
        #expect(viewModel.nothingMatched && !viewModel.canLookFurther)
    }

    /// One search or one scroll never walks the whole list: after `AppConfig.Groups.pageRequestsPerAsk` requests
    /// that showed nothing the screen offers to look further, and says neither "nothing found" nor nothing at all.
    @Test func oneAskStopsAfterItsRequestsAndTheScreenOffersToLookFurther() async {
        harness.repository.result = .success([])
        harness.repository.nextCursor = "c1"
        harness.repository.pagesByCursor = ["c1": page([], then: "c2"), "c2": page([], then: "c3"),
                                            "c3": page([], then: "c4"), "c4": page(["found"], then: nil)]
        let viewModel = makeViewModel()

        await viewModel.search()

        #expect(AppConfig.Groups.pageRequestsPerAsk == 4)
        #expect(harness.repository.requestedCursors == [nil, "c1", "c2", "c3"])
        #expect(viewModel.groups.isEmpty && !viewModel.nothingMatched && viewModel.canLookFurther && viewModel.canLoadMore)
        #expect(harness.logs(.info).mentioning("looked through").count == 1)

        await viewModel.loadMore()

        #expect(harness.repository.requestedCursors.last == "c4")
        #expect(viewModel.groups.map(\.id) == ["found"] && !viewModel.canLookFurther && !viewModel.nothingMatched)
    }

    /// Under a list that shows groups the last card has already appeared, so nothing would ask again by itself.
    @Test func aScrollThatFoundNothingNewOffersToLookFurtherUnderTheList() async {
        harness.repository.result = .success([.fixture(id: "a")])
        harness.repository.nextCursor = "c1"
        harness.repository.pagesByCursor = ["c1": page(["a"], then: "c2"), "c2": page([], then: "c3"),
                                            "c3": page(["a"], then: "c4"), "c4": page([], then: "c5"),
                                            "c5": page(["b"], then: "c6")]
        let viewModel = makeViewModel()
        await viewModel.search()
        #expect(!viewModel.canLookFurther, "a page with groups and a cursor is paged by the last card")

        await viewModel.loadMore()
        #expect(harness.repository.requestedCursors == [nil, "c1", "c2", "c3", "c4"])
        #expect(viewModel.groups.map(\.id) == ["a"] && viewModel.canLookFurther)

        await viewModel.loadMore()
        #expect(viewModel.groups.map(\.id) == ["a", "b"] && !viewModel.canLookFurther && viewModel.canLoadMore)
    }

    /// The follow-ups belong to their search: once a newer one began, the old one asks for nothing more.
    @Test func aNewSearchEndsTheFollowUpsOfTheOldOne() async {
        harness.repository.result = .success([])
        harness.repository.nextCursor = "c1"
        harness.repository.pagesByCursor = ["c1": page(["found"], then: nil)]
        harness.repository.holdsRequests = true
        let viewModel = makeViewModel()
        let old = Task { await viewModel.search() }
        await settle(until: { harness.repository.requestedCursors.count == 1 })
        let new = Task { await viewModel.search() }
        await settle(until: { harness.repository.requestedCursors.count == 2 })

        harness.repository.releaseRequests()
        await old.value
        await new.value

        #expect(harness.repository.requestedCursors == [nil, nil, "c1"], "the old search followed no cursor")
        #expect(viewModel.groups.map(\.id) == ["found"])
    }

    /// The count a search records is of the groups it shows, whatever the number of requests behind it.
    @Test func aSearchOverSeveralPagesIsRecordedOnce() async {
        harness.repository.result = .success([])
        harness.repository.nextCursor = "c1"
        harness.repository.pagesByCursor = ["c1": page(["a", "b"], then: nil)]
        let viewModel = makeViewModel()

        await viewModel.search()

        let recorded = harness.recorder.interactions
        #expect(recorded.map(\.kind) == [.groupSearchPerformed] && recorded.map(\.resultCount) == [2])
    }

    @Test func signingOutForgetsTheOfferToLookFurther() async {
        harness.repository.result = .success([])
        harness.repository.nextCursor = "c1"
        harness.repository.pagesByCursor = ["c1": page([], then: "c1")]
        let viewModel = makeViewModel()
        await viewModel.search()
        #expect(viewModel.canLookFurther)

        viewModel.clear()

        #expect(!viewModel.canLookFurther && viewModel.isInitialLoad)
    }
}
