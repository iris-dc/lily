import SwiftUI

/// Names the scroll content's own space, in which the list's part is placed.
nonisolated private enum ExploreColumn: Hashable {
    case space
}

/// The sign-in sheet, the create intents and the content states of the list, apart from the screen's composition in
/// `EventListView.swift`, so the type body stays under SwiftLint's 200-line limit (the two together are over it).
extension EventListView {
    /// The sheet for a non-wizard item; the shared presenter hosts the wizard itself.
    @ViewBuilder
    func sheetContent(for sheet: ExploreSheet) -> some View {
        switch sheet {
        case .signIn:
            SignInSheet(session: dependencies.sessionController,
                        errorCenter: dependencies.errorCenter,
                        language: dependencies.language.language)
        case .inviteToEvent(let id):
            InvitePeopleSheet(viewModel: dependencies.makeEventInvitePeopleViewModel(for: id),
                              errorCenter: dependencies.errorCenter)
        case .inviteToTournament(let id):
            InvitePeopleSheet(viewModel: dependencies.makeTournamentInvitePeopleViewModel(for: id),
                              errorCenter: dependencies.errorCenter)
        case .wizard:
            EmptyView()
        }
    }

    /// What the map's panel asks for: sign-in for a guest's join, the invite sheet. One sheet at a time, and never
    /// the wizard, whose model only the "+" makes.
    func presentFromMap(_ sheet: ExploreSheet) {
        guard presentedSheet == nil, !sheet.isWizard else { return }
        if sheet == .signIn {
            dependencies.logger.info(.auth, "Guest asked to join from the map; showing sign-in")
        }
        presentedSheet = sheet
    }

    /// A real dismissal is where the flow's close is booked: the abandoned log, once and never after a create.
    func wizardDismissed() {
        wizardModel?.noteClosed()
        wizardModel = nil
    }

    /// Explore owns the create sheets, so this is where a shortcut's intent is taken; `CreateIntentPolicy` decides.
    func consumePendingCreate() {
        let navigation = dependencies.navigation
        let decision = CreateIntentPolicy.decide(intent: navigation.pendingCreate,
                                                 presentedSheet: presentedSheet,
                                                 isSignedIn: dependencies.sessionController.state.isSignedIn)
        guard decision.consumes else { return }
        navigation.pendingCreate = nil
        if let sheet = decision.present {
            present(sheet)
        } else {
            dependencies.logger.debug(.ui, "Create shortcut dropped: a sheet is already up")
        }
    }

    /// The "+"'s request: the wizard for a signed-in user, sign-in for a guest.
    func presentForUser(_ requested: ExploreSheet) {
        present(CreateIntentPolicy.sheet(for: requested, isSignedIn: dependencies.sessionController.state.isSignedIn))
    }

    /// `.signIn` is only ever the guest's substitute, so presenting it is the moment the guest's ask is logged. The
    /// wizard's model is made here, once per presentation, never in a presenter's re-evaluated closure (the wizard
    /// view seeds it into `@State`).
    private func present(_ sheet: ExploreSheet) {
        if case .wizard(let seed) = sheet {
            wizardModel = dependencies.makeCreationWizardModel(
                seed: seed,
                // A created game lands in this list at once and opens on its own detail (the owner's fourth round);
                // a new group or tournament lives on Home, so the founder is taken there (the carousels learn of it
                // through the store and `tournamentChanges`).
                onCreatedEvent: { [dependencies, viewModel] event in
                    viewModel.add(event)
                    dependencies.navigation.open(event: event)
                },
                onCreatedGroup: { [dependencies] in dependencies.navigation.open(group: $0) },
                onCreatedTournament: { [dependencies] detail in
                    dependencies.tournamentChanges.recordChange()
                    dependencies.navigation.open(tournament: detail.tournament.destination)
                })
        }
        if sheet == .signIn {
            dependencies.logger.info(.auth, "Guest asked to create from Explore; showing sign-in")
        }
        presentedSheet = sheet
    }

