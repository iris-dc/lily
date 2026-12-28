import SwiftUI

/// The event flow's when step, one idea: when the game starts, and optionally when it ends. The start picker runs
/// from the earliest start the rules accept to the latest time the backend takes, widened to the start the draft
/// holds; the finish is the shared optional control, so the edit form and the wizard agree. The step owns the
/// too-soon, ends-before-start, finish-too-far-back and too-far-ahead issues.
struct EventWhenPage<Model: EventDraftEditing>: View {
    let wizard: any CreationWizardControlling
    @Bindable var viewModel: Model
    let onCancel: () -> Void

    private typealias Copy = AppBranding.Events.Create
    private static var step: CreationStep { .event(.when) }

    var body: some View {
        WizardStepScaffold(wizard: wizard, step: Self.step, onCancel: onCancel) {
            GlassCard {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                    DatePicker(Copy.startsAt,
                               selection: $viewModel.draft.startsAt,
                               in: (viewModel.earliestStart...viewModel.latestTime).holding(viewModel.draft.startsAt))
                    EventFinishTimeControl(viewModel: viewModel)
                }
            }
            WizardIssueHint(message: wizard.blockingMessage(on: Self.step))
        }
    }
}
