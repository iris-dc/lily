import SwiftUI

/// The sports to choose from as a cloud of toggling chips, the page's and the editor's one picker: every offered type
/// at once, wrapping like words, so a long name or a large text size only moves the line breaks.
struct InterestsPicker: View {
    let offered: [EventType]
    let isSelected: (EventType) -> Bool
    let toggle: (EventType) -> Void

    var body: some View {
        FlowLayout(spacing: DesignTokens.Spacing.sm, rowSpacing: DesignTokens.Spacing.sm) {
            ForEach(offered, id: \.self) { type in
                ChoiceChip(title: type.displayName,
                           systemImage: type.symbolName,
                           isSelected: isSelected(type),
                           size: .large) { toggle(type) }
                    .accessibilityIdentifier(AccessibilityIdentifiers.interest(type.wireName))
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
