import Foundation
import SwiftUI
import Testing
@testable import lily

/// A link lands where it did whichever of the app's hosts it stands on: the site's, where the app writes its
/// links, and the API's, where links are in people's hands. A host that only looks like one of them lands nowhere.
@MainActor
struct LinkHostsRoutingTests {
    /// The host the app writes on, then the one whose links it still opens.
    nonisolated private static let hosts = ["iskra.red", "api.iskra.red"]
    /// What a link no router takes begins with: plain `http`, a subdomain, a look-alike, a port, another scheme.
    nonisolated private static let strangers = ["http://iskra.red",
                                                "http://api.iskra.red",
                                                "https://www.iskra.red",
                                                "https://iskra.red.evil.example",
                                                "https://evil-iskra.red",
                                                "https://iskra.red:8443",
                                                "iskra://iskra.red"]
    private static let martaPage = CoachDestination(id: MockCoachFixtures.martaID)

    private let navigation = AppNavigation()
    private let logger = SpyLogger()
    private let token = MockGroupChatFixtures.morningRunnersToken
    private let signedIn = SessionState.signedIn(TestFixtures.user)

    private var coachLinks: CoachLinkRouter { CoachLinkRouter(navigation: navigation, logger: logger) }

    private func makeInviteLinks() -> InviteLinkRouter {
        InviteLinkRouter(navigation: navigation, logger: logger, takesLinks: true)
    }

    @Test(arguments: hosts)
    func aCoachLinkOnEitherHostOpensTheCoachsPage(host: String) throws {
        let url = try #require(URL(string: "https://\(host)/coach/mock-coach-marta"))
        navigation.selectedTab = .home
        navigation.isProfilePresented = true

        #expect(coachLinks.receive(url))

        #expect(navigation.selectedTab == .coaches && navigation.coachesSegment == .find && !navigation.isProfilePresented)
        #expect(navigation.coachesPath == NavigationPath([Self.martaPage]))
        #expect(logger.count(in: .coaches, at: .info, mentioning: "mock-coach-marta", "opened") == 1)
    }

    /// One coach's link on the other host is the same page: it is shown, never pushed over itself.
    @Test func aCoachsLinkOnTheOtherHostShowsThePageThatStands() throws {
        let written = try #require(URL(string: "https://iskra.red/coach/mock-coach-marta"))
        let former = try #require(URL(string: "https://api.iskra.red/coach/mock-coach-marta"))
        coachLinks.receive(former)
        navigation.selectedTab = .explore

        #expect(coachLinks.receive(written))

        #expect(navigation.selectedTab == .coaches && navigation.coachesPath == NavigationPath([Self.martaPage]))
        #expect(navigation.coachesLanding == 1 && navigation.coachesStack == 0)
    }

    /// The link is kept for its join sheet, the shell's sheets go down, and no line names the link or its host.
    @Test(arguments: hosts)
    func anInviteLinkOnEitherHostWaitsForItsJoinSheet(host: String) throws {
        let router = makeInviteLinks()
        let url = try #require(URL(string: "https://\(host)/join#\(token)"))
        navigation.isProfilePresented = true

        #expect(router.receive(url))

        #expect(router.joinable(in: signedIn)?.link.token == token && router.needsSignIn(in: .guest))
        #expect(!navigation.isProfilePresented, "the root cannot present over the profile sheet")
        #expect(!logger.entries.contains { $0.message.contains(token) || $0.message.contains("iskra.red") })
    }

    /// One token is one link: handed over again on the other host, the waiting link keeps its presentation.
    @Test func theSameTokenOnTheOtherHostKeepsTheSheetThatStands() throws {
        let router = makeInviteLinks()
        let written = try #require(URL(string: "https://iskra.red/join#\(token)"))
        let former = try #require(URL(string: "https://api.iskra.red/join#\(token)"))
        router.receive(former)
        let first = try #require(router.joinable(in: signedIn))

        #expect(router.receive(written))

        #expect(router.joinable(in: signedIn) == first, "no second presentation")
    }

    @Test(arguments: strangers)
    func aHostThatOnlyLooksLikeTheAppsLandsNowhere(origin: String) throws {
        let invites = makeInviteLinks()
        let invite = try #require(URL(string: "\(origin)/join#\(token)"))
        let coach = try #require(URL(string: "\(origin)/coach/mock-coach-marta"))
        navigation.isProfilePresented = true

        #expect(!invites.receive(invite) && !coachLinks.receive(invite))
        #expect(!invites.receive(coach) && !coachLinks.receive(coach))

        #expect(invites.pending == nil && navigation.coachesPath.isEmpty && navigation.isProfilePresented)
    }

    /// A link tapped in a message is the app's on either host: the join sheet or the coach's page, never the browser.
    @Test(arguments: hosts)
    func aLinkInAMessageIsTakenOnEitherHost(host: String) throws {
        let invites = makeInviteLinks()
        let opener = MessageLinkOpener(inviteLinks: invites, coachLinks: coachLinks, logger: logger)
        let invite = try #require(URL(string: "https://\(host)/join#\(token)"))
        let coach = try #require(URL(string: "https://\(host)/coach/mock-coach-marta"))

        #expect(opener.takes(invite) && invites.pending?.link.token == token)
        #expect(opener.takes(coach) && navigation.coachesPath == NavigationPath([Self.martaPage]))

        #expect(logger.messages(in: .chat).isEmpty, "nothing left for the browser")
    }

    /// `-open-url` takes a link of either host, as the system hands a universal link of either over.
    @Test(arguments: hosts)
    func aDebugLaunchOpensALinkOfEitherHost(host: String) async {
        let flag = AppConfig.LaunchArguments.openURL
        let invited = makeMockDependencies(extraArguments: [flag, "https://\(host)/join#\(token)"])
        let coached = makeMockDependencies(extraArguments: [flag, "https://\(host)/coach/mock-coach-marta"])
        await settle(until: { invited.inviteLinks.pending != nil && !coached.navigation.coachesPath.isEmpty })

        #expect(invited.inviteLinks.pending?.link.token == token && invited.navigation.coachesPath.isEmpty)
        #expect(coached.navigation.selectedTab == .coaches && coached.inviteLinks.pending == nil)
        #expect(coached.navigation.coachesPath == NavigationPath([Self.martaPage]))
    }

    /// What the mock world hands out stands on the site's host and is what the app opens.
    @Test func theMocksHandOutLinksOnTheSitesHost() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let invite = try await dependencies.groupChatRepository.inviteLink(chatID: MockGroupChatFixtures.fridayPadelID)
        let page = dependencies.makeCoachPageViewModel(for: Self.martaPage)
        await page.load()
        let share = try #require(page.shareLink)

        #expect(invite.absoluteString.hasPrefix("https://iskra.red/join#") && invite.fragment?.count == 22)
        #expect(invite.fragment != MockGroupChatFixtures.fridayPadelToken, "an ask is answered a link of its own")
        #expect(share.absoluteString == "https://iskra.red/coach/mock-coach-marta")
        #expect(GroupChatInviteLink(url: invite) != nil && CoachShareLink(url: share) != nil)
    }
}
