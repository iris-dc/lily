import SwiftUI

/// Glyph in a fixed-width column, so a stack of `Label`s keeps one text edge even when the symbols differ in width.
/// The column scales with Dynamic Type like the glyphs do, and rows align on the first baseline so a wrapped title
/// keeps its glyph on the first line.
struct IconColumnLabelStyle: LabelStyle {
    @ScaledMetric(relativeTo: .body) private var column = DesignTokens.Layout.labelIconColumn

    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Spacing.sm) {
            configuration.icon
                .frame(width: column)
            configuration.title
        }
    }
}

extension LabelStyle where Self == IconColumnLabelStyle {
    static var iconColumn: IconColumnLabelStyle { IconColumnLabelStyle() }
}

/// Title first, glyph after it: a group's name followed by its lock or globe.
struct TitleThenIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Spacing.xs) {
            configuration.title
            configuration.icon
                .font(LilyTheme.Fonts.caption)
                .foregroundStyle(.secondary)
        }
    }
}

extension LabelStyle where Self == TitleThenIconLabelStyle {
    static var titleThenIcon: TitleThenIconLabelStyle { TitleThenIconLabelStyle() }
}

/// The glyph over its title, centred: a tile's one action.
struct StackedLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(spacing: DesignTokens.Spacing.xs) {
            configuration.icon
                .font(.title3)
            configuration.title
                .font(LilyTheme.Fonts.caption)
        }
    }
}

extension LabelStyle where Self == StackedLabelStyle {
    static var stacked: StackedLabelStyle { StackedLabelStyle() }
}
