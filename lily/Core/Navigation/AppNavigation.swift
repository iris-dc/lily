import Observation
import SwiftUI

/// The shell's navigation state: the selected tab, the paths of the tabs' stacks, the Coaches root's segment, and on a
/// regular width the conversation the Chats split view shows. Anything that opens a screen from elsewhere (a group detail's "Open chat",
/// an accepted invite, a system row's game, a keyboard shortcut) selects a tab and goes through it, so the tab bar and
/// the stack roots are the only views that bind to it. Reset on sign-out like every per-user state, or the next user
/// would land on the previous one's pushed screens.
@Observable
final class AppNavigation: SessionObserver {
    @ObservationIgnored private let sleep: Sleep
    /// The tabs the shell draws; a route to one that is switched off in this build goes nowhere.
    @ObservationIgnored private let tabs: [AppTab]
    /// Lowers what the shell presents over its tabs beside the profile sheet (the review of a session), set once
    /// by the composition root: whatever lowers the one lowers the other.
    @ObservationIgnored var lowersReviewSheet: () -> Void = {}
    /// Lowers the sheets of a session request and of "Get a pack", which the Coaches tab presents over its
    /// stack, set once by the composition root: they yield with the shell's own sheets, or the screen shown
    /// would land out of sight under them.
    @ObservationIgnored var lowersRequestSheets: () -> Void = {}

    init(sleep: @escaping Sleep = systemSleep, tabs: [AppTab] = AppTab.shown) {
        self.sleep = sleep
        self.tabs = tabs
    }

    var selectedTab: AppTab = .explore {
        didSet { if selectedTab != oldValue { keepsTabBarWhole = false } }
    }
    var homePath = NavigationPath()
    var chatPath = NavigationPath() {
        // A stack shorter than the one with the chat on top no longer holds that chat.
        didSet { pushedChats.removeAll { $0.path.count > chatPath.count } }
    }
    /// The chats this model pushed onto the Chats stack, each with the stack as it stood with the chat on top: a
    /// stack's top cannot be read back, and a chat whose stack is the current one is its top.
    private var pushedChats: [(id: String, path: NavigationPath)] = []
    /// Explore's stack, bound so its root can fade the tab bar with a detail's push (`animatesTabBar`); nothing
    /// routes here from elsewhere — Explore pushes value links only.
    var explorePath = NavigationPath()
    /// The Coaches stack, bound for the same fade; a coach's page and what it opens are pushed here by value. What
    /// a pane of the root opens over itself is pushed here too (`pushOnCoaches`), never by an item binding: a
    /// landing reads from this path whether the root is on top.
    var coachesPath = NavigationPath() {
        // A path that moved on is no longer the one the landing left.
        didSet { if let coachesLanded, coachesLanded.path != coachesPath { self.coachesLanded = nil } }
    }
    /// The page a landing left alone on the Coaches path (`showCoaches(_:pushing:)`), with the path as it stood
    /// then: a path's entries cannot be read back, and a path that still is this one holds that page and no other.
    var coachesLanded: (page: AnyHashable, path: NavigationPath)?
    /// Which pane the Coaches root shows. Kept here, not in the view, so whatever sends the user to the tab can
    /// name the pane, and the next user starts on Find.
    var coachesSegment: CoachesSegment = .find {
        // Another pane is not the one a landing was made for.
        didSet { if coachesSegment != oldValue { coachesLandedFor = nil } }
    }
    /// The request the landing on My sessions was made for (`landOnCoaches(_:for:)`), until the pane has shown
    /// its card; `nil` after any other landing, which scrolls nowhere.
    var coachesLandedFor: SentRequest?
    /// Counts the landings on the Coaches root asked for from elsewhere (`showCoaches(_:)`). The root keys its
    /// scroll view on it, so a landing shows the pane from its top, however far the root was scrolled before.
    var coachesLanding = 0
    /// Counts the landings that left pushed pages behind. The tab keys its stack on it: a root whose scroll view
    /// is replaced under a pushed page comes back with the title it was left with, small over a list at its top.
    var coachesStack = 0
    /// Whether the tab bar stays whole: a landing shows a root at rest, and a bar the list before had minimised
    /// would stay a circle over it. Let go by the landed root's next scroll and by a change of tab.
    var keepsTabBarWhole = false
    /// Whether the Chats tab draws the split view (regular width), where a room is selected rather than pushed. The
    /// shell keeps it in step with the window's layout; the model stays ignorant of size classes.
    var usesSplitChats = false
    /// The split view's detail: the inbox, a room, or nothing yet. Unused on a compact width.
    var selectedConversation: ConversationSelection?
    /// A create asked for by a shortcut, waiting for Explore to present its sheet.
    var pendingCreate: CreateIntent?
    /// The become-a-coach flow asked for from outside the Coaches tab, waiting for that tab to present it.
    var pendingCoachWizard = false
    /// Whether the profile sheet is up, presented once from the shell root (`MainTabView`); the corner button on every
    /// tab root sets it. Cleared with the session like every per-user state, and by whatever shows a screen under it
    /// (a push onto a tab, an invite link's sheet; `lowerShellSheets()`): an ancestor cannot present over a live
    /// descendant presentation.
    var isProfilePresented = false {
        // Raised again before it had gone: the dismissal that was waited for will not be told.
        didSet { if isProfilePresented { profileSettled() } }
    }
    /// The Premium offer the shell's cover is up for; see `AppNavigation+Premium.swift`.
    var premiumOffer: PremiumOffer?
    /// The offer was closed by "See my profile": the profile is raised once the cover has gone.
    @ObservationIgnored var showsProfileAfterOffer = false
    /// The profile sheet or the Premium cover stands over the tabs: what is asked of a tab would land under it.
    var holdsShellSheet: Bool { isProfilePresented || premiumOffer != nil }
    /// Whether the landing is drawn over the shell ahead of the session's end (`leaveShell()`): the root reads it,
    /// and nothing reaches the shell meanwhile.
    private(set) var isLeavingShell = false
    /// Whether the sheet was asked down by `closeProfile()` and has not yet gone.
    @ObservationIgnored private var isProfileClosing = false
    /// Who waits for the profile sheet to have gone (`closeProfile()`).
    @ObservationIgnored private var profileWaiters: [CheckedContinuation<Void, Never>] = []
    /// Counts the sessions that ended. The root keys the shell on it, so a sign-out takes the shell away as it was
    /// (the crossfade never shows its screens turning into a guest's) and a new one is built under the landing.
    private(set) var shellGeneration = 0

