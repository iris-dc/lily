import SwiftUI

/// One sport in the interests picker: a glass circle with the sport's glyph over its name, filled with the sport red
/// once chosen. It fills the square its layout proposes.
struct InterestBubble: View {
    let type: EventType
    let isSelected: Bool
    let action: () -> Void

    @Environment(\.motion) private var motion
    @ScaledMetric(relativeTo: .caption2) private var glyphSize = DesignTokens.Layout.interestBubbleGlyphSize

    /// The glass is not the interactive one: that swells a pressed circle into its neighbours and redraws the fill's
    /// glow in steps while it settles.
    var body: some View {
        Button(action: action) {
            label
                .foregroundStyle(LilyTheme.selectionLabelColor(isSelected: isSelected))
                .padding(.horizontal, DesignTokens.Layout.interestBubbleLabelInset)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background { SportFill(shape: .circle).opacity(isSelected ? 1 : 0) }
                .glassEffect(LilyTheme.glass, in: .circle)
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
            Image(systemName: type.symbolName)
                .font(.system(size: glyphSize, weight: .medium))
                .accessibilityHidden(true)
            Text(type.displayName)
                .font(.caption2.weight(.medium))
                .multilineTextAlignment(.center)
                .lineLimit(nameLines)
                .minimumScaleFactor(DesignTokens.Layout.interestBubbleLabelMinimumScale)
        }
    }

    /// A one-word name shrinks on its one line: given a second, it would be broken with a hyphen instead.
    private var nameLines: Int {
        type.displayName.contains(where: \.isWhitespace) ? 2 : 1
    }

    private var scale: CGFloat {
        isSelected && motion.allowsMovement ? DesignTokens.Layout.interestBubbleSelectedScale : 1
    }
}

#Preview {
    ContentScreen {
        HStack {
            InterestBubble(type: .padel, isSelected: true) {}
            InterestBubble(type: .tableTennis, isSelected: false) {}
        }
        .frame(height: DesignTokens.Layout.interestBubbleDiameter)
        .padding()
    }
}
