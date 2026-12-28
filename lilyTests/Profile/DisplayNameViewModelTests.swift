import Foundation
import Testing
@testable import lily

/// The display name editor's model: Save only for a changed valid name, the store's name replaced by the answer, a
/// refusal shown and the draft kept, a cancellation quiet.
@MainActor
struct DisplayNameViewModelTests {
    private let repository = FakeProfileRepository()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let errorCenter: ErrorCenter
    private let store: ProfileStore

    init() {
        errorCenter = ErrorCenter(logger: logger)
        store = ProfileStore(repository: repository, identity: identity, snapshots: InMemoryListSnapshotStore(), logger: logger)
    }

    private func makeViewModel() -> DisplayNameViewModel {
        DisplayNameViewModel(store: store, errorCenter: errorCenter, logger: logger)
    }

    @Test func saveIsOffUntilTheNameChangesAndIsValid() async {
        await store.loadIfNeeded()
        let viewModel = makeViewModel()
        #expect(viewModel.draft.text == AppConfig.DisplayName.backendDefault, "the field starts from the store's name")
        #expect(!viewModel.canSubmit, "nothing to save until something changed")

        viewModel.draft.text = "   "
        #expect(!viewModel.canSubmit && viewModel.issues == [.nameMissing])
        viewModel.draft.text = String(repeating: "x", count: AppConfig.DisplayName.length.upperBound + 1)
        #expect(!viewModel.canSubmit && viewModel.issues == [.nameTooLong])
        viewModel.draft.text = " Alex Kim "
        #expect(viewModel.canSubmit && viewModel.issues.isEmpty)
        viewModel.draft.text = " \(AppConfig.DisplayName.backendDefault) "
        #expect(!viewModel.canSubmit, "the same name with spaces around it is no change")
    }

    @Test func aSaveRenamesThroughTheStoreAndIsDone() async {
        await store.loadIfNeeded()
        let viewModel = makeViewModel()
        viewModel.draft.text = " Alex Kim "

        await viewModel.submit()

        #expect(repository.updatedNames == ["Alex Kim"], "the trimmed name is what goes out")
        #expect(viewModel.isDone && !viewModel.isSubmitting && errorCenter.current == nil)
        #expect(store.displayName == "Alex Kim")
    }

    /// The sheet can open before the profile answered: `prepare()` loads it and fills the empty field.
    @Test func prepareFillsTheFieldOnceTheNameIsKnown() async {
        repository.profileResult = .success(.fixture(displayName: "Alex Kim"))
        let viewModel = makeViewModel()
        #expect(viewModel.draft.text.isEmpty)

        await viewModel.prepare()

        #expect(viewModel.draft.text == "Alex Kim" && !viewModel.canSubmit, "the loaded name is the one to change")
    }

    @Test func prepareKeepsWhatTheUserTypedMeanwhile() async {
        repository.profileResult = .success(.fixture(displayName: "Alex Kim"))
        repository.holdsRequests = true
        let viewModel = makeViewModel()

        let preparing = Task { await viewModel.prepare() }
        await settle(until: { store.isLoading })
        viewModel.draft.text = "Sam"
        repository.releaseRequests()
        await preparing.value

        #expect(viewModel.draft.text == "Sam" && store.displayName == "Alex Kim" && viewModel.canSubmit)
    }

    /// The user typed the very name the slow load then answered: nothing changed, so there is nothing to save.
    @Test func typingTheLoadedNameBeforeTheLoadAnsweredIsNoChange() async {
        repository.profileResult = .success(.fixture(displayName: "Alex Kim"))
        repository.holdsRequests = true
        let viewModel = makeViewModel()

        let preparing = Task { await viewModel.prepare() }
        await settle(until: { store.isLoading })
        viewModel.draft.text = "Alex Kim"
        #expect(viewModel.canSubmit, "a name the store does not know yet is a change")
        repository.releaseRequests()
        await preparing.value

        #expect(viewModel.draft.text == "Alex Kim" && !viewModel.canSubmit, "the draft equals the loaded name")
    }

