import MapKit
import SwiftUI

/// Where the event is, on the detail: the spot pinned at neighbourhood scale, framed like a card. The map itself is
/// not interactive; tapping it hands the spot to Apple Maps, named after the place, for directions and a look around.
struct EventLocationMap: View {
    let event: SportEvent

    var body: some View {
        Button(action: event.location.openInMaps) {
            Map(initialPosition: .region(region), interactionModes: []) {
                Annotation(event.locationName, coordinate: event.location.coordinate.clCoordinate, anchor: .bottom) {
                    EventMapPin(symbolName: event.type.symbolName, isSelected: true)
                }
            }
            .mapStyle(.standard(elevation: .flat, pointsOfInterest: .excludingAll))
            // initialPosition is read once per identity: an edit that moves the spot must rebuild the camera.
            .id(event.location.coordinate)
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
        .accessibilityIdentifier(AccessibilityIdentifiers.eventDetailMap)
        .accessibilityLabel(Text(AppBranding.Events.openInMaps))
    }

    private var region: MKCoordinateRegion {
        let span = AppConfig.Location.pickerRegionMeters
        return MKCoordinateRegion(center: event.location.coordinate.clCoordinate,
                                  latitudinalMeters: span,
                                  longitudinalMeters: span)
    }
}

#Preview {
    ContentScreen {
        EventLocationMap(event: MockEventFixtures.make(now: .now, count: 1)[0]).padding()
    }
}
