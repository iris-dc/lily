import SwiftUI

/// One choice of a type picker: a glass circle with a glyph over a name, filled with the sport red once chosen. It
/// fills the square its layout proposes, and sets the size of its glyph itself: a sheet or a panel raised from a
/// toolbar hands its content the bar's larger glyphs.
struct TypeBubble: View {
    let title: String
    let systemImage: String
    let isSelected: Bool
    let action: () -> Void

    @Environment(\.motion) private var motion
    @ScaledMetric(relativeTo: .caption2) private var glyphSize = DesignTokens.Layout.typeBubbleGlyphSize

    var body: some View {
        Button(action: action) {
            label
                .foregroundStyle(LilyTheme.selectionLabelColor(isSelected: isSelected))
                .padding(.horizontal, DesignTokens.Layout.typeBubbleLabelInset)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .sportSelection(isSelected: isSelected, in: .circle)
                .contentShape(.circle)
                .scaleEffect(scale)
                .animation(.snappy(duration: DesignTokens.Duration.fast), value: isSelected)
        }
        .buttonStyle(PressFeedbackButtonStyle(motion: motion))
        .contentShape(.hoverEffect, .circle)
        .lilyHoverable()
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var label: some View {
        VStack(spacing: DesignTokens.Spacing.xs) {
            Image(systemName: systemImage)
                .font(.system(size: glyphSize, weight: .medium))
                .imageScale(.medium)
                .accessibilityHidden(true)
            Text(title)
                .font(.caption2.weight(.medium))
                .multilineTextAlignment(.center)
                .lineLimit(nameLines)
                .minimumScaleFactor(DesignTokens.Layout.typeBubbleLabelMinimumScale)
        }
    }

    /// A one-word name shrinks on its one line: given a second, it would be broken with a hyphen instead.
    private var nameLines: Int {
        title.contains(where: \.isWhitespace) ? 2 : 1
    }

    private var scale: CGFloat {
        isSelected && motion.allowsMovement ? DesignTokens.Layout.typeBubbleSelectedScale : 1
    }
}

extension TypeBubble {
    /// A sport's bubble. In an extension so the memberwise initializer survives for the "any" entry.
    init(type: EventType, isSelected: Bool, action: @escaping () -> Void) {
        self.init(title: type.displayName, systemImage: type.symbolName, isSelected: isSelected, action: action)
    }
}

#if DEBUG
#Preview {
    ContentScreen {
        HStack {
            TypeBubble(type: .padel, isSelected: true) {}
            TypeBubble(type: .tableTennis, isSelected: false) {}
        }
        .frame(height: DesignTokens.Layout.typeBubbleDiameter)
        .padding()
    }
}
#endif
