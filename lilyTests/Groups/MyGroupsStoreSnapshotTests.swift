import Foundation
import Testing
@testable import lily

/// Mine starts from the snapshot the last run left for the caller, which is no load, and keeps every change as the next one.
@MainActor
struct MyGroupsStoreSnapshotTests {
    private let repository = FakeGroupRepository()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let snapshots = InMemoryListSnapshotStore()
    private let logger = SpyLogger()
    private let held = [SportGroup.fixture(id: "held", role: .member), .fixture(id: "room", role: .member, kind: .direct)]
    private let fresh = [SportGroup.fixture(id: "fresh", role: .admin)]
    private let key = ListSnapshotKey(list: "groups-mine", userID: TestFixtures.user.id)

    private let quiet = HeldSleep()

    private func makeStore() -> MyGroupsStore {
        MyGroupsStore(repository: repository,
                      identity: identity,
                      changes: ChangeTracker(),
                      errorCenter: ErrorCenter(logger: logger),
                      logger: logger,
                      snapshots: snapshots,
                      sleep: { [quiet] in try await quiet.sleep(for: $0) })
    }

    @Test func startsFromTheSnapshotWithoutCountingItAsALoad() async {
        snapshots.seed(held, for: key)
        repository.result = .success(fresh)
        let store = makeStore()
        #expect(store.groups == held && store.communities == [held[0]])
        #expect(!store.hasLoaded && !store.isLoading && store.loadVersion == 0 && snapshots.saveCount == 0)

        await store.loadIfStale()

        #expect(repository.requestedScopes == [.mine] && store.hasLoaded && store.loadVersion == 1)
        #expect(store.groups == fresh && snapshots.load([SportGroup].self, for: key) == fresh)
    }

    @Test func everyLocalChangeIsKeptAsTheSnapshot() {
        let store = makeStore()
        let joined = SportGroup.fixture(id: "joined", role: .member)

        store.add(joined)
        #expect(snapshots.load([SportGroup].self, for: key) == [joined])

        store.remove(id: joined.id)
        #expect(snapshots.load([SportGroup].self, for: key)?.isEmpty == true)
    }

    /// Mine is the caller's: a snapshot of theirs is never another caller's first frame.
    @Test func theSnapshotIsTheCallersOwn() {
        snapshots.seed(held, for: key)
        identity.currentUserID = "someone-else"
        #expect(makeStore().groups.isEmpty)

        identity.currentUserID = TestFixtures.user.id
        #expect(makeStore().groups == held)
    }

    /// A load, an add and a reload are one write each. A chat line that moves a room is none by itself: its
    /// snapshot waits for the lines to pause.
    @Test func eachChangeIsOneWriteAndALineWaits() async {
        let room = SportGroup.fixture(id: "room",
                                      lastMessageId: "m1",
                                      lastMessageAt: Date(timeIntervalSince1970: 1_800_000_000),
                                      role: .member)
        repository.result = .success([.fixture(id: "a", role: .member), room])
        let store = makeStore()
        await store.loadIfStale()
        #expect(snapshots.saveCount == 1)

        store.noteMessage(.fixture(id: "m2", sentAt: Date(timeIntervalSince1970: 1_800_000_100)), in: room.id)
        #expect(snapshots.saveCount == 1 && store.groups.first?.id == room.id)

        store.add(.fixture(id: "b", role: .member))
        #expect(snapshots.saveCount == 2, "the next change that is no line writes the moved room with it")

        await store.reload()
        #expect(snapshots.saveCount == 3 && store.groups.first?.id == room.id)
    }

    /// A busy chat brings many lines a second, each a whole encode and a file on the main actor if written at
    /// once: the burst is one write, made when the lines pause, and it holds the last line's order.
    @Test func aBurstOfLinesWritesTheSnapshotOnce() async {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let room = SportGroup.fixture(id: "room", lastMessageId: "m0", lastMessageAt: start, role: .member)
        repository.result = .success([.fixture(id: "a", lastMessageAt: start + 1, role: .member), room])
        let store = makeStore()
        await store.loadIfStale()
        #expect(snapshots.saveCount == 1 && store.groups.first?.id == "a")

        for index in 1...5 {
            store.noteMessage(.fixture(id: "m\(index)", sentAt: start + Double(10 * index)), in: room.id)
        }
        await settle(until: { quiet.held == [AppConfig.Lists.snapshotQuiet] })
        #expect(snapshots.saveCount == 1, "nothing is written while the lines come")

        quiet.release()
        await settle(until: { snapshots.saveCount == 2 })
        #expect(snapshots.saveCount == 2)
        #expect(snapshots.load([SportGroup].self, for: key)?.first?.lastMessageId == "m5")
    }

    /// A guest has no Mine: the clearing a signed-out run does leaves no empty snapshot behind.
    @Test func aGuestKeepsNoSnapshot() async {
        let store = makeStore()
        store.add(.fixture(id: "joined", role: .member))
        identity.currentUserID = nil

        await store.loadIfStale()

        #expect(store.groups.isEmpty && snapshots.storedFiles == [key.fileName])
    }
}
