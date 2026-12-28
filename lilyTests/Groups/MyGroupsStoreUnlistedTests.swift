import Foundation
import Testing
@testable import lily

/// A room an answer stops listing is not a room the caller left: Mine drops its row, a screen that shows the room
/// keeps it (`heldRoom(id:)`), and only `remove(id:)` takes it away.
@MainActor
struct MyGroupsStoreUnlistedTests {
    private let repository = FakeGroupRepository()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let changes = ChangeTracker()
    private let logger = SpyLogger()

    private let kickers = SportGroup.fixture(id: "kickers", role: .member)
    private let oldGame = SportGroup.fixture(id: "old-game", role: .member)

    /// A store whose Mine listed both rooms and then stopped listing the game's.
    private func storeAfterTheGameAgedOut() async -> MyGroupsStore {
        let store = MyGroupsStore(repository: repository,
                                  identity: identity,
                                  changes: changes,
                                  errorCenter: ErrorCenter(logger: logger),
                                  logger: logger)
        repository.result = .success([kickers, oldGame])
        await store.reload()
        repository.result = .success([kickers])
        await store.reload()
        return store
    }

    @Test func aRoomAnAnswerStopsListingLeavesTheListAndStaysHeld() async {
        let store = await storeAfterTheGameAgedOut()

        #expect(store.groups.map(\.id) == ["kickers"], "no row, no dot, no subscription")
        #expect(store.unlisted.map(\.id) == ["old-game"] && store.heldRoom(id: "old-game") == oldGame)
        #expect(ConversationSelection.room(id: "old-game").isAvailable(in: store.heldRooms))
        #expect(!ConversationSelection.room(id: "old-game").isAvailable(in: store.groups))
    }

    /// Left, deleted or a conversation cleared: every one of them ends in `remove(id:)`.
    @Test func aRoomTheCallerIsOutOfIsNotHeld() async {
        let store = await storeAfterTheGameAgedOut()

        store.remove(id: "old-game")
        store.remove(id: "kickers")

        #expect(store.unlisted.isEmpty && store.heldRoom(id: "old-game") == nil && store.heldRoom(id: "kickers") == nil)
        #expect(!ConversationSelection.room(id: "old-game").isAvailable(in: store.heldRooms))
    }

    @Test func aRoomListedAgainOrAddedIsMinesAgain() async {
        let listedAgain = await storeAfterTheGameAgedOut()
        repository.result = .success([kickers, oldGame])
        await listedAgain.reload()
        #expect(listedAgain.unlisted.isEmpty && listedAgain.groups.count == 2)

        let added = await storeAfterTheGameAgedOut()
        added.add(oldGame)
        #expect(added.unlisted.isEmpty && added.groups.count == 2 && added.heldRooms.count == 2)
    }

    /// A second answer without the room keeps the one copy.
    @Test func aRoomStaysHeldOnceAcrossLaterAnswers() async {
        let store = await storeAfterTheGameAgedOut()

        await store.reload()

        #expect(store.unlisted.map(\.id) == ["old-game"] && store.heldRooms.count == 2)
    }

    @Test func theSessionEndingForgetsThem() async {
        let store = await storeAfterTheGameAgedOut()

        store.sessionDidEnd()

        #expect(store.unlisted.isEmpty && store.heldRooms.isEmpty)
    }
}
