import SwiftUI

/// The "more" menu of an event, which manages the event itself: the host's Edit. What a player does (chat, invite,
/// join, leave) lives in the detail's pinned bar, never here too; the same split as a group's and a tournament's.
struct EventMenu: View {
    let onEdit: () -> Void

    var body: some View {
        Menu {
            Button(AppBranding.Events.Edit.action, systemImage: DesignTokens.Symbols.edit, action: onEdit)
                .accessibilityIdentifier(AccessibilityIdentifiers.eventEdit)
        } label: {
            Label(AppBranding.Events.event, systemImage: DesignTokens.Symbols.more)
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.eventMore)
    }
}
