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

/// A pick-on-map row's words (`PlaceMapRowText`), drawn: the value beside the title, or, on a row that names its
/// spot (a coach's area), under it and with room to wrap, since a name can be long.
struct PlaceMapRowLabel: View {
    let placeChosen: Bool
    let hasSpot: Bool
    /// Whether the row names its spot: the value then stands under the title instead of beside it.
    var namesSpot = false
    /// What the chosen spot is called, on a row that names it; `nil` while that is not known.
    var spotName: String?
    /// Whether the chosen spot was set on the map, on a row that names it.
    var isSetOnMap = false

    private var words: PlaceMapRowText {
        PlaceMapRowText(placeChosen: placeChosen,
                        hasSpot: hasSpot,
                        namesSpot: namesSpot,
                        spotName: spotName,
                        isSetOnMap: isSetOnMap)
    }

    var body: some View {
        if namesSpot {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                Text(words.title)
                if let value = words.value {
                    Text(value)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .multilineTextAlignment(.leading)
            .accessibilityElement(children: .combine)
        } else {
            LabeledContent(words.title) {
                // A row that names no spot always has a value: the fallback keeps the content one plain text.
                Text(words.value ?? AppBranding.Events.Create.spotSet)
            }
        }
    }
}
