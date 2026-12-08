import Foundation
import Observation

/// One entry on a wizard's navigation path as its chrome reads it: what the flow makes, the step's title and
/// caption, and the final step's button. The creation wizard's steps and the become-a-coach flow's both are one.
nonisolated protocol WizardStep: Hashable, Sendable {
    /// What the flow makes, shown in the bar on every step.
    var wizardKindTitle: String { get }
    var wizardTitle: String { get }
    /// The one short line under the step's title; `nil` for a step that carries none.
    var wizardCaption: String? { get }
    var wizardSubmitTitle: String { get }
    var wizardSubmitIdentifier: String { get }
}

/// What a wizard's pages and chrome need from its shell model, whatever the flow: the walk, the per-step gate and
/// the submit. Observation rides the conforming `@Observable` class, so views reading through the existential
/// still track.
protocol WizardControlling<Step>: AnyObject, Observable {
    associatedtype Step: WizardStep

    /// The entries pushed beyond the stack's root, in order; read-only here, the shell alone binds it.
    var path: [Step] { get }
    /// The flow's pages in walking order.
    var steps: [Step] { get }
    var isSubmitting: Bool { get }
    var canSubmit: Bool { get }
    /// Pushes the next step when the current page owns no live issue; refused otherwise.
    func advance(from step: Step)
    /// Pops back to `step`.
    func pop(to step: Step)
    func allowsNext(from step: Step) -> Bool
    /// The localized copy of the first live issue the step owns; `nil` when the page is clean.
    func blockingMessage(on step: Step) -> String?
    /// The earliest earlier step whose stale issue blocks the final gate; the final page's hint names it.
    func blockedEarlierStep(before step: Step) -> Step?
    func submit() async
}
