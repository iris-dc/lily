import Foundation
import Observation

/// The become-a-coach flow's state behind the shared wizard chrome (`WizardControlling`): the steps of the walk
/// (eight, seven where photos are not taken), the path of entered pages, the gate that keeps Next off while the
/// step's page owns a live issue, the dirty flag behind the discard question, the submit on the last step, and
/// the end the flow stands on once the coach is stored, until the caller leaves it. The draft is the profile
/// editor's, the one model the editors behind the dashboard share; this only routes its issues to their steps
/// and logs the flow's key events (issue names only).
@Observable
final class CoachWizardModel: WizardControlling {
    let editor: CoachProfileEditor
    /// The notification permission, which the end offers while it is not granted; `nil` where there is none to
    /// offer.
    let notifications: NotificationsViewModel?
    /// The pictures picked on the photos step, uploaded as they are picked and added once the coach is stored;
    /// `nil` where the backend takes no photos, and the flow then has no such step.
    let photos: CoachPhotosModel?
    /// The coach is stored and the flow's photos are being added to it.
    private(set) var isAddingPhotos = false
    /// The entries pushed beyond the stack's root, in order: steps, and the pages a step pushes over itself.
    var path: [CoachWizardStep] = [] {
        didSet { forgetLeftEditors() }
    }
    /// Whether the user edited anything this attempt; a dirty flow asks before it is discarded.
    private(set) var isDirty = false
    /// The backend answered and the caller is a coach: nothing typed is left to lose. A coach the flow stored
    /// stands on the end until they leave it (`finish(_:)`).
    private(set) var isDone = false
    /// The flow is over; the shell leaves.
    private(set) var isLeaving = false
    /// The coach the flow stored, whose page the end offers to pass on; `nil` until then.
    private(set) var storedCoach: Coach?

    /// What is typed on the offer and rule editors standing on the path, by their entries. The pages are made again
    /// when a width change re-hosts the flow (cover to sheet or back), and start from here instead of from nothing.
    /// Not observed: a page reads it once, as it is made.
    @ObservationIgnored private var typedOffers: [CoachWizardStep: CoachOfferDraft] = [:]
    @ObservationIgnored private var typedRules: [CoachWizardStep: HoursRuleDraft] = [:]

    private let pristine: CoachDraft
    private let logger: any Logging
    private let onDone: @MainActor (Coach) -> Void
    private let onCoaching: @MainActor () -> Void
    private let onSchedule: @MainActor () -> Void
    private var hasClosed = false

    /// `onDone` leads on the moment the caller is a coach, under the end while it stands. A new coach who
    /// leaves the end by one of its ways is led to what that way names, whatever came to stand under the flow
    /// meanwhile: `onCoaching` to the Coaching pane, `onSchedule` to the coach's schedule over it.
    init(editor: CoachProfileEditor,
         logger: any Logging,
         notifications: NotificationsViewModel? = nil,
         photos: CoachPhotosModel? = nil,
         onDone: @escaping @MainActor (Coach) -> Void,
         onCoaching: @escaping @MainActor () -> Void = {},
         onSchedule: @escaping @MainActor () -> Void = {}) {
        self.editor = editor
        self.logger = logger
        self.notifications = notifications
        self.photos = photos
        self.onDone = onDone
        self.onCoaching = onCoaching
        self.onSchedule = onSchedule
        pristine = editor.draft
        logger.info(.coaches, "Coach wizard begun")
    }

    var steps: [CoachWizardStep] { CoachWizardStep.walk(photos: photos != nil) }
    var isSubmitting: Bool { editor.isSaving || isAddingPhotos }
    /// Not while a picture is still going up: the coach would be stored without it.
    var canSubmit: Bool { !editor.isSaving && editor.issues.isEmpty && !isDone && photos?.isUploading != true }
    /// The end's notifications row: offered while the permission is not granted, once the system said how it stands.
    var offersNotifications: Bool { notifications?.authorization.map { $0 != .authorized } ?? false }
    /// The permission was declined: the system's prompt will not come again, only its settings turn it on.
    var notificationsNeedSystemSettings: Bool { notifications?.authorization == .denied }
    /// The link to the new coach's page, for the end's share row; `nil` before the coach is stored.
    var shareLink: URL? { storedCoach.flatMap { CoachShareLink(coachID: $0.id).url } }

    /// Proposes the device's position as the coach's spot, while the first step is already editable.
    func prepare() async {
        await editor.prepare()
    }

    /// The shell reports every draft change here; the first one the user made (anything the proposed spot and
    /// the name the profile filled in do not account for) latches the dirty flag. The stored coach taking the
    /// draft's place is no edit.
    func noteDraftChanged() {
        guard !isDirty, !isDone else { return }
        var judged = editor.draft
        if judged.displayName == editor.filledName { judged.displayName = pristine.displayName }
        isDirty = judged.isUserEdit(since: pristine)
    }

    /// The coach the draft would make, as the last step draws it: the card and the prices a player will find.
    func preview(at now: Date = .now) -> Coach? {
        editor.draft.preview(at: now)
    }

    /// What was typed on the offer editor at `step`, while that entry stands on the path.
    func typedOffer(on step: CoachWizardStep) -> CoachOfferDraft? { typedOffers[step] }

