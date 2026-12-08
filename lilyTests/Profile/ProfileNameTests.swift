import Foundation
import Testing
@testable import lily

/// The caller's name as the screens outside Profile need it (`DisplayNaming`): the name they chose or none, who is
/// told of a rename, and the default put back when the backend says the name held here was stale.
@MainActor
struct ProfileNameTests {
    private let repository = FakeProfileRepository()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let snapshots = InMemoryListSnapshotStore()

    private func makeStore() -> ProfileStore {
        ProfileStore(repository: repository, identity: identity, snapshots: snapshots, logger: logger)
    }

    private var snapshotKey: ListSnapshotKey {
        ListSnapshotKey(list: AppConfig.Lists.profileSnapshot, userID: TestFixtures.user.id)
    }

    @Test func theChosenNameIsNoneWhileUnknownOrTheDefault() async {
        let store = makeStore()
        #expect(store.chosenName == nil, "unknown before any answer")

        await store.loadIfNeeded()
        #expect(store.chosenName == nil && store.isDefaultName, "the default is nobody's choice")

        repository.updateResult = .success(.fixture(displayName: "Alex Kim"))
        _ = try? await store.rename(to: "Alex Kim")
        #expect(store.chosenName == "Alex Kim")
    }

    /// Whoever lists the caller under their name is told once the rename landed, and not for an answer that
    /// arrives for a caller who signed out meanwhile.
    @Test func aRenameThatLandedTellsItsListenerOnceAndNobodyForAPreviousCaller() async throws {
        let store = makeStore()
        var told = 0
        store.onRenamed = { told += 1 }
        repository.updateResult = .success(.fixture(displayName: "Alex Kim"))

        try await store.rename(to: "Alex Kim")
        #expect(told == 1)

        repository.updateResult = .failure(AppError.contentRejected)
        await #expect(throws: AppError.contentRejected) { try await store.rename(to: "Alex") }
        #expect(told == 1, "a refused rename changed nothing")

        repository.updateResult = .success(.fixture(displayName: "Alex"))
        repository.holdsRequests = true
        let rename = Task { try await store.rename(to: "Alex") }
        await settle(until: { repository.isHolding })
        identity.currentUserID = nil
        repository.releaseRequests()
        _ = try await rename.value
        #expect(told == 1, "the caller who renamed is gone")
    }

    /// The backend refused a coach for want of a name while this device held one: the profile and its snapshot
    /// go back to the default without a read, and what counted as loaded still does.
    @Test func aNameFoundUnsetPutsTheDefaultBackWithoutARead() async {
        repository.profileResult = .success(.fixture(displayName: "Alex Kim", bio: "Runner"))
        let store = makeStore()
        await store.loadIfNeeded()
        let saves = snapshots.saveCount

        store.noteNameIsUnset()

        #expect(store.isDefaultName && store.chosenName == nil && store.bio == "Runner" && store.isLoaded)
        #expect(repository.profileCallCount == 1, "the backend already said so: nothing is read")
        #expect(snapshots.load(Profile.self, for: snapshotKey)?.displayName == AppConfig.DisplayName.backendDefault)
        #expect(logger.count(in: .auth, at: .info, mentioning: "Display name found unset", TestFixtures.user.id) == 1)
        #expect(!logger.messages(in: .auth).contains { $0.contains("Alex Kim") })

        store.noteNameIsUnset()
        #expect(snapshots.saveCount == saves + 1, "a profile already under the default has nothing to follow")
    }

    /// A snapshot is a hint: corrected, it is still not the backend's answer, and the load runs.
    @Test func aSnapshotFoundUnsetIsStillNotLoaded() async {
        snapshots.seed(Profile.fixture(displayName: "Alex Kim"), for: snapshotKey)
        let store = makeStore()

        store.noteNameIsUnset()
        #expect(store.isDefaultName && !store.isLoaded)
        await store.loadIfNeeded()
        #expect(repository.profileCallCount == 1)

        let guest = ProfileStore(repository: repository,
                                 identity: FakeIdentityProvider(),
                                 snapshots: snapshots,
                                 logger: logger)
        guest.noteNameIsUnset()
        #expect(guest.profile == nil)
    }
}
