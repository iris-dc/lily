import SwiftUI

/// The line that says a filter is on: the filter's glyph in the accent, the criteria in words on one line, and the
/// way back to the defaults. Plain at a page's margin; over a map, where nothing is under it but the map, it stands
/// on glass and takes only the width its words need (`floats`).
struct FilterLineBar: View {
    let text: String
    let onReset: () -> Void
    var floats = false

    private typealias Copy = AppBranding.Events.Filter

    var body: some View {
        Group {
            if floats {
                line
                    .padding(.leading, DesignTokens.Spacing.md)
                    .padding(.trailing, DesignTokens.Spacing.sm)
                    .lilyGlass(in: .capsule)
            } else {
                line
                    .padding(.horizontal, DesignTokens.Layout.screenMargin)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.filterLine)
    }

    private var line: some View {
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
            Button(Copy.reset, action: onReset)
                .lilyTextButton(font: LilyTheme.Fonts.caption.weight(.semibold))
                .accessibilityIdentifier(AccessibilityIdentifiers.filterLineReset)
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