    /// For a sign-out asked for inside the app, run beside the session's last word: the profile sheet goes down and
    /// the landing fades in over the shell as it stands, and this returns once the sheet has gone and the fade has
    /// run, so the session ends out of sight. Ended in view, the shell empties in one frame under a landing that
    /// has only begun to fade in.
    func leaveShell() async {
        isLeavingShell = true
        async let lowered: Void = closeProfile()
        try? await sleep(.seconds(DesignTokens.Duration.landingFade))
        await lowered
    }

    /// The sign-out is over, however it ended: one that stood down leaves the shell in view.
    func shellLeaveDidSettle() {
        isLeavingShell = false
    }

    /// Lowers the profile sheet and returns once it has gone, or at once with no sheet up: a session ended under
    /// the sheet tears it down in one frame. The wait is bounded, since a sign-out must never hang on a view's
    /// callback.
    func closeProfile() async {
        guard isProfilePresented || isProfileClosing else { return }
        isProfileClosing = true
        isProfilePresented = false
        do {
            try await Deadline.within(AppConfig.Shell.profileDismissalWait, sleep: sleep) { [weak self] in
                await self?.profileGone()
            }
        } catch {
            // Never told: the wait is over for everyone, not only for this caller.
            profileSettled()
        }
    }

    /// The profile sheet has finished going away (its `onDismiss`).
    func profileDidDismiss() {
        profileSettled()
    }

    private func profileGone() async {
        guard isProfileClosing else { return }
        await withCheckedContinuation { profileWaiters.append($0) }
    }

    /// The sheet is down, or up again: either way nobody waits any longer.
    private func profileSettled() {
        isProfileClosing = false
        let waiters = profileWaiters
        profileWaiters = []
        waiters.forEach { $0.resume() }
    }

    /// The shell's own sheets (the profile, the review of a session), its Premium cover and the sheet of a session
    /// request yield to a screen shown under or beside them: one asked for from inside the profile, a
    /// notification's page or an invite link's sheet would otherwise land out of sight or wait behind them.
    func lowerShellSheets() {
        isProfilePresented = false
        premiumOffer = nil
        showsProfileAfterOffer = false
        lowersReviewSheet()
        lowersRequestSheets()
    }

    /// Whether the shell draws `tab` in this build.
    func shows(_ tab: AppTab) -> Bool {
        tabs.contains(tab)
    }

    /// Shows the Home tab with `destination` pushed onto its stack; the shell's sheets yield.
    func openInHome(_ destination: some Hashable) {
        lowerShellSheets()
        selectedTab = .home
        homePath.append(destination)
    }

    /// Shows the Chats tab with `destination` pushed onto its stack (the detail column's stack on a regular width);
    /// the shell's sheets yield here too.
    func openInChat(_ destination: some Hashable) {
        lowerShellSheets()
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
            lowerShellSheets()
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
        profileSettled()
        isLeavingShell = false
        shellGeneration += 1
        selectedTab = .explore
        selectedConversation = nil
        pendingCreate = nil
        pendingCoachWizard = false
        isProfilePresented = false
        (premiumOffer, showsProfileAfterOffer) = (nil, false)
        popHomeToRoot()
        popChatToRoot()
        popExploreToRoot()
        popCoachesToRoot()
        coachesSegment = .find
        keepsTabBarWhole = false
    }

    /// Shows the Chats tab with the detail column at its root on `selection`; a screen pushed over the previous
    /// conversation would otherwise hide the new one.
    private func select(_ selection: ConversationSelection) {
        lowerShellSheets()
        selectedTab = .chat
        popChatToRoot()
        selectedConversation = selection
    }
}
