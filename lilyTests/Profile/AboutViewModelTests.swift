import Foundation
import Testing
@testable import lily

/// The "About you" editor's model over the shared `ProfileFieldViewModel`: Save for a changed valid text, an emptied
/// field clearing the bio, the store's bio replaced by the answer, a refusal shown and the draft kept.
@MainActor
struct AboutViewModelTests {
    private let repository = FakeProfileRepository()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let errorCenter: ErrorCenter
    private let store: ProfileStore

    init() {
        errorCenter = ErrorCenter(logger: logger)
        store = ProfileStore(repository: repository, identity: identity, snapshots: InMemoryListSnapshotStore(), logger: logger)
    }

    private func makeViewModel() -> AboutViewModel {
        AboutViewModel(store: store, errorCenter: errorCenter, logger: logger)
    }

    @Test func saveIsOffUntilTheTextChangesAndIsValid() async {
        repository.profileResult = .success(.fixture(bio: "Padel on Sundays."))
        await store.loadIfNeeded()
        let viewModel = makeViewModel()
        #expect(viewModel.draft.text == "Padel on Sundays.", "the field starts from the store's bio")
        #expect(!viewModel.canSubmit, "nothing to save until something changed")

        viewModel.draft.text = String(repeating: "x", count: AppConfig.About.maxLength + 1)
        #expect(!viewModel.canSubmit && viewModel.issues == [.tooLong])
        viewModel.draft.text = " Padel on Sundays. "
        #expect(!viewModel.canSubmit, "the same text with spaces around it is no change")
        viewModel.draft.text = ""
        #expect(viewModel.canSubmit, "emptying a written bio clears it")
    }

    @Test func anEmptyFieldOverNoBioHasNothingToSave() async {
        await store.loadIfNeeded()
        let viewModel = makeViewModel()
        #expect(viewModel.draft.text.isEmpty && !viewModel.canSubmit)

        viewModel.draft.text = " Football, mostly. "
        #expect(viewModel.canSubmit)
    }

    @Test func aSaveWritesTheTrimmedTextThroughTheStoreAndIsDone() async {
        await store.loadIfNeeded()
        let viewModel = makeViewModel()
        viewModel.draft.text = " Football, mostly. "

        await viewModel.submit()

        #expect(repository.updatedBios == ["Football, mostly."] && repository.updatedNames.isEmpty)
        #expect(viewModel.isDone && !viewModel.isSubmitting && errorCenter.current == nil)
        #expect(store.bio == "Football, mostly." && store.displayName == AppConfig.DisplayName.backendDefault)
    }

    @Test func clearingSendsABlankAndTheStoreReadsNoBio() async {
        repository.profileResult = .success(.fixture(bio: "Padel on Sundays."))
        await store.loadIfNeeded()
        let viewModel = makeViewModel()
        viewModel.draft.text = ""

        await viewModel.submit()

        #expect(repository.updatedBios == [""] && viewModel.isDone && store.bio == nil)
    }

    /// The sheet can open before the profile answered: `prepare()` loads it and fills the empty field.
    @Test func prepareFillsTheFieldOnceTheBioIsKnown() async {
        repository.profileResult = .success(.fixture(bio: "Padel on Sundays."))
        let viewModel = makeViewModel()
        #expect(viewModel.draft.text.isEmpty)

        await viewModel.prepare()

        #expect(viewModel.draft.text == "Padel on Sundays." && !viewModel.canSubmit)
    }

    /// The sheet opened on the snapshot's bio and the user cleared it before `GET /api/profile` answered: the clear
    /// is an edit, so the answer never puts the bio back.
    @Test func prepareKeepsABioClearedBeforeTheLoadAnswered() async {
        let snapshots = InMemoryListSnapshotStore()
        let snapshotKey = ListSnapshotKey(list: AppConfig.Lists.profileSnapshot, userID: TestFixtures.user.id)
        snapshots.seed(Profile.fixture(bio: "Padel on Sundays."), for: snapshotKey)
        let store = ProfileStore(repository: repository, identity: identity, snapshots: snapshots, logger: logger)
        repository.profileResult = .success(.fixture(bio: "Padel on Sundays."))
        repository.holdsRequests = true
        let viewModel = AboutViewModel(store: store, errorCenter: errorCenter, logger: logger)
        #expect(viewModel.draft.text == "Padel on Sundays.", "the field opens on the snapshot's bio")

        let prepare = Task { await viewModel.prepare() }
        await settle(until: { repository.isHolding })
        viewModel.draft.text = ""
        repository.releaseRequests()
        await prepare.value

        #expect(viewModel.draft.text.isEmpty && viewModel.canSubmit, "the clear survives the answer")
    }

