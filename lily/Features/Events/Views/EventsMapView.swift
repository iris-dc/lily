import MapKit
import SwiftUI

/// Map of the loaded events, and the tournaments taking entries, around the user's position. It opens on the user
/// at the filter's radius whatever the pins show, so an empty search still shows where the user is. What stands on
/// one spot stacks into one pin with a count (`EventMapStack`); selecting a pin pulls up its panel
/// (`EventMapPanel`).
struct EventsMapView: View {
    let viewModel: EventListViewModel
    /// How far up from the bottom of the safe area the panel reaches, zero with none: for a screen that floats
    /// something where it stands.
    @Binding var panelReach: CGFloat
    let host: EventsMapHost
    /// Whether the map itself says the filter is on: off where the list stands beside the map and already says it.
    let showsActiveFilter: Bool
    @State private var position: MapCameraPosition
    /// Set once the camera has been put on the user, at init or when the position arrived, so later drift never moves it.
    @State private var hasCenteredOnUser: Bool
    @State private var selectedStackID: EventMapStack.ID?
    /// The panel's height with the air under it, as last laid out. Kept from one pin's panel to the next, so the
    /// reach never drops between them; forgotten with the selection, or a panel left pulled up would be told as
    /// the next one's reach.
    @State private var panelHeight: CGFloat = 0
    @Environment(\.motion) private var motion
    @Environment(\.layoutMode) private var layoutMode

    init(viewModel: EventListViewModel, panelReach: Binding<CGFloat>, host: EventsMapHost, showsActiveFilter: Bool = true) {
        self.viewModel = viewModel
        _panelReach = panelReach
        self.host = host
        self.showsActiveFilter = showsActiveFilter
        let userRegion = Self.userRegion(for: viewModel)
        _position = State(initialValue: userRegion.map { .region($0) } ?? .userLocation(fallback: .automatic))
        _hasCenteredOnUser = State(initialValue: userRegion != nil)
    }

    /// The games the filter leaves, then the tournaments its sports and radius leave.
    private var stacks: [EventMapStack] {
        let tournaments = viewModel.narrowed(host.tournaments?.visibleTournaments ?? [])
        return EventMapStack.stacks(of: viewModel.visibleEvents.map(MapEntry.event) + tournaments.map(MapEntry.tournament))
    }

    private var selectedStack: EventMapStack? {
        stacks.first { $0.id == selectedStackID }
    }

    private var reach: CGFloat { selectedStack == nil ? 0 : panelHeight }

    private var selectionAnimation: Animation? {
        motion.allowsMovement ? .snappy(duration: DesignTokens.Duration.fast) : nil
    }

    var body: some View {
        // The map bleeds under the floating tab bar; the panel stays inside the safe area.
        ZStack(alignment: .bottomLeading) {
            // The filter's section is the map's, so a panel that reaches the top stands over it.
            map
                .overlay(alignment: .topLeading) { activeFilter }
            // Above the map for its whole life: a leaving view in a ZStack can drop behind its sibling, so the
            // panel slid out hidden under the opaque map and read as a cut.
            selectedStackPanel
                .zIndex(1)
        }
        // The panel rises on this; under Reduce Motion it cuts in place.
        .animation(selectionAnimation, value: selectedStackID)
        // Told on every change and never taken back on disappearing: a page pushed over the map, or another tab,
        // leaves the panel up, and the screen that floats over it is as it was on the way back.
        .onChange(of: reach, initial: true) { _, reach in panelReach = reach }
        .onChange(of: selectedStack == nil) { _, isCleared in
            if isCleared { panelHeight = 0 }
        }
        // A pin the filter hides, or a stack a reload regrouped, must drop its selection too, or its panel would pop
        // out unanimated and pop back already selected when the type returns.
        .onChange(of: stacks.map(\.id)) {
            if selectedStack == nil { selectedStackID = nil }
        }
        // A position that arrives after the map opened moves the camera to the user once, unless they already panned.
        .onChange(of: viewModel.userLocation) {
            guard !hasCenteredOnUser, !position.positionedByUser, let region = Self.userRegion(for: viewModel) else { return }
            position = .region(region)
            hasCenteredOnUser = true
        }
    }

    /// On the user at the filter's radius; `nil` while the app has no position, when the map's own fix or its content
    /// frames the start.
    private static func userRegion(for viewModel: EventListViewModel) -> MKCoordinateRegion? {
        MapFraming.initialRegion(userLocation: viewModel.userLocation, radiusMeters: viewModel.filter.maxDistanceMeters)
    }

