import Foundation
import Testing
@testable import lily

/// Which rooms the controller hears, what it tells the room cache when it stops hearing one, and what follows a
/// subscription's confirmation.
@MainActor
struct RealtimeFeedTests {
    private let channel = RealtimeChannel.room(groupID: "g1", epoch: 1)

    /// Mine holding g1, its room cached with one row.
    private func makeHarness() -> RealtimeHarness {
        let harness = RealtimeHarness()
        harness.groups.result = .success(RealtimeHarness.mine(1))
        harness.cache.store(.fixture(groupID: "g1", messages: [.fixture(id: "m1", groupID: "g1")]), for: "g1")
        return harness
    }

    @Test func aRoomIsHeardOnceItsSubscriptionIsConfirmed() async {
        let harness = makeHarness()
        harness.transport.holdsConfirmations = true
        await harness.connect()
        #expect(harness.controller.hearing(of: "g1") == .awaited && harness.controller.hearing(of: "other") == .unheard)

        harness.transport.confirm(channel)

        await settle(until: { harness.controller.hearing(of: "g1").isHeard })
        #expect(harness.controller.hearing(of: "other") == .unheard)
    }

    @Test func nothingIsHeardWithoutAConnection() async {
        let harness = makeHarness()
        harness.endpoint.url = nil
        await harness.connect()

        #expect(harness.controller.hearing(of: "g1") == .unheard)
    }

    /// The open room is read by the resume protocol while it is heard, so it follows the feed; closing the
    /// connection takes that back, and the next connection is another stretch of listening.
    @Test func aRoomFollowsTheFeedOnlyWhileItIsHeard() async throws {
        let harness = makeHarness()
        harness.controller.setOpenRoom(RoomSubscription(groupID: "g1", epoch: 1))
        await harness.connect()
        #expect(harness.cache.room(for: "g1")?.isFollowing == true)
        let first = harness.controller.hearing(of: "g1")

        await harness.controller.suspend()
        #expect(harness.cache.room(for: "g1")?.isFollowing == false && harness.controller.hearing(of: "g1") == .unheard)

        await harness.controller.resume()
        #expect(harness.cache.room(for: "g1")?.isFollowing == true)
        #expect(harness.controller.hearing(of: "g1") != first && harness.controller.hearing(of: "g1").isHeard)
    }

    @Test func aRoomNoLongerSubscribedStopsFollowing() async throws {
        let harness = RealtimeHarness()
        harness.cache.store(.fixture(groupID: "g9", messages: [.fixture(id: "m1", groupID: "g9")]), for: "g9")
        await harness.connect()
        harness.controller.setOpenRoom(RoomSubscription(groupID: "g9", epoch: 1))
        await settle(until: { harness.controller.hearing(of: "g9").isHeard })
        _ = try await harness.catchUp.catchUp(groupID: "g9")
        #expect(harness.cache.room(for: "g9")?.isFollowing == true)

        harness.controller.setOpenRoom(nil)

        #expect(harness.cache.room(for: "g9")?.isFollowing == false && harness.controller.hearing(of: "g9") == .unheard)
    }

    @Test func aRoomWhoseStreamEndsStopsFollowing() async {
        let harness = makeHarness()
        harness.controller.setOpenRoom(RoomSubscription(groupID: "g1", epoch: 1))
        await harness.connect()
        #expect(harness.cache.room(for: "g1")?.isFollowing == true)

        harness.transport.finish(channel, throwing: .connectionLost)

        await settle(until: { harness.cache.room(for: "g1")?.isFollowing == false })
        #expect(harness.controller.hearing(of: "g1") == .unheard)
    }

    /// The page answers before the API confirms the subscription: a line stored in between is in neither. The
    /// confirmation has the open room read once more.
    @Test func aLineStoredBeforeTheSubscribeIsConfirmedIsCaughtUp() async {
        let harness = RealtimeHarness()
        harness.transport.holdsConfirmations = true
        let group = SportGroup.fixture(id: "g1", channelEpoch: 1, role: .member)
        let cached = ChatRoomState.fixture(groupID: "g1", messages: [.fixture(id: "m1", groupID: "g1")])
        let viewModel = await harness.openChat(for: group, room: cached)
        #expect(harness.chat.newerRequests.count == 1 && harness.chat.newestGroupIDs.isEmpty)
        #expect(!viewModel.room.isFollowing, "nothing is known to arrive until the API confirms")

        harness.chat.newerPages = [.fixture([.fixture(id: "m2", groupID: "g1")])]
        harness.transport.confirm(channel)

        await settle(until: { viewModel.room.messages.map(\.id) == ["m1", "m2"] })
        await settle(until: { viewModel.room.isFollowing })
        #expect(harness.chat.newerRequests.count == 2 && harness.chat.newestGroupIDs == ["g1"])
        await viewModel.cancel()
    }

    /// A confirmation for a room that follows already, or that nobody has open, reads nothing.
    @Test func aConfirmationReadsOnlyAnOpenRoomThatIsBehind() async {
        let harness = makeHarness()
        harness.transport.holdsConfirmations = true
        await harness.connect()

        harness.transport.confirm(channel)
        await settle(until: { harness.controller.hearing(of: "g1").isHeard })
        await harness.yield()

        #expect(harness.chat.newerRequests.isEmpty && harness.chat.newestGroupIDs.isEmpty)
    }

    @Test func whoeverShowsARoomHearsOfEveryReadOfIt() async throws {
        let harness = makeHarness()
        await harness.connect()
        let stream = harness.controller.news(for: "g1")
        let heard = Task { await stream.first { $0 == .caughtUp } }

        _ = try await harness.catchUp.catchUp(groupID: "g1")

        #expect(await heard.value == .caughtUp)
    }
}
