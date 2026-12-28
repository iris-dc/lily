import SwiftUI

/// The Chats tab on a regular width: the conversations in the sidebar column, the selected one in the detail column,
/// side by side, so a room stays open while the next is picked. The detail is the one `NavigationStack` bound to
/// `AppNavigation.chatPath`, so a group's info, a profile or a game pushed from a room lands beside the list; a
/// conversation opened from elsewhere in the app (a group's "Open chat", an accepted invite) selects itself here.
struct ChatsSplitView: View {
    let dependencies: AppDependencies

    /// False once the caller is out of the selected room (left, deleted, a conversation cleared). A room an answer
    /// merely stopped listing (a game's room past the backend's window) stays; the inbox is always available.
    private var selectionIsAvailable: Bool {
        dependencies.navigation.selectedConversation?.isAvailable(in: dependencies.myGroups.heldRooms) ?? true
    }

    var body: some View {
        @Bindable var navigation = dependencies.navigation
        NavigationSplitView(columnVisibility: .constant(.all)) {
            ContentScreen {
                ConversationList(dependencies: dependencies,
                                 selection: navigation.selectedConversation,
                                 onOpenInbox: { navigation.openInbox() },
                                 onOpenRoom: { navigation.open(chat: $0) })
            }
            .navigationTitle(AppBranding.chatsTitle)
            // The corner control belongs to the sidebar column, the tab's root; the detail column gets none.
            .toolbar { ProfileCornerButton(dependencies: dependencies) }
            .newChatComposer(dependencies: dependencies)
            .navigationSplitViewColumnWidth(min: DesignTokens.Layout.chatsSidebarMinWidth,
                                            ideal: DesignTokens.Layout.chatsSidebarIdealWidth,
                                            max: DesignTokens.Layout.chatsSidebarMaxWidth)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.chatsSidebar)
        } detail: {
            NavigationStack(path: $navigation.chatPath) {
                ConversationDetail(selection: navigation.selectedConversation, dependencies: dependencies)
                    .conversationDestinations(dependencies: dependencies)
            }
            .pushesByValue(onto: $navigation.chatPath)
        }
        .navigationSplitViewStyle(.balanced)
        .conversationLoads(dependencies: dependencies)
        // The detail falls back to the empty state by itself, but the selection must go too, or the room would come
        // back into the detail the moment Mine lists it again (a cleared conversation the other side writes to).
        // `initial`, because the caller may have left the room while the tab was compact (a Split View third) and
        // no split view was watching.
        .onChange(of: selectionIsAvailable, initial: true) {
            if !selectionIsAvailable { navigation.selectedConversation = nil }
        }
    }
}

/// The detail column's root: the inbox, the selected room (re-created per room, so the chat's appear and cancel run
/// for each), or the empty state while nothing is chosen or the chosen room is no longer the caller's.
private struct ConversationDetail: View {
    let selection: ConversationSelection?
    let dependencies: AppDependencies

    private typealias Copy = AppBranding.Chats

    var body: some View {
        switch selection {
        case .inbox:
            InboxView(viewModel: dependencies.makeInboxViewModel())
                .id(ConversationSelection.inbox)
        case .room(let id):
            if let group = dependencies.myGroups.heldRoom(id: id) {
                ChatView(viewModel: dependencies.makeChatViewModel(for: group), dependencies: dependencies)
                    .id(id)
            } else {
                nothingChosen
            }
        case nil:
            nothingChosen
        }
    }

    private var nothingChosen: some View {
        ContentScreen {
            EmptyStateView(symbolName: DesignTokens.Symbols.chat,
                           title: Copy.pickConversationTitle,
                           message: Copy.pickConversationMessage)
                .readableColumn()
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.chatsNothingChosen)
    }
}

#if DEBUG
#Preview {
    ChatsSplitView(dependencies: .makeMock())
}
#endif
