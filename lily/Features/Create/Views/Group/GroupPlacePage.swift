import SwiftUI

/// The group flow's place step (`WizardPlacePage`); the map picker is the path element `CreationStep.groupMap`.
/// The place issues stay conditional on the visibility choice exactly as `GroupDraft` computes them: a private
/// group may leave the place out, and its name field says so; a public one is found by it (the step's caption and
/// the Visibility page's both state the rule).
struct GroupPlacePage<Model: GroupDraftEditing>: View {
    let wizard: any CreationWizardControlling
    @Bindable var viewModel: Model
    let onCancel: () -> Void

    var body: some View {
        WizardPlacePage(wizard: wizard,
                        step: .group(.place),
                        mapStep: .groupMap,
                        draft: $viewModel.draft,
                        identifiers: .init(name: AccessibilityIdentifiers.createGroupLocationName,
                                           detail: AccessibilityIdentifiers.createGroupLocationDetail,
                                           pickOnMap: AccessibilityIdentifiers.createGroupPickOnMap),
                        marksNameOptional: viewModel.draft.visibility == .private,
                        search: { await viewModel.placeSuggestions(for: $0) },
                        onCancel: onCancel)
    }
}
