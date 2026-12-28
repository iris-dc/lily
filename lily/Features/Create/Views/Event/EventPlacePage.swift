import SwiftUI

/// The event flow's place step (`WizardPlacePage`): an event's place is asked for, so the name carries no optional
/// mark, and the map picker is the path element `CreationStep.eventMap`.
struct EventPlacePage<Model: EventDraftEditing>: View {
    let wizard: any CreationWizardControlling
    @Bindable var viewModel: Model
    let onCancel: () -> Void

    var body: some View {
        WizardPlacePage(wizard: wizard,
                        step: .event(.place),
                        mapStep: .eventMap,
                        draft: $viewModel.draft,
                        identifiers: .init(name: AccessibilityIdentifiers.createLocationName,
                                           detail: AccessibilityIdentifiers.createLocationDetail,
                                           pickOnMap: AccessibilityIdentifiers.createPickOnMap),
                        search: { await viewModel.placeSuggestions(for: $0) },
                        onCancel: onCancel)
    }
}
