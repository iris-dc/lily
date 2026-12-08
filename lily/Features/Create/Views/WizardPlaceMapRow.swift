import SwiftUI

/// The place pages' pick-on-map row, shared by every wizard that asks for a spot: a glass navigation row pushing
/// the map picker on the wizard's stack as the flow's map path element. Until the place really is chosen the label
/// reads as the explicit alternative ("Or set the spot on the map") and the value stays "Not set": a proposed spot
/// never counts as a choice.
struct WizardPlaceMapRow<MapStep: Hashable>: View {
    /// The flow's map path element (`CreationStep.eventMap`, `.groupMap`, `.tournamentMap`, the coach flow's own).
    let mapStep: MapStep
    let identifier: String
    let placeChosen: Bool
    let hasSpot: Bool

    var body: some View {
        GlassNavigationRow(value: mapStep, identifier: identifier) {
            PlaceMapRowLabel(placeChosen: placeChosen, hasSpot: hasSpot)
        }
    }
}

/// What a pick-on-map row says, wherever it stands: the way to the map, and whether a spot is set.
struct PlaceMapRowLabel: View {
    let placeChosen: Bool
    let hasSpot: Bool

    private typealias Copy = AppBranding.Events.Create

    var body: some View {
        LabeledContent(placeChosen ? Copy.pickOnMap : Copy.orPickOnMap) {
            Text(placeChosen && hasSpot ? Copy.spotSet : Copy.spotNotSet)
        }
    }
}
