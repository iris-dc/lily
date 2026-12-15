import Foundation
import SwiftUI
import Testing
@testable import lily

/// The Coaches stack and the shell's two sheets: what a pane opens stands on the path a landing judges the stack
/// by, and whatever shows a screen under or beside the shell's sheets lowers the review as it lowers the profile.
/// And the become-a-coach flow as an ask the navigation carries to the Coaches root.
@MainActor
struct AppNavigationCoachesTests {
    private let navigation = AppNavigation()
    private let logger = SpyLogger()

    /// The Coaching pane is the stack's root: its chat must be on the path, or a landing takes the root for the
    /// top and keeps a stack whose chat still hides the tab bar.
    @Test func aPageOpenedByAPaneStandsOnThePathSoALandingStartsANewStack() {
        navigation.showCoaches(.coaching)
        let stack = navigation.coachesStack

        navigation.pushOnCoaches(ChatDestination(group: .fixture()))
        #expect(navigation.coachesPath.count == 1)
        navigation.showCoaches(.coaching)

        #expect(navigation.coachesPath.isEmpty && navigation.coachesStack == stack + 1)
        #expect(navigation.coachesSegment == .coaching && navigation.keepsTabBarWhole)
    }

    /// The pane's chat circle goes through the composition root onto the path.
    @Test func theCoachingPanesChatIsPushedOnThePath() async throws {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        let pane = dependencies.makeCoachingDashboardViewModel()
        await pane.loadIfStale()
        let request = try #require(pane.agenda.requests.first)

        await pane.openChat(with: request)
        #expect(dependencies.navigation.coachesPath.count == 1)
        await dependencies.bookingNotices.open(for: .coach, bookingID: request.id, from: "the conversation")

        // The opener shows the pane from its root and pushes the session alone on it.
        #expect(dependencies.navigation.coachesPath.count == 1 && dependencies.navigation.coachesStack == 1)
        #expect(dependencies.navigation.coachesSegment == .coaching)
    }

    /// A tap on a card of the pane goes through the composition root onto the path too: the session's page,
    /// on the coach's side, with the booking the card showed.
    @Test func theCoachingPanesCardPushesItsSessionsPageOnThePath() async throws {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        let pane = dependencies.makeCoachingDashboardViewModel()
        await pane.loadIfStale()
        let request = try #require(pane.agenda.requests.first)

        pane.open(request)

        #expect(dependencies.navigation.coachesPath == NavigationPath([SessionDestination(booking: request, role: .coach)]))
    }

    // MARK: A landing with a page

    /// The pane from its root and one page over it, in one call: whatever was pushed gives way, the shell's
    /// sheets go down, and the page is the one the path is recorded to hold.
    @Test func aLandingWithAPageShowsThePaneFromItsRootWithThatPageAloneOverIt() {
        let session = SessionDestination(bookingID: "b1", role: .booker)
        navigation.pushOnCoaches(CoachDestination(id: "coach-1"))
        navigation.pushOnCoaches(CoachingDestination.schedule)
        navigation.selectedTab = .home
        navigation.isProfilePresented = true

        navigation.showCoaches(.mySessions, pushing: session)

        #expect(navigation.selectedTab == .coaches && navigation.coachesSegment == .mySessions)
        #expect(navigation.coachesPath == NavigationPath([session]) && !navigation.isProfilePresented)
        #expect(navigation.coachesStack == 1 && navigation.coachesLanding == 1 && navigation.keepsTabBarWhole)
        #expect(navigation.coachesPagePath.holdsPages && navigation.coachesPagePath.landing == AnyHashable(session))
    }

    /// The record is of the path as the landing left it: a page pushed over the landed one ends it, and so
    /// does the way back to the root.
    @Test func theLandedPageIsRecordedOnlyWhileThePathIsTheLandings() {
        let session = SessionDestination(bookingID: "b1", role: .booker)
        navigation.showCoaches(.mySessions, pushing: session)

        navigation.pushOnCoaches(CoachDestination(id: "coach-1"))
        #expect(navigation.coachesPagePath.landing == nil && navigation.coachesPagePath.holdsPages)
        navigation.coachesPath.removeLast()
        #expect(navigation.coachesPath == NavigationPath([session]) && navigation.coachesPagePath.landing == nil)

        navigation.showCoaches(.mySessions, pushing: session)
        #expect(navigation.coachesPagePath.landing == AnyHashable(session) && navigation.coachesStack == 1)
        navigation.coachesPath = NavigationPath()
        #expect(navigation.coachesPagePath.landing == nil && !navigation.coachesPagePath.holdsPages)
    }

