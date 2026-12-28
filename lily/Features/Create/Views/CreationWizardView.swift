import SwiftUI

/// The creation wizard over the shared shell (`WizardShell`): the stack's root is the seeded kind's first step — the
/// "+" menu and every other entry point name the kind, so there is no kind page — with every Next pushing the next
/// step. The shell owns the stack, the discard question, the locks while a submit is out, the popup and the one
/// aurora; this maps each path entry to its kind's page, runs the kind's prepare and reports the draft's edits.
/// Presentation-agnostic: the presenting screen chooses cover or sheet.
struct CreationWizardView<EventModel: EventDraftEditing,
                          GroupModel: GroupDraftEditing,
                          TournamentModel: TournamentDraftEditing>: View {
    @State private var model: CreationWizardModel<EventModel, GroupModel, TournamentModel>
    private let errorCenter: ErrorCenter

    init(model: CreationWizardModel<EventModel, GroupModel, TournamentModel>, errorCenter: ErrorCenter) {
        _model = State(initialValue: model)
        self.errorCenter = errorCenter
    }

    var body: some View {
        @Bindable var model = model
        WizardShell(path: $model.path,
                    first: model.steps.first,
                    isSubmitting: model.isSubmitting,
                    isDirty: model.isDirty,
                    isDone: model.isDone,
                    errorCenter: errorCenter) { step, onCancel in
            stepPage(for: step, onCancel: onCancel)
        }
        .task(id: model.kind) { await model.prepare() }
        .onChange(of: model.draft) { model.noteDraftChanged() }
    }

    @ViewBuilder
    private func stepPage(for step: CreationStep, onCancel: @escaping () -> Void) -> some View {
        switch step {
        case .event(let eventStep): eventStepPage(eventStep, onCancel: onCancel)
        case .group(let groupStep): groupStepPage(groupStep, onCancel: onCancel)
        case .tournament(let tournamentStep): tournamentStepPage(tournamentStep, onCancel: onCancel)
        case .eventMap: mapPage(for: model.eventModel, draft: \.draft)
        case .groupMap: mapPage(for: model.groupModel, draft: \.draft)
        case .tournamentMap: mapPage(for: model.tournamentModel, draft: \.draft)
        }
    }

    @ViewBuilder
    private func eventStepPage(_ step: CreationStep.EventStep, onCancel: @escaping () -> Void) -> some View {
        if let viewModel = model.eventModel {
            eventPage(step, viewModel: viewModel, onCancel: onCancel)
        }
    }

    @ViewBuilder
    private func groupStepPage(_ step: CreationStep.GroupStep, onCancel: @escaping () -> Void) -> some View {
        if let viewModel = model.groupModel {
            groupPage(step, viewModel: viewModel, onCancel: onCancel)
        }
    }

    @ViewBuilder
    private func tournamentStepPage(_ step: CreationStep.TournamentStep, onCancel: @escaping () -> Void) -> some View {
        if let viewModel = model.tournamentModel {
            tournamentPage(step, viewModel: viewModel, onCancel: onCancel)
        }
    }

    /// One map page for every kind: the picker over the kind's draft, shown while its view model exists. A spot
    /// from the map picker is the user's choice (`PlacePickingDraft.pickSpot`), whatever the kind, and so is the
    /// spot Done is tapped on while the place is not chosen. The picker draws
    /// no background of its own here and the navigation container is cleared like the step pages', so the shell's
    /// one aurora shows through the map push too.
    @ViewBuilder
    private func mapPage<Model: AnyObject, Draft: PlacePickingDraft>(
        for viewModel: Model?, draft: ReferenceWritableKeyPath<Model, Draft>) -> some View {
        if let viewModel {
            WizardMapPage(draft: Binding(get: { viewModel[keyPath: draft] }, set: { viewModel[keyPath: draft] = $0 }),
                          placeChosen: viewModel[keyPath: draft].placeChosen)
        }
    }

    @ViewBuilder
    private func eventPage(_ step: CreationStep.EventStep, viewModel: EventModel, onCancel: @escaping () -> Void) -> some View {
        switch step {
        case .name: EventNamePage(wizard: model, viewModel: viewModel, onCancel: onCancel)
        case .type: EventTypePage(wizard: model, viewModel: viewModel, onCancel: onCancel)
        case .when: EventWhenPage(wizard: model, viewModel: viewModel, onCancel: onCancel)
        case .group: EventGroupPage(wizard: model, viewModel: viewModel, onCancel: onCancel)
        case .place: EventPlacePage(wizard: model, viewModel: viewModel, onCancel: onCancel)
        case .players: EventPlayersPage(wizard: model, viewModel: viewModel, onCancel: onCancel)
        case .details: EventDetailsPage(wizard: model, viewModel: viewModel, onCancel: onCancel)
        }
    }

    @ViewBuilder
    private func groupPage(_ step: CreationStep.GroupStep, viewModel: GroupModel, onCancel: @escaping () -> Void) -> some View {
        switch step {
        case .name: GroupNamePage(wizard: model, viewModel: viewModel, onCancel: onCancel)
        case .description: GroupDescriptionPage(wizard: model, viewModel: viewModel, onCancel: onCancel)
        case .type: GroupTypePage(wizard: model, viewModel: viewModel, onCancel: onCancel)
        case .visibility: GroupVisibilityPage(wizard: model, viewModel: viewModel, onCancel: onCancel)
        case .place: GroupPlacePage(wizard: model, viewModel: viewModel, onCancel: onCancel)
        case .permissions: GroupPermissionsPage(wizard: model, viewModel: viewModel, onCancel: onCancel)
        }
    }

    @ViewBuilder
    private func tournamentPage(_ step: CreationStep.TournamentStep,
                                viewModel: TournamentModel,
                                onCancel: @escaping () -> Void) -> some View {
        switch step {
        case .name: TournamentNamePage(wizard: model, viewModel: viewModel, onCancel: onCancel)
        case .type: TournamentTypePage(wizard: model, viewModel: viewModel, onCancel: onCancel)
        case .format: TournamentFormatPage(wizard: model, viewModel: viewModel, onCancel: onCancel)
        case .schedule: TournamentSchedulePage(wizard: model, viewModel: viewModel, onCancel: onCancel)
        case .group: TournamentGroupPage(wizard: model, viewModel: viewModel, onCancel: onCancel)
        case .place: TournamentPlacePage(wizard: model, viewModel: viewModel, onCancel: onCancel)
        case .entries: TournamentEntriesPage(wizard: model, viewModel: viewModel, onCancel: onCancel)
        case .whoMayJoin: TournamentWhoPage(wizard: model, viewModel: viewModel, onCancel: onCancel)
        case .details: TournamentDetailsPage(wizard: model, viewModel: viewModel, onCancel: onCancel)
        }
    }
}

/// A wizard's map page, whatever the flow: the picker over the draft's spot. A spot from the map is the user's
/// choice (`PlacePickingDraft.pickSpot`), and until the place is chosen by the flow's own rule Done chooses the
/// spot the pin stands on: a proposed position under the pin is the answer "here". The picker draws no background
/// of its own here and the navigation container is cleared like the step pages', so the shell's one aurora shows
/// through the map push too.
struct WizardMapPage<Draft: PlacePickingDraft>: View {
    @Binding var draft: Draft
    /// Whether the draft's place is the user's choice already, as the flow judges it.
    let placeChosen: Bool

    var body: some View {
        LocationPickerView(coordinate: Binding(get: { draft.coordinate }, set: { draft.pickSpot($0) }),
                           drawsBackground: false,
                           confirmsOnDone: !placeChosen)
            .containerBackground(Color.clear, for: .navigation)
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    CreationWizardView(model: dependencies.makeCreationWizardModel(seed: .empty,
                                                                   onCreatedEvent: { _ in },
                                                                   onCreatedGroup: { _ in },
                                                                   onCreatedTournament: { _ in }),
                       errorCenter: dependencies.errorCenter)
}
#endif
