import Foundation
import Testing
@testable import lily

/// What a read of a room leaves behind: the room at its end or on its newest page, its newest page read again
/// where someone looks at rows nobody heard about meanwhile, and whether it follows the live feed afterwards.
@MainActor
struct ChatCatchUpFollowingTests {
    private let repository = FakeChatRepository()
    private let logger = SpyLogger()
    private let feed = FakeRoomFeed()
    private let cache: InMemoryChatHistoryCache
    private let catchUp: ChatCatchUp

    init() {
        cache = InMemoryChatHistoryCache(logger: logger)
        catchUp = ChatCatchUp(repository: repository, cache: cache, logger: logger)
        catchUp.feed = feed
    }

    private func seed(_ ids: String...) {
        cache.store(.fixture(messages: ids.map { ChatMessage.fixture(id: $0) }), for: "g")
    }

    @Test func aCatchUpThatCannotReachTheEndLeavesTheRoomOnItsNewestPage() async throws {
        seed("m1")
        repository.newerPages = (2...4).map { .fixture([.fixture(id: "m\($0)")], hasMore: true) }
        repository.newestPages = [.fixture([.fixture(id: "m90"), .fixture(id: "m91")], hasMore: true)]

        let room = try #require(try await catchUp.catchUp(groupID: "g", reviewing: false))

        #expect(repository.newerRequests.map(\.after) == ["m1", "m2", "m3"] && repository.newestGroupIDs == ["g"])
        #expect(room.messages.map(\.id) == ["m90", "m91"], "no live line can land after a gap")
        #expect(room.hasOlder && room.olderPageAnchor == "m90" && room.restWatermark == "m91")
        #expect(logger.messages(in: .chat, at: .info).filter { $0.contains("too far behind") }.count == 1)
    }

    /// The pages stopped short, yet the newest page reaches them: nothing is dropped.
    @Test func aNewestPageThatReachesThePagesKeepsThem() async throws {
        seed("m1")
        repository.newerPages = (2...4).map { .fixture([.fixture(id: "m\($0)")], hasMore: true) }
        repository.newestPages = [.fixture([.fixture(id: "m4"), .fixture(id: "m5")], hasMore: true)]

        let room = try #require(try await catchUp.catchUp(groupID: "g", reviewing: false))

        #expect(room.messages.map(\.id) == ["m1", "m2", "m3", "m4", "m5"] && !room.hasOlder)
        #expect(!logger.messages(in: .chat, at: .info).contains { $0.contains("too far behind") })
    }

    @Test func aRoomLookedAtThatNobodyHeardReadsItsNewestPageAgain() async throws {
        seed("m1", "m2")
        repository.newestPages = [.fixture([.fixture(id: "m1"), ChatMessage.fixture(id: "m2").markingDeleted()])]

        let room = try #require(try await catchUp.catchUp(groupID: "g"))

        #expect(repository.newerRequests.map(\.after) == ["m2"] && repository.newestGroupIDs == ["g"])
        #expect(room.isDeleted(id: "m2"), "a delete missed while the socket was away shows once the room is read")
        #expect(!room.isFollowing, "nobody hears the room")
    }

    @Test func aRoomNobodyLooksAtIsNotReadAgain() async throws {
        seed("m1", "m2")

        _ = try await catchUp.catchUp(groupID: "g", reviewing: false)

        #expect(repository.newerRequests.count == 1 && repository.newestGroupIDs.isEmpty)
    }

    @Test func aRoomReadWhileHeardFollowsTheFeedAndIsNotReadAgain() async throws {
        seed("m1")
        feed.hearings["g"] = .heard(UUID())

        let first = try #require(try await catchUp.catchUp(groupID: "g"))
        #expect(first.isFollowing && repository.newestGroupIDs == ["g"])

        let second = try #require(try await catchUp.catchUp(groupID: "g"))
        #expect(second.isFollowing && repository.newerRequests.count == 2)
        #expect(repository.newestGroupIDs == ["g"], "what a following room holds is as the backend holds it")
    }