    /// A landing on the page that already stands alone over the root shows it: no other stack, nothing pushed
    /// over itself, the root's scroll view left alone; only the tab, the pane under it and the sheets move.
    @Test func aLandingOnThePageThatStandsShowsItAndPushesNothing() {
        let session = SessionDestination(bookingID: "b1", role: .coach)
        navigation.showCoaches(.mySessions, pushing: session)
        navigation.selectedTab = .home
        navigation.isProfilePresented = true

        navigation.showCoaches(.coaching, pushing: SessionDestination(bookingID: "b1", role: .coach))

        #expect(navigation.selectedTab == .coaches && navigation.coachesSegment == .coaching)
        #expect(navigation.coachesPath == NavigationPath([session]) && !navigation.isProfilePresented)
        #expect(navigation.coachesStack == 0 && navigation.coachesLanding == 1)

        navigation.showCoaches(.coaching, pushing: SessionDestination(bookingID: "b2", role: .coach))
        #expect(navigation.coachesStack == 1 && navigation.coachesLanding == 2, "another page is a landing")
        #expect(navigation.coachesPath == NavigationPath([SessionDestination(bookingID: "b2", role: .coach)]))
    }

    /// What the page that stands opens (a session's conversation) is pushed on the path, so a landing on that
    /// page finds a path that moved on and lands anew: the page alone over its pane, the conversation gone.
    @Test func aLandingOnAPageCoveredByWhatItPushedLandsAnew() {
        let session = SessionDestination(bookingID: "b1", role: .booker)
        navigation.showCoaches(.mySessions, pushing: session)
        navigation.showCoaches(.mySessions, pushing: session)
        #expect(navigation.coachesStack == 0 && navigation.coachesLanding == 1, "a page that stands alone is shown as it is")

        navigation.pushOnCoaches(ChatDestination(group: .conversationFixture()))
        #expect(navigation.coachesLanded == nil && navigation.coachesPath.count == 2)

        navigation.showCoaches(.mySessions, pushing: session)
        #expect(navigation.coachesStack == 1 && navigation.coachesLanding == 2, "a path that moved on is landed on anew")
        #expect(navigation.coachesPath == NavigationPath([session]))
    }

    /// Nothing moves in a build without the tab, and nothing is recorded.
    @Test func aLandingWithAPageMovesNothingInABuildWithoutTheTab() {
        let withoutCoaches = AppNavigation(tabs: AppTab.shown(coaches: false, chat: true))
        withoutCoaches.isProfilePresented = true

        withoutCoaches.showCoaches(.mySessions, pushing: SessionDestination(bookingID: "b1", role: .booker))

        #expect(withoutCoaches.selectedTab == .explore && withoutCoaches.coachesPath.isEmpty)
        #expect(withoutCoaches.coachesPagePath.landing == nil && withoutCoaches.isProfilePresented)
        #expect(withoutCoaches.coachesSegment == .find && withoutCoaches.coachesLanding == 0)
    }

