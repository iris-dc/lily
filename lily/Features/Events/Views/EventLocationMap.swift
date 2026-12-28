import MapKit
import SwiftUI

/// Where something is, on its detail (an event's spot, the place a coach works at): pinned at neighbourhood scale
/// under the sport's mark, framed like a card. The map itself is not interactive; tapping it hands the spot to
/// Apple Maps, named after the place, for directions and a look around.
struct EventLocationMap: View {
    let location: EventLocation
    /// The glyph on the pin: the sport's.
    let symbolName: String
    var identifier = AccessibilityIdentifiers.eventDetailMap

    var body: some View {
        Button(action: location.openInMaps) {
            Map(initialPosition: .region(region), interactionModes: []) {
                Annotation(location.name, coordinate: location.coordinate.clCoordinate, anchor: .bottom) {
                    EventMapPin(symbolName: symbolName, isSelected: true)
                }
            }
            .mapStyle(.standard(elevation: .flat, pointsOfInterest: .excludingAll))
            // initialPosition is read once per identity: an edit that moves the spot must rebuild the camera.
            .id(location.coordinate)
            .frame(height: DesignTokens.Layout.detailMapHeight)
            .overlay(alignment: .bottomTrailing) {
                Label(AppBranding.Events.openInMaps, systemImage: DesignTokens.Symbols.distance)
                    .lilyChip()
                    .padding(DesignTokens.Spacing.sm)
            }
            .clipShape(.rect(cornerRadius: DesignTokens.Radius.md))
        }
        .buttonStyle(.plain)
        .lilyHoverable()
        .accessibilityIdentifier(identifier)
        .accessibilityLabel(Text(AppBranding.Events.openInMaps))
    }

    private var region: MKCoordinateRegion {
        let span = AppConfig.Location.pickerRegionMeters
        return MKCoordinateRegion(center: location.coordinate.clCoordinate,
                                  latitudinalMeters: span,
                                  longitudinalMeters: span)
    }
}

#if DEBUG
#Preview {
    ContentScreen {
        let event = MockEventFixtures.make(now: .now, count: 1)[0]
        EventLocationMap(location: event.location, symbolName: event.type.symbolName).padding()
    }
}
#endif
