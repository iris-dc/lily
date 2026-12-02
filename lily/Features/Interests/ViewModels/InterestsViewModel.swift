import Foundation
import Observation

/// The interests choice, on the page a new account sees once and in the editor Profile opens: what is ticked, a save
/// that replaces the stored choice, and the page's Skip, which stores the answer "none" so the account is not asked
/// again. A saved change tells the lists to reload (`onSaved`), since the backend orders them by it. A refusal, or a
/// lost answer the store could not settle by reading the profile back, reaches the popup and keeps the choice. A save
/// replaces the whole stored choice, so it only goes out over the backend's answer: what the user ticked or unticked
/// before that answer was known is replayed over it, never sent in its place.
@Observable
final class InterestsViewModel: DraftSubmitting {
    private(set) var selection: Set<EventType>
    private(set) var isSubmitting = false
    private(set) var isDone = false
    let offered = AppConfig.Interests.offered

    private let store: ProfileStore
    private let errorCenter: ErrorCenter
    private let logger: any Logging
    private let onSaved: () -> Void
    /// The stored choice the ticks were last laid over; what differs from it is the user's own doing.
    private var openingSelection: Set<EventType>

    init(store: ProfileStore, errorCenter: ErrorCenter, logger: any Logging, onSaved: @escaping () -> Void) {
        self.store = store
        self.errorCenter = errorCenter
        self.logger = logger
        self.onSaved = onSaved
        let opening = Set(store.interests ?? [])
        openingSelection = opening
        selection = opening
    }

    var issues: [Never] { [] }

    /// The editor's Save: nothing to save until the choice differs from the stored one.
    var canSubmit: Bool { !isSubmitting && selection != stored }

    /// The page's Continue: something is ticked.
    var canContinue: Bool { !isSubmitting && !selection.isEmpty }

    func isSelected(_ type: EventType) -> Bool { selection.contains(type) }

    func toggle(_ type: EventType) {
        guard !isSubmitting else { return }
        if selection.remove(type) == nil { selection.insert(type) }
    }

    /// The editor may open before the profile answered: the choice is filled once it is known, under whatever the
    /// user changed meanwhile.
    func prepare() async {
        await store.loadIfNeeded()
        rebase()
    }

    /// Ignored while there is nothing to save or a save is running, whatever the button's state said. A choice that
    /// turns out to be the stored one once the answer is known closes without a write.
    func submit() async {
        guard canSubmit, await holdsTheAnswer() else { return }
        guard selection != stored else {
            isDone = true
            return
        }
        guard await save(outgoing) else { return }
        onSaved()
        isDone = true
    }

    /// The answer "none", written only for an account the backend says never answered: a page raised on the device's
    /// word may be behind an answer given elsewhere, and one saved from Profile's editor meanwhile stands too. The
    /// page closes first, so Skip never waits on the network; a failure is logged, never shown, and the page is not
    /// raised again for it.
    func skip() async {
        guard !isSubmitting else { return }
        isDone = true
        await store.loadIfNeeded()
        guard store.isLoaded, store.interests == nil else { return }
        _ = await save([], reportsFailure: false)
    }

    private var stored: Set<EventType> { Set(store.interests ?? []) }

    /// The user's own ticks and unticks since the stored choice they were last shown, replayed over the current one.
    private func rebase() {
        let ticked = selection.subtracting(openingSelection)
        let unticked = openingSelection.subtracting(selection)
        selection = stored.union(ticked).subtracting(unticked)
        openingSelection = stored
    }

    /// Whether the stored choice is the backend's answer, read once more when it is not: a save over a choice that
    /// is unknown would erase interests the user never saw, so without the answer nothing is sent. The ticks are laid
    /// over the answer either way, since it may have landed after them without the editor having seen it.
    private func holdsTheAnswer() async -> Bool {
        guard !store.isLoaded else {
            rebase()
            return true
        }
        isSubmitting = true
        defer { isSubmitting = false }
        await store.loadIfNeeded()
        guard store.isLoaded else {
            logger.error(.auth, "Interests update failed: the stored choice could not be read first")
            errorCenter.report(AppError.interestsUpdateFailed)
            return false
        }
        rebase()
        return true
    }

    /// The ticked types in the order they are offered, then any stored one this build does not offer (a newer
    /// build's type), which the user cannot untick here and so keeps.
    private var outgoing: [EventType] {
        offered.filter(selection.contains) + (store.interests ?? []).filter { !offered.contains($0) }
    }

    private func save(_ interests: [EventType], reportsFailure: Bool = true) async -> Bool {
        isSubmitting = true
        defer { isSubmitting = false }
        do {
            _ = try await store.updateInterests(to: interests)
            return true
        } catch {
            guard !AppError.isCancellation(error) else { return false }
            if reportsFailure {
                logger.error(.auth, "Interests update failed: \(error)")
                errorCenter.report(error)
            } else {
                logger.warning(.auth, "Skipping the interests was not saved: \(error)")
            }
            return false
        }
    }
}
