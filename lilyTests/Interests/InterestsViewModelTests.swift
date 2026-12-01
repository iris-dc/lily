import Foundation
import Testing
@testable import lily

/// The interests choice behind the page and the editor: what is ticked, Continue and Save, the page's Skip, the lists
/// told to reload on a saved change, a refusal shown and the choice kept.
@MainActor
struct InterestsViewModelTests {
    private let repository = FakeProfileRepository()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let errorCenter: ErrorCenter
    private let store: ProfileStore
    private let saves = Counter()

    init() {
        errorCenter = ErrorCenter(logger: logger)
        store = ProfileStore(repository: repository, identity: identity, snapshots: InMemoryListSnapshotStore(), logger: logger)
    }

    private func makeViewModel() -> InterestsViewModel {
        let saves = saves
        return InterestsViewModel(store: store, errorCenter: errorCenter, logger: logger) { saves.total += 1 }
    }

    @Test func thePageOffersEveryKnownTypeButOther() {
        let viewModel = makeViewModel()

        #expect(viewModel.offered.count == 33 && Set(viewModel.offered).count == 33)
        #expect(viewModel.offered.first == .football && !viewModel.offered.contains(.other))
    }

    @Test func continueNeedsSomethingTickedAndTickingTwiceUnticks() async {
        await store.loadIfNeeded()
        let viewModel = makeViewModel()
        #expect(viewModel.selection.isEmpty && !viewModel.canContinue && !viewModel.canSubmit)

        viewModel.toggle(.padel)
        viewModel.toggle(.football)
        #expect(viewModel.isSelected(.padel) && viewModel.isSelected(.football) && viewModel.canContinue)

        viewModel.toggle(.padel)
        viewModel.toggle(.football)
        #expect(viewModel.selection.isEmpty && !viewModel.canContinue)
    }

    @Test func theEditorStartsFromTheStoredChoiceAndSavesOnlyAChange() async {
        repository.profileResult = .success(.fixture(interests: [.football, .padel]))
        await store.loadIfNeeded()
        let viewModel = makeViewModel()
        #expect(viewModel.selection == [.football, .padel] && !viewModel.canSubmit)

        viewModel.toggle(.chess)
        #expect(viewModel.canSubmit)
        viewModel.toggle(.chess)
        #expect(!viewModel.canSubmit, "back at the stored choice, nothing to save")
        await viewModel.submit()
        #expect(repository.updatedInterests.isEmpty && !viewModel.isDone, "a save with nothing to save sends nothing")
        viewModel.toggle(.padel)
        viewModel.toggle(.football)
        #expect(viewModel.canSubmit, "unticking everything is a change: the answer none")
    }

    /// The editor may open before the profile answered: the choice is filled once known, unless the user ticked meanwhile.
    @Test func prepareFillsTheChoiceUnlessTheUserChangedIt() async {
        repository.profileResult = .success(.fixture(interests: [.padel]))
        let untouched = makeViewModel()
        await untouched.prepare()
        #expect(untouched.selection == [.padel] && !untouched.canSubmit)

        let fresh = FakeProfileRepository()
        fresh.profileResult = .success(.fixture(interests: [.padel]))
        let freshStore = ProfileStore(repository: fresh,
                                      identity: identity,
                                      snapshots: InMemoryListSnapshotStore(),
                                      logger: logger)
        let edited = InterestsViewModel(store: freshStore, errorCenter: errorCenter, logger: logger) {}
        edited.toggle(.chess)
        await edited.prepare()
        #expect(edited.selection == [.chess], "a choice made while the profile loaded is kept")
    }

    @Test func aSaveSendsTheTickedTypesInTheOfferedOrderAndTellsTheListsOnce() async {
        await store.loadIfNeeded()
        let viewModel = makeViewModel()
        viewModel.toggle(.chess)
        viewModel.toggle(.padel)
        viewModel.toggle(.football)

        await viewModel.submit()

        #expect(repository.updatedInterests == [[.football, .padel, .chess]])
        #expect(viewModel.isDone && !viewModel.isSubmitting && errorCenter.current == nil)
        #expect(store.interests == [.football, .padel, .chess] && saves.total == 1)
    }

    /// A stored type this build does not offer (a newer build's, or Other) cannot be unticked here, so it is kept.
    @Test func aSaveKeepsStoredTypesThePickerDoesNotOffer() async {
        repository.profileResult = .success(.fixture(interests: [.padel, .unknown("quidditch"), .other]))
        await store.loadIfNeeded()
        let viewModel = makeViewModel()
        viewModel.toggle(.padel)
        viewModel.toggle(.chess)

        await viewModel.submit()

        #expect(repository.updatedInterests == [[.chess, .unknown("quidditch"), .other]])
    }

