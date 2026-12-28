import SwiftUI

/// One choice a settings card offers: what it stands for and how the dropdown names it.
struct SettingsChoice<Value: Hashable>: Identifiable {
    let value: Value
    let title: String

    var id: Value { value }
}

/// A setting on Profile as one card that opens its choices as a popover from a tap anywhere on it: the setting's name,
/// its current value and the chevrons, then the choices as rows with a mark on the current one, which a pick or a tap
/// outside closes. A popover, not a `Menu`: iOS morphs a menu's label into the menu and back, which empties the card's
/// slot while it is up. It opens to the side of the card that has room for it, upward where both have (the floating
/// tab bar is not there), and shows whole rows (`dropdownRows` at most) before it scrolls (`ChoiceListPlacement`).
struct SettingsChoiceRow<Value: Hashable>: View {
    let title: String
    let systemImage: String
    /// The current choice as the card shows it (the currency's code alone: its full title wrapped the card).
    let value: String
    let identifier: String
    let choices: [SettingsChoice<Value>]
    @Binding var selection: Value
    @State private var isPresented = false
    /// Where the card stands in the window: the list takes its width up to `dropdownMaxWidth`, so the two line up,
    /// and opens to the side that has room for it.
    @State private var card: CGRect?
    /// A row's height grows with the type, and the list's cap with it, so it still ends on a row's edge.
    @ScaledMetric(relativeTo: .body) private var rowHeight = DesignTokens.Layout.controlHeight
    @Environment(\.windowHeight) private var windowHeight
    @Environment(\.windowBottomInset) private var windowBottomInset

    var body: some View {
        // Worked out here and handed in: the popover builds its content outside the body, where the state reads
        // as the body's last run left it.
        let placement = ChoiceListPlacement.resolve(choices: choices.count,
                                                    rowHeight: rowHeight,
                                                    card: card,
                                                    windowHeight: windowHeight,
                                                    footInset: windowBottomInset)
        let width = min(card?.width ?? DesignTokens.Layout.dropdownMaxWidth, DesignTokens.Layout.dropdownMaxWidth)
        Button {
            isPresented = true
        } label: {
            GlassCard {
                HStack(spacing: DesignTokens.Spacing.md) {
                    Label(title, systemImage: systemImage)
                    Spacer()
                    HStack(spacing: DesignTokens.Spacing.xs) {
                        Text(verbatim: value)
                            .lineLimit(1)
                            .minimumScaleFactor(DesignTokens.Layout.menuLabelMinimumScale)
                        Image(systemName: DesignTokens.Symbols.menuChevron)
                            .imageScale(.small)
                            .fontWeight(.medium)
                            .foregroundStyle(Color.lilyAccent)
                    }
                }
                .foregroundStyle(.primary)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
        .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }, action: { card = $0 })
        .popover(isPresented: $isPresented, arrowEdge: placement.opensUpward ? .bottom : .top) {
            ScrollView {
                list.padding(.horizontal, DesignTokens.Spacing.lg)
            }
            .frame(width: width)
            .frame(maxHeight: CGFloat(placement.rows) * rowHeight)
            .presentationBackground(.clear)
            .presentationCompactAdaptation(.popover)
        }
    }

    private var list: some View {
        VStack(spacing: 0) {
            ForEach(choices) { choice in
                Button {
                    isPresented = false
                    selection = choice.value
                } label: {
                    HStack {
                        Text(verbatim: choice.title)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        if choice.value == selection {
                            Image(systemName: DesignTokens.Symbols.chosen)
                                .fontWeight(.semibold)
                                .foregroundStyle(Color.lilyAccent)
                        }
                    }
                    .tappableLabel(minHeight: rowHeight)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(choice.value == selection ? .isSelected : [])
                if choice.id != choices.last?.id {
                    Divider()
                }
            }
        }
    }
}
