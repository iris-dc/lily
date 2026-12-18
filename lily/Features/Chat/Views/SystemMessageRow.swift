import SwiftUI

/// A centred note about the group or the tournament: "Marta created Sunday 5-a-side", "The bracket is out",
/// "Marta 3–1 Noor", "Jonas pinned «Bring the balls»". Tapping it opens the game, or the tournament with the match
/// selected when the row names one; `onTap`, when given, is the tap instead (a pin's note leads to the message).
/// What the row leads to is fetched first, so it opens only for the caller who tapped, on the chat they tapped in
/// (`places`).
struct SystemMessageRow: View {
    let message: ChatMessage
    let viewModel: ChatViewModel
    var onTap: (() -> Void)?
    let places: any PlaceKeeping
    let onOpen: (SystemRowDestination) -> Void

    var body: some View {
        Button {
            if let onTap { return onTap() }
            Task {
                if let destination = await viewModel.destination(for: message, heldBy: places) { onOpen(destination) }
            }
        } label: {
            SystemMessageLine(message: message, viewModel: viewModel)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(AccessibilityIdentifiers.message(id: message.id))
        .task { await viewModel.loadLinkedContent(for: message) }
    }
}

/// The centred line of a system note, its mark and its words, in the room a tappable note takes. A note that
/// leads nowhere is this line alone: no button, so nothing promises a destination the note does not have.
struct SystemMessageLine: View {
    let message: ChatMessage
    let viewModel: ChatViewModel

    var body: some View {
        Label(viewModel.systemText(for: message), systemImage: symbolName)
            .font(LilyTheme.Fonts.caption)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .frame(minHeight: DesignTokens.Layout.controlHeight)
    }

    private var symbolName: String {
        if message.kind == .matchDisputed { return DesignTokens.Symbols.disputed }
        if message.kind == .messagePinned { return DesignTokens.Symbols.pin }
        if message.kind.isCoachingNote { return DesignTokens.Symbols.coaches }
        return message.kind.isTournamentNote ? DesignTokens.Symbols.tournament : DesignTokens.Symbols.game
    }
}
