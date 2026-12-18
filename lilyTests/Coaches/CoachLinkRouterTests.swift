import Foundation
import SwiftUI
import Testing
@testable import lily

/// A coach's share link the app is opened with: the router over the shell's navigation, and the same link
/// through the composition root, for a guest, a signed-in caller and a debug launch's `-open-url`.
@MainActor
struct CoachLinkRouterTests {
    private static let marta = URL(string: "https://iskra.red/coach/mock-coach-marta")!
    private static let aylin = URL(string: "https://iskra.red/coach/mock-coach-aylin")!
    private static let invite = URL(string: "https://iskra.red/join#abcdefghijklmnopqrstuv")!
    private static let martaPage = CoachDestination(id: MockCoachFixtures.martaID)

    private let navigation = AppNavigation()
    private let logger = SpyLogger()
    private var router: CoachLinkRouter { CoachLinkRouter(navigation: navigation, logger: logger) }

    /// Whatever the shell showed, the coach's page stands alone over Find, and the shell's sheets go down.
    @Test func aCoachLinkShowsTheCoachsPageAloneOverFind() {
        navigation.selectedTab = .home
        navigation.coachesSegment = .coaching
        navigation.pushOnCoaches(CoachingDestination.schedule)
        navigation.isProfilePresented = true

        #expect(router.receive(Self.marta))

        #expect(navigation.selectedTab == .coaches && navigation.coachesSegment == .find && !navigation.isProfilePresented)
        #expect(navigation.coachesPath == NavigationPath([Self.martaPage]))
        #expect(navigation.coachesPagePath.landing == AnyHashable(Self.martaPage), "the stack builds that page alone")
        #expect(logger.count(in: .coaches, at: .info, mentioning: "mock-coach-marta", "opened") == 1)
    }

    /// The system may hand one universal link over twice: the page that stands is shown, never pushed over
    /// itself. A link to another coach takes its place.
    @Test func theSameLinkAgainPushesNothingAndAnotherCoachsTakesItsPlace() {
        router.receive(Self.marta)
        navigation.selectedTab = .explore

        #expect(router.receive(Self.marta))
        #expect(navigation.selectedTab == .coaches && navigation.coachesPath == NavigationPath([Self.martaPage]))
        #expect(navigation.coachesLanding == 1 && navigation.coachesStack == 0)

        #expect(router.receive(Self.aylin))
        #expect(navigation.coachesPath == NavigationPath([CoachDestination(id: MockCoachFixtures.aylinID)]))
        #expect(navigation.coachesLanding == 2 && navigation.coachesSegment == .find)
    }

    /// In a build without the Coaches tab the link opens nothing and is left to whoever asked.
    @Test func aBuildWithoutCoachesTakesNoLink() {
        let withoutCoaches = AppNavigation(tabs: AppTab.shown(coaches: false, chat: true))
        withoutCoaches.isProfilePresented = true
        let router = CoachLinkRouter(navigation: withoutCoaches, logger: logger)

        #expect(!router.receive(Self.marta))

        #expect(withoutCoaches.selectedTab == .explore && withoutCoaches.coachesPath.isEmpty && withoutCoaches.isProfilePresented)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "mock-coach-marta", "switched off") == 1)
    }

    /// Any other address is none of the router's business: nothing moves and nothing is logged.
    @Test func anyOtherAddressIsLeftAlone() throws {
        navigation.isProfilePresented = true
        let others = [Self.invite, try #require(URL(string: "https://example.com/coach/mock-coach-marta")),
                      try #require(URL(string: "https://iskra.red/coach/mock-coach-marta/reviews"))]

        for url in others {
            #expect(!router.receive(url))
        }

        #expect(navigation.selectedTab == .explore && navigation.coachesPath.isEmpty && navigation.isProfilePresented)
        #expect(logger.entries.isEmpty)
    }

    /// A coach's page is a public read: a guest who opens the link is shown the coach, and asked to sign in
    /// only for what needs an account.
    @Test func aGuestIsShownTheCoachByTheLink() async {
        let dependencies = makeMockDependencies()
        dependencies.sessionController.continueAsGuest()

        #expect(await dependencies.openLink(Self.marta))

        #expect(dependencies.navigation.selectedTab == .coaches && dependencies.navigation.coachesSegment == .find)
        #expect(dependencies.navigation.coachesPath == NavigationPath([Self.martaPage]))
        let page = dependencies.makeCoachPageViewModel(for: Self.martaPage)
        await page.load()
        #expect(page.coach?.displayName == "Marta Kowalska" && page.booking == .signIn && !page.isGone)
        #expect(page.coach?.meetingPoint == MockCoachFixtures.martaMeetingPoint && page.shareLink == Self.marta)
        #expect(dependencies.errorCenter.current == nil)
    }

    /// A signed-in caller is shown the page as well. An invite link is still its own router's, which is asked
    /// first, and the coach link disturbs nothing of it.
    @Test func aSignedInCallerIsShownTheCoachAndAnInviteLinkKeepsItsRouter() async {
        let dependencies = await makeSignedInMockDependencies()

        #expect(await dependencies.openLink(Self.invite))
        #expect(dependencies.inviteLinks.pending?.link.token == "abcdefghijklmnopqrstuv")
        #expect(dependencies.navigation.coachesPath.isEmpty, "an invite link is no coach link")

        #expect(await dependencies.openLink(Self.marta))
        #expect(dependencies.navigation.selectedTab == .coaches)
        #expect(dependencies.navigation.coachesPath == NavigationPath([Self.martaPage]))
        #expect(dependencies.inviteLinks.pending != nil, "the waiting invite link keeps its sheet")
        let page = dependencies.makeCoachPageViewModel(for: Self.martaPage)
        await page.load()
        #expect(page.coach?.id == MockCoachFixtures.martaID && page.booking == .open)
    }

    /// `-open-url` hands the link over as a universal link would: once the session check has answered, the
    /// launch stands on the coach's page.
    @Test func aDebugLaunchOpensTheCoachsPage() async {
        let dependencies = makeMockDependencies(extraArguments: [AppConfig.LaunchArguments.openURL,
                                                                 Self.marta.absoluteString])
        #expect(dependencies.navigation.coachesPath.isEmpty, "the link waits for the session check")
        await settle(until: { !dependencies.navigation.coachesPath.isEmpty })

        #expect(dependencies.navigation.selectedTab == .coaches)
        #expect(dependencies.navigation.coachesPath == NavigationPath([Self.martaPage]))
        #expect(dependencies.inviteLinks.pending == nil)
    }

    /// A link to nobody still opens the page, which reads the coach itself and finds none.
    @Test func aLinkToNobodyOpensAPageThatFindsNoCoach() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let nobody = try #require(URL(string: "https://iskra.red/coach/nobody"))

        #expect(await dependencies.openLink(nobody))
        let page = dependencies.makeCoachPageViewModel(for: CoachDestination(id: "nobody"))
        await page.load()

        #expect(page.isGone && page.coach == nil && page.shareLink == nil)
        #expect(dependencies.errorCenter.current?.error == .coachNotFound)
    }
}
