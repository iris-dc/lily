import SwiftUI

extension View {
    /// Pushes a room's `ChatView` on the stack the opener is on (a group's, a tournament's, an event's or a profile's
    /// detail), so Back returns to the opener; opening it on the Chats tab instead had Back land on the Chats root.
    func chatDestination(item: Binding<SportGroup?>, dependencies: AppDependencies) -> some View {
        modifier(InPlaceChatPush(item: item, dependencies: dependencies))
    }
}

/// The room named by `item` goes onto the path of the stack the opener stands on, as a `ChatDestination` like a
/// room opened from the Chats list, and the item is cleared at once: it only says which room was asked for. The
/// chat's own links (its info button, a sender's name) are value links, and inside a page pushed by an item
/// binding they resolve under that page, so the chat is never pushed that way where a path is at hand.
private struct InPlaceChatPush: ViewModifier {
    @Binding var item: SportGroup?
    let dependencies: AppDependencies
    @Environment(\.stackPush) private var stackPush

    func body(content: Content) -> some View {
        if let stackPush {
            content.onChange(of: item) { _, room in
                guard let room else { return }
                stackPush(ChatDestination(group: room))
                item = nil
            }
        } else {
            content.modifier(ItemChatPush(item: $item, dependencies: dependencies))
        }
    }
}

/// For a stack that binds no path (a preview's): an item push never moves a bound path, so no prune ever frees the
/// chat's tab-bar hide; the cleared item binding is the pop signal instead — SwiftUI nils it on the pop alone,
/// never on a tab switch, never under a cover, both of which fire `onDisappear` while the chat keeps its place.
/// The chat registers its hide under this presenter's token (`\.tabBarHideToken`) and the clearing releases it.
private struct ItemChatPush: ViewModifier {
    @Binding var item: SportGroup?
    let dependencies: AppDependencies
    @Environment(\.tabBarHiding) private var hiding
    @State private var hideToken = UUID()

    func body(content: Content) -> some View {
        content
            .navigationDestination(item: $item) { room in
                ChatView(viewModel: dependencies.makeChatViewModel(for: room), dependencies: dependencies)
                    .environment(\.tabBarHideToken, AnyHashable(hideToken))
            }
            .onChange(of: item == nil) { _, cleared in
                if cleared { hiding?.release(hideToken) }
            }
    }
}
