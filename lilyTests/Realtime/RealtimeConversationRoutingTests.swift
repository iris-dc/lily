import Foundation
import Testing
@testable import lily

/// A conversation the other side started arrives as a `membership_changed(joined)` for a group Mine has never seen.
@MainActor
struct RealtimeConversationRoutingTests {
    private let userChannel = RealtimeChannel.user(sub: TestFixtures.user.id)

    /// The event marks Mine stale (the change tracker) and nothing else: no group read, no epoch warning, no
    /// subscription until the reload lists the room, which is then subscribed at the epoch the event named.
    @Test func aJoinedMembershipForAnUnknownGroupOnlyMarksMineStale() async {
        let harness = RealtimeHarness()
        harness.groups.result = .success([.fixture(id: "g1", role: .member)])
        await harness.connect()
        let version = harness.changes.version
        let joined = MembershipChange(groupId: "dm", change: .joined, role: .member, channelEpoch: 1)

        harness.transport.post(.membershipChanged(joined), to: userChannel)
        await settle(until: { harness.changes.version == version + 1 })

        #expect(harness.controller.subscribedRooms == ["g1": 1] && harness.groups.fetchedGroupIDs.isEmpty)
        #expect(harness.chatLogs(.warning).isEmpty && harness.chatLogs(.error).isEmpty && harness.errorCenter.current == nil)
        #expect(harness.store.groups.map(\.id) == ["g1"], "Mine shows the room once it reloads")
        #expect(harness.chatLogs(.info).contains("Membership joined for group dm"))

        harness.groups.result = .success([.conversationFixture(id: "dm"), .fixture(id: "g1", role: .member)])
        await harness.store.reload()
        harness.controller.syncRooms()
        #expect(harness.controller.subscribedRooms == ["g1": 1, "dm": 1])
    }

    /// The echo of a join this device made finds the room in Mine: no reload is asked for, so an index that lags
    /// behind the join cannot take the room off the list again. The epoch the echo names is still followed.
    @Test func theEchoOfAJoinMineAlreadyShowsAsksForNoReload() async {
        let harness = RealtimeHarness()
        harness.groups.result = .success([.fixture(id: "g1", role: .member)])
        await harness.connect()
        harness.store.add(.fixture(id: "g2", role: .member))
        harness.controller.syncRooms()
        let version = harness.changes.version
        let joined = MembershipChange(groupId: "g2", change: .joined, role: .member, channelEpoch: 4)

        harness.transport.post(.membershipChanged(joined), to: userChannel)
        await settle(until: { harness.controller.subscribedRooms["g2"] == 4 })

        #expect(harness.changes.version == version, "Mine is not marked stale by news it already shows")
        #expect(harness.store.groups.map(\.id).sorted() == ["g1", "g2"])
        #expect(harness.chatLogs(.debug).mentioning("g2", "in Mine already").count == 1)
    }

    /// A room Mine holds without the caller in it (a public group seen, not joined) is news when they join.
    @Test func aJoinOfARoomMineHoldsWithoutTheCallerStillMarksMineStale() async {
        let harness = RealtimeHarness()
        harness.groups.result = .success([.fixture(id: "g1", role: .member)])
        await harness.connect()
        let version = harness.changes.version
        let joined = MembershipChange(groupId: "g3", change: .joined, role: .member, channelEpoch: 1)

        harness.transport.post(.membershipChanged(joined), to: userChannel)
        await settle(until: { harness.changes.version == version + 1 })

        #expect(harness.changes.version == version + 1)
    }
}
