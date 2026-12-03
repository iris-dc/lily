import Observation
import SwiftUI

/// The shell's navigation state: the selected tab, the paths of the Home and Chats stacks, and on a regular width the
/// conversation the Chats split view shows. Anything that opens a screen from elsewhere (a group detail's "Open chat",
/// an accepted invite, a system row's game, a keyboard shortcut) selects a tab and goes through it, so the tab bar and
/// the stack roots are the only views that bind to it. Reset on sign-out like every per-user state, or the next user
/// would land on the previous one's pushed screens.
@Observable
final class AppNavigation: SessionObserver {
    var selectedTab: AppTab = .explore
    var homePath = NavigationPath()
    var chatPath = NavigationPath() {
        // A stack shorter than the one with the chat on top no longer holds that chat.
        didSet { pushedChats.removeAll { $0.path.count > chatPath.count } }
    }
    /// The chats this model pushed onto the Chats stack, each with the stack as it stood with the chat on top: a
    /// stack's top cannot be read back, and a chat whose stack is the current one is its top.
    private var pushedChats: [(id: String, path: NavigationPath)] = []
    /// Explore's stack, bound so its root can slide the tab bar with a detail's push (`animatesTabBar`); nothing
    /// routes here from elsewhere — Explore pushes value links only.
    var explorePath = NavigationPath()
    /// Whether the Chats tab draws the split view (regular width), where a room is selected rather than pushed. The
    /// shell keeps it in step with the window's layout; the model stays ignorant of size classes.
    var usesSplitChats = false
    /// The split view's detail: the inbox, a room, or nothing yet. Unused on a compact width.
    var selectedConversation: ConversationSelection?
    /// A create asked for by a shortcut, waiting for Explore to present its sheet.
    var pendingCreate: CreateIntent?
    /// Whether the profile sheet is up, presented once from the shell root (`MainTabView`); the corner button on every
    /// tab root sets it. Cleared with the session like every per-user state, and by the shell whenever the terms sheet
    /// must present — the profile sheet yields, since an ancestor cannot present over a live descendant presentation.
    var isProfilePresented = false
    /// Counts the sessions that ended. The root keys the shell on it, so a sign-out takes the shell away as it was
    /// (the crossfade never shows its screens turning into a guest's) and a new one is built under the landing.
    private(set) var shellGeneration = 0

    /// Shows the Home tab with `destination` pushed onto its stack. The profile sheet yields: a screen asked for
    /// from inside it (a create from a group's detail, a chat's system row) would otherwise land out of sight.
    func openInHome(_ destination: some Hashable) {
        isProfilePresented = false
        selectedTab = .home
        homePath.append(destination)
    }

    /// Shows the Chats tab with `destination` pushed onto its stack (the detail column's stack on a regular width);
    /// the profile sheet yields here too.
    func openInChat(_ destination: some Hashable) {
        isProfilePresented = false
        selectedTab = .chat
        chatPath.append(destination)
    }

    /// The group's detail, on Home: memberships and plans live there.
    func open(group: SportGroup) {
        openInHome(group)
    }

    /// An event's detail, on Home: a created game lands on its own page, like a new group or tournament does.
    func open(event: SportEvent) {
        openInHome(event)
    }

    /// A tournament's detail, on Home: entries and plans live there like a group's.
    func open(tournament destination: TournamentDestination) {
        openInHome(destination)
    }

    /// The group's chat, on the Chats tab: selected in the split view's detail on a regular width, pushed otherwise;
    /// the group itself while chat is switched off, so the push still lands somewhere. A chat this model pushed that
    /// is still the top of the Chats stack is shown, never pushed over itself.
    func open(chat group: SportGroup) {
        guard AppConfig.FeatureFlags.chat else {
            open(group: group)
            return
        }
        if usesSplitChats {
            select(.room(id: group.id))
        } else if pushedChats.contains(where: { $0.id == group.id && $0.path == chatPath }) {
            isProfilePresented = false
            selectedTab = .chat
        } else {
            openInChat(ChatDestination(group: group))
            pushedChats.append((group.id, chatPath))
        }
    }

    /// The inbox, on the Chats tab: selected in the split view's detail on a regular width, pushed otherwise.
    func openInbox() {
        if usesSplitChats {
            select(.inbox)
        } else {
            openInChat(InboxDestination())
        }
    }

    /// Explore with its create sheet for `intent`; Explore consumes the intent once it is on screen.
    func requestCreate(_ intent: CreateIntent) {
        selectedTab = .explore
        pendingCreate = intent
    }

    func popHomeToRoot() {
        homePath = NavigationPath()
    }

    func popChatToRoot() {
        chatPath = NavigationPath()
    }

    func popExploreToRoot() {
        explorePath = NavigationPath()
    }

    /// Where a launch lands once the session is restored: a signed-in user on Home, their groups and games; everyone
    /// else on Explore, which is what the landing's button promises.
    static func startTab(for state: SessionState) -> AppTab {
        startTab(signedIn: state.isSignedIn)
    }

    static func startTab(signedIn: Bool) -> AppTab {
        signedIn ? .home : .explore
    }

    /// A screen a notification or the inbox asked for lands on the Chats stack, where the inbox lives, or on Home while
    /// chat is switched off, so the push still lands somewhere.
    func openFromNotification(_ destination: some Hashable) {
        if AppConfig.FeatureFlags.chat {
            openInChat(destination)
        } else {
            openInHome(destination)
        }
    }

    /// A restore that signed the user in lands on their start tab before the shell is revealed.
    func sessionDidRestore() {
        selectedTab = Self.startTab(signedIn: true)
    }

    func sessionDidEnd() {
        shellGeneration += 1
        selectedTab = .explore
        selectedConversation = nil
        pendingCreate = nil
        isProfilePresented = false
        popHomeToRoot()
        popChatToRoot()
        popExploreToRoot()
    }

    /// Shows the Chats tab with the detail column at its root on `selection`; a screen pushed over the previous
    /// conversation would otherwise hide the new one.
    private func select(_ selection: ConversationSelection) {
        isProfilePresented = false
        selectedTab = .chat
        popChatToRoot()
        selectedConversation = selection
    }
}
