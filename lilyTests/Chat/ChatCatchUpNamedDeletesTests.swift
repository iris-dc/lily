import Foundation
import Testing
@testable import lily

/// A backend that names its deletes on the pages after a watermark: what a catch-up does with them, and when the
/// newest page of a room someone looks at is still read again.
@MainActor
struct ChatCatchUpNamedDeletesTests {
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

    private func seed(_ ids: String..., in groupID: String = "g") {
        cache.store(.fixture(groupID: groupID, messages: ids.map { ChatMessage.fixture(id: $0, groupID: groupID) }), for: groupID)
    }

    /// A delete far below the newest page reaches the room with the page after its watermark.
    @Test func aDeleteThePageNamesTombstonesTheRowHeld() async throws {
        seed("m1", "m2", "m3")
        repository.newerPages = [.fixture([.fixture(id: "m4")], deletedIds: ["m1"])]

        let room = try #require(try await catchUp.catchUp(groupID: "g", reviewing: false))

        #expect(room.messages.map(\.id) == ["m1", "m2", "m3", "m4"])
        #expect(room.messages.map(\.isDeleted) == [true, false, false, false] && room.isDeleted(id: "m1"))
        #expect(repository.newestGroupIDs.isEmpty)
    }

    /// What was deleted before the backend named its deletes is in no page: a room last read before that keeps
    /// its one read of the newest page, and the read after it needs none.
    @Test func aRoomReadBeforeTheBackendNamedDeletesKeepsOneNewestPageRead() async throws {
        seed("m1", "m2")
        repository.namesDeletes = true

        _ = try await catchUp.catchUp(groupID: "g")
        #expect(repository.newestGroupIDs == ["g"])

        let room = try #require(try await catchUp.catchUp(groupID: "g"))
        #expect(repository.newerRequests.count == 2 && repository.newestGroupIDs == ["g"], "every delete since was named")
        #expect(room.deletesNamedSinceRead && !room.isFollowing, "nobody hears the room")
    }

    /// Once a page of this backend named its deletes, a room read for the first time hears of every later one.
    @Test func aRoomFirstReadUnderANamingBackendNeverReadsItsNewestPageTwice() async throws {
        seed("m1")
        repository.namesDeletes = true
        _ = try await catchUp.catchUp(groupID: "g", reviewing: false)
        repository.newestPages = [.fixture([.fixture(id: "h1", groupID: "h")])]

        _ = try await catchUp.loadNewest(groupID: "h", epoch: 1)
        let room = try #require(try await catchUp.catchUp(groupID: "h"))

        #expect(repository.newestGroupIDs == ["h"], "the first page alone")
        #expect(repository.newerRequests.map(\.groupID) == ["g", "h"] && room.deletesNamedSinceRead)
    }

    /// An older task answering during a roll-out says nothing of deletes: the second read is back for that read.
    @Test func aPageWithoutTheKeyBringsTheSecondReadBack() async throws {
        seed("m1", "m2")
        repository.namesDeletes = true
        _ = try await catchUp.catchUp(groupID: "g")
        _ = try await catchUp.catchUp(groupID: "g")
        #expect(repository.newestGroupIDs == ["g"])

        repository.namesDeletes = false
        let room = try #require(try await catchUp.catchUp(groupID: "g"))

        #expect(repository.newestGroupIDs == ["g", "g"] && !room.deletesNamedSinceRead)
    }

    /// More was deleted than a page names: whoever looks or not, the rows below the newest page leave.
    @Test func moreDeletesThanAPageNamesLeaveTheRoomOnItsNewestPage() async throws {
        seed("m1", "m2", "m3")
        repository.newerPages = [.fixture([.fixture(id: "m4")], deletedIds: ["m2"], deletesTruncated: true)]
        repository.newestPages = [.fixture([.fixture(id: "m3"), .fixture(id: "m4")], hasMore: true)]

        let room = try #require(try await catchUp.catchUp(groupID: "g", reviewing: false))

        #expect(repository.newestGroupIDs == ["g"])
        #expect(room.messages.map(\.id) == ["m3", "m4"], "a row that may lack its delete is not kept")
        #expect(room.hasOlder && room.olderPageAnchor == "m3" && room.restWatermark == "m4")
        #expect(logger.messages(in: .chat, at: .info).filter { $0.contains("More was deleted in group g") }.count == 1)
        #expect(!logger.messages(in: .chat, at: .info).contains { $0.contains("too far behind") })
    }

