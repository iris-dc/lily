import SwiftUI

/// The place step every creation flow shares: the place name field in the glass capsule with the geocoder's
/// suggestions in one glass card directly under it, the optional detail line (apartment, floor, entrance) that joins
/// the stored name, then the pick-on-map row pushing the map picker on the wizard's own stack as the flow's map
/// path element (the typed path disables a link carrying any other value; the shell's `navigationDestination`
/// renders the picker). The scaffold's caption states the rule (a place is a tapped suggestion or a spot set on
/// the map, typed text alone counts for nothing) and the hint line under the fields carries the step's first live
/// issue. A flow hands over its step, its map step, its draft and its identifiers; what a place must be is the
/// draft's own rule.
struct WizardPlacePage<Draft: PlacePickingDraft>: View {
    /// The accessibility identifiers of the page's three controls, each flow's own.
    struct Identifiers {
        let name: String
        let detail: String
        let pickOnMap: String
    }

    let wizard: any CreationWizardControlling
    let step: CreationStep
    /// The flow's map path element (`CreationStep.eventMap`, `.groupMap`, `.tournamentMap`).
    let mapStep: CreationStep
    @Binding var draft: Draft
    let identifiers: Identifiers
    /// Whether the name may be left out and says so under its field. `nil` for a flow that always asks for the
    /// place: its field then stands alone, with no room kept for the mark.
    var marksNameOptional: Bool?
    /// Places answering to what is typed into the name field.
    let search: (String) async -> [PlaceSuggestion]
    let onCancel: () -> Void
    /// The geocoder's places for the typed name, filled by `PlaceNameField`'s debounced machinery.
    @State private var suggestions: [PlaceSuggestion] = []
    @FocusState private var focusedField: Field?

    enum Field: Hashable { case name }

    var body: some View {
        // Only the focused field is a scroll target, like every field page: suggestions must not pull the page down —
        // the typed name and its card stay at the top, and the map row scrolls clear of the bottom bar by hand
        // (the step content's `wizardBarClearance` keeps the room).
        WizardStepScaffold(wizard: wizard,
                           step: step,
                           scrollTarget: focusedField.map { AnyHashable($0) },
                           onCancel: onCancel) {
            nameField
            if !suggestions.isEmpty { suggestionCard }
            detailField
            mapRow
            WizardIssueHint(message: wizard.blockingMessage(on: step))
        }
        // Focus drops the moment the stack moves (a write from a view already leaving the hierarchy is ignored),
        // so a pop-return never re-presents the keyboard over the bottom bar.
        .onChange(of: wizard.path) { focusedField = nil }
    }

    @ViewBuilder private var nameField: some View {
        if let marksNameOptional {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                nameInput
                if marksNameOptional {
                    OptionalMarker()
                }
            }
        } else {
            nameInput
        }
    }

    private var nameInput: some View {
        PlaceNameField(name: $draft.locationName,
                       identifier: identifiers.name,
                       focus: $focusedField,
                       equals: .name,
                       suggestions: $suggestions,
                       query: { draft.placeSuggestionQuery },
                       search: search)
            .lilyField()
            .id(Field.name)
    }

    /// Picking a place fills the name and the spot at once and clears the rows; the shared rows keep their
    /// per-position identifiers.
    private var suggestionCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                PlaceSuggestionRows(suggestions: suggestions) { suggestion in
                    draft.apply(suggestion)
                    suggestions = []
                }
            }
        }
    }

    /// The optional detail line the stored name carries after the address (apartment, floor, entrance).
    private var detailField: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            PlaceDetailField(detail: $draft.locationDetail, identifier: identifiers.detail)
                .lilyField()
            OptionalMarker()
        }
    }

    private var mapRow: some View {
        WizardPlaceMapRow(mapStep: mapStep,
                          identifier: identifiers.pickOnMap,
                          placeChosen: draft.placeChosen,
                          hasSpot: draft.coordinate != nil)
    }
}
