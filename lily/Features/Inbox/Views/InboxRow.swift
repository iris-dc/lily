import SwiftUI

/// The inbox as the first row of the Chats tab: the app's mark, its name, the newest item in one line (or what the
/// inbox is for while it is empty) and the unread dot. A button, so the container decides whether a tap pushes the
/// inbox or selects it in a split view's detail; drawn as selected while the detail shows it. After the name
/// stands a seal in the accent, which the app draws on this row alone: a person's or a room's name and photo are
/// theirs to choose, the seal is not, so no row beside it can be taken for the app's own.
struct InboxRow: View {
    let inbox: InboxStore
    var isSelected = false
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            ConversationRow(caption: caption, hasUnread: inbox.hasUnread, avatar: avatar) {
                Label {
                    Text(AppBranding.Inbox.title)
                } icon: {
                    Image(systemName: DesignTokens.Symbols.appsOwn)
                        .foregroundStyle(Color.lilyAccent)
                }
                .labelStyle(.titleThenIcon)
                // A label is read by its title alone; the seal is part of what the row says.
                .accessibilityLabel([AppBranding.Inbox.title, AppBranding.Inbox.appsOwnMark].joined(separator: ", "))
            }
            .selectedRowBackground(isSelected)
        }
        .buttonStyle(.plain)
        .lilyHoverable()
        .accessibilityIdentifier(AccessibilityIdentifiers.inboxRow)
    }

    private var caption: String {
        inbox.newestVisible?.caption ?? AppBranding.Inbox.emptyCaption
    }

    private var avatar: AvatarCircle {
        AvatarCircle(systemImage: DesignTokens.Symbols.inbox, size: DesignTokens.Layout.avatarMedium)
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    ContentScreen {
        InboxRow(inbox: dependencies.inbox, isSelected: true) {}
            .padding(.horizontal, DesignTokens.Layout.screenMargin)
    }
}
#endif
