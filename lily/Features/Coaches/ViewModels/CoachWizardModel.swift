import Foundation
import Observation

/// The become-a-coach flow's state behind the shared wizard chrome (`WizardControlling`): the five steps, the path
/// of entered pages, the gate that keeps Next off while the step's page owns a live issue, the dirty flag behind the
/// discard question, and the submit. The draft is the profile editor's, the one model the editors behind the
/// dashboard share; this only routes its issues to their steps and logs the flow's key events (issue names only).
@Observable
final class CoachWizardModel: WizardControlling {
    let editor: CoachProfileEditor
    /// The entries pushed beyond the stack's root, in order: steps, and the pages a step pushes over itself.
    var path: [CoachWizardStep] = [] {
        didSet { forgetLeftEditors() }
    }
    /// Whether the user edited anything this attempt; a dirty flow asks before it is discarded.
    private(set) var isDirty = false
    /// The backend answered; the shell leaves.
    private(set) var isDone = false

    /// What is typed on the offer and rule editors standing on the path, by their entries. The pages are made again
    /// when a width change re-hosts the flow (cover to sheet or back), and start from here instead of from nothing.
    /// Not observed: a page reads it once, as it is made.
    @ObservationIgnored private var typedOffers: [CoachWizardStep: CoachOfferDraft] = [:]
    @ObservationIgnored private var typedRules: [CoachWizardStep: HoursRuleDraft] = [:]

    private let pristine: CoachDraft
    private let logger: any Logging
    private let onDone: @MainActor (Coach) -> Void
    private var hasClosed = false

    init(editor: CoachProfileEditor, logger: any Logging, onDone: @escaping @MainActor (Coach) -> Void) {
        self.editor = editor
        self.logger = logger
        self.onDone = onDone
        pristine = editor.draft
        logger.info(.coaches, "Coach wizard begun")
    }

    var steps: [CoachWizardStep] { CoachWizardStep.walk }
    var isSubmitting: Bool { editor.isSaving }
    var canSubmit: Bool { !editor.isSaving && editor.issues.isEmpty }

    /// Proposes the device's position as the coach's spot, while the first step is already editable.
    func prepare() async {
        await editor.prepare()
    }

    /// The shell reports every draft change here; the first one the user made (anything the proposed spot and
    /// the name the profile filled in do not account for) latches the dirty flag.
    func noteDraftChanged() {
        guard !isDirty else { return }
        var judged = editor.draft
        if judged.displayName == editor.filledName { judged.displayName = pristine.displayName }
        isDirty = judged.isUserEdit(since: pristine)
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
        firstIssue(on: step) == nil
    }

    func blockingMessage(on step: CoachWizardStep) -> String? {
        firstIssue(on: step).map(AppBranding.Coaches.Become.message(for:))
    }

    func blockedEarlierStep(before step: CoachWizardStep) -> CoachWizardStep? {
        guard let index = steps.firstIndex(of: step) else { return nil }
        return steps.prefix(upTo: index).first { !allowsNext(from: $0) }
    }

    /// Sends the draft once, the name first when it is new; with the coach stored the flow is done and `onDone`
    /// leads on. A failure was reported and the flow stays for another try; when the backend asks for a name
    /// first (it does not hold the one this device believed it did), on the page that holds the name field,
    /// which the editor emptied. A caller who turned out to be a coach already (the device had not heard of it
    /// when the flow began) is led on to the coach they have; nothing was sent.
    func submit() async {
        guard canSubmit else { return }
        switch await editor.save() {
        case .stored(let coach):
            isDone = true
            logger.info(.coaches, "Coach wizard submitted")
            onDone(coach)
        case .nameRequired:
            logger.warning(.coaches, "Coach wizard sent back to the name: the backend asks for one first")
            pop(to: .about)
        case .existing(let coach):
            isDone = true
            logger.warning(.coaches, "Coach wizard closed: the caller is a coach already")
            onDone(coach)
        case .notStored:
            break
        }
    }

    /// The presenter reports the flow's one real dismissal; a flow that made no coach logs abandoned, once.
    func noteClosed() {
        guard !hasClosed else { return }
        hasClosed = true
        guard !isDone else { return }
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
