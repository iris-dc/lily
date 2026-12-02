import Foundation
import Testing
@testable import lily

/// The interests editor opened ahead of the backend's answer: a save replaces the whole stored choice, so what the
/// user ticked or unticked before the answer is replayed over it and nothing is sent in its place; the main suite is
/// at its type-body limit.
@MainActor
struct InterestsViewModelAnswerTests {
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let errorCenter: ErrorCenter
    private let saves = Counter()

    init() {
        errorCenter = ErrorCenter(logger: logger)
    }

    /// A store over a repository of its own, which has not read the profile yet.
    private func makeStore(over fresh: FakeProfileRepository, snapshots: InMemoryListSnapshotStore? = nil) -> ProfileStore {
        ProfileStore(repository: fresh,
                     identity: identity,
                     snapshots: snapshots ?? InMemoryListSnapshotStore(),
                     logger: logger)
    }

    private func makeEditor(over store: ProfileStore) -> InterestsViewModel {
        let saves = saves
        return InterestsViewModel(store: store, errorCenter: errorCenter, logger: logger) { saves.total += 1 }
    }

    /// The editor opened ahead of the answer.
    private func makeUnreadEditor(over fresh: FakeProfileRepository,
                                  snapshots: InMemoryListSnapshotStore? = nil) -> InterestsViewModel {
        makeEditor(over: makeStore(over: fresh, snapshots: snapshots))
    }

    /// The editor may open before the profile answered: the choice is filled once known, under what the user ticked
    /// meanwhile, and a save sends both, never the ticks in place of the stored choice.
    @Test func prepareFillsTheChoiceUnderWhatTheUserTickedMeanwhile() async {
        let fresh = FakeProfileRepository()
        fresh.profileResult = .success(.fixture(interests: [.padel, .football]))
        let edited = makeUnreadEditor(over: fresh)
        edited.toggle(.chess)
        await edited.prepare()
        #expect(edited.selection == [.padel, .football, .chess], "the ticks are laid over the answer")

        await edited.submit()
        #expect(fresh.updatedInterests == [[.football, .padel, .chess]] && edited.isDone)
    }

    /// The picture on the device may be older than the answer: an untick made on it is replayed over the answer too.
    @Test func anUntickMadeOnTheDevicesPictureIsReplayedOverTheAnswer() async {
        let snapshots = InMemoryListSnapshotStore()
        let key = ListSnapshotKey(list: AppConfig.Lists.profileSnapshot, userID: TestFixtures.user.id)
        snapshots.save(Profile.fixture(interests: [.padel, .football]), for: key)
        let fresh = FakeProfileRepository()
        fresh.profileResult = .success(.fixture(interests: [.padel, .football, .tennis]))
        let edited = makeUnreadEditor(over: fresh, snapshots: snapshots)
        #expect(edited.selection == [.padel, .football])

        edited.toggle(.football)
        await edited.prepare()

        #expect(edited.selection == [.padel, .tennis])
    }

    /// A save replaces the whole stored choice, so while that choice cannot be read nothing is sent: the read is tried
    /// again, and its failure is the save's.
    @Test func aSaveWaitsForTheStoredChoiceAndFailsWithoutIt() async {
        let fresh = FakeProfileRepository()
        fresh.profileResult = .failure(AppError.network)
        let edited = makeUnreadEditor(over: fresh)
        await edited.prepare()
        edited.toggle(.tennis)
        #expect(edited.canSubmit)

        await edited.submit()
        #expect(fresh.updatedInterests.isEmpty && !edited.isDone && !edited.isSubmitting && fresh.profileCallCount == 2)
        #expect(errorCenter.current?.error == .interestsUpdateFailed && saves.total == 0)
        #expect(logger.count(in: .auth, at: .error, mentioning: "Interests update failed", "could not be read") == 1)

        fresh.profileResult = .success(.fixture(interests: [.padel, .football]))
        await edited.submit()
        #expect(fresh.updatedInterests == [[.football, .tennis, .padel]] && edited.isDone && saves.total == 1)
    }

    /// The answer may land between a tick and the save without the editor having seen it (the page never prepares,
    /// and the editor's `prepare()` resumes a turn after the store has it): the save still goes out over it.
    @Test func aSaveRightAfterTheAnswerLandedGoesOutOverIt() async {
        let fresh = FakeProfileRepository()
        fresh.profileResult = .success(.fixture(interests: [.padel, .football]))
        let freshStore = makeStore(over: fresh)
        let edited = makeEditor(over: freshStore)
        edited.toggle(.chess)
        await freshStore.loadIfNeeded()

        await edited.submit()

        #expect(fresh.updatedInterests == [[.football, .padel, .chess]] && edited.isDone)
    }

    /// While the save waits for the stored choice the choice is frozen and a second tap is ignored, as during the write.
    @Test func theChoiceIsFrozenWhileTheSaveReadsTheStoredChoice() async {
        let fresh = FakeProfileRepository()
        fresh.holdsRequests = true
        let edited = makeUnreadEditor(over: fresh)
        edited.toggle(.tennis)
        let save = Task { await edited.submit() }
        await settle(until: { fresh.profileCallCount == 1 })
        #expect(edited.isSubmitting && !edited.canSubmit)

        edited.toggle(.chess)
        await edited.submit()
        #expect(edited.selection == [.tennis] && fresh.updatedInterests.isEmpty)

        fresh.releaseRequests()
        await save.value
        #expect(fresh.updatedInterests == [[.tennis]] && edited.isDone && saves.total == 1)
    }

    /// Ticks that turn out to be the stored choice once it is known close the editor without a write.
    @Test func aChoiceThatIsTheStoredOneOnceKnownClosesWithoutAWrite() async {
        let fresh = FakeProfileRepository()
        fresh.profileResult = .failure(AppError.network)
        let edited = makeUnreadEditor(over: fresh)
        await edited.prepare()
        edited.toggle(.padel)

        fresh.profileResult = .success(.fixture(interests: [.padel]))
        await edited.submit()

        #expect(edited.isDone && fresh.updatedInterests.isEmpty && saves.total == 0)
    }

    /// How often the lists were told of a saved change.
    @MainActor
    private final class Counter {
        var total = 0
    }
}
