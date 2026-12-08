import SwiftUI
import Testing
@testable import lily

@MainActor
struct AppNavigationTests {
    @Test func startsOnExploreWithEmptyStacks() {
        let navigation = AppNavigation()
        #expect(navigation.selectedTab == .explore)
        #expect(navigation.homePath.isEmpty && navigation.chatPath.isEmpty)
        #expect(!navigation.isProfilePresented, "the profile sheet starts down")
    }

    /// A push from a group detail or an accepted invite must show the tab too, or the pushed screen stays out of sight.
    @Test func openingInHomeOrInChatSelectsTheTabAndPushes() {
        let navigation = AppNavigation()

        navigation.openInHome("destination")
        #expect(navigation.selectedTab == .home && navigation.homePath.count == 1)

        navigation.openInChat("destination")
        #expect(navigation.selectedTab == .chat && navigation.chatPath.count == 1 && navigation.homePath.count == 1)
    }

    /// A screen asked for from inside the profile sheet (a create from a group's detail there, a chat's system row)
    /// lands on a tab under it: the sheet yields, or the push happens out of sight.
    @Test func openingAScreenOnATabTakesTheProfileSheetDown() {
        let navigation = AppNavigation()

        navigation.isProfilePresented = true
        navigation.openInHome("destination")
        #expect(!navigation.isProfilePresented && navigation.selectedTab == .home)

        navigation.isProfilePresented = true
        navigation.openInChat("destination")
        #expect(!navigation.isProfilePresented && navigation.selectedTab == .chat)
    }

    @Test func poppingToRootEmptiesOneStackAndLeavesTheOther() {
        let navigation = AppNavigation()
        navigation.openInHome("one")
        navigation.openInHome("two")
        navigation.openInChat("three")

        navigation.popHomeToRoot()
        #expect(navigation.homePath.isEmpty && navigation.chatPath.count == 1)

        navigation.popChatToRoot()
        #expect(navigation.chatPath.isEmpty && navigation.selectedTab == .chat)
    }

    /// A group opens its detail on Home; its chat lives on the Chats tab (debug builds have chat on).
    @Test func aGroupOpensOnHomeAndItsChatOnTheChatsStack() {
        let navigation = AppNavigation()

        navigation.open(group: .fixture(id: "a"))
        #expect(navigation.selectedTab == .home && navigation.homePath.count == 1)

        navigation.open(chat: .fixture(id: "b"))
        #expect(navigation.selectedTab == .chat && navigation.chatPath.count == 1 && navigation.homePath.count == 1)
    }

    /// A created game opens its detail on Home, the same landing a new group or tournament gets.
    @Test func anEventOpensItsDetailOnHome() {
        let navigation = AppNavigation()

        navigation.open(event: .fixture(id: "e1"))

        #expect(navigation.selectedTab == .home && navigation.homePath.count == 1)
    }

    @Test func tabsAreInBarOrder() {
        #expect(AppTab.allCases == [.home, .explore, .coaches, .chat], "the profile is no tab; the corner button presents it")
        #expect(AppTab.shown == AppTab.allCases, "every feature is on, so every tab is drawn")
    }

    /// A tab behind a flag that is off is left out and the rest keep their order, so the shortcuts never skip a number.
    @Test func aTabBehindAFlagThatIsOffIsNotShown() {
        #expect(AppTab.shown(coaches: false, chat: true) == [.home, .explore, .chat])
        #expect(AppTab.shown(coaches: true, chat: false) == [.home, .explore, .coaches])
        #expect(AppTab.shown(coaches: false, chat: false) == [.home, .explore])
    }

    /// On a regular width the Chats tab is a split view: a room or the inbox is selected into its detail column,
    /// never pushed, and the detail stack is emptied first so a screen pushed over the previous room cannot hide it.
    @Test func withSplitChatsARoomAndTheInboxAreSelectedNotPushed() {
        let navigation = AppNavigation()
        navigation.usesSplitChats = true
        navigation.openInChat("a screen over the previous room")

        navigation.open(chat: .fixture(id: "b"))
        #expect(navigation.selectedTab == .chat)
        #expect(navigation.selectedConversation == .room(id: "b"))
        #expect(navigation.chatPath.isEmpty)

        navigation.openInbox()
        #expect(navigation.selectedConversation == .inbox && navigation.chatPath.isEmpty)
    }

    /// On a compact width nothing is selected; the inbox and the room are pushed as before.
    @Test func withoutSplitChatsTheInboxIsPushedAndNothingIsSelected() {
        let navigation = AppNavigation()

        navigation.openInbox()
        #expect(navigation.selectedTab == .chat && navigation.chatPath.count == 1)
        #expect(navigation.selectedConversation == nil)
    }

    /// A shortcut's create shows Explore and parks the intent for its screen to present; Explore clears it.
    @Test func aCreateRequestSelectsExploreAndKeepsTheIntent() {
        let navigation = AppNavigation()
        navigation.selectedTab = .home

        navigation.requestCreate(.group)
        #expect(navigation.selectedTab == .explore && navigation.pendingCreate == .group)
    }

    /// A restored user lands on their groups and games; a guest or nobody on the games the landing promised.
    @Test func aLaunchStartsSignedInUsersOnHomeAndEveryoneElseOnExplore() {
        #expect(AppNavigation.startTab(for: .signedIn(TestFixtures.user)) == .home)
        #expect(AppNavigation.startTab(for: .guest) == .explore)
        #expect(AppNavigation.startTab(for: .signedOut) == .explore)
    }