    private var map: some View {
        MapReader { proxy in
            Map(position: $position, selection: $selectedStackID) {
                UserAnnotation()
                ForEach(stacks) { stack in
                    Annotation(stack.title, coordinate: stack.coordinate.clCoordinate, anchor: .bottom) {
                        EventMapPin(symbolName: stack.entries[0].symbolName,
                                    isSelected: stack.id == selectedStackID,
                                    count: stack.entries.count,
                                    selectionAnimation: selectionAnimation)
                    }
                    .tag(stack.id)
                }
            }
            // MapKit selects and deselects only once a double-tap zoom is ruled out, half a second after a tap; the
            // map answers every tap itself, as the finger lifts, and MapKit's own tap stands down for it
            // (`MapTapGesture`). MapKit still learns the selection through the binding, so it draws the selected
            // pin over its neighbours, and reports one it makes unasked (a pin activated through VoiceOver).
            .gesture(MapTapGesture { location in answerTap(at: location, in: proxy) })
            .mapStyle(.standard(elevation: .flat, pointsOfInterest: .excludingAll))
            .mapControls { MapUserLocationButton() }
        }
        .ignoresSafeArea(edges: .bottom)
        .accessibilityIdentifier(AccessibilityIdentifiers.eventsMap)
    }

    /// What the filter leaves out is not on the map, so the map says the filter is on: the section floats in the
    /// top corner, from the screen's margin like the bar's controls over it, clear of the map's own location
    /// button in the other corner and no wider than the panel on a wide map.
    /// Nothing moves for it, so it fades in place under either motion preference.
    private var activeFilter: some View {
        FadingPresence(isShown: showsActiveFilter && viewModel.filterLine != nil,
                       animation: .easeInOut(duration: DesignTokens.Duration.fast)) {
            ActiveFilterSection(text: viewModel.filterLine ?? "",
                                onOpen: host.openFilter,
                                onReset: viewModel.resetFilter,
                                floats: true)
                .frame(maxWidth: DesignTokens.Layout.activeFilterFloatingMaxWidth, alignment: .leading)
                .padding(.leading, DesignTokens.Layout.screenMargin)
                .padding(.top, DesignTokens.Spacing.sm)
                .padding(.trailing, DesignTokens.Layout.mapControlsReserve)
        }
    }

    /// Selects the pin the tap is for, or clears the selection on bare map (`MapTap`). A map that cannot yet say
    /// where its pins stand answers nothing.
    private func answerTap(at location: CGPoint, in proxy: MapProxy) {
        let stacks = stacks
        let pins = stacks.compactMap { stack in
            proxy.convert(stack.coordinate.clCoordinate, to: .local).map {
                MapTap.Pin(id: stack.id, anchor: $0, titleLength: stack.title.count)
            }
        }
        guard !pins.isEmpty || stacks.isEmpty else { return }
        selectedStackID = MapTap.pin(at: location, pins: pins)
    }

    /// The panel rises in; the one leaving fades where it stands, faster than the next rises, so two spots' words
    /// barely show through each other, and a tap on the map hides it at once.
    private var panelTransition: AnyTransition {
        guard motion.allowsMovement else { return .opacity }
        return .asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity),
                           removal: .opacity.animation(.easeOut(duration: DesignTokens.Duration.mapPanelLeave)))
    }

    /// Full width on a phone, a column on a wide map; the panel keeps its own side margins, so the pages of a
    /// spot that holds several run to the screen's edge. Each spot's panel is a view of its own: another pin's
    /// takes its place as a whole, starting at rest on its first entry.
    @ViewBuilder
    private var selectedStackPanel: some View {
        if let selectedStack {
            EventMapPanel(stack: selectedStack, events: viewModel, host: host) { selectedStackID = nil }
                .frame(maxWidth: layoutMode.isRegular ? DesignTokens.Layout.mapPanelColumnWidth : .infinity)
                .padding(.bottom, DesignTokens.Spacing.sm)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { panelHeight = $0 }
                .id(selectedStack.id)
                .transition(panelTransition)
        }
    }
}

/// Glass pin carrying its member's glyph (the sport of a game, the trophy of a tournament), sized as a sport mark's;
/// selected it grows and takes the sport fill, as a chosen type bubble does, and is then the sport mark of the cards
/// and headers. It wears the count of what is stacked on its spot once there are several.
struct EventMapPin: View {
    let symbolName: String
    let isSelected: Bool
    var count: Int = 1
    /// How the pin moves between its two looks. The map draws a pin outside the animation of the screen around it,
    /// so a pin that should animate is handed the animation; `nil` cuts.
    var selectionAnimation: Animation?

    var body: some View {
        Image(systemName: symbolName)
            .font(LilyTheme.Fonts.sportGlyph(size: DesignTokens.Layout.mapPinSize))
            .foregroundStyle(LilyTheme.selectionLabelColor(isSelected: isSelected))
            .frame(width: DesignTokens.Layout.mapPinSize, height: DesignTokens.Layout.mapPinSize)
            .sportSelection(isSelected: isSelected, in: .circle)
            .overlay(alignment: .topTrailing) {
                if count > 1 {
                    Text("\(count)")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(LilyTheme.selectionLabelColor(isSelected: true))
                        .padding(DesignTokens.Spacing.xs)
                        .background(Color.lilyAccent, in: .circle)
                        .offset(x: DesignTokens.Layout.mapPinBadgeInset, y: -DesignTokens.Layout.mapPinBadgeInset)
                }
            }
            .scaleEffect(isSelected ? DesignTokens.Layout.mapPinSelectedScale : 1)
            .animation(selectionAnimation, value: isSelected)
            .lilyHoverable()
    }
}