    @Test func everyRouteThatLowersTheProfileSheetLowersTheReview() throws {
        var lowered = 0
        navigation.lowersReviewSheet = { lowered += 1 }
        let routes: [(String, () -> Void)] = [
            ("a page on Home", { navigation.openInHome("page") }),
            ("a page on Chats", { navigation.openInChat("page") }),
            ("a chat", { navigation.open(chat: .fixture()) }),
            ("the inbox", { navigation.openInbox() }),
            ("a notification's page", { navigation.openFromNotification("page") }),
            ("a landing on Coaches", { navigation.showCoaches(.mySessions) }),
            ("a landing on Coaches with a page", { navigation.showCoaches(.mySessions, pushing: "page") }),
            ("a landing on the page that stands", { navigation.showCoaches(.mySessions, pushing: "page") }),
        ]
        for (index, route) in routes.enumerated() {
            navigation.isProfilePresented = true
            route.1()
            #expect(lowered == index + 1 && !navigation.isProfilePresented, "\(route.0)")
        }

        let router = InviteLinkRouter(navigation: navigation, logger: logger, takesLinks: true)
        navigation.isProfilePresented = true
        router.receive(try #require(GroupChatInviteLink.url(carrying: GroupChatInviteLink.fixtureToken)))
        #expect(lowered == routes.count + 1 && !navigation.isProfilePresented, "an invite link")
    }

    // MARK: The become-a-coach flow asked for from elsewhere

    /// The profile's row asks through the navigation, as a shortcut asks Explore for a create: the Coaches root is
    /// shown on Find, whatever stood on the tab, and the root takes the ask once.
    @Test func askingForTheCoachFlowLandsOnFindAndIsTakenOnce() {
        navigation.showCoaches(.coaching)
        navigation.pushOnCoaches(CoachDestination(id: "coach-1"))
        navigation.selectedTab = .home
        #expect(!navigation.pendingCoachWizard && !navigation.takeCoachWizard(), "nothing was asked for")

        navigation.requestCoachWizard()
        #expect(navigation.pendingCoachWizard && navigation.selectedTab == .coaches)
        #expect(navigation.coachesSegment == .find && navigation.coachesPath.isEmpty)

        let taken = navigation.takeCoachWizard()
        #expect(taken && !navigation.pendingCoachWizard)
        #expect(!navigation.takeCoachWizard(), "taken once")
    }

    /// The ask is the caller's: the next session starts without it. A build without the tab takes none.
    @Test func theAskGoesWithTheSessionAndABuildWithoutTheTabTakesNone() {
        navigation.requestCoachWizard()
        navigation.sessionDidEnd()
        #expect(!navigation.pendingCoachWizard)

        let withoutCoaches = AppNavigation(tabs: AppTab.shown(coaches: false, chat: true))
        withoutCoaches.requestCoachWizard()
        #expect(!withoutCoaches.pendingCoachWizard && withoutCoaches.selectedTab == .explore)
    }

    /// Asked on the profile sheet: the sheet goes down first and the root is asked once it has gone, since the
    /// root presents the flow and cannot under a sheet that is still on its way down.
    @Test func anAskMadeOnTheProfileWaitsForTheSheetToHaveGone() async {
        let clock = HeldSleep()
        let navigation = AppNavigation { [clock] in try await clock.sleep(for: $0) }
        navigation.selectedTab = .home
        navigation.isProfilePresented = true

        let asked = Task { await navigation.requestCoachWizardFromProfile() }
        await settle { clock.held.contains(AppConfig.Shell.profileDismissalWait) }
        await drain()
        #expect(!navigation.isProfilePresented && !navigation.pendingCoachWizard && navigation.selectedTab == .home)

        navigation.profileDidDismiss()
        await asked.value
        await settle { clock.held.isEmpty }

        #expect(navigation.pendingCoachWizard && navigation.selectedTab == .coaches && navigation.coachesSegment == .find)
    }

    /// The session ended while the sheet went down: the ask went with it.
    @Test func anAskMadeOnTheProfileIsDroppedWhenTheSessionEndsMeanwhile() async {
        let clock = HeldSleep()
        let navigation = AppNavigation { [clock] in try await clock.sleep(for: $0) }
        navigation.isProfilePresented = true

        let asked = Task { await navigation.requestCoachWizardFromProfile() }
        await settle { clock.held.contains(AppConfig.Shell.profileDismissalWait) }
        await drain()
        navigation.sessionDidEnd()
        await asked.value
        await settle { clock.held.isEmpty }

        #expect(!navigation.pendingCoachWizard && navigation.selectedTab == .explore)
    }

    /// Through the composition root: the root's door takes the ask and opens the flow for the mock caller, who is
    /// no coach, and shows the mock coach their pane.
    @Test func theAskOpensTheFlowForACallerWhoIsNoCoachAndThePaneForACoach() async {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myCoach.loadIfStale()
        let door = dependencies.makeCoachDoor()

        dependencies.navigation.requestCoachWizard()
        door.recall()
        door.settle()
        #expect(door.sheet == .wizard && door.wizard != nil && dependencies.navigation.coachesSegment == .find)
        #expect(door.placement == .card, "and Find offers them the card")

        let asCoach = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        await asCoach.myCoach.loadIfStale()
        let coachDoor = asCoach.makeCoachDoor()
        asCoach.navigation.requestCoachWizard()
        coachDoor.recall()
        coachDoor.settle()
        #expect(coachDoor.sheet == nil && coachDoor.placement == .hidden)
        #expect(asCoach.navigation.coachesSegment == .coaching && !asCoach.navigation.pendingCoachWizard)
    }

    /// Through the composition root: with the coach stored the caller stands on the Coaching pane, under the
    /// flow's end, and "Block single days" leaves the end for the schedule over that pane.
    @Test func theNewCoachsEndLeadsOnToTheScheduleOverTheCoachingPane() async {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myCoach.loadIfStale()
        let wizard = dependencies.makeCoachWizardModel()
        wizard.editor.draft.toggle(.tennis)
        wizard.editor.draft.displayName = "Ada Lovelace"
        wizard.editor.draft.headline = "Club coach for adults"
        wizard.editor.draft.put(CoachOffer(name: "Lesson", minutes: 60))
        wizard.editor.draft.venueName = "Tennisplätze Monbijoupark"
        wizard.editor.draft.area.pickSpot(AppConfig.Location.mockCenter)

        await wizard.submit()
        #expect(wizard.isDone && !wizard.isLeaving && wizard.path.last == .done)
        #expect(dependencies.navigation.coachesSegment == .coaching && dependencies.navigation.coachesPath.isEmpty)

        wizard.finish(.schedule)
        #expect(wizard.isLeaving && dependencies.navigation.coachesPath.count == 1)
        #expect(dependencies.navigation.selectedTab == .coaches && dependencies.navigation.coachesSegment == .coaching)
    }

    /// Through the composition root: a review that is up goes down when a notification's page is shown, and the
    /// session stays asked about.
    @Test func aReviewThatIsUpGoesDownForAScreenShownUnderIt() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myBookings.loadIfStale()
        let session = try #require(dependencies.myBookings.bookings.first { $0.canReview })
        dependencies.reviewPrompt.open(session)
        #expect(dependencies.reviewPrompt.presented == session)

        dependencies.navigation.openFromNotification("a game")

        #expect(dependencies.reviewPrompt.presented == nil)
    }
}
