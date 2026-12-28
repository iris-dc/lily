import SwiftUI

extension View {
    /// A status as a mark: the words in the caption font inside a hairline outline, with no fill and no glass
    /// under it and lower than any button, so nothing about it asks to be pressed. On one line the outline is a
    /// capsule as wide as the words; words too long for the width they are given go on to a second line, and
    /// the outline holds both with the capsule's rounding at its corners. Nothing of it runs past its place.
    func lilyOutlinedMark() -> some View {
        modifier(OutlinedMark())
    }
}

private struct OutlinedMark: ViewModifier {
    /// Grown with the words, so a line of them stays in a capsule at every type size and keeps the same air
    /// inside its outline.
    @ScaledMetric(relativeTo: .footnote) private var lineRadius = DesignTokens.Layout.markLineRadius
    @ScaledMetric(relativeTo: .footnote) private var padding = DesignTokens.Layout.markPadding
    @ScaledMetric(relativeTo: .footnote) private var verticalPadding = DesignTokens.Layout.markVerticalPadding

    func body(content: Content) -> some View {
        content
            .font(LilyTheme.Fonts.caption)
            .padding(.horizontal, padding)
            .padding(.vertical, verticalPadding)
            .overlay {
                LineCapsule(lineRadius: lineRadius)
                    .strokeBorder(Color.lilyInk.opacity(DesignTokens.Opacity.markRim),
                                  lineWidth: DesignTokens.Layout.markRim)
            }
            .fixedSize(horizontal: false, vertical: true)
    }
}

#if DEBUG
#Preview {
    ContentScreen {
        VStack(spacing: DesignTokens.Spacing.md) {
            Label("Confirmed", systemImage: DesignTokens.Symbols.chosen)
                .foregroundStyle(.secondary)
                .lilyOutlinedMark()
            Text("Waiting for a coach with a long name")
                .foregroundStyle(.secondary)
                .lilyOutlinedMark()
                .frame(width: 160)
            Button("Cancel session") {}
                .lilyCardButton()
        }
    }
}
#endif
