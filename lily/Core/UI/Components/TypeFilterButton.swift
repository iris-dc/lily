import SwiftUI

/// Toolbar button that drops the type picker down as a popover (a dropdown, never a row of choices on the page): the
/// one criterion of Discover groups and Discover tournaments. The glyph fills while a type is chosen.
struct TypeFilterButton: View {
    @Binding var typeFilter: EventType?
    let identifier: String
    /// The screen's bottom safe area, which the panel ends above.
    let footInset: CGFloat

    private typealias Copy = AppBranding.Events.Filter

    var body: some View {
        FilterDropdownButton(title: Copy.eventType,
                             isActive: typeFilter != nil,
                             identifier: identifier,
                             footInset: footInset) { dismiss in
            TypeFilterPanel(typeFilter: $typeFilter, onDone: dismiss)
        }
    }
}

/// The one Discover criterion: a single event type, or any, in the app's type picker at a form's size. Every type
/// at once as bubbles is taller than a phone, so the panel scrolls, and it opens with the chosen type in sight: a
/// choice is never hidden.
struct TypeFilterPanel: View {
    @Binding var typeFilter: EventType?
    let onDone: () -> Void

    private typealias Copy = AppBranding.Events.Filter

    var body: some View {
        ScrollViewReader { scroll in
            DropdownPanel(title: Copy.eventType, onDone: onDone) {
                TypeBubblePicker(anyTitle: Copy.anyType,
                                 anyIdentifier: AccessibilityIdentifiers.filterTypeAny,
                                 isSelected: TypeSelection.oneOrAny(typeFilter).isSelected,
                                 onSelect: { typeFilter = $0 },
                                 identifier: AccessibilityIdentifiers.filterType(_:),
                                 size: .form)
            }
            // The picker's entries are identified by their types. Where the panel opens is no motion to animate.
            .onAppear {
                if let typeFilter { scroll.scrollTo(typeFilter, anchor: .center) }
            }
        }
    }
}

#if DEBUG
#Preview {
    @Previewable @State var type: EventType? = .padel
    TypeFilterPanel(typeFilter: $type) {}
}
#endif