    var presentationPicker: some View {
        Picker(AppBranding.Events.presentationPicker, selection: $presentation) {
            ForEach(EventsPresentation.allCases, id: \.self) { option in
                Label(option.title, systemImage: option.symbolName).tag(option)
            }
        }
        .pickerStyle(.segmented)
        .fixedSize()
        .accessibilityIdentifier(AccessibilityIdentifiers.eventsPresentation)
    }

    /// In map mode the map is the screen whatever the list would say: the user's surroundings, with the pins that
    /// match. Otherwise the list, whose states sit under the header.
    @ViewBuilder
    var content: some View {
        if showsMapAlone {
            EventsMapView(viewModel: viewModel, panelReach: $mapPanelReach, host: mapHost)
        } else {
            listContent
        }
    }

    /// Each state in a `refreshableScroll` of its own, so a state change starts the scroll afresh; one state fades
    /// into the next.
    var listContent: some View {
        listStates.arrivalFade(on: viewModel.screenState)
    }

    @ViewBuilder
    private var listStates: some View {
        switch viewModel.screenState {
        case .loading: refreshableScroll { stateSlot { LoadingSpace() } }
        case .failed: refreshableScroll { stateSlot { loadFailedState } }
        case .empty: refreshableScroll { stateSlot { emptyState } }
        case .filteredOut: refreshableScroll { stateSlot { filteredOutState } }
        case .list: refreshableScroll { eventList }
        }
    }

    var eventList: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            if let listTitle {
                SectionTitle(text: listTitle)
            }
            EventCardList(events: viewModel.visibleEvents, distance: viewModel.distanceText)
        }
        // With the create button floating over the corner, the last card scrolls clear of it.
        .padding(.bottom, DesignTokens.Layout.floatingButtonClearance)
    }

    /// The defaults alone (10 km) can hide every event while nothing is "active", so the way out widens to everything.
    var filteredOutState: EmptyStateView {
        EmptyStateView(symbolName: DesignTokens.Symbols.filter,
                       title: AppBranding.Events.Filter.emptyTitle,
                       message: AppBranding.Events.Filter.emptyMessage,
                       actionTitle: AppBranding.Events.Filter.showAll,
                       action: viewModel.showEverything)
    }

    var loadFailedState: EmptyStateView {
        EmptyStateView.loadFailed(title: AppBranding.Events.loadFailedTitle,
                                  message: AppBranding.Events.loadFailedMessage)
    }

    var emptyState: EmptyStateView {
        EmptyStateView(symbolName: DesignTokens.Symbols.explore,
                       title: AppBranding.exploreEmptyTitle,
                       message: AppBranding.exploreEmptyMessage)
    }

    /// The wait or an empty state centred in what the screen leaves under the filter's line and the header, so it
    /// reads as the screen's state with them in view and clear of the tab bar at rest (a fixed share of the screen
    /// runs under the bar once the header is tall). The clear colour is the floor: a state taller than the room left
    /// (a tall header on a short phone) keeps its own height and scrolls into view.
    func stateSlot(@ViewBuilder _ state: () -> some View) -> some View {
        ZStack {
            Color.clear.containerRelativeFrame(.vertical) { length, _ in max(0, length - stateTop) }
            state().readableColumn()
        }
    }

    /// The filter's line while it narrows anything, then the header, then whatever the list shows, each a child of
    /// the one stack, so what draws nothing leaves no gap; pull-to-refresh reloads the header and the list. Where
    /// the list's part starts is measured in the stack's own space, which scrolling does not move.
    func refreshableScroll(@ViewBuilder _ content: @escaping () -> some View) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
                if let line = viewModel.filterLine {
                    FilterLineBar(text: line, onReset: viewModel.resetFilter)
                }
                header()
                content()
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named(ExploreColumn.space)).minY } action: {
                        stateTop = $0
                    }
            }
            .coordinateSpace(.named(ExploreColumn.space))
        }
        .refreshable {
            await refreshHeader()
            await viewModel.load()
        }
    }
}
