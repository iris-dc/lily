import MapKit
import SwiftUI

/// Map of the loaded events around the user's position. It opens on the user at the filter's radius whatever the pins
/// show, so an empty search still shows where the user is. Events on one spot stack into one pin with a count
/// (`EventMapStack`); selecting a pin shows a card per event, each opening its detail.
struct EventsMapView: View {
    let viewModel: EventListViewModel
    /// Room kept free to the right of the selected card, for a screen that floats a button over the map's bottom
    /// corner: the card sits beside the "+", never above it.
    let trailingInset: CGFloat
    @State private var position: MapCameraPosition
    /// Set once the camera has been put on the user, at init or when the position arrived, so later drift never moves it.
    @State private var hasCenteredOnUser: Bool
    @State private var selectedStackID: EventMapStack.ID?
    @Environment(\.motion) private var motion

    init(viewModel: EventListViewModel, trailingInset: CGFloat = 0) {
        self.viewModel = viewModel
        self.trailingInset = trailingInset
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
        // The map bleeds under the floating tab bar; the card stays inside the safe area, beside the floating "+".
        ZStack(alignment: .bottomLeading) {
            map
            // Above the map for its whole life: a leaving view in a ZStack can drop behind its sibling, so the
            // cards slid out hidden under the opaque map and read as a cut.
            selectedStackCards
                .zIndex(1)
        }
        // The cards rise on this; under Reduce Motion they cut in place.
        .animation(selectionAnimation, value: selectedStackID)
        // A pin the filter hides, or a stack a reload regrouped, must drop its selection too, or its card would pop out
        // unanimated and pop back already selected when the type returns.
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

    /// The cards rise in; the ones leaving fade where they stand, faster than the next rise, so two spots' words
    /// barely show through each other, and a tap on the map hides them at once.
    private var cardTransition: AnyTransition {
        guard motion.allowsMovement else { return .opacity }
        return .asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity),
                           removal: .opacity.animation(.easeOut(duration: DesignTokens.Duration.mapCardLeave)))
    }

    /// One card per event on the selected spot, each its own link, so both games at a venue can be opened.
    @ViewBuilder
    private var selectedStackCards: some View {
        if let selectedStack {
            EventMapCardList(stack: selectedStack, distanceText: viewModel.distanceText(for:))
                .padding(DesignTokens.Spacing.lg)
                .padding(.trailing, trailingInset)
                // Each spot's cards are their own view: another pin's take the place of these as a whole, instead
                // of one card's words dissolving into the other's as it changes height.
                .id(selectedStack.id)
                .transition(cardTransition)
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
