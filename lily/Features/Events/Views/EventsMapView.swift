import MapKit
import SwiftUI

/// Map of the loaded events around the user's position. It opens on the user at the filter's radius whatever the pins
/// show, so an empty search still shows where the user is. Events on one spot stack into one pin with a count
/// (`EventMapStack`); selecting a pin pulls up its panel (`EventMapPanel`).
struct EventsMapView: View {
    let viewModel: EventListViewModel
    /// Whether the panel is up, for a screen that floats something where it stands.
    @Binding var isPanelUp: Bool
    let host: EventsMapHost
    @State private var position: MapCameraPosition
    /// Set once the camera has been put on the user, at init or when the position arrived, so later drift never moves it.
    @State private var hasCenteredOnUser: Bool
    @State private var selectedStackID: EventMapStack.ID?
    @Environment(\.motion) private var motion
    @Environment(\.layoutMode) private var layoutMode

    init(viewModel: EventListViewModel, isPanelUp: Binding<Bool>, host: EventsMapHost) {
        self.viewModel = viewModel
        _isPanelUp = isPanelUp
        self.host = host
        let userRegion = Self.userRegion(for: viewModel)
        _position = State(initialValue: userRegion.map { .region($0) } ?? .userLocation(fallback: .automatic))
        _hasCenteredOnUser = State(initialValue: userRegion != nil)
    }

    private var stacks: [EventMapStack] { EventMapStack.stacks(of: viewModel.visibleEvents) }

    private var selectedStack: EventMapStack? {
        stacks.first { $0.id == selectedStackID }
    }

    private var selectionAnimation: Animation? {
        motion.allowsMovement ? .snappy(duration: DesignTokens.Duration.fast) : nil
    }

    var body: some View {
        // The map bleeds under the floating tab bar; the panel stays inside the safe area.
        ZStack(alignment: .bottomLeading) {
            map
            // Above the map for its whole life: a leaving view in a ZStack can drop behind its sibling, so the
            // panel slid out hidden under the opaque map and read as a cut.
            selectedStackPanel
                .zIndex(1)
        }
        // The panel rises on this; under Reduce Motion it cuts in place.
        .animation(selectionAnimation, value: selectedStackID)
        .onChange(of: selectedStack != nil, initial: true) { _, isUp in isPanelUp = isUp }
        // A page pushed over the map makes it disappear with its selection kept, so the way back says so again.
        .onAppear { isPanelUp = selectedStack != nil }
        .onDisappear { isPanelUp = false }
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
                        EventMapPin(type: stack.events[0].type,
                                    isSelected: stack.id == selectedStackID,
                                    count: stack.events.count,
                                    selectionAnimation: selectionAnimation)
                            // MapKit selects a tapped pin only once a double-tap zoom is ruled out, half a second
                            // late; the pin's own tap selects at once, and the map's later write of the same id
                            // is a no-op.
                            .onTapGesture { selectedStackID = stack.id }
                    }
                    .tag(stack.id)
                }
            }
            // The same wait holds back MapKit's clearing of the selection; a tap clear of the pins clears it here,
            // as the finger lifts.
            .gesture(MapTapGesture { location in
                if isClearOfPins(location, in: proxy) { selectedStackID = nil }
            })
            .mapStyle(.standard(elevation: .flat, pointsOfInterest: .excludingAll))
            .mapControls { MapUserLocationButton() }
        }
        .ignoresSafeArea(edges: .bottom)
        .accessibilityIdentifier(AccessibilityIdentifiers.eventsMap)
    }

    /// A tap on a pin, around it or on its title is the pin's own or MapKit's to answer (`MapTap`).
    private func isClearOfPins(_ location: CGPoint, in proxy: MapProxy) -> Bool {
        let anchors = stacks.compactMap { proxy.convert($0.coordinate.clCoordinate, to: .local) }
        return MapTap.isClearOfPins(location, anchors: anchors)
    }

    /// The panel rises in; the one leaving fades where it stands, faster than the next rises, so two spots' words
    /// barely show through each other, and a tap on the map hides it at once.
    private var panelTransition: AnyTransition {
        guard motion.allowsMovement else { return .opacity }
        return .asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity),
                           removal: .opacity.animation(.easeOut(duration: DesignTokens.Duration.mapPanelLeave)))
    }

    /// Full width on a phone, a column on a wide map. Each spot's panel is a view of its own: another pin's takes
    /// its place as a whole, starting at rest on its first event.
    @ViewBuilder
    private var selectedStackPanel: some View {
        if let selectedStack {
            EventMapPanel(stack: selectedStack, listing: viewModel, host: host) { selectedStackID = nil }
                .frame(maxWidth: layoutMode.isRegular ? DesignTokens.Layout.mapPanelMaxWidth : .infinity)
                .padding(.horizontal, DesignTokens.Layout.mapPanelMargin)
                .padding(.bottom, DesignTokens.Spacing.sm)
                .id(selectedStack.id)
                .transition(panelTransition)
        }
    }
}

/// Glass pin carrying the event type glyph; grows and turns red when selected, and wears the count of the events
/// stacked on its spot once there are several.
struct EventMapPin: View {
    let type: EventType
    let isSelected: Bool
    var count: Int = 1
    /// How the pin moves between its two looks. The map draws a pin outside the animation of the screen around it,
    /// so a pin that should animate is handed the animation; `nil` cuts.
    var selectionAnimation: Animation?

    var body: some View {
        Image(systemName: type.symbolName)
            .font(.callout.weight(.semibold))
            .foregroundStyle(LilyTheme.selectionLabelColor(isSelected: isSelected))
            .frame(width: DesignTokens.Layout.mapPinSize, height: DesignTokens.Layout.mapPinSize)
            .lilyGlass(LilyTheme.selectionGlass(isSelected: isSelected), in: .circle)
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
