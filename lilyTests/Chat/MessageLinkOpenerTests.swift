import Foundation
import SwiftUI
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

    /// The opener as the transcript is to make it: with the coach links over `navigation`.
    private func openerWithCoachLinks(over navigation: AppNavigation? = nil) -> (MessageLinkOpener, InviteLinkRouter) {
        let router = InviteLinkRouter(navigation: self.navigation, logger: logger)
        let coachLinks = CoachLinkRouter(navigation: navigation ?? self.navigation, logger: logger)
        return (MessageLinkOpener(inviteLinks: router, coachLinks: coachLinks, logger: logger), router)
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

    /// The system never hands an app its own universal link back, so the app takes a coach's link itself: the
    /// coach's page, on the Coaches tab, and nothing for the browser or the invite links.
    @Test func aCoachsShareLinkOpensTheirPageInTheApp() throws {
        let (opener, router) = openerWithCoachLinks()
        let url = try #require(CoachShareLink(coachID: "mock-coach-marta").url)
        navigation.selectedTab = .chat

        #expect(opener.takes(url))

        #expect(navigation.selectedTab == .coaches && navigation.coachesSegment == .find)
        #expect(navigation.coachesPath == NavigationPath([CoachDestination(id: "mock-coach-marta")]))
        #expect(router.pending == nil && logger.messages(in: .chat).isEmpty, "nothing left for the browser")
        #expect(logger.count(in: .coaches, at: .info, mentioning: "mock-coach-marta") == 1)
    }

    /// With the coach links, an invite link is still the invite router's and any other address the browser's.
    @Test func theCoachLinksLeaveEveryOtherLinkWhereItWent() throws {
        let (opener, router) = openerWithCoachLinks()
        let invite = try #require(GroupChatInviteLink.url(carrying: "abcdefghijklmnopqrstuv"))
        let web = try #require(URL(string: "https://example.com/coach/mock-coach-marta"))

        #expect(opener.takes(invite) && router.pending != nil)
        #expect(!opener.takes(web))

        #expect(navigation.coachesPath.isEmpty && logger.messages(in: .coaches).isEmpty)
        #expect(logger.count(in: .chat, at: .info, mentioning: "opened in the browser") == 1)
    }

    /// In a build without coaches, and where no coach links were handed over, the link goes where any other
    /// does.
    @Test func aCoachLinkNobodyTakesGoesToTheBrowser() throws {
        let url = try #require(CoachShareLink(coachID: "mock-coach-marta").url)
        let withoutCoaches = AppNavigation(tabs: AppTab.shown(coaches: false, chat: true))
        let (switchedOff, _) = openerWithCoachLinks(over: withoutCoaches)
        let (bare, _) = opener()

        #expect(!switchedOff.takes(url) && !bare.takes(url))

        #expect(withoutCoaches.coachesPath.isEmpty && navigation.coachesPath.isEmpty)
        #expect(logger.count(in: .chat, at: .info, mentioning: "opened in the browser") == 2)
    }
}