    /// What was typed on the rule editor at `step`, while that entry stands on the path.
    func typedRule(on step: CoachWizardStep) -> HoursRuleDraft? { typedRules[step] }

    /// The offer editor at `step` reports what it holds; kept only for an entry that is on the path.
    func keep(_ draft: CoachOfferDraft, on step: CoachWizardStep) {
        guard path.contains(step) else { return }
        typedOffers[step] = draft
    }

    /// The rule editor at `step` reports what it holds; kept only for an entry that is on the path.
    func keep(_ draft: HoursRuleDraft, on step: CoachWizardStep) {
        guard path.contains(step) else { return }
        typedRules[step] = draft
    }

    /// Pushes the next step, or refuses and logs the issue that blocked it. Only the page on top may advance, so a
    /// double-tapped Next can never skip a step.
    func advance(from step: CoachWizardStep) {
        guard (path.last ?? steps.first) == step else { return }
        guard allowsNext(from: step) else {
            if let issue = firstIssue(on: step) {
                logger.debug(.coaches, "Coach wizard refused Next: \(String(describing: issue))")
            }
            return
        }
        guard let index = steps.firstIndex(of: step), steps.indices.contains(index + 1) else { return }
        path.append(steps[index + 1])
    }

    /// Pops back to `step`: the path becomes the steps entered up to it, minus the first, which is the root.
    func pop(to step: CoachWizardStep) {
        guard let index = steps.firstIndex(of: step) else { return }
        path = Array(steps.prefix(index + 1).dropFirst())
    }

    /// Next may move forward exactly when the step owns none of the live issues.
    func allowsNext(from step: CoachWizardStep) -> Bool {
        // The photos step is left once its pictures are up: the last look sends them with the coach.
        if step == .photos, photos?.isUploading == true { return false }
        return firstIssue(on: step) == nil
    }

    func blockingMessage(on step: CoachWizardStep) -> String? {
        firstIssue(on: step).map(AppBranding.Coaches.Become.message(for:))
    }

    func blockedEarlierStep(before step: CoachWizardStep) -> CoachWizardStep? {
        guard let index = steps.firstIndex(of: step) else { return nil }
        return steps.prefix(upTo: index).first { !allowsNext(from: $0) }
    }

    /// The flow's pictures join the coach now that there is one. The coach stands whatever becomes of them: one
    /// that could not be added is told once, with where to add it later.
    private func addPhotos() async {
        guard let photos, !photos.pending.isEmpty else { return }
        isAddingPhotos = true
        defer { isAddingPhotos = false }
        let allLanded = await photos.addReady()
        logger.log(allLanded ? .info : .warning,
                   .coaches,
                   allLanded ? "Coach wizard added its photos" : "Coach wizard could not add every photo")
    }

    /// Sends the draft once, the name first when it is new; with the coach stored `onDone` leads on under the
    /// flow, which stands on its end until the caller leaves it (`finish(_:)`). A failure was reported and the
    /// flow stays for another try; when the backend asks for a name first (it does not hold the one this device
    /// believed it did), on the page that holds the name field, which the editor emptied. A caller who turned
    /// out to be a coach already (the device had not heard of it when the flow began) is led on to the coach
    /// they have and the flow closes at once; nothing was sent.
    func submit() async {
        guard canSubmit else { return }
        switch await editor.save() {
        case .stored(let coach):
            (isDone, isDirty) = (true, false)
            storedCoach = coach
            logger.info(.coaches, "Coach wizard submitted")
            await addPhotos()
            path.append(.done)
            onDone(coach)
        case .nameRequired:
            logger.warning(.coaches, "Coach wizard sent back to the name: the backend asks for one first")
            pop(to: .about)
        case .existing(let coach):
            (isDone, isLeaving) = (true, true)
            photos?.abandon()
            logger.warning(.coaches, "Coach wizard closed: the caller is a coach already")
            onDone(coach)
        case .notStored:
            break
        }
    }

    /// The end's ways on: the shell leaves, onto what the way names. `onDone` led to the Coaching pane at the
    /// submit, but a link or a notice may have landed under the flow since, so each way leads there itself.
    /// Only from the end, and once.
    func finish(_ exit: CoachWizardExit) {
        guard isDone, !isLeaving else { return }
        isLeaving = true
        logger.info(.coaches, "Coach wizard left for \(String(describing: exit))")
        switch exit {
        case .coaching: onCoaching()
        case .schedule: onSchedule()
        }
    }

    /// The presenter reports the flow's one real dismissal; a flow that made no coach logs abandoned, once.
    func noteClosed() {
        guard !hasClosed else { return }
        hasClosed = true
        guard !isDone else { return }
        photos?.abandon()
        logger.info(.coaches, "Coach wizard abandoned")
    }

    /// An editor that left the path (saved, deleted, or backed out of) takes what was typed on it along, so the
    /// next one opened for the same offer or rule starts from the draft.
    private func forgetLeftEditors() {
        typedOffers = typedOffers.filter { path.contains($0.key) }
        typedRules = typedRules.filter { path.contains($0.key) }
    }

    /// The first live issue the step's page owns, in the draft's order.
    private func firstIssue(on step: CoachWizardStep) -> CoachDraft.Issue? {
        editor.issues.first { CoachWizardStep.owning($0) == step }
    }
}
