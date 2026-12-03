import Foundation
import Testing
@testable import lily

@MainActor
struct MessageLinkOpenerTests {
    private let logger = SpyLogger()
    private let navigation = AppNavigation()

    private func opener(takesLinks: Bool = true) -> (MessageLinkOpener, InviteLinkRouter) {
        let router = InviteLinkRouter(navigation: navigation, logger: logger, takesLinks: takesLinks)
        return (MessageLinkOpener(inviteLinks: router, logger: logger), router)
    }

    @Test func aWebAddressIsLeftToTheBrowserAndLoggedWithoutIt() throws {
        let (opener, router) = opener()
        let url = try #require(URL(string: "https://example.com/pitch?id=7"))

        #expect(!opener.takes(url))
        #expect(router.pending == nil)
        let lines = logger.messages(in: .chat, at: .info)
        #expect(lines.count == 1 && lines[0].contains("opened in the browser"))
        #expect(!logger.entries.contains { $0.message.contains("example.com") }, "no line names the address")
    }

    @Test func theAppsInviteLinkOpensItsJoinSheet() throws {
        let (opener, router) = opener()
        let url = try #require(GroupChatInviteLink.url(carrying: "abcdefghijklmnopqrstuv"))

        #expect(opener.takes(url))
        #expect(router.pending?.link.token == "abcdefghijklmnopqrstuv")
        #expect(logger.messages(in: .chat).isEmpty, "nothing left for the browser")
        #expect(!logger.entries.contains { $0.message.contains("abcdefghijklmnopqrstuv") }, "the token is a secret")
    }

    /// With group chats switched off there is no sheet to open, so the link goes where any other does.
    @Test func anInviteLinkInABuildWithoutGroupChatsGoesToTheBrowser() throws {
        let (opener, router) = opener(takesLinks: false)
        let url = try #require(GroupChatInviteLink.url(carrying: "abcdefghijklmnopqrstuv"))

        #expect(!opener.takes(url))
        #expect(router.pending == nil)
    }
}
