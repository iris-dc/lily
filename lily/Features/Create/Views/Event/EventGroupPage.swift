import SwiftUI

/// The event flow's hosting-group step (`WizardHostingGroupPage`): where the event lives; No group keeps it open.
struct EventGroupPage<Model: EventDraftEditing>: View {
    let wizard: any CreationWizardControlling
    @Bindable var viewModel: Model
    let onCancel: () -> Void

    var body: some View {
        WizardHostingGroupPage(wizard: wizard,
                               step: .event(.group),
                               lockedGroup: viewModel.lockedGroup,
                               eligibleGroups: viewModel.eligibleGroups,
                               hasLoadedGroups: viewModel.hasLoadedGroups,
                               selection: $viewModel.draft.group,
                               onCancel: onCancel)
    }
}
