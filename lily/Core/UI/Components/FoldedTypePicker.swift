import SwiftUI

/// A type choice among other fields, folded: the app's type picker at a form's size over the head of the offered
/// list plus what is chosen, so a choice is never hidden, until "See all" beside the search appends the rest and
/// "Show less" folds it back. While the search is non-empty every match shows and what is chosen stays after
/// them, with the picker's one line when nothing matches, and the toggle keeps its place, off. The caller owns the choice (`TypeSelection` says
/// what draws chosen), so one picker folds a single choice, one that may be left open and a multiple one. One
/// `Form` row whose identity folds with it (see `typeFold`), the caption included, so the section can never split
/// and nothing slides.
struct FoldedTypePicker: View {
    /// What the tests find the picker's parts by.
    struct Identifiers {
        var any: String?
        let type: (EventType) -> String
        let search: String
        let fold: String
    }

    var caption: String?
    /// The title of the "any" entry (`nil` to `onSelect`), where the choice may be left open.
    var anyTitle: String?
    /// The types to choose among, in the order the head is cut from.
    var offered: [EventType] = EventType.known
    let selection: TypeSelection
    let onSelect: (EventType?) -> Void
    let identifiers: Identifiers
    @State private var query = ""
    @State private var expanded = false
    /// The choice the head was built from when the list unfolded, so a pick in the rest moves no bubble until a
    /// fold; a search reads the choice as it stands.
    @State private var pinned: Set<EventType>?

    var body: some View {
        let selected = EventTypeChipSubset.selected(matching: query, chosen: selection.types, pinned: pinned)
        let visible = EventTypeChipSubset.visible(matching: query,
                                                  expanded: expanded,
                                                  selected: selected,
                                                  among: offered,
                                                  anyTitle: anyTitle)
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            if let caption {
                Text(caption)
                    .font(LilyTheme.Fonts.caption)
                    .foregroundStyle(.secondary)
            }
            TypeBubblePicker(anyTitle: visible.offersAny ? anyTitle : nil,
                             anyIdentifier: identifiers.any,
                             types: visible.types + visible.rest,
                             isSelected: selection.isSelected,
                             onSelect: onSelect,
                             identifier: identifiers.type,
                             size: .form,
                             search: TypeSearch(query: $query,
                                                identifier: identifiers.search,
                                                fold: fold(over: visible),
                                                matchesNothing: visible.matchesNothing))
        }
        .typeFold(expanded)
    }

    /// "See all" while folded, "Show less" once unfolded; off while a search already shows every match.
    private func fold(over visible: EventTypeChipSubset.Visible) -> TypeFold {
        TypeFold(title: expanded ? AppBranding.Groups.showLess : AppBranding.Groups.seeAll,
                 symbol: expanded ? DesignTokens.Symbols.chevronUp : DesignTokens.Symbols.chevronDown,
                 identifier: identifiers.fold,
                 isEnabled: visible.showsExpander || visible.showsCollapser,
                 action: toggleFold)
    }

    private func toggleFold() {
        withoutAnimation {
            expanded.toggle()
            pinned = expanded ? selection.types : nil
        }
    }
}

private extension View {
    /// The fold, as one `Form` row whose identity changes with it: the `Form` then replaces the cell at its new height
    /// in the same non-animated update, instead of self-size-animating the old cell, which slid the choices on the
    /// device whatever the transaction said. One cell also means one continuous card: the list can never show a seam.
    func typeFold(_ expanded: Bool) -> some View {
        id(expanded)
    }
}

#if DEBUG
#Preview {
    @Previewable @State var sports: Set<EventType> = [.padel]
    ContentScreen {
        Form {
            Section {
                FoldedTypePicker(caption: "Sports",
                                 anyTitle: "Any sport",
                                 selection: .many(sports),
                                 onSelect: { type in sports = type.map { sports.symmetricDifference([$0]) } ?? [] },
                                 identifiers: .init(type: { _ in "" }, search: "", fold: ""))
            }
        }
        .scrollContentBackground(.hidden)
    }
}
#endif
