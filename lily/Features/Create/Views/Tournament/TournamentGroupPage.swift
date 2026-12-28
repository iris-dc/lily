import SwiftUI

/// The tournament flow's hosting-group step (`WizardHostingGroupPage`): where the tournament lives; No group
/// keeps it its own.
struct TournamentGroupPage<Model: TournamentDraftEditing>: View {
    let wizard: any CreationWizardControlling
    @Bindable var viewModel: Model
    let onCancel: () -> Void

    var body: some View {
        WizardHostingGroupPage(wizard: wizard,
                               step: .tournament(.group),
                               lockedGroup: viewModel.lockedGroup,
                               eligibleGroups: viewModel.eligibleGroups,
                               hasLoadedGroups: viewModel.hasLoadedGroups,
                               selection: $viewModel.draft.group,
                               onCancel: onCancel)
    }
}
