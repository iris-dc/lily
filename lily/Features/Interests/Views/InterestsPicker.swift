import SwiftUI

/// The sports to choose from, one picker for the interests page, Profile's interests editor and the coach flow's
/// sports step: every offered type at once in the app's type picker (`TypeBubblePicker`: a honeycomb of bubbles
/// that light up when chosen, wrapping chips at the accessibility text sizes alone), any number of them chosen.
/// The caller owns the choice, and with it any limit on how many.
struct InterestsPicker: View {
    let offered: [EventType]
    let isSelected: (EventType) -> Bool
    let toggle: (EventType) -> Void

    var body: some View {
        TypeBubblePicker(types: offered, isSelected: isChosen, onSelect: select, identifier: identifier)
    }

    /// The picker offers no "any" entry here, so `nil` never arrives.
    private func isChosen(_ type: EventType?) -> Bool {
        type.map(isSelected) ?? false
    }

    private func select(_ type: EventType?) {
        if let type { toggle(type) }
    }

    private func identifier(_ type: EventType) -> String {
        AccessibilityIdentifiers.interest(type.wireName)
    }
}

#if DEBUG
#Preview {
    ContentScreen {
        ScrollView {
            InterestsPicker(offered: AppConfig.Interests.offered, isSelected: { $0 == .padel }, toggle: { _ in })
                .padding()
        }
    }
}
#endif
