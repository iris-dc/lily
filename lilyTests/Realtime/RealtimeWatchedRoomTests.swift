import Foundation
import Testing
@testable import lily

/// A room a screen watches (a tournament's detail) is subscribed while it is watched, whatever its place in
/// Mine, within the number of rooms the connection keeps: the last of Mine's ten gives way for it.
@MainActor
struct RealtimeWatchedRoomTests {
    private let limit = AppConfig.Realtime.maxRoomSubscriptions

    /// Mine as twelve rooms g1...g12, connected: the first ten are subscribed.
    private func connected() async -> RealtimeHarness {
        let harness = RealtimeHarness()
        harness.groups.result = .success(RealtimeHarness.mine(limit + 2))
        await harness.connect()
        return harness
    }

    private func subscribed(_ harness: RealtimeHarness) -> Set<String> {
        Set(harness.controller.subscribedRooms.keys)
    }

    @Test func aWatchedRoomIsSubscribedWhateverItsPlaceInMine() async {
        let harness = await connected()
        let firstTen = Set((1...limit).map { "g\($0)" })
        #expect(subscribed(harness) == firstTen)
        let screen = UUID()

        harness.controller.watchRoom("g12", heldBy: screen)

        #expect(subscribed(harness) == firstTen.subtracting(["g10"]).union(["g12"]), "the last of the ten gives way")
        #expect(harness.transport.subscribedChannels.contains(.room(groupID: "g12", epoch: 1)))
        #expect(harness.controller.hearing(of: "g10") == .unheard)

        harness.controller.unwatchRoom(heldBy: screen)

        #expect(subscribed(harness) == firstTen, "the watch given back, the ten are Mine's again")
    }

    @Test func aWatchedRoomHearsItsTournamentsEvents() async {
        let harness = await connected()
        harness.controller.watchRoom("g12", heldBy: UUID())
        let change = TournamentChange(tournamentId: "g12", status: .inProgress, entryCount: 5, channelEpoch: 1)

        harness.transport.post(.tournamentChanged(change), to: .room(groupID: "g12", epoch: 1))

        await settle(until: { harness.tournamentChanges.version == 1 })
    }

    @Test func aWatchedRoomAmongTheTenTakesNobodysPlace() async {
        let harness = await connected()
        let before = subscribed(harness)

        harness.controller.watchRoom("g3", heldBy: UUID())

        #expect(subscribed(harness) == before)
    }

    /// The open chat is subscribed beside Mine's ten, as before; a watched room still costs one of the ten.
    @Test func theOpenRoomStaysBesideTheTenWhileAnotherIsWatched() async {
        let harness = await connected()
        harness.controller.setOpenRoom(RoomSubscription(groupID: "g11", epoch: 1), heldBy: UUID())

        harness.controller.watchRoom("g12", heldBy: UUID())

        #expect(subscribed(harness) == Set((1...9).map { "g\($0)" }).union(["g11", "g12"]))
    }

    @Test func aRoomTwoScreensWatchStaysUntilBothLeave() async {
        let harness = await connected()
        let (first, second) = (UUID(), UUID())
        harness.controller.watchRoom("g12", heldBy: first)
        harness.controller.watchRoom("g12", heldBy: second)

        harness.controller.unwatchRoom(heldBy: first)
        #expect(subscribed(harness).contains("g12"))

        harness.controller.unwatchRoom(heldBy: second)
        #expect(!subscribed(harness).contains("g12"))
    }

    /// A caller who is not in the tournament has no room in Mine: nothing is subscribed (the API would refuse it),
    /// and the watch takes effect the moment Mine lists the room.
    @Test func aWatchOfARoomMineDoesNotListWaitsForMine() async {
        let harness = await connected()
        harness.controller.watchRoom("t1", heldBy: UUID())
        #expect(!subscribed(harness).contains("t1") && subscribed(harness).count == limit)

        harness.groups.result = .success(RealtimeHarness.mine(limit + 2) + [.tournamentRoomFixture(id: "t1")])
        await harness.store.reload()
        harness.controller.syncRooms()

        #expect(subscribed(harness).contains("t1") && subscribed(harness).count == limit)
    }
}