    /// An untouched field opened on the snapshot takes the backend's newer bio once it answers.
    @Test func prepareRefreshesAnUntouchedFieldOpenedOnTheSnapshot() async {
        let snapshots = InMemoryListSnapshotStore()
        let snapshotKey = ListSnapshotKey(list: AppConfig.Lists.profileSnapshot, userID: TestFixtures.user.id)
        snapshots.seed(Profile.fixture(bio: "Padel on Sundays."), for: snapshotKey)
        let store = ProfileStore(repository: repository, identity: identity, snapshots: snapshots, logger: logger)
        repository.profileResult = .success(.fixture(bio: "Football, mostly."))
        let viewModel = AboutViewModel(store: store, errorCenter: errorCenter, logger: logger)

        await viewModel.prepare()

        #expect(viewModel.draft.text == "Football, mostly." && !viewModel.canSubmit)
    }

    @Test func aRefusalReachesThePopupAndKeepsTheDraft() async {
        await store.loadIfNeeded()
        let viewModel = makeViewModel()
        viewModel.draft.text = "More at https://example.com"
        repository.updateResult = .failure(AppError.contentRejected)

        await viewModel.submit()

        #expect(errorCenter.current?.error == .contentRejected && !viewModel.isDone)
        #expect(viewModel.draft.text == "More at https://example.com" && viewModel.canSubmit, "Save stays available for a repeat")
        #expect(store.bio == nil)
        #expect(logger.count(in: .auth, at: .warning, mentioning: "About update failed") == 1, "a refused text is no fault")
        #expect(logger.count(in: .auth, at: .error) == 0)
        #expect(!viewModel.isRefusedAsSuspended, "a refused text says nothing of the account")
    }

    // MARK: A suspended account

    /// The backend refuses a suspended account's bio and hides the one it has: the popup says the account is
    /// suspended and where to write, the draft and the stored bio stay, and the editor stops saying that other
    /// players see the text. A refusal the editor expects, so a warning.
    @Test func aSuspendedAccountsBioIsRefusedAsThatAndTheEditorSaysWhoSeesIt() async {
        repository.profileResult = .success(.fixture(bio: "Padel on Sundays."))
        await store.loadIfNeeded()
        let viewModel = makeViewModel()
        viewModel.draft.text = "Padel on Mondays."
        repository.updateResult = .failure(AppError.accountSuspended)

        await viewModel.submit()

        let shown = errorCenter.current?.error
        #expect(shown == .accountSuspended && !viewModel.isDone && viewModel.isRefusedAsSuspended)
        #expect(shown.map { ErrorMessageMapper.message(for: $0).body.contains(AppConfig.Moderation.supportEmail) } == true)
        #expect(viewModel.draft.text == "Padel on Mondays." && store.bio == "Padel on Sundays.", "nothing was written")
        #expect(repository.updatedBios == ["Padel on Mondays."], "a refusal is the backend's word: no repeat, no read back")
        #expect(repository.profileCallCount == 1)
        #expect(logger.count(in: .auth, at: .warning, mentioning: "About update failed", "accountSuspended") == 1)
        #expect(logger.count(in: .auth, at: .error) == 0)
        #expect(AppBranding.About.suspendedFooter != AppBranding.About.footer)
    }

    /// Taking the bio down stays allowed, as the backend allows it: a blank lands, and the editor is done.
    @Test func aSuspendedAccountStillTakesItsBioDown() async {
        repository.profileResult = .success(.fixture(bio: "Padel on Sundays."))
        await store.loadIfNeeded()
        let viewModel = makeViewModel()
        viewModel.draft.text = "Padel on Mondays."
        repository.updateResult = .failure(AppError.accountSuspended)
        await viewModel.submit()

        viewModel.draft.text = ""
        repository.updateResult = nil
        await viewModel.submit()

        #expect(repository.updatedBios == ["Padel on Mondays.", ""] && viewModel.isDone && store.bio == nil)
        #expect(!viewModel.isRefusedAsSuspended, "a save that landed ends what the refusal said")
    }

    /// What the suspension refusal said of the account stands through a failure that says nothing of it.
    @Test func aLaterFailureOfAnotherKindKeepsWhatTheSuspensionSaid() async {
        await store.loadIfNeeded()
        let viewModel = makeViewModel()
        viewModel.draft.text = "Padel on Mondays."
        repository.updateResult = .failure(AppError.accountSuspended)
        await viewModel.submit()

        repository.updateResult = .failure(AppError.contentRejected)
        await viewModel.submit()

        #expect(viewModel.isRefusedAsSuspended && !viewModel.isDone)
        #expect(repository.updatedBios.count == 2)
    }
}
