import SwiftUI

/// Which types the type pickers offer, folded among other fields or whole on a page; a pure rule so tests pin it
/// as one.
nonisolated enum EventTypeChipSubset {
    struct Visible: Equatable {
        /// The head of the list plus every selected offered type; while searching, every match, then what is
        /// selected and no match.
        let types: [EventType]
        /// The rest of the list once expanded, appended after `types` in the same order so no bubble relocates; empty
        /// otherwise.
        let rest: [EventType]
        /// "See all" while collapsed.
        let showsExpander: Bool
        /// "Show less" once expanded; a search needs neither control, so the toggle stands off meanwhile.
        let showsCollapser: Bool
        /// A search is typed and nothing answers it, neither an offered type nor the "any" entry by its title:
        /// what `types` holds is the selection alone.
        var matchesNothing = false

        /// The "any" entry leads whatever a picker offers; where a query matches nothing the picker says so
        /// instead.
        var offersAny: Bool { !matchesNothing }
    }

    /// A non-empty query shows every match and no control (a search already reaches the whole list). Otherwise the
    /// head is the first `collapsedTypeChipCount` of `offered`; collapsed, "See all" unfolds it; expanded, the head
    /// stays exactly as it was and every other offered type follows as the rest, with "Show less" to fold it back.
    /// Either way every selected type of `offered` that is not among them follows, in its order, so a choice is
    /// never hidden, by a fold or by a search. A selection that is not offered (an unknown type) stays unoffered,
    /// like everywhere a type is listed. `anyTitle` is what the picker's "any" entry says, where it has one: a
    /// query finds the entry by it too.
    static func visible(matching query: String,
                        expanded: Bool,
                        selected: Set<EventType>,
                        among offered: [EventType] = EventType.known,
                        anyTitle: String? = nil) -> Visible {
        guard query.trimmed.isEmpty else {
            let matches = offered.filter { $0.displayName.matchesSearch(query) }
            let findsAny = anyTitle?.matchesSearch(query) ?? false
            return Visible(types: matches + chosen(selected, among: offered, beyond: matches),
                           rest: [],
                           showsExpander: false,
                           showsCollapser: false,
                           matchesNothing: matches.isEmpty && !findsAny)
        }
        let head = Array(offered.prefix(DesignTokens.Layout.collapsedTypeChipCount))
        let types = head + chosen(selected, among: offered, beyond: head)
        guard expanded else { return Visible(types: types, rest: [], showsExpander: true, showsCollapser: false) }
        return Visible(types: types,
                       rest: offered.filter { !types.contains($0) },
                       showsExpander: false,
                       showsCollapser: true)
    }

    /// What `visible` reads as selected in a list that may stand unfolded. With no query the head stays the one
    /// the list unfolded on (`pinned`), so a pick in the rest moves no bubble until a fold; a query is answered
    /// with the choice as it stands, so what was picked since stays in sight and what was dropped for it does not.
    static func selected(matching query: String, chosen: Set<EventType>, pinned: Set<EventType>?) -> Set<EventType> {
        query.trimmed.isEmpty ? pinned ?? chosen : chosen
    }

    /// A list drawn whole, as a page of choices draws it: the offer in its own order, and under a query what a
    /// folded list shows, so a search follows one rule wherever it is typed.
    static func whole(matching query: String,
                      selected: Set<EventType>,
                      among offered: [EventType] = EventType.known,
                      anyTitle: String? = nil) -> Visible {
        guard query.trimmed.isEmpty else {
            return visible(matching: query, expanded: true, selected: selected, among: offered, anyTitle: anyTitle)
        }
        return Visible(types: offered, rest: [], showsExpander: false, showsCollapser: false)
    }

    /// The selected types of `offered` that `shown` does not hold, in the offer's order.
    private static func chosen(_ selected: Set<EventType>, among offered: [EventType], beyond shown: [EventType]) -> [EventType] {
        offered.filter { selected.contains($0) && !shown.contains($0) }
    }
}

/// The edit form's compact type choice, captioned: exactly one type in the folded picker.
struct EventTypeCompactPicker: View {
    let caption: String
    let selected: EventType
    let onSelect: (EventType) -> Void

    var body: some View {
        FoldedTypePicker(caption: caption,
                         selection: .one(selected),
                         onSelect: { type in if let type { onSelect(type) } },
                         identifiers: .init(type: AccessibilityIdentifiers.draftType(_:),
                                            search: AccessibilityIdentifiers.draftTypeSearch,
                                            fold: AccessibilityIdentifiers.draftTypeExpand))
    }
}

#if DEBUG
#Preview {
    ContentScreen {
        Form {
            Section {
                EventTypeCompactPicker(caption: "Event type", selected: .padel) { _ in }
            }
        }
        .scrollContentBackground(.hidden)
    }
}
#endif

/// The filter's compact type choice: the same folded picker, but multi-select, with the leading "any" bubble
/// clearing the selection.
struct EventTypeMultiCompactPicker: View {
    let anyTitle: String
    let anyIdentifier: String
    let selected: Set<EventType>
    let onSelectAny: () -> Void
    let onToggle: (EventType) -> Void

    var body: some View {
        FoldedTypePicker(anyTitle: anyTitle,
                         selection: .many(selected),
                         onSelect: { type in if let type { onToggle(type) } else { onSelectAny() } },
                         identifiers: .init(any: anyIdentifier,
                                            type: AccessibilityIdentifiers.filterType(_:),
                                            search: AccessibilityIdentifiers.filterTypeSearch,
                                            fold: AccessibilityIdentifiers.filterTypeExpand))
    }
}
