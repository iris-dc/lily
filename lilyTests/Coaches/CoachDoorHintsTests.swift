import Foundation
import Testing
@testable import lily

/// What the device remembers of a caller's answer to Find's card: kept with the session's snapshots, per caller, a
/// guest being one, and gone with the session. And the profile's row, the door that is always there.
@MainActor
struct CoachDoorHintsTests {
    private let snapshots = InMemoryListSnapshotStore()
    private let logger = SpyLogger()

    /// A store as each launch, and each ask, makes one: nothing is held but what the device keeps.
    private func makeHints(over store: (any ListSnapshotStore)? = nil) -> SnapshotCoachDoorHints {
        SnapshotCoachDoorHints(snapshots: store ?? snapshots, logger: logger)
    }

    @Test func nobodyPutTheCardAwayOnADeviceThatHoldsNothing() {
        #expect(!makeHints().isCardPutAway(for: "u-1") && !makeHints().isCardPutAway(for: nil))
        #expect(snapshots.saveCount == 0, "asking stores nothing")
    }

    /// The answer outlives the object that stored it, and is that caller's alone.
    @Test func aCardPutAwayStaysAwayForThatCallerAlone() {
        makeHints().putCardAway(for: "u-1")

        #expect(makeHints().isCardPutAway(for: "u-1"))
        #expect(!makeHints().isCardPutAway(for: "u-2") && !makeHints().isCardPutAway(for: nil))
        #expect(snapshots.storedFiles == ["coach-door.u-1.json"], "one small file per caller")
        #expect(logger.count(in: .cache, at: .debug, mentioning: "Coach door hint stored") == 1)
        #expect(!logger.messages(in: .cache).contains { $0.contains("u-1") }, "whose answer it is stays out of the log")
    }

    @Test func aGuestsAnswerIsKeptApartFromEveryAccounts() {
        makeHints().putCardAway(for: nil)

        #expect(makeHints().isCardPutAway(for: nil) && !makeHints().isCardPutAway(for: "u-1"))
        #expect(snapshots.storedFiles == ["coach-door.guest.json"])
    }

    /// The hint is a per-caller device hint like the others: the session's end sweeps it with the snapshots.
    @Test func theHintGoesWithTheSession() {
        makeHints().putCardAway(for: "u-1")
        makeHints().putCardAway(for: nil)

        snapshots.sessionDidEnd()

        #expect(!makeHints().isCardPutAway(for: "u-1") && !makeHints().isCardPutAway(for: nil))
    }

    /// A mock run keeps no snapshots, so no walk of the mock world finds another walk's answer.
    @Test func aRunWithoutSnapshotsKeepsNothing() {
        let nowhere = NoOpListSnapshotStore()

        makeHints(over: nowhere).putCardAway(for: "u-1")

        #expect(!makeHints(over: nowhere).isCardPutAway(for: "u-1"))
    }

    // MARK: The profile's row

    /// The door that is always there: the pane for a coach, the flow for a caller the backend answered is none,
    /// and nothing while nobody knows.
    @Test func theProfilesRowFollowsWhatTheBackendSaidOfTheCaller() {
        let store = SpyCoachProfileStore()
        #expect(store.profileRow == nil, "the own-coach read has not answered")

        store.hasLoaded = true
        #expect(store.profileRow == .become)
        store.loadFailed = true
        #expect(store.profileRow == nil, "after a failed read nobody knows")

        store.coach = .fixture(id: TestFixtures.user.id)
        #expect(store.profileRow == .coaching, "a coach the device knows of has their pane")
        #expect(CoachProfileRow.become.title == "Coach on iskra" && CoachProfileRow.coaching.title == "My coaching")
        #expect(CoachProfileRow.become.subtitle != CoachProfileRow.coaching.subtitle)
    }
}
