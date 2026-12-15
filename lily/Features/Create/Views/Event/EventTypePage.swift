import SwiftUI

/// The event flow's type step, one idea: what kind of game it is. A search field over the type bubbles
/// (`WizardTypePicker`); picking fixes the type and auto-advances with the push animation, and re-entering shows the
/// current choice selected (the same bubble advances again). The step owns no issues: one type is always selected.
/// The page ends above the bar's button and fades out into it, like every page that is a honeycomb to its last row.
struct EventTypePage<Model: EventDraftEditing>: View {
    let wizard: any CreationWizardControlling
    @Bindable var viewModel: Model
    let onCancel: () -> Void

    private static var step: CreationStep { .event(.type) }

    var body: some View {
        WizardStepScaffold(wizard: wizard, step: Self.step, fadesIntoBar: true, onCancel: onCancel) {
            WizardTypePicker(isSelected: TypeSelection.one(viewModel.draft.type).isSelected, pick: pick)
        }
    }

    /// `nil` never arrives: the picker offers no "Any" entry here.
    private func pick(_ type: EventType?) {
        guard let type else { return }
        viewModel.draft.type = type
        wizard.advance(from: Self.step)
    }
}
