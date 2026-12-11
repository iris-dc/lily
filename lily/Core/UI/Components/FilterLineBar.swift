import SwiftUI

/// The line that says a filter is on: the filter's glyph in the accent, the criteria in words on one line, and the
/// way back to the defaults as a button of its own, so it reads as one beside the words. Plain at a page's margin;
/// over a map, where nothing is under it but the map, the words stand on glass beside the button and take only
/// the width they need (`floats`).
struct FilterLineBar: View {
    let text: String
    let onReset: () -> Void
    var floats = false

    private typealias Copy = AppBranding.Events.Filter

    var body: some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            if floats {
                // As tall as the button beside it, so the two read as one row.
                criteria
                    .padding(.horizontal, DesignTokens.Spacing.md)
                    .frame(maxHeight: .infinity)
                    .lilyGlass(in: .capsule)
            } else {
                criteria
            }
            Button(Copy.reset, action: onReset)
                .lilyGlassButton(sizing: .fitted, controlSize: .regular, labelColor: .lilyInk)
                // The words give way first: the button keeps its label whole.
                .layoutPriority(1)
                .accessibilityIdentifier(AccessibilityIdentifiers.filterLineReset)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, floats ? 0 : DesignTokens.Layout.screenMargin)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.filterLine)
    }

    private var criteria: some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            Image(systemName: DesignTokens.Symbols.filterActive)
                .foregroundStyle(Color.lilyAccent)
                .accessibilityHidden(true)
            Text(text)
                .foregroundStyle(Color.lilyInk)
                .lineLimit(1)
                .frame(maxWidth: floats ? nil : .infinity, alignment: .leading)
                .accessibilityLabel(AppBranding.Groups.caption([Copy.lineLabel, text]))
                .accessibilityIdentifier(AccessibilityIdentifiers.filterLineText)
        }
        .font(LilyTheme.Fonts.caption)
    }
}

#Preview {
    ContentScreen {
        VStack(spacing: DesignTokens.Spacing.xl) {
            FilterLineBar(text: "Football, Tennis +2 · 25 km · Evening") {}
            FilterLineBar(text: "Football · 25 km", onReset: {}, floats: true)
        }
    }
}