    /// A lost answer after the backend stored the name: the store reads it back, the sheet closes, no popup.
    @Test func aLostAnswerWhoseNameLandedClosesTheSheetWithoutAPopup() async {
        await store.loadIfNeeded()
        let viewModel = makeViewModel()
        viewModel.draft.text = "Alex Kim"
        repository.updateResult = .failure(AppError.network)
        repository.profileResult = .success(.fixture(displayName: "Alex Kim"))

        await viewModel.submit()

        #expect(viewModel.isDone && errorCenter.current == nil && store.displayName == "Alex Kim")
    }

    @Test func aRefusalReachesThePopupAndKeepsTheDraft() async {
        await store.loadIfNeeded()
        let viewModel = makeViewModel()
        viewModel.draft.text = "support"
        repository.updateResult = .failure(AppError.contentRejected)

        await viewModel.submit()

        #expect(errorCenter.current?.error == .contentRejected && !viewModel.isDone)
        #expect(viewModel.draft.text == "support" && viewModel.canSubmit, "Save stays available for a repeat")
        #expect(store.displayName == AppConfig.DisplayName.backendDefault)
        #expect(logger.count(in: .auth, at: .warning, mentioning: "Display name update failed") == 1)
        #expect(logger.count(in: .auth, at: .error) == 0, "a name the backend keeps for itself is no fault")
    }

    /// The hour's allowance of renames is used up (429 with the wait): the popup names the wait, the draft stays,
    /// and the line is a warning, since nothing is at fault.
    @Test func theHoursRenamesUsedUpIsShownAndLoggedAsAWarning() async {
        await store.loadIfNeeded()
        let viewModel = makeViewModel()
        viewModel.draft.text = "Alex Kim"
        repository.updateResult = .failure(AppError.rateLimited(retryAfter: 3_300))

        await viewModel.submit()

        let shown = errorCenter.current?.error
        #expect(shown == .rateLimited(retryAfter: 3_300) && !viewModel.isDone && viewModel.canSubmit)
        #expect(shown.map { ErrorMessageMapper.message(for: $0).body }
            == "You've done this as often as you can for now. Try again in about an hour.")
        #expect(logger.count(in: .auth, at: .warning, mentioning: "Display name update failed") == 1)
        #expect(logger.count(in: .auth, at: .error, mentioning: "Display name update failed") == 0)
    }

    /// A suspended account may rename itself, so the backend refusing a rename as suspended is not what this
    /// editor expects: shown like any refusal, logged as a fault.
    @Test func aRenameRefusedForASuspendedAccountIsShownAndLoggedAsAFault() async {
        await store.loadIfNeeded()
        let viewModel = makeViewModel()
        viewModel.draft.text = "Alex Kim"
        repository.updateResult = .failure(AppError.accountSuspended)

        await viewModel.submit()

        #expect(errorCenter.current?.error == .accountSuspended && !viewModel.isDone && viewModel.canSubmit)
        #expect(logger.count(in: .auth, at: .error, mentioning: "Display name update failed") == 1)
        #expect(logger.count(in: .auth, at: .warning, mentioning: "Display name update failed") == 0)
    }

    @Test func aCancelledSaveStaysQuiet() async {
        await store.loadIfNeeded()
        let viewModel = makeViewModel()
        viewModel.draft.text = "Alex Kim"
        repository.updateResult = .failure(CancellationError())

        await viewModel.submit()

        #expect(errorCenter.current == nil && !viewModel.isDone)
        #expect(logger.messages(in: .auth, at: .error).isEmpty)
    }

    @Test func aSecondSubmitWhileOneIsInFlightIsDropped() async {
        await store.loadIfNeeded()
        let viewModel = makeViewModel()
        viewModel.draft.text = "Alex Kim"
        repository.holdsRequests = true

        let first = Task { await viewModel.submit() }
        await settle(until: { viewModel.isSubmitting })
        #expect(!viewModel.canSubmit)
        await viewModel.submit()
        #expect(repository.updatedNames.count == 1, "the repeat is dropped rather than sent twice")

        repository.releaseRequests()
        await first.value
        #expect(viewModel.isDone && !viewModel.isSubmitting)
    }
}