    @Test func aFirstPageReadWhileHeardFollowsTheFeed() async throws {
        feed.hearings["g"] = .heard(UUID())
        repository.newestPages = [.fixture([.fixture(id: "m1")])]

        let room = try #require(try await catchUp.loadNewest(groupID: "g", epoch: 1))

        #expect(room.isFollowing && repository.newestGroupIDs == ["g"] && repository.newerRequests.isEmpty)
    }

    /// Only the open room's newest page is read again; a heard room nobody looks at keeps waiting for its reader.
    @Test func aHeardRoomNobodyLooksAtDoesNotFollowYet() async throws {
        seed("m1")
        feed.hearings["g"] = .heard(UUID())

        let room = try #require(try await catchUp.catchUp(groupID: "g", reviewing: false))

        #expect(!room.isFollowing && repository.newestGroupIDs.isEmpty)
    }

    /// The subscribe is out and unconfirmed: the pages are read for what they bring, the newest page is left to the
    /// read that follows the confirmation.
    @Test func aRoomWhoseSubscriptionIsAwaitedIsReadForwardOnly() async throws {
        seed("m1")
        feed.hearings["g"] = .awaited

        let room = try #require(try await catchUp.catchUp(groupID: "g"))

        #expect(repository.newerRequests.count == 1 && repository.newestGroupIDs.isEmpty && !room.isFollowing)
    }

    /// What was published between the page and the confirmation reached nobody: the room is read once more.
    @Test func aSubscriptionConfirmedWhileThePageWasInFlightIsFollowedByASecondPass() async throws {
        seed("m1")
        feed.hearings["g"] = .awaited
        repository.holdsRequests = true
        let run = Task { try await catchUp.catchUp(groupID: "g") }
        await settle(until: { repository.newerRequests.count == 1 })

        feed.hearings["g"] = .heard(UUID())
        repository.newerPages = [.fixture([]), .fixture([.fixture(id: "m2")])]
        repository.releaseRequests()
        let room = try #require(try await run.value)

        #expect(repository.newerRequests.map(\.after) == ["m1", "m1"] && repository.newestGroupIDs == ["g"])
        #expect(room.messages.map(\.id) == ["m1", "m2"] && room.isFollowing)
    }

    @Test func aRoomWhoseHearingEndedMidReadDoesNotFollow() async throws {
        seed("m1")
        feed.hearings["g"] = .heard(UUID())
        repository.holdsRequests = true
        let run = Task { try await catchUp.catchUp(groupID: "g") }
        await settle(until: { repository.newerRequests.count == 1 })

        feed.hearings["g"] = .unheard
        repository.releaseRequests()
        let room = try #require(try await run.value)

        #expect(!room.isFollowing)
    }

    @Test func everyReadThatEndedWellTellsTheFeed() async throws {
        seed("m1")
        _ = try await catchUp.catchUp(groupID: "g")
        #expect(feed.caughtUp == ["g"])

        repository.pageError = AppError.chatUnavailable
        await #expect(throws: AppError.chatUnavailable) { try await catchUp.catchUp(groupID: "g") }
        #expect(feed.caughtUp == ["g"], "a read that failed brought nothing to show")
        #expect(!catchUp.isCatchingUp("g"))
    }

    @Test func aReadUnderWayIsKnown() async throws {
        seed("m1")
        repository.holdsRequests = true
        let run = Task { try await catchUp.catchUp(groupID: "g") }
        await settle(until: { repository.newerRequests.count == 1 })
        #expect(catchUp.isCatchingUp("g") && !catchUp.isCatchingUp("other"))

        repository.releaseRequests()
        _ = try await run.value
        #expect(!catchUp.isCatchingUp("g"))
    }
}

/// A feed a test scripts: how each room is heard, and which reads it was told of.
@MainActor
final class FakeRoomFeed: RoomFeed {
    var hearings: [String: RoomHearing] = [:]
    private(set) var caughtUp: [String] = []

    func hearing(of groupID: String) -> RoomHearing {
        hearings[groupID] ?? .unheard
    }

    func roomCaughtUp(_ groupID: String) {
        caughtUp.append(groupID)
    }
}