    /// A heard room nobody looks at follows the feed once its pages named every delete since its last read.
    @Test func aHeardRoomWhosePagesNamedEveryDeleteFollowsTheFeed() async throws {
        seed("m1")
        feed.hearings["g"] = .heard(UUID())
        repository.namesDeletes = true

        let first = try #require(try await catchUp.catchUp(groupID: "g", reviewing: false))
        #expect(!first.isFollowing, "its last read was not known to hear of deletes")

        let second = try #require(try await catchUp.catchUp(groupID: "g", reviewing: false))
        #expect(second.isFollowing && repository.newestGroupIDs.isEmpty)
    }
}

/// The room's side of a page that names deletes, and the keys on the wire.
struct NamedDeletesTests {
    @Test func aCatchUpPageDeletesWhatItNamesHeldOrNot() {
        var room = ChatRoomState.fixture(messages: [.fixture(id: "m1"), .fixture(id: "m2", replyTo: .fixture(messageId: "m1"))])

        room.applyNewer(.fixture([.fixture(id: "m3")], deletedIds: ["m1", "m0"]))

        #expect(room.messages.map(\.isDeleted) == [true, false, false])
        #expect(room.isDeleted(id: "m0"), "a row that arrives later arrives deleted")
        #expect(room.messages[1].replyTo?.isDeleted == true, "a quote of it reads as deleted")
        #expect(room.restWatermark == "m3")
    }

    @Test func aPageThatSaysNothingOfDeletesDeletesNothing() {
        var room = ChatRoomState.fixture(messages: [.fixture(id: "m1")])

        room.applyNewer(.fixture([.fixture(id: "m2")]))

        #expect(room.messages.map(\.isDeleted) == [false, false])
    }

    /// A newest page read because deletes went unnamed takes the place of the rows before it, though it reaches them.
    @Test func aReplacingNewestPageDropsTheRowsBeforeIt() {
        var room = ChatRoomState.fixture(messages: [.fixture(id: "m1"), .fixture(id: "m2"), .fixture(id: "m3")])
        room.insert(.fixture(id: "m9"))

        let kept = room.applyLatest(.fixture([.fixture(id: "m2"), .fixture(id: "m3")], hasMore: true, nextBefore: "m1"),
                                    replacingRowsBefore: true)

        #expect(!kept && room.messages.map(\.id) == ["m2", "m3", "m9"])
        #expect(room.hasOlder && room.olderPageAnchor == "m1")
    }

    @Test func thePageDecodesItsDeletesAndTheirAbsence() throws {
        let named = #"{"items":[],"hasMore":false,"channelEpoch":3,"deletedIds":["m1","m2"],"deletesTruncated":true}"#
        let none = #"{"items":[],"hasMore":false,"channelEpoch":3,"deletedIds":[]}"#

        let page = try ContractSamples.decode(MessagePage.self, from: named)
        #expect(page.deletedIds == ["m1", "m2"] && page.deletesTruncated)
        let quiet = try ContractSamples.decode(MessagePage.self, from: none)
        #expect(quiet.deletedIds?.isEmpty == true && !quiet.deletesTruncated, "the flag is absent unless something was cut")
        let older = try ContractSamples.decode(MessagePage.self, from: ContractSamples.messagePageWithoutCursors)
        #expect(older.deletedIds == nil && !older.deletesTruncated, "a backend that names no deletes, or a history page")
    }

    @Test func aSendsAnswerSaysWhetherItMovedTheMarker() throws {
        let plain = try ContractSamples.decode(SentMessage.self, from: ContractSamples.sentMessage)
        #expect(plain.lastReadMessageId == nil && !plain.movedReadMarker)

        let moved = #"{"message":\#(ContractSamples.message),"channelEpoch":3,"lastReadMessageId":"\#(plain.message.id)"}"#
        #expect(try ContractSamples.decode(SentMessage.self, from: moved).movedReadMarker)
        let elsewhere = #"{"message":\#(ContractSamples.message),"channelEpoch":3,"lastReadMessageId":"other"}"#
        #expect(try ContractSamples.decode(SentMessage.self, from: elsewhere).movedReadMarker == false)
    }
}