    @Test func aRefusedSaveShowsThePopupAndKeepsTheChoice() async {
        await store.loadIfNeeded()
        repository.updateResult = .failure(AppError.contentRejected)
        let viewModel = makeViewModel()
        viewModel.toggle(.padel)

        await viewModel.submit()

        #expect(!viewModel.isDone && viewModel.selection == [.padel] && viewModel.canContinue)
        #expect(errorCenter.current?.error == .contentRejected && saves.total == 0)
        #expect(logger.count(in: .auth, at: .error, mentioning: "Interests update failed") == 1)
    }

    /// Skip stores the answer none, so the account is not asked again; the lists have nothing new to order by.
    @Test func skipStoresTheAnswerNoneAndCloses() async {
        await store.loadIfNeeded()
        let viewModel = makeViewModel()
        viewModel.toggle(.padel)

        await viewModel.skip()

        #expect(repository.updatedInterests.count == 1 && repository.updatedInterests[0].isEmpty)
        #expect(store.interests?.isEmpty == true)
        #expect(viewModel.isDone && saves.total == 0 && errorCenter.current == nil)
    }

    /// The page closes at once: Skip never waits on the network.
    @Test func skipClosesBeforeItsWriteAnswers() async {
        await store.loadIfNeeded()
        repository.holdsRequests = true
        let viewModel = makeViewModel()
        let skip = Task { await viewModel.skip() }
        await settle(until: { repository.isHolding })

        #expect(viewModel.isDone && store.interests == nil)

        repository.releaseRequests()
        await skip.value
        #expect(store.interests?.isEmpty == true)
    }

    /// An answer saved from Profile's editor while the page was up stands: Skip closes without writing over it.
    @Test func skipLeavesAnAnswerSavedMeanwhileAlone() async throws {
        await store.loadIfNeeded()
        let viewModel = makeViewModel()
        _ = try await store.updateInterests(to: [.padel])

        await viewModel.skip()

        #expect(viewModel.isDone && store.interests == [.padel] && repository.updatedInterests == [[.padel]])
    }

    /// A page raised on the device's word may be behind the backend: Skip reads first and leaves a real answer alone.
    @Test func skipOnAPageBehindTheBackendWritesNothing() async {
        repository.profileResult = .success(.fixture(interests: [.padel]))
        let viewModel = makeViewModel()

        await viewModel.skip()

        #expect(viewModel.isDone && repository.updatedInterests.isEmpty && store.interests == [.padel])
    }

    /// A Skip that cannot reach the backend writes nothing either: the next launch asks again.
    @Test func skipWithoutTheBackendsAnswerWritesNothing() async {
        repository.profileResult = .failure(AppError.network)
        let viewModel = makeViewModel()

        await viewModel.skip()

        #expect(viewModel.isDone && repository.updatedInterests.isEmpty && errorCenter.current == nil)
    }

    /// A save cancelled with its screen is nobody's failure: no popup, no line, and the choice stays.
    @Test func aCancelledSaveStaysQuiet() async {
        await store.loadIfNeeded()
        repository.updateResult = .failure(CancellationError())
        let viewModel = makeViewModel()
        viewModel.toggle(.padel)

        await viewModel.submit()

        #expect(!viewModel.isDone && errorCenter.current == nil && saves.total == 0)
        #expect(logger.messages(in: .auth, at: .error).isEmpty && logger.messages(in: .auth, at: .warning).isEmpty)
    }

    /// A skip that could not be saved still closes the page, quietly: the next launch asks again.
    @Test func aSkipThatFailsClosesWithoutAPopup() async {
        await store.loadIfNeeded()
        repository.updateResult = .failure(AppError.contentRejected)
        let viewModel = makeViewModel()

        await viewModel.skip()

        #expect(viewModel.isDone && errorCenter.current == nil && store.interests == nil)
        #expect(logger.count(in: .auth, at: .warning, mentioning: "Skipping the interests was not saved") == 1)
        #expect(logger.messages(in: .auth, at: .error).isEmpty)
    }

    @Test func aSecondTapWhileSavingIsIgnoredAndTheChoiceIsFrozen() async {
        await store.loadIfNeeded()
        repository.holdsRequests = true
        let viewModel = makeViewModel()
        viewModel.toggle(.padel)
        let first = Task { await viewModel.submit() }
        await settle(until: { repository.isHolding })
        #expect(viewModel.isSubmitting && !viewModel.canContinue)

        await viewModel.submit()
        await viewModel.skip()
        viewModel.toggle(.chess)
        #expect(repository.updatedInterests.count == 1 && viewModel.selection == [.padel] && !viewModel.isDone)

        repository.releaseRequests()
        await first.value
        #expect(viewModel.isDone && repository.updatedInterests == [[.padel]])
    }

    /// A reference box the escaping closure can count in.
    private final class Counter {
        var total = 0
    }
}
