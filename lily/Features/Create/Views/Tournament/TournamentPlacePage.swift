import SwiftUI

/// The tournament flow's place step (`WizardPlacePage`): a tournament needs both halves of the place and the name
/// really chosen, so the step owns all four place issues and the name carries no optional mark; the map picker is
/// the path element `CreationStep.tournamentMap`.
struct TournamentPlacePage<Model: TournamentDraftEditing>: View {
    let wizard: any CreationWizardControlling
    @Bindable var viewModel: Model
    let onCancel: () -> Void

    var body: some View {
        WizardPlacePage(wizard: wizard,
                        step: .tournament(.place),
                        mapStep: .tournamentMap,
                        draft: $viewModel.draft,
                        identifiers: .init(name: AccessibilityIdentifiers.tournamentLocationName,
                                           detail: AccessibilityIdentifiers.tournamentLocationDetail,
                                           pickOnMap: AccessibilityIdentifiers.createPickOnMap),
                        search: { await viewModel.placeSuggestions(for: $0) },
                        onCancel: onCancel)
    }
}
