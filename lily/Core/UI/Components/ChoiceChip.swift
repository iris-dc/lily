import SwiftUI

/// Toggle chip for multiple choice inside forms and panels, in the shared selection look (accent glass when on).
/// It draws its own interactive glass so the tint animates while the capsule stays chip-sized; the hit area is a
/// full control height. A glyph takes a line's room in the chip's height and its own size whatever surrounds the
/// chip, so the chips of one flow are one height, a tall glyph or a low one. On a glass surface (a dropdown panel)
/// glass of its own would be lost, so the chip draws the selection's own surface there, as a bubble does.
struct ChoiceChip: View {
    let title: String
    var systemImage: String?
    let isSelected: Bool
    var size: Size = .regular
    let action: () -> Void
    @ScaledMetric(relativeTo: .footnote) private var glyphLine = DesignTokens.Layout.chipGlyphLine
    @ScaledMetric(relativeTo: .subheadline) private var largeGlyphLine = DesignTokens.Layout.largeChipGlyphLine
    @Environment(\.standsOnGlass) private var standsOnGlass

    enum Size {
        /// Caption-sized, for forms and panels.
        case regular
        /// A size up, for a screen that is all chips.
        case large
    }

    var body: some View {
        Button(action: action) {
            chip.tappableLabel()
        }
        .buttonStyle(.plain)
        .lilyHoverable()
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder private var chip: some View {
        let glass = LilyTheme.selectionGlass(isSelected: isSelected).interactive()
        let inked = label.foregroundStyle(LilyTheme.selectionLabelColor(isSelected: isSelected))
        switch (size, standsOnGlass) {
        case (.regular, false): inked.lilyChip(glass)
        case (.large, false): inked.lilyLargeChip(glass)
        case (.regular, true): inked.lilyChipMetrics().sportSelection(isSelected: isSelected, in: .capsule)
        case (.large, true): inked.lilyLargeChipMetrics().sportSelection(isSelected: isSelected, in: .capsule)
        }
    }

    /// The style is explicit because a `Form` row restyles labels for its icon column, which squeezed chip titles to
    /// nothing and wrapped them one character per line.
    @ViewBuilder private var label: some View {
        if let systemImage {
            Label {
                Text(title)
            } icon: {
                Image(systemName: systemImage)
                    .imageScale(.medium)
                    .frame(height: size == .large ? largeGlyphLine : glyphLine)
            }
            .labelStyle(.titleAndIcon)
        } else {
            Text(title)
        }
    }
}
