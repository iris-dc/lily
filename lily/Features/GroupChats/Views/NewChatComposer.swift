import SwiftUI

/// The Chats root's compose button and the sheet it opens. A signed-in caller alone sees it: a guest has no chats and
/// is asked to sign in by the screen itself. The created chat is in Mine by the time the sheet closes, and opens.
private struct NewChatComposer: ViewModifier {
    let dependencies: AppDependencies
    @State private var isComposing = false

    /// The rule the Chats root itself shows its rooms by.
    private var showsRooms: Bool { HomeContent(for: dependencies.sessionController.state) == .overview }

    func body(content: Content) -> some View {
        content
            .toolbar {
                if showsRooms {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(AppBranding.GroupChats.newChat, systemImage: DesignTokens.Symbols.newChat) {
                            isComposing = true
                        }
                        .accessibilityIdentifier(AccessibilityIdentifiers.chatsNewChat)
                    }
                }
            }
            .sheet(isPresented: $isComposing) {
                NewGroupChatSheet(viewModel: dependencies.makeNewGroupChatViewModel { chat in
                    dependencies.navigation.open(chat: chat)
                }, errorCenter: dependencies.errorCenter)
            }
    }
}

extension View {
    /// The compose button of a Chats root (the compact list and the split view's list) with its new-chat sheet.
    func newChatComposer(dependencies: AppDependencies) -> some View {
        modifier(NewChatComposer(dependencies: dependencies))
    }
}
