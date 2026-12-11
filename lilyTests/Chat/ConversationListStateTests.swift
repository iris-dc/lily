import Testing
@testable import lily

/// What the Chats list shows under its inbox row: Mine's rooms of every kind, the ones kept from the last run from the
/// first frame, and nothing but the first load as a wait.
@MainActor
struct ConversationListStateTests {
    private let repository = FakeGroupRepository()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let snapshots = InMemoryListSnapshotStore()
    private let logger = SpyLogger()
    private let key = ListSnapshotKey(list: "groups-mine", userID: TestFixtures.user.id)

    private func makeStore() -> MyGroupsStore {
        MyGroupsStore(repository: repository,
                      identity: identity,
                      changes: ChangeTracker(),
                      errorCenter: ErrorCenter(logger: logger),
                      logger: logger,
                      snapshots: snapshots)
    }

    @Test func theFirstLoadIsAwaitedWhenNothingIsKept() {
        #expect(ConversationList.roomsState(of: makeStore()) == .loading)
    }

    /// Home's segment leaves conversations out; the Chats list is made of them.
    @Test func aConversationAloneIsContent() async {
        repository.result = .success([.fixture(id: "direct", role: .member, kind: .direct)])
        let store = makeStore()

        await store.loadIfStale()

        #expect(ConversationList.roomsState(of: store) == .content && store.listState == .empty)
    }

    @Test func aFailedFirstLoadSaysSo() async {
        repository.result = .failure(.network)
        let store = makeStore()

        await store.loadIfStale()

        #expect(ConversationList.roomsState(of: store) == .failed)
    }

    /// The empty state stands through a reload: only the first load is a wait.
    @Test func aReloadOverAnEmptyAnswerKeepsTheEmptyState() async {
        let store = makeStore()
        await store.loadIfStale()
        #expect(ConversationList.roomsState(of: store) == .empty)
        repository.holdsRequests = true

        let reload = Task { await store.reload() }
        await settle(until: { repository.isHolding })

        #expect(store.isLoading && ConversationList.roomsState(of: store) == .empty)
        repository.releaseRequests()
        await reload.value
    }

    @Test func theRoomsKeptFromTheLastRunAreContentBeforeAnyLoad() {
        snapshots.seed([SportGroup.fixture(id: "held", role: .member, kind: .groupChat)], for: key)
        #expect(ConversationList.roomsState(of: makeStore()) == .content)
    }

    @Test func anEmptyAnswerKeptFromTheLastRunIsNoWait() {
        snapshots.seed([SportGroup](), for: key)
        #expect(ConversationList.roomsState(of: makeStore()) == .empty)
    }
}
