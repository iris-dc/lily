import Foundation
import Testing
@testable import lily

/// The caller's own games on the wire and in the mock: `scope=joined|past` with `limit` and `cursor` answers
/// `{items, nextCursor}`, a backend from before the paging answers the bare list, and the mock pages the same way.
@MainActor
struct OwnGamesPageTests {
    private let client = FakeAPIClient()
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private var repository: RemoteEventRepository { RemoteEventRepository(client: client) }

    private static func event(id: String) -> String {
        ContractSamples.event.replacingOccurrences(of: "evt_01J", with: id)
    }

    @Test func aPageDecodesWithItsCursorAndTheLastPageWithout() throws {
        let paged = #"{"items":[\#(Self.event(id: "e1")),\#(Self.event(id: "e2"))],"nextCursor":"c-2"}"#
        let last = #"{"items":[]}"#

        let first = try ContractSamples.decode(PageOrList<SportEvent>.self, from: paged).page
        let end = try ContractSamples.decode(PageOrList<SportEvent>.self, from: last).page

        #expect(first.items.map(\.id) == ["e1", "e2"] && first.nextCursor == "c-2")
        #expect(end.items.isEmpty && end.nextCursor == nil)
    }

    /// A backend from before the lists were paged ignores `limit` and answers what it always did.
    @Test func aBareListDecodesAsTheOnePage() throws {
        let bare = "[\(Self.event(id: "e1")),\(Self.event(id: "e2"))]"

        let page = try ContractSamples.decode(PageOrList<SportEvent>.self, from: bare).page

        #expect(page.items.map(\.id) == ["e1", "e2"] && page.nextCursor == nil)
        #expect(try ContractSamples.decode(PageOrList<SportEvent>.self, from: "[]").page.items.isEmpty)
    }

    /// Both shapes read their rows one by one: a row this build cannot read is left out, a list that keeps none
    /// of its rows fails, and an answer that is neither shape fails.
    @Test func bothShapesReadTheirRowsOneByOne() throws {
        let unreadable = Self.event(id: "e-bad").replacingOccurrences(of: "2026-09-13T17:00:00Z", with: "-0001-01-01T00:00:00Z")
        let bare = "[\(Self.event(id: "e1")),\(unreadable)]"
        let paged = #"{"items":[\#(unreadable),\#(Self.event(id: "e2"))],"nextCursor":"c"}"#

        #expect(try ContractSamples.decode(PageOrList<SportEvent>.self, from: bare).page.items.map(\.id) == ["e1"])
        #expect(try ContractSamples.decode(PageOrList<SportEvent>.self, from: paged).page.items.map(\.id) == ["e2"])
        #expect(throws: UnreadableList.self) { try ContractSamples.decode(PageOrList<SportEvent>.self, from: "[\(unreadable)]") }
        #expect(throws: (any Error).self) { try ContractSamples.decode(PageOrList<SportEvent>.self, from: #""no list""#) }
    }

    @Test(arguments: [EventScope.joined, .past])
    func aPageIsAskedWithItsSizeAndTheCursorOfThePageBefore(scope: EventScope) async throws {
        let answer = Page(items: [SportEvent.fixture(id: "e1")], nextCursor: "c-2")
        client.responses = [PageOrList(page: answer), PageOrList(page: Page(items: [SportEvent.fixture(id: "e2")]))]

        let first = try await repository.page(of: scope, after: nil)
        let second = try await repository.page(of: scope, after: first.nextCursor)

        #expect(first == answer && second.items.map(\.id) == ["e2"] && second.nextCursor == nil)
        let scopeItem = URLQueryItem(name: "scope", value: scope.wireName)
        let limit = URLQueryItem(name: "limit", value: "50")
        #expect(client.requests.map(\.path) == ["/api/events", "/api/events"])
        #expect(client.requests[0].queryItems == [scopeItem, limit], "never a position, never a cursor on the first page")
        #expect(client.requests[1].queryItems == [scopeItem, limit, URLQueryItem(name: "cursor", value: "c-2")])
    }

    /// The page's size is the backend's own: asking for more would be capped, and the two must not drift apart.
    @Test func thePageSizeIsTheBackends() {
        #expect(AppConfig.Events.ownGamesPageSize == 50)
    }

    /// A cursor the backend refuses (`400 VALIDATION_FAILED`: not this caller's) is the list's failure.
    @Test func aRefusedCursorIsTheListsFailure() async {
        client.error = APIError.http(status: 400, body: APIErrorBody(code: "VALIDATION_FAILED", message: "m"))

        await #expect(throws: AppError.eventsUnavailable) { try await repository.page(of: .joined, after: "made-up") }
    }

    /// Explore and a group's games are whole lists: asked as before and answered as the one page.
    @Test func aScopeThatIsNotPagedAnswersItsWholeList() async throws {
        client.responses = [[SportEvent.fixture(id: "e1")]]

        let page = try await repository.page(of: .upcoming, after: nil)

        #expect(page.items.map(\.id) == ["e1"] && page.nextCursor == nil)
        #expect(client.requests.first?.queryItems == [URLQueryItem(name: "scope", value: "upcoming")])
    }

    @Test func theMockPagesItsJoinedGamesWithoutLosingOrRepeatingOne() async throws {
        let mock = MockEventRepository(now: now, identity: FakeIdentityProvider(), logger: SpyLogger(), pageSize: 2)
        let whole = try await mock.events(in: .joined, near: nil)
        #expect(whole.count > 2, "the fixtures join the caller to more games than one small page")

        var (read, cursor, pages) = ([SportEvent](), String?.none, 0)
        repeat {
            let page = try await mock.page(of: .joined, after: cursor)
            #expect(page.items.count <= 2)
            read += page.items
            cursor = page.nextCursor
            pages += 1
        } while cursor != nil && pages < 20

        #expect(read == whole && pages == (whole.count + 1) / 2)
    }

    @Test func theMockRefusesACursorThatNamesNoGameAndPagesNoOtherScope() async throws {
        let mock = MockEventRepository(now: now, identity: FakeIdentityProvider(), logger: SpyLogger(), pageSize: 2)

        await #expect(throws: AppError.eventsUnavailable) { try await mock.page(of: .joined, after: "made-up") }
        let upcoming = try await mock.page(of: .upcoming, after: nil)
        let whole = try await mock.events(in: .upcoming, near: nil)
        #expect(upcoming.nextCursor == nil && upcoming.items == whole)
        let wide = MockEventRepository(now: now, identity: FakeIdentityProvider(), logger: SpyLogger())
        #expect(try await wide.page(of: .past, after: nil).nextCursor == nil, "fifty a page holds the mock world's history")
    }
}
