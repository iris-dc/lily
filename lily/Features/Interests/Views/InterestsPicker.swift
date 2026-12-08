import SwiftUI

/// The sports to choose from, the page's and the editor's one picker: every offered type at once as a honeycomb of
/// bubbles that light up when chosen. The bubbles grow with the text size; at the accessibility sizes a name no longer
/// fits a circle, so the same choices are drawn as wrapping chips.
struct InterestsPicker: View {
    let offered: [EventType]
    let isSelected: (EventType) -> Bool
    let toggle: (EventType) -> Void
    /// Draws the wrapping chips at every type size: for a page of fields, where the honeycomb would take the screen.
    var prefersChips = false

    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .caption2) private var bubbleDiameter = DesignTokens.Layout.interestBubbleDiameter

    var body: some View {
        if typeSize.isAccessibilitySize || prefersChips {
            FlowLayout(spacing: DesignTokens.Spacing.sm, rowSpacing: DesignTokens.Spacing.sm) {
                ForEach(offered, id: \.self) { type in
                    ChoiceChip(title: type.displayName,
                               systemImage: type.symbolName,
                               isSelected: isSelected(type),
                               size: prefersChips ? .regular : .large) { toggle(type) }
                        .accessibilityIdentifier(AccessibilityIdentifiers.interest(type.wireName))
                }
            }
        } else {
            HoneycombLayout(targetDiameter: bubbleDiameter,
                            minimumColumns: DesignTokens.Layout.interestBubbleMinimumColumns) {
                ForEach(offered, id: \.self) { type in
                    InterestBubble(type: type, isSelected: isSelected(type)) { toggle(type) }
                        .accessibilityIdentifier(AccessibilityIdentifiers.interest(type.wireName))
                }
            }
        }
    }
}

#Preview {
    ContentScreen {
        ScrollView {
            InterestsPicker(offered: AppConfig.Interests.offered, isSelected: { $0 == .padel }, toggle: { _ in })
                .padding()
        }
    }
}
