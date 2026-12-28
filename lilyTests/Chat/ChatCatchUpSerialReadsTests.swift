import Foundation
import Testing
@testable import lily

/// Reads of one room run one at a time, in the order they were asked for: the resume protocol, the open chat and
/// a send's read-back all read the same cached room, and a page asked for before another read replaced the
/// room's rows must not land after it.
@MainActor
struct ChatCatchUpSerialReadsTests {
    private let repository = FakeChatRepository()
    private let logger = SpyLogger()
    private let cache: InMemoryChatHistoryCache
    private let catchUp: ChatCatchUp
    /// The backend's newest row: the room holds m10 and is twenty rows behind, two to a page.
    private static let newest = 30

    init() {
        cache = InMemoryChatHistoryCache(logger: logger)
        catchUp = ChatCatchUp(repository: repository, cache: cache, logger: logger)
        cache.store(.fixture(messages: [.fixture(id: "m10")]), for: "g")
    }

    /// The page the backend answers after `cursor`: the next two rows, with more behind them short of the newest.
    private static func page(after cursor: String) -> MessagePage {
        let from = (Int(cursor.dropFirst()) ?? newest) + 1
        let numbers = (from..<from + 2).filter { $0 <= newest }
        return .fixture(numbers.map { .fixture(id: "m\($0)") }, hasMore: (numbers.last ?? newest) < newest)
    }

    /// Every `newer` request is answered by its cursor, as the backend answers it, whichever read asks; while
    /// `holds()` answers true, a request made once the newest page was asked for waits for the test.
    private func answerByCursor(holdingFromTheNewestPageWhile holds: @escaping () -> Bool) {
        var answered = 0
        repository.newestPages = Array(repeating: .fixture([.fixture(id: "m29"), .fixture(id: "m30")], hasMore: true), count: 2)
        repository.onRequest = { [repository] in
            if holds(), !repository.newestGroupIDs.isEmpty { repository.holdsRequests = true }
            guard repository.newerRequests.count > answered, let asked = repository.newerRequests.last else { return }
            answered = repository.newerRequests.count
            repository.newerPages.append(Self.page(after: asked.after))
        }
    }

    /// A room further behind than a catch-up reads is left on its newest page. A second read asked for while
    /// that page is on its way starts from the room as the first one leaves it: it brings no rows from below
    /// the newest page back, which would stand there with nothing between them and the page.
    @Test func aReadAskedForWhileAnotherIsOutPutsNoRowsBackUnderTheNewestPage() async throws {
        var holds = true
        answerByCursor(holdingFromTheNewestPageWhile: { holds })

        let first = Task { try await catchUp.catchUp(groupID: "g", reviewing: false) }
        await settle(until: { repository.isHolding })
        #expect(repository.newerRequests.map(\.after) == ["m10", "m12", "m14"] && repository.newestGroupIDs == ["g"])
        let second = Task { try await catchUp.catchUp(groupID: "g", reviewing: false) }
        await drain()

        repository.hold.releaseFirst()
        await settle(until: { cache.room(for: "g")?.restWatermark == "m30" })
        await drain()
        holds = false
        repository.releaseRequests()
        _ = try await first.value
        let room = try #require(try await second.value)

        #expect(room.messages.map(\.id) == ["m29", "m30"], "one unbroken run: nothing stale stands under the newest page")
        #expect(repository.newerRequests.map(\.after) == ["m10", "m12", "m14", "m30"], "the second starts where the first ended")
        #expect(!catchUp.isCatchingUp("g"))
    }

    /// A read that waits for its turn counts as under way, so the feed starts none of its own meanwhile; one
    /// cancelled while it waits asks the backend nothing and leaves the turn to the next.
    @Test func aReadWaitingForItsTurnIsUnderWayAndACancelledOneAsksNothing() async throws {
        repository.holdsRequests = true
        let first = Task { try await catchUp.catchUp(groupID: "g", reviewing: false) }
        await settle(until: { repository.newerRequests.count == 1 })
        let second = Task { try await catchUp.catchUp(groupID: "g", reviewing: false) }
        let third = Task { try await catchUp.catchUp(groupID: "g", reviewing: false) }
        await drain()
        #expect(repository.newerRequests.count == 1, "one read of the room at a time")

        second.cancel()
        await #expect(throws: CancellationError.self) { try await second.value }
        #expect(catchUp.isCatchingUp("g"))

        repository.releaseRequests()
        _ = try await first.value
        _ = try await third.value

        #expect(repository.newerRequests.count == 2 && !catchUp.isCatchingUp("g"))
    }

    /// Rooms do not wait for each other.
    @Test func readsOfDifferentRoomsRunSideBySide() async throws {
        cache.store(.fixture(groupID: "h", messages: [.fixture(id: "m1", groupID: "h")]), for: "h")
        repository.holdsRequests = true

        let one = Task { try await catchUp.catchUp(groupID: "g", reviewing: false) }
        let other = Task { try await catchUp.catchUp(groupID: "h", reviewing: false) }
        await settle(until: { repository.newerRequests.count == 2 })

        #expect(Set(repository.newerRequests.map(\.groupID)) == ["g", "h"])
        repository.releaseRequests()
        _ = try await (one.value, other.value)
    }
}
