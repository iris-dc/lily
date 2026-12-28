import Foundation
import Testing
@testable import lily

/// What reaches a task in the turn it is replaced or its session ends: an envelope already handed to a
/// subscription, a timer whose sleep had just ended. Neither acts.
@MainActor
struct RealtimeLateDeliveryTests {
    /// What the timers of a test did, in order.
    @MainActor
    private final class Record {
        var fired: [String] = []
    }

    /// An envelope yielded after the sign-out, before the close has run, is the ended account's: it marks no room
    /// unread for whoever signs in next.
    @Test func anEnvelopeHandedOverAsTheSessionEndsChangesNothing() async {
        let harness = RealtimeHarness()
        harness.groups.result = .success([.fixture(id: "g1", role: .member)])
        await harness.connect()
        #expect(harness.controller.subscribedRooms == ["g1": 1])

        harness.controller.sessionDidEnd()
        harness.transport.post(.message(.fixture(id: "m9", groupID: "g1")), to: .room(groupID: "g1", epoch: 1))
        await settle(until: { harness.transport.disconnectCount == 1 })
        await drain()

        #expect(!harness.unread.hasUnread(groupID: "g1") && harness.unread.unreadGroupIDs.isEmpty)
    }

    /// The same envelope with the session still there is routed, so the case above pins the guard and not the fake.
    @Test func anEnvelopeOfALiveSessionIsRouted() async {
        let harness = RealtimeHarness()
        harness.groups.result = .success([.fixture(id: "g1", role: .member)])
        await harness.connect()

        harness.transport.post(.message(.fixture(id: "m9", groupID: "g1")), to: .room(groupID: "g1", epoch: 1))

        await settle(until: { harness.unread.hasUnread(groupID: "g1") })
    }

    /// A sleep that ends normally whatever happens to its task, as `Task.sleep` does when it finished a moment
    /// before the cancel: the replaced timer must find out by itself.
    @Test func aTimerReplacedAsItsSleepEndsNeitherActsNorTakesTheSlot() async {
        let harness = RealtimeHarness()
        let hold = RequestHold()
        hold.isEnabled = true
        let controller = RealtimeSessionController(transport: harness.transport,
                                                   endpointProvider: harness.endpoint,
                                                   tokenProvider: nil,
                                                   identity: harness.identity,
                                                   store: harness.store,
                                                   cache: harness.cache,
                                                   catchUp: harness.catchUp,
                                                   unread: harness.unread,
                                                   inbox: harness.inbox,
                                                   groupChanges: harness.changes,
                                                   tournamentChanges: harness.tournamentChanges,
                                                   groupRepository: harness.groups,
                                                   errorCenter: harness.errorCenter,
                                                   logger: harness.logger,
                                                   sleep: { _ in await hold.wait() })
        let record = Record()
        controller.arm(\.renewalTask, after: 5) { _ in record.fired.append("first") }
        await settle(until: { hold.isHolding })

        hold.release()
        hold.isEnabled = true
        controller.arm(\.renewalTask, after: 5) { _ in record.fired.append("second") }
        await settle(until: { hold.isHolding })
        await drain()

        #expect(record.fired.isEmpty, "the replaced timer's sleep had ended; it still does not act")
        #expect(controller.renewalTask != nil, "the slot is its successor's, which a close can still cancel")

        hold.release()
        await settle(until: { record.fired == ["second"] })
        #expect(controller.renewalTask == nil)
    }
}
