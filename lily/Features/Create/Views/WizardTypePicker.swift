import SwiftUI

/// The type steps' picker: a search field over the app's type picker (`TypeBubblePicker`), a honeycomb of bubbles as
/// on the interests page. Tapping picks and the page auto-advances; re-entering shows the current choice selected.
/// The search follows the type pickers' one rule (`EventTypeChipSubset.whole`): every match by
/// `String.matchesSearch` (case- and diacritic-insensitive in the app's locale, so it matches what the bubbles say
/// in the app's language, and finds "Any type" by its title too), then what is chosen and no match, so a choice is
/// never hidden; a query no name contains shows the picker's one line over the choice instead of a bare page.
struct WizardTypePicker: View {
    /// The leading "Any type" entry of a nullable choice (the group's); the per-type entries are always offered.
    var anyTitle: String?
    let isSelected: (EventType?) -> Bool
    let pick: (EventType?) -> Void
    @State private var query = ""

    var body: some View {
        let visible = EventTypeChipSubset.whole(matching: query, selected: chosen, anyTitle: anyTitle)
        TypeBubblePicker(anyTitle: visible.offersAny ? anyTitle : nil,
                         anyIdentifier: AccessibilityIdentifiers.createTypeAny,
                         types: visible.types,
                         isSelected: isSelected,
                         onSelect: pick,
                         identifier: { AccessibilityIdentifiers.createEventType($0.wireName) },
                         search: TypeSearch(query: $query,
                                            identifier: AccessibilityIdentifiers.createTypeSearch,
                                            matchesNothing: visible.matchesNothing))
    }

    /// The types the caller draws chosen: what the search keeps in sight.
    private var chosen: Set<EventType> {
        Set(EventType.known.filter { isSelected($0) })
    }
}

#if DEBUG
#Preview {
    ContentScreen {
        ScrollView {
            WizardTypePicker(isSelected: { $0 == .padel }, pick: { _ in })
                .padding()
        }
    }
}
#endif