    /// What a notification or the inbox opens lands on the Chats stack, and on Home while chat is switched off.
    @Test func openFromNotificationFollowsTheChatFlag() {
        let navigation = AppNavigation()

        navigation.openFromNotification("x")

        if AppConfig.FeatureFlags.chat {
            #expect(navigation.selectedTab == .chat)
            #expect(navigation.chatPath.count == 1 && navigation.homePath.isEmpty)
        } else {
            #expect(navigation.selectedTab == .home)
            #expect(navigation.homePath.count == 1 && navigation.chatPath.isEmpty)
        }
    }

    /// A request just sent lands on the Coaches root with My sessions showing, whatever was pushed there.
    @Test func showCoachesLandsOnTheRootWithTheSegment() {
        let navigation = AppNavigation()
        navigation.selectedTab = .home
        navigation.coachesPath.append("coach")
        navigation.coachesPath.append("schedule")
        navigation.isProfilePresented = true

        navigation.showCoaches(.mySessions)

        #expect(navigation.selectedTab == .coaches && navigation.coachesPath.isEmpty)
        #expect(navigation.coachesSegment == .mySessions && !navigation.isProfilePresented)
        #expect(navigation.coachesLanding == 1, "the root is told to show the pane from its top")
        navigation.coachesSegment = .find
        #expect(navigation.coachesLanding == 1, "a pane picked on the root is no landing")
    }

    /// A landing that left pushed pages behind starts a new stack, whose root comes up at rest; one on a root
    /// that was already on top keeps the stack, and whatever that root presents.
    @Test func aLandingOverPushedPagesStartsANewStack() {
        let navigation = AppNavigation()
        navigation.showCoaches(.coaching)
        #expect(navigation.coachesStack == 0 && navigation.coachesLanding == 1)

        navigation.coachesPath.append("coach")
        navigation.showCoaches(.mySessions)
        #expect(navigation.coachesStack == 1 && navigation.coachesLanding == 2 && navigation.coachesPath.isEmpty)
    }

    /// A landing shows the tab bar whole until the landed root is scrolled, the tab is left or the session ends.
    @Test func aLandingKeepsTheTabBarWholeUntilTheRootIsScrolled() {
        let navigation = AppNavigation()
        #expect(!navigation.keepsTabBarWhole)

        navigation.showCoaches(.mySessions)
        #expect(navigation.keepsTabBarWhole)
        navigation.selectedTab = .coaches
        #expect(navigation.keepsTabBarWhole, "the same tab picked again is no leave")
        navigation.letTabBarMinimize()
        #expect(!navigation.keepsTabBarWhole)

        navigation.showCoaches(.mySessions)
        navigation.selectedTab = .home
        #expect(!navigation.keepsTabBarWhole, "another tab's bar minimises as ever")

        navigation.showCoaches(.mySessions)
        navigation.sessionDidEnd()
        #expect(!navigation.keepsTabBarWhole)
    }

    /// The pushed screens were the previous user's; the next one starts where a guest does.
    @Test func signOutResetsTheTabAndTheStacks() {
        let navigation = AppNavigation()
        navigation.open(group: .fixture(id: "a"))
        navigation.open(chat: .fixture(id: "a"))
        navigation.explorePath.append("event")
        navigation.coachesPath.append("coach")

        navigation.usesSplitChats = true
        navigation.open(chat: .fixture(id: "b"))
        navigation.requestCreate(.game)
        navigation.isProfilePresented = true

        navigation.sessionDidEnd()

        #expect(navigation.selectedTab == .explore)
        #expect(navigation.homePath.isEmpty && navigation.chatPath.isEmpty && navigation.explorePath.isEmpty)
        #expect(navigation.coachesPath.isEmpty && navigation.coachesSegment == .find)
        #expect(navigation.selectedConversation == nil && navigation.pendingCreate == nil)
        #expect(!navigation.isProfilePresented, "the profile sheet never survives into the next session")
    }

    /// A restore that signed the user in lands on Home, their start tab, whatever showed before.
    @Test func aRestoreThatSignsInLandsOnHome() {
        let navigation = AppNavigation()

        navigation.sessionDidRestore()

        #expect(navigation.selectedTab == .home && navigation.shellGeneration == 0)
    }

    /// The root keys the shell on the generation: each sign-out builds a new one under the landing, and nothing else does
    /// (a tab bar built while the shell is on screen slides in from the first tab and draws heavy glyphs).
    @Test func onlyASignOutStartsANewShellGeneration() {
        let navigation = AppNavigation()
        navigation.open(group: .fixture(id: "a"))
        navigation.requestCreate(.game)
        navigation.isProfilePresented = true
        #expect(navigation.shellGeneration == 0)

        navigation.sessionDidEnd()
        navigation.sessionDidEnd()

        #expect(navigation.shellGeneration == 2)
    }

    /// Through the composition root: a sign-out must reach the navigation like every other per-user state.
    @Test func signOutResetsTheShellThroughTheSessionController() async {
        let dependencies = AppDependencies.makeDefault(arguments: [AppConfig.LaunchArguments.resetSession,
                                                                   AppConfig.LaunchArguments.mockAuth,
                                                                   AppConfig.LaunchArguments.mockEvents],
                                                       defaults: makeTestDefaults())
        await dependencies.sessionController.signIn(with: .apple)
        dependencies.navigation.open(chat: .fixture(id: MockGroupFixtures.kickersID))
        #expect(dependencies.navigation.selectedTab == .chat && dependencies.navigation.chatPath.count == 1)

        await dependencies.sessionController.signOut()

        #expect(dependencies.navigation.selectedTab == .explore && dependencies.navigation.chatPath.isEmpty)
    }
}
