import SwiftUI

/// The group flow's type step, one idea: which sport the group plays, or any. A search field over the type bubbles
/// (`WizardTypePicker`), led by the "Any type" bubble; picking fixes the type and auto-advances with the push
/// animation, and re-entering shows the current choice selected. The step owns no issues: a nullable choice is
/// always answered. The page ends above the bar's button and fades out into it, like every page that is a honeycomb
/// to its last row.
struct GroupTypePage<Model: GroupDraftEditing>: View {
    let wizard: any CreationWizardControlling
    @Bindable var viewModel: Model
    let onCancel: () -> Void

    private typealias Copy = AppBranding.Groups.Create
    private static var step: CreationStep { .group(.type) }

    var body: some View {
        WizardStepScaffold(wizard: wizard, step: Self.step, fadesIntoBar: true, onCancel: onCancel) {
            WizardTypePicker(anyTitle: Copy.anyType,
                             isSelected: TypeSelection.oneOrAny(viewModel.draft.type).isSelected,
                             pick: pick)
        }
    }

    private func pick(_ type: EventType?) {
        viewModel.draft.type = type
        wizard.advance(from: Self.step)
    }
}
