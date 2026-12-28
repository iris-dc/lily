import SwiftUI

/// One `ChoiceChip` per offered event type in a flow, optionally led by an "any" chip (`nil` in the closures) and
/// ended by the fold toggle of a list offered folded: how `TypeBubblePicker` draws its choices at the accessibility
/// text sizes, where a name no longer fits a bubble. The caller owns the selection, so the same chips serve a
/// single choice, a multiple one and a nullable one. The lines keep a gap: at these sizes a chip is as tall as its
/// hit area, which no longer keeps them apart.
struct EventTypeChips: View {
    var anyTitle: String?
    var anyIdentifier: String?
    let types: [EventType]
    let isSelected: (EventType?) -> Bool
    let onSelect: (EventType?) -> Void
    var identifier: ((EventType) -> String)?
    let chipSize: ChoiceChip.Size
    let spacing: CGFloat
    /// The trailing fold toggle ("See all" or "Show less"), shown while set; it changes the offer instead of
    /// choosing, so it is drawn as a quiet text control with an accent chevron, never as another chip.
    var fold: TypeFold?

    var body: some View {
        FlowLayout(spacing: spacing, rowSpacing: DesignTokens.Spacing.sm) {
            if let anyTitle {
                ChoiceChip(title: anyTitle,
                           systemImage: DesignTokens.Symbols.anyType,
                           isSelected: isSelected(nil),
                           size: chipSize) { onSelect(nil) }
                    .accessibilityIdentifier(anyIdentifier ?? "")
            }
            ForEach(types, id: \.self) { type in
                ChoiceChip(title: type.displayName,
                           systemImage: type.symbolName,
                           isSelected: isSelected(type),
                           size: chipSize) { onSelect(type) }
                    .accessibilityIdentifier(identifier?(type) ?? "")
            }
            if let fold {
                TypeFoldToggle(title: fold.title, symbol: fold.symbol, action: fold.action)
                    .accessibilityIdentifier(fold.identifier)
            }
        }
    }
}

/// The fold toggle of a type list, beside its search or at the end of its chip flow: secondary text beside an accent
/// chevron (the accent goes on the mark, never the text), with a chip-sized hit area but no capsule, so it reads as
/// the control over the list rather than one more type. Disabled it keeps its place and goes quiet, mark and all.
struct TypeFoldToggle: View {
    let title: String
    let symbol: String
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            HStack(spacing: DesignTokens.Spacing.xs) {
                Text(title)
                    .foregroundStyle(isEnabled ? .secondary : .tertiary)
                Image(systemName: symbol)
                    .font(.caption2)
                    .foregroundStyle(isEnabled ? AnyShapeStyle(Color.lilyAccent) : AnyShapeStyle(.tertiary))
            }
            .font(LilyTheme.Fonts.caption)
            .padding(.horizontal, DesignTokens.Spacing.xs)
            .tappableLabel()
        }
        .buttonStyle(.plain)
        .lilyHoverable()
    }
}

#if DEBUG
#Preview {
    ContentScreen {
        EventTypeChips(anyTitle: "Any type",
                       types: Array(EventType.known.prefix(3)),
                       isSelected: { $0 == .padel },
                       onSelect: { _ in },
                       chipSize: .regular,
                       spacing: DesignTokens.Spacing.md,
                       fold: TypeFold(title: "See all", symbol: DesignTokens.Symbols.chevronDown, identifier: "") {})
            .padding()
    }
}
#endif
