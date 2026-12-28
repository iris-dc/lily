import SwiftUI

/// The Explore screen: the upcoming games as a list, switchable to a map, narrowed through the filter sheet the
/// toolbar opens, with the "+" floating over the content (its menu names the kind; a signed-in user gets the wizard
/// seeded with it, a guest the sign-in sheet) and a header (the carousels) above the list. On a wide window
/// (`LayoutMode.wide`) the map is not a mode but a pane: the content column on the left, the map always on the right,
/// and the picker gone (`EventListLayout`).
struct EventListView<Header: View>: View {
    /// Heading over the cards, for a screen whose header (the groups carousel) would otherwise make them read as its.
    let listTitle: String?
    /// The upcoming list, owned by `ShellLists` for the app's lifetime, so it holds content before this screen exists.
    let viewModel: EventListViewModel
    let dependencies: AppDependencies
    let header: () -> Header
    /// Pull-to-refresh reloads the header's content too (the carousel), before the events.
    let refreshHeader: () async -> Void
    @State var presentation: EventsPresentation = .list
    @State var presentedSheet: ExploreSheet?
    /// The wizard behind `presentedSheet`'s wizard case, made once per presentation in `present(_:)` and owned above
    /// both presenters, so a mid-flow width-class change re-hosts the same flow instead of destroying it.
    @State var wizardModel: AppCreationWizardModel?
    /// Whether the filter's form is up: the toolbar's button and the section that says the filter is on open it.
    @State var isFilterPresented = false
    /// How far up the map's panel reaches, zero with none: the "+" rides above it.
    @State var mapPanelReach: CGFloat = 0
    /// The height of the area the "+" floats in.
    @State private var floatingAreaHeight: CGFloat = 0
    /// How far down the scroll content the list's part starts, under the filter's section and the header: the wait
    /// or an empty state is centred in what the screen leaves under that.
    @State var listTop = ExploreListTop()
    @Environment(\.motion) var motion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.layoutMode) private var layoutMode

    private var layout: EventListLayout { .resolve(mode: layoutMode) }
    /// Whether the map is the whole content right now: the switchable layout with the picker on "Map".
    var showsMapAlone: Bool { layout == .switchable && presentation == .map }

    init(listTitle: String?,
         viewModel: EventListViewModel,
         dependencies: AppDependencies,
         refreshHeader: @escaping () async -> Void,
         @ViewBuilder header: @escaping () -> Header) {
        self.listTitle = listTitle
        self.viewModel = viewModel
        self.dependencies = dependencies
        self.header = header
        self.refreshHeader = refreshHeader
    }

    var body: some View {
        @Bindable var navigation = dependencies.navigation
        return NavigationStack(path: $navigation.explorePath) {
            ContentScreen {
                screen
            }
            .navigationTitle(AppBranding.exploreTitle)
            .navigationBarTitleDisplayMode(showsMapAlone ? .inline : .large)
            .navigationDestination(for: SportEvent.self) { event in
                // A join or leave on the detail comes back through `replace`, so this list is right on return.
                EventDetailView(viewModel: dependencies.makeEventDetailViewModel(for: event, onChange: viewModel.replace),
                                dependencies: dependencies)
            }
            // An event's "Hosted in" link and the carousel push groups here, so every stack knows the group screens.
            // A tournament entered on its own page comes back through `replace`, so the map's panel is right on
            // return.
            .groupDestinations(dependencies: dependencies,
                               onTournamentChange: dependencies.lists.exploreTournaments.replace)
            .toolbar {
                ProfileCornerButton(dependencies: dependencies)
                ToolbarItem(placement: .topBarTrailing) {
                    EventFilterButton(viewModel: viewModel, isPresented: $isFilterPresented)
                }
                if layout == .switchable {
                    // iOS 26 gives every toolbar item its own glass; the segmented picker already draws one.
                    ToolbarItem(placement: .topBarTrailing) { presentationPicker }
                        .sharedBackgroundVisibility(.hidden)
                }
            }
        }
        // The root owns the bar's visibility, so a pushed detail that hides it fades it away instead of cutting it.
        .animatesTabBar(depth: navigation.explorePath.count)
        .pushesByValue(onto: $navigation.explorePath)
        // Re-runs when a game changes anywhere (a create from a group's detail pushed on this stack), so the list behind
        // the detail is right on return, not only on the next appearance.
        .task(id: dependencies.eventChanges.version) { await viewModel.loadIfStaleNearTheUser() }
        .onChange(of: presentation) { viewModel.presentationChanged(to: presentation) }
        // The map that told the reach is gone with its panel, and the next one starts with none. Here and not on
        // the "+", which a change of layout takes away in the same turn.
        .onChange(of: showsMapAlone) {
            if !showsMapAlone { mapPanelReach = 0 }
        }
        // Coming back to the foreground is the one moment location permission may have changed (Settings), and the
        // user may have moved meanwhile, so the position is asked for again; the cache answers within its TTL.
        .onChange(of: scenePhase) {
            if scenePhase == .active { Task { await viewModel.refreshUserLocation() } }
        }
        // A shortcut's create waits on the navigation until Explore is on screen; `initial` catches one that arrived
        // while another tab was showing.
        .onChange(of: dependencies.navigation.pendingCreate, initial: true) { consumePendingCreate() }
        .creationWizardPresenter(item: $presentedSheet,
                                 model: wizardModel,
                                 errorCenter: dependencies.errorCenter,
                                 onDismissed: wizardDismissed) { sheet in sheetContent(for: sheet) }
    }

    /// One column with the list or the map, or, side by side, the content column (with the "+" over its corner) and
    /// the map pane taking the rest of the width.
    @ViewBuilder
    private var screen: some View {
        switch layout {
        case .switchable:
            withCreateButton(content.segmentFade(on: showsMapAlone))
        case .sideBySide:
            HStack(spacing: 0) {
                withCreateButton(listContent)
                    .containerRelativeFrame(.horizontal) { length, _ in length * DesignTokens.Layout.exploreContentFraction }
                mapPane
            }
        }
    }

    /// The button floats inside the safe area, so it sits above the floating tab bar rather than under it; where it
    /// rests over the bottom edge is `ridesAbovePanel`'s, and the trailing padding carries the design's leftward nudge.
    private func withCreateButton(_ content: some View) -> some View {
        ZStack(alignment: .bottomTrailing) {
            content
            CreateButton { kind in presentForUser(.wizard(CreationSeed(kind: kind))) }
                .ridesAbovePanel(reach: panelReachUnderCreateButton, in: floatingAreaHeight)
                .padding(.trailing, DesignTokens.Layout.floatingButtonTrailingPadding)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { floatingAreaHeight = $0 }
    }

    /// On a phone the map's panel stands where the "+" floats, so the "+" rides above it; on a wider map the panel
    /// is a column at the leading edge and the two never meet.
    private var panelReachUnderCreateButton: CGFloat {
        showsMapAlone && !layoutMode.isRegular ? mapPanelReach : 0
    }

    /// What the map needs from this screen: the makers behind its panel, the screen's one sheet slot and its
    /// filter.
    var mapHost: EventsMapHost {
        EventsMapHost(dependencies: dependencies,
                      tournaments: AppConfig.FeatureFlags.tournaments ? dependencies.lists.exploreTournaments : nil,
                      present: presentFromMap,
                      openFilter: openFilter)
    }

    /// The map beside the content column: always there, nothing floating over it, its panel at its own bottom.
    private var mapPane: some View {
        EventsMapView(viewModel: viewModel, panelReach: .constant(0), host: mapHost, showsActiveFilter: false)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.exploreMapPane)
    }
}

/// The wizard case splits between the shared presenter's two hosts; sign-in and the invite stay plain sheets.
extension ExploreSheet: WizardPresentable {
    var isWizard: Bool {
        if case .wizard = self { true } else { false }
    }
}
