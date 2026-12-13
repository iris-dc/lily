import SwiftUI

/// A pack's row in the conversation of the two. What became of the pack is a card that lands on the pane the
/// pack stands on for its reader, the Coaching pane for the pack's coach and My sessions for the person who
/// asked (`PackRef.side(of:)`), and says so of its tap as the opener would land it now. An update this build
/// cannot name is the plain centred line and no tap: a pack has no page of its own, and where a pack stands
/// after something the build cannot name is not its to say.
struct PackRowView: View {
    let message: ChatMessage
    let pack: PackRef
    let viewModel: ChatViewModel
    let dependencies: AppDependencies

    private var reader: String? { dependencies.identity.currentUserID }

    var body: some View {
        if pack.leadsToItsPane {
            PackUpdateCard(message: message,
                           pack: pack,
                           openLabel: dependencies.packNotices.openLabel(for: pack.side(of: reader)),
                           onOpen: open)
        } else {
            SystemMessageLine(message: message, viewModel: viewModel)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier(AccessibilityIdentifiers.message(id: message.id))
        }
    }

    private func open() {
        Task { await dependencies.packNotices.openCard(of: pack, readBy: reader) }
    }
}
