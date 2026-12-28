import SwiftUI

/// What a filter's toolbar button shows: the outline glyph while nothing is narrowed; while something is, the
/// filled glyph in the accent with the number of criteria that are on beside it, so the bar itself says the list
/// is not everything.
struct FilterButtonLabel: View {
    let title: String
    /// The criteria away from the default; zero draws the quiet glyph.
    let activeCount: Int
    /// Off where the filter has a single criterion, whose count would say nothing.
    var showsCount = true

    private var isActive: Bool { activeCount > 0 }

    var body: some View {
        HStack(spacing: DesignTokens.Spacing.xs) {
            Image(systemName: isActive ? DesignTokens.Symbols.filterActive : DesignTokens.Symbols.filter)
                .foregroundStyle(isActive ? Color.lilyAccent : Color.lilyInk)
            if isActive, showsCount {
                Text(activeCount, format: .number)
                    .font(LilyTheme.Fonts.caption.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(Color.lilyInk)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        ContentScreen { EmptyView() }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {} label: { FilterButtonLabel(title: "Filters", activeCount: 0) }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {} label: { FilterButtonLabel(title: "Filters", activeCount: 3) }
                }
            }
    }
}
#endif
