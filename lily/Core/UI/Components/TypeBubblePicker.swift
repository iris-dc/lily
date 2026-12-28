import SwiftUI

/// Where a type picker stands, which sets how big it draws its choices.
nonisolated enum TypePickerSize {
    /// A screen that is all choices (the interests page, a wizard's type step).
    case page
    /// A row of a form or a panel, among other fields.
    case form
}

/// The search over a picker's choices: the caller owns the query and narrows what it offers, and names the field
/// for its tests. A list offered folded carries its toggle here, so a fold never stands without the search.
struct TypeSearch {
    let query: Binding<String>
    let identifier: String
    var fold: TypeFold?
    /// The query answers to none of the choices, and the picker says so over whatever the caller keeps in sight
    /// (what is chosen). A picker left with nothing to offer says it unasked.
    var matchesNothing = false
}

/// The toggle that unfolds a list offered folded, or folds it back.
struct TypeFold {
    let title: String
    let symbol: String
    let identifier: String
    /// Off while a search already reaches the whole list: the toggle keeps its place and does nothing.
    var isEnabled = true
    let action: () -> Void
}

/// The app's one way to pick a type: every offered choice at once as a honeycomb of bubbles that light up when
/// chosen, optionally led by an "any" bubble (`nil` in the closures) and headed by a search. The caller owns the
/// choice, so the same picker serves a single choice (a draft's type), a nullable one (a group's) and a multiple one
/// (a filter's, the interests); `TypeSelection` says what each draws chosen. The bubbles grow with the text size; at
/// the accessibility sizes a name no longer fits a circle, so the same choices are drawn as wrapping chips under the
/// same identifiers.
struct TypeBubblePicker: View {
    var anyTitle: String?
    var anyIdentifier: String?
    /// The types to offer; every known type unless the caller narrows the list.
    var types: [EventType] = EventType.known
    let isSelected: (EventType?) -> Bool
    let onSelect: (EventType?) -> Void
    var identifier: ((EventType) -> String)?
    var size: TypePickerSize = .page
    var search: TypeSearch?

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.layoutMode) private var layoutMode
    /// The bubbles grow with the text; the columns that fit decide the real diameter.
    @ScaledMetric(relativeTo: .caption2) private var pageDiameter = DesignTokens.Layout.typeBubbleDiameter
    @ScaledMetric(relativeTo: .caption2) private var formDiameter = DesignTokens.Layout.typeBubbleFormDiameter

    var body: some View {
        VStack(alignment: .leading, spacing: size.searchSpacing) {
            if let search {
                searchLine(search)
            }
            if saysNothingMatches {
                Text(AppBranding.Create.typeSearchNoMatch)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if anyTitle != nil || !types.isEmpty {
                choices
            }
        }
    }

    private var saysNothingMatches: Bool {
        guard let search else { return false }
        return search.matchesNothing || (anyTitle == nil && types.isEmpty)
    }

    private var drawsChips: Bool { typeSize.isAccessibilitySize }

    private var bubbleDiameter: CGFloat {
        switch size {
        case .page: pageDiameter
        case .form: formDiameter
        }
    }

    /// The search and, beside it, the fold: the toggle keeps its place whether the list is folded or not, so the way
    /// back is where the way in was, however long the list under it, and while a query is typed, so the field
    /// never changes width under the caret. Among chips the toggle ends their flow instead.
    private func searchLine(_ search: TypeSearch) -> some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            TypeSearchField(query: search.query, identifier: search.identifier)
            if let fold = search.fold, !drawsChips {
                TypeFoldToggle(title: fold.title, symbol: fold.symbol, action: fold.action)
                    .accessibilityIdentifier(fold.identifier)
                    .disabled(!fold.isEnabled)
                    .layoutPriority(1)
            }
        }
    }

    /// At the end of a flow of chips a toggle that does nothing has no place to keep.
    private var chipFold: TypeFold? {
        search?.fold.flatMap { $0.isEnabled ? $0 : nil }
    }

    @ViewBuilder private var choices: some View {
        if drawsChips {
            EventTypeChips(anyTitle: anyTitle,
                           anyIdentifier: anyIdentifier,
                           types: types,
                           isSelected: isSelected,
                           onSelect: onSelect,
                           identifier: identifier,
                           chipSize: size.chipSize,
                           spacing: size.chipSpacing,
                           fold: chipFold)
        } else {
            bubbles
        }
    }

    private var bubbles: some View {
        HoneycombLayout(targetDiameter: bubbleDiameter,
                        minimumColumns: DesignTokens.Layout.typeBubbleMinimumColumns,
                        maximumColumns: size.maximumColumns(in: layoutMode),
                        shortRow: size.shortRow) {
            if let anyTitle {
                TypeBubble(title: anyTitle, systemImage: DesignTokens.Symbols.anyType, isSelected: isSelected(nil)) {
                    onSelect(nil)
                }
                .accessibilityIdentifier(anyIdentifier ?? "")
            }
            ForEach(types, id: \.self) { type in
                TypeBubble(type: type, isSelected: isSelected(type)) { onSelect(type) }
                    .accessibilityIdentifier(identifier?(type) ?? "")
            }
        }
    }
}

nonisolated extension TypePickerSize {
    /// A form's list may unfold, and no bubble may move when it does; a page's is drawn whole.
    var shortRow: HoneycombArrangement.ShortRow {
        switch self {
        case .page: .centred
        case .form: .leading
        }
    }

    /// A form's bubbles stand four across on a phone wherever the form is, in a card's row or straight on a
    /// page of fields, which is wide enough for a fifth that no name would fit. A regular width holds what fits.
    func maximumColumns(in layoutMode: LayoutMode) -> Int? {
        switch self {
        case .page: nil
        case .form: layoutMode.isRegular ? nil : DesignTokens.Layout.typeBubbleFormColumns
        }
    }
}

private extension TypePickerSize {
    var searchSpacing: CGFloat {
        switch self {
        case .page: DesignTokens.Spacing.lg
        case .form: DesignTokens.Spacing.sm
        }
    }

    /// A screen that is all chips takes them a size up; in a form they stay caption-sized.
    var chipSize: ChoiceChip.Size {
        switch self {
        case .page: .large
        case .form: .regular
        }
    }

    var chipSpacing: CGFloat {
        switch self {
        case .page: DesignTokens.Spacing.sm
        case .form: DesignTokens.Spacing.md
        }
    }
}

#if DEBUG
#Preview {
    @Previewable @State var query = ""
    @Previewable @State var chosen: Set<EventType> = [.padel]
    ContentScreen {
        ScrollView {
            TypeBubblePicker(anyTitle: "Any type",
                             isSelected: TypeSelection.many(chosen).isSelected,
                             onSelect: { type in chosen = type.map { chosen.symmetricDifference([$0]) } ?? [] },
                             size: .form,
                             search: TypeSearch(query: $query, identifier: ""))
                .padding()
        }
    }
}
#endif
