import SwiftUI
import Testing
@testable import lily

/// A chat on the Chats stack is never pushed over itself: an invite link to the chat on screen, or one opened twice,
/// shows the screen that is there (debug builds have chat on).
@MainActor
struct AppNavigationChatStackTests {
    private let navigation = AppNavigation()

    @Test func theChatOnTopOfTheStackIsShownNotPushedAgain() {
        navigation.open(chat: .fixture(id: "a"))
        navigation.selectedTab = .home
        navigation.isProfilePresented = true

        navigation.open(chat: .fixture(id: "a"))

        #expect(navigation.chatPath.count == 1, "one screen of the room")
        #expect(navigation.selectedTab == .chat && !navigation.isProfilePresented, "and it is brought into sight")
    }

    @Test func anotherChatIsPushedOverTheOneOnTop() {
        navigation.open(chat: .fixture(id: "a"))

        navigation.open(chat: .fixture(id: "b"))
        #expect(navigation.chatPath.count == 2)

        navigation.open(chat: .fixture(id: "b"))
        #expect(navigation.chatPath.count == 2, "the new top is the one remembered")
    }

    /// Back leaves the stack without the chat, so the next opening pushes it; popping to the root does the same.
    @Test func aChatTheReaderLeftIsPushedAgain() {
        navigation.open(chat: .fixture(id: "a"))
        navigation.chatPath.removeLast()

        navigation.open(chat: .fixture(id: "a"))
        #expect(navigation.chatPath.count == 1)

        navigation.popChatToRoot()
        navigation.open(chat: .fixture(id: "a"))
        #expect(navigation.chatPath.count == 1)
    }

    /// A screen pushed over the chat hides it, so the chat is pushed over that screen; back on the chat, it is the
    /// top again and nothing is pushed.
    @Test func aChatUnderAnotherScreenIsPushedOverItAndTheTopAgainOnceBack() {
        navigation.open(chat: .fixture(id: "a"))
        navigation.openInChat("its info screen")

        navigation.open(chat: .fixture(id: "a"))
        #expect(navigation.chatPath.count == 3, "the info screen would hide the chat")

        navigation.chatPath.removeLast(2)
        navigation.open(chat: .fixture(id: "a"))
        #expect(navigation.chatPath.count == 1, "the first screen of the chat is the top again")
    }

    /// Another screen that took the left chat's place at the same depth is not mistaken for it.
    @Test func aScreenThatTookTheChatsPlaceIsNotTheChat() {
        navigation.open(chat: .fixture(id: "a"))
        navigation.chatPath.removeLast()
        navigation.openInbox()

        navigation.open(chat: .fixture(id: "a"))

        #expect(navigation.chatPath.count == 2, "the chat goes over the inbox")
    }

    /// A stack of the same depth with another top, written in one go, is not the chat's stack: the path is
    /// compared, never its length.
    @Test func aTopSwappedAtTheSameDepthIsNotTheChat() {
        navigation.open(chat: .fixture(id: "a"))
        navigation.chatPath = NavigationPath([InboxDestination()])

        navigation.open(chat: .fixture(id: "a"))
        #expect(navigation.chatPath.count == 2, "the chat goes over the inbox")

        navigation.chatPath = NavigationPath([ChatDestination(group: .fixture(id: "b"))])
        navigation.open(chat: .fixture(id: "a"))
        #expect(navigation.chatPath.count == 2, "and over another chat")
    }

    @Test func aSignOutForgetsThePushedChats() {
        navigation.open(chat: .fixture(id: "a"))
        navigation.sessionDidEnd()

        navigation.open(chat: .fixture(id: "a"))

        #expect(navigation.chatPath.count == 1)
    }
}
