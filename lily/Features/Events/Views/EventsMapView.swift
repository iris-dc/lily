import MapKit
import SwiftUI

/// Map of the loaded events, and the tournaments taking entries, around the user's position. It opens on the user
/// at the filter's radius whatever the pins show, so an empty search still shows where the user is. What stands on
/// one spot stacks into one pin with a count (`EventMapStack`); selecting a pin pulls up its panel
/// (`EventMapPanel`).
struct EventsMapView: View {
    let viewModel: EventListViewModel
    /// Whether the panel is up, for a screen that floats something where it stands.
    @Binding var isPanelUp: Bool
    let host: EventsMapHost
    @State private var position: MapCameraPosition
    /// Set once the camera has been put on the user, at init or when the position arrived, so later drift never moves it.
    @State private var hasCenteredOnUser: Bool
    @State private var selectedStackID: EventMapStack.ID?
    @State private var echo = MapSelectionEcho()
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

    /// The games the filter leaves, then the tournaments: the filter is the games' own.
    private var stacks: [EventMapStack] {
        let tournaments = host.tournaments?.visibleTournaments ?? []
        return EventMapStack.stacks(of: viewModel.visibleEvents.map(MapEntry.event) + tournaments.map(MapEntry.tournament))
    }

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
            Map(position: $position, selection: mapKitSelection) {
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
            // map answers every tap itself, as the finger lifts.
            .gesture(MapTapGesture { location in answerTap(at: location, in: proxy) })
            .mapStyle(.standard(elevation: .flat, pointsOfInterest: .excludingAll))
            .mapControls { MapUserLocationButton() }
        }
        .ignoresSafeArea(edges: .bottom)
        .accessibilityIdentifier(AccessibilityIdentifiers.eventsMap)
    }

    /// What MapKit reads and reports. The map answers every tap itself and drops a selection whose pin is gone, so
    /// MapKit is heard only when it selects a pin unasked (one activated through VoiceOver). Its answer to a tap the
    /// map already answered is dropped, since for crowded pins it may name another pin than the one the tap was
    /// nearest to; so is every deselection, which it also reports when it is brought back in line with the map's
    /// own pick, and which would take the panel down.
    private var mapKitSelection: Binding<EventMapStack.ID?> {
        Binding {
            selectedStackID
        } set: { reported in
            guard let reported, !echo.isEcho(at: .now) else { return }
            selectedStackID = reported
        }
    }

    /// Selects the pin the tap is for, or clears the selection on bare map (`MapTap`). A map that cannot yet say
    /// where its pins stand leaves the tap to MapKit.
    private func answerTap(at location: CGPoint, in proxy: MapProxy) {
        let stacks = stacks
        let pins = stacks.compactMap { stack in
            proxy.convert(stack.coordinate.clCoordinate, to: .local).map {
                MapTap.Pin(id: stack.id, anchor: $0, titleLength: stack.title.count)
            }
        }
        guard !pins.isEmpty || stacks.isEmpty else { return }
        selectedStackID = MapTap.pin(at: location, pins: pins)
        echo.tapAnswered(at: .now)
    }

    /// The panel rises in; the one leaving fades where it stands, faster than the next rises, so two spots' words
    /// barely show through each other, and a tap on the map hides it at once.
    private var panelTransition: AnyTransition {
        guard motion.allowsMovement else { return .opacity }
        return .asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity),
                           removal: .opacity.animation(.easeOut(duration: DesignTokens.Duration.mapPanelLeave)))
    }

    /// Full width on a phone, a column on a wide map. Each spot's panel is a view of its own: another pin's takes
    /// its place as a whole, starting at rest on its first entry.
    @ViewBuilder
    private var selectedStackPanel: some View {
        if let selectedStack {
            EventMapPanel(stack: selectedStack, events: viewModel, host: host) { selectedStackID = nil }
                .frame(maxWidth: layoutMode.isRegular ? DesignTokens.Layout.mapPanelMaxWidth : .infinity)
                .padding(.horizontal, DesignTokens.Layout.mapPanelMargin)
                .padding(.bottom, DesignTokens.Spacing.sm)
                .id(selectedStack.id)
                .transition(panelTransition)
        }
    }
}

/// Glass pin carrying its member's glyph (the sport of a game, the trophy of a tournament); grows and turns red when
/// selected, and wears the count of what is stacked on its spot once there are several.
struct EventMapPin: View {
    let symbolName: String
    let isSelected: Bool
    var count: Int = 1
    /// How the pin moves between its two looks. The map draws a pin outside the animation of the screen around it,
    /// so a pin that should animate is handed the animation; `nil` cuts.
    var selectionAnimation: Animation?

    var body: some View {
        Image(systemName: symbolName)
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
