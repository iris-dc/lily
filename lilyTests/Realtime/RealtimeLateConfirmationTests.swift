import Foundation
import Testing
@testable import lily

/// The open room's subscription confirmed while a connect's resume protocol runs. The protocol reads the open
/// room among the rooms that moved; a confirmation that comes after that read ended, while the protocol still
/// reads other rooms, leaves what was published in between heard by nobody unless the room is read once more.
@MainActor
struct RealtimeLateConfirmationTests {
    private let channel = RealtimeChannel.room(groupID: "g1", epoch: 1)
    private let harness = RealtimeHarness()

    /// Mine holding g1, the open room, and g2, which moved and takes two pages; both cached with one row.
    init() {
        harness.groups.result = .success([.fixture(id: "g1", role: .member),
                                          .fixture(id: "g2", lastMessageId: "m3", role: .member)])
        for id in ["g1", "g2"] {
            harness.cache.store(.fixture(groupID: id, messages: [.fixture(id: "m1", groupID: id)]), for: id)
        }
        harness.controller.setOpenRoom(RoomSubscription(groupID: "g1", epoch: 1))
    }

    /// Every `newer` request is answered for its room and cursor, in whatever order the two reads ask: g2 has
    /// two pages; g1 has nothing new at first and `m2` from its second read on.
    private func answerByRoom() {
        var answered = 0
        var readsOfOpenRoom = 0
        let chat = harness.chat
        chat.onRequest = {
            guard chat.newerRequests.count > answered, let asked = chat.newerRequests.last else { return }
            answered = chat.newerRequests.count
            switch (asked.groupID, asked.after) {
            case ("g2", "m1"): chat.newerPages.append(.fixture([.fixture(id: "m2", groupID: "g2")], hasMore: true))
            case ("g2", _): chat.newerPages.append(.fixture([.fixture(id: "m3", groupID: "g2")]))
            default:
                readsOfOpenRoom += 1
                chat.newerPages.append(.fixture(readsOfOpenRoom == 1 ? [] : [.fixture(id: "m2", groupID: "g1")]))
            }
        }
    }

    @Test func aConfirmationThatComesAfterTheProtocolReadTheOpenRoomHasItReadOnceMore() async {
        answerByRoom()
        harness.transport.holdsConfirmations = true
        harness.chat.holdsRequests = true
        let connect = Task { await harness.connect() }
        await settle(until: { harness.chat.newerRequests.contains { $0.groupID == "g1" } })
        await settle(until: { harness.chat.newerRequests.contains { $0.groupID == "g2" } })

        // The open room's read ends, unheard; the other room's is still out.
        while harness.catchUp.isCatchingUp("g1") {
            harness.chat.hold.releaseFirst()
            await drain()
        }
        #expect(harness.catchUp.isCatchingUp("g2") && harness.cache.room(for: "g1")?.isFollowing == false)
        #expect(harness.cache.room(for: "g1")?.messages.map(\.id) == ["m1"])

        harness.transport.confirm(channel)
        await settle(until: { harness.controller.hearing(of: "g1").isHeard })
        harness.chat.releaseRequests()
        await connect.value

        await settle(until: { harness.cache.room(for: "g1")?.messages.map(\.id) == ["m1", "m2"] })
        await settle(until: { harness.cache.room(for: "g1")?.isFollowing == true })
        #expect(harness.chat.newerRequests.filter { $0.groupID == "g1" }.count == 2, "read once more, and once only")
        #expect(harness.chatLogs(.debug).mentioning("Subscription confirmed for the open room g1").count == 1)
    }

    /// The connect is held on the protocol's Mine load, and the open room's subscription is confirmed meanwhile.
    private func confirmWhileTheProtocolLoadsMine() async {
        harness.transport.holdsConfirmations = true
        harness.groups.holdsRequests = true
        let connect = Task { await harness.connect() }
        await settle(until: { harness.groups.isHolding })

        harness.transport.confirm(channel)
        await settle(until: { harness.controller.hearing(of: "g1").isHeard })
        await harness.yield()
        #expect(harness.chat.newerRequests.isEmpty, "the protocol may still read the room, heard this time")
        harness.groups.releaseRequests()
        await connect.value
    }

    /// A confirmation that comes before the protocol reads the open room costs nothing: the protocol's own read
    /// is heard, the room follows the feed, and no second read is made for it.
    @Test func aConfirmationThatComesBeforeTheProtocolReadsTheOpenRoomAddsNoRead() async {
        answerByRoom()

        await confirmWhileTheProtocolLoadsMine()
        await harness.yield()

        #expect(harness.cache.room(for: "g1")?.isFollowing == true)
        #expect(harness.chat.newerRequests.filter { $0.groupID == "g1" }.count == 1 && harness.chat.newestGroupIDs == ["g1"])
        #expect(harness.chatLogs(.debug).mentioning("Subscription confirmed for the open room g1").isEmpty)
    }

    /// An open room the protocol does not read (Mine no longer lists it) is read for the confirmation once the
    /// connect is over.
    @Test func anOpenRoomTheProtocolDoesNotReadIsReadOnceTheConnectIsOver() async {
        harness.groups.result = .success([.fixture(id: "g2", role: .member)])
        harness.chat.newerPages = [.fixture([.fixture(id: "m2", groupID: "g1")])]

        await confirmWhileTheProtocolLoadsMine()

        await settle(until: { harness.cache.room(for: "g1")?.messages.map(\.id) == ["m1", "m2"] })
        await settle(until: { harness.cache.room(for: "g1")?.isFollowing == true })
        #expect(harness.chat.newerRequests.map(\.groupID) == ["g1"])
    }
}
