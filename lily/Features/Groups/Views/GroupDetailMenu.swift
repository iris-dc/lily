import SwiftUI

/// The "more" menu of a group's detail, for members and for any signed-in reader of a public group, who gets Report
/// group alone. It manages the group itself: edit, the invites nobody answered yet, report, leave, delete, the
/// destructive ones last; only what `GroupAccess` allows appears. What a member does in the group (invite, create a
/// game or a tournament, chat) lives in the detail's pinned bar, never here too. Leaving and deleting go through the
/// caller's confirmation first.
struct GroupDetailMenu: View {
    let viewModel: GroupDetailViewModel
    let onEdit: () -> Void
    let onPendingInvites: () -> Void
    let onLeave: () -> Void
    let onReport: () -> Void
    let onDelete: () -> Void

    private typealias Copy = AppBranding.Groups

    private var access: GroupAccess { viewModel.access }

    var body: some View {
        Menu {
            if access.canEdit {
                Button(Copy.edit, systemImage: DesignTokens.Symbols.edit, action: onEdit)
            }
            if access.canManageInvites {
                Button(Copy.PendingInvites.title, systemImage: DesignTokens.Symbols.pendingInvites, action: onPendingInvites)
                    .accessibilityIdentifier(AccessibilityIdentifiers.groupPendingInvites)
            }
            if viewModel.canReport {
                Button(Copy.reportGroup, systemImage: DesignTokens.Symbols.report, action: onReport)
                    .accessibilityIdentifier(AccessibilityIdentifiers.groupReport)
            }
            if access.canLeave {
                Button(Copy.leave, systemImage: DesignTokens.Symbols.leave, role: .destructive, action: onLeave)
                    .accessibilityIdentifier(AccessibilityIdentifiers.groupLeave)
            }
            if access.canDelete {
                Button(Copy.delete, systemImage: DesignTokens.Symbols.delete, role: .destructive, action: onDelete)
            }
        } label: {
            Label(Copy.title, systemImage: DesignTokens.Symbols.more)
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.groupMore)
    }
}
