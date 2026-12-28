import SwiftUI

/// The "more" menu of a tournament, which manages the tournament itself: the organiser's Start (while registration
/// is open; disabled under the format's minimum, with the reason as its subtitle) and Edit, Report tournament for
/// everyone else, and the organiser's Cancel last. What an entrant does (chat, invite, enter, leave) lives in the
/// detail's pinned bar, never here too; the one exception is a player's Leave chat once the tournament started,
/// which sits here as a group chat's does on its info screen: the bar's slot is the chat itself by then. Once
/// the tournament started the organiser also finds here the players they took out of its chat, as a group's
/// admins find its pending invites.
struct TournamentMenu: View {
    let viewModel: TournamentDetailViewModel
    let onStart: () -> Void
    let onEdit: () -> Void
    let onCancel: () -> Void
    let onReport: () -> Void
    let onLeaveChat: () -> Void
    let onChatRemovals: () -> Void

    private typealias Copy = AppBranding.Tournaments

    var body: some View {
        let permissions = viewModel.permissions
        Menu {
            if permissions.showsStart {
                Button(action: onStart) {
                    Label(Copy.start, systemImage: DesignTokens.Symbols.play)
                    if let reason = permissions.startBlockedReason {
                        Text(reason)
                    }
                }
                .disabled(!permissions.canStart)
                .accessibilityIdentifier(AccessibilityIdentifiers.tournamentStart)
            }
            if permissions.canEdit {
                Button(AppBranding.Groups.edit, systemImage: DesignTokens.Symbols.edit, action: onEdit)
                    .accessibilityIdentifier(AccessibilityIdentifiers.tournamentEdit)
            }
            if permissions.canRemoveFromRoom {
                Button(Copy.Room.removals, systemImage: DesignTokens.Symbols.chatRemovals, action: onChatRemovals)
                    .accessibilityIdentifier(AccessibilityIdentifiers.tournamentChatRemovals)
            }
            if permissions.canReport {
                Button(Copy.report, systemImage: DesignTokens.Symbols.report, action: onReport)
                    .accessibilityIdentifier(AccessibilityIdentifiers.tournamentReport)
            }
            if permissions.canLeaveRoom {
                Button(Copy.Room.leave, systemImage: DesignTokens.Symbols.leave, role: .destructive, action: onLeaveChat)
                    .accessibilityIdentifier(AccessibilityIdentifiers.tournamentLeaveChat)
            }
            if permissions.canCancel {
                Button(Copy.cancel, systemImage: DesignTokens.Symbols.dismiss, role: .destructive, action: onCancel)
                    .accessibilityIdentifier(AccessibilityIdentifiers.tournamentCancel)
            }
        } label: {
            Label(Copy.tournament, systemImage: DesignTokens.Symbols.more)
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.tournamentMore)
    }
}
