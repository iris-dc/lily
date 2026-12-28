> History, not a contract: the contract of `lily/Core/Navigation` as it stood on 2026-12-26, an append-only history kept for its reasons and dates; superseded entries are NOT marked reliably.
> The present contract is `docs/egm/lily/Core/Navigation/EGM.md`.

# Navigation

Source: `lily/Core/Navigation/`

## Overview

The shell's navigation state in one observable object: the selected tab, the `NavigationPath` of the Home, Chats
and Explore stacks (Explore's bound 2026-11-24 so its root can fade the tab bar with a pushed detail; nothing
routes through it from elsewhere) and, since 2026-12-06 (slice Y2 of the coaches plan), of the Coaches stack with
the pane its root shows (`coachesSegment`) and, since 2026-12-07 (slice Y3), the way to land on that root from
elsewhere (`showCoaches(_:)`, counted in `coachesLanding`; since slice Y5 of the same day a landing that left
pushed pages behind is also counted in `coachesStack`, and a landing keeps the tab bar whole until the landed
root is scrolled, `keepsTabBarWhole`; since 2026-12-11 a landing may leave one page over the root,
`showCoaches(_:pushing:)`, which is recorded in `coachesLanded` and told to the stack as `coachesPagePath`; since
2026-12-11 (Phase 2) the conversation a session's page or a coach's page opens is pushed on the path too, so a
landing tells a page that stands alone from one that is covered by the path alone), since
2026-12-11 the become-a-coach flow asked for from outside the Coaches tab (`pendingCoachWizard`, parked by
`requestCoachWizard()` and taken by the tab), on a regular width the conversation the Chats split view shows, whether the
profile sheet is up (2026-11-07, the relocation contract), since 2026-12-07 the tabs this build draws
(`shows(_:)`) and the one way the shell's own sheets, the profile and the review of a session, go down for a
screen shown under or beside them (`lowerShellSheets()`), and, since 2026-12-04, the way out of the shell for a
sign-out asked for inside the app: the profile sheet lowered and the landing drawn over a shell that takes no
touches meanwhile (`isLeavingShell`) before the session ends. Anything that opens a
screen from elsewhere
(a group detail's "Open chat", an accepted invite, a tapped notification, a keyboard shortcut) selects a tab and goes
through this type, so the tab bar and the stack roots are the only views that bind to it. It observes the session so a
sign-out resets every per-user path. Since 2026-12-11 the type stands in three files: `AppNavigation.swift` (the
state and every route but the Coaches tab's), `AppNavigation+Coaches.swift` (what is pushed on the Coaches stack
and the landings on its root) and `AppNavigation+CoachWizard.swift` (the become-a-coach flow as an intent). Since
2026-12-12 (Phase 3) a fourth file, `AppNavigation+CoachesPop.swift`, holds `popCoaches(from:)`: the one way a
page on the Coaches path takes itself off it once its work is done, which the page where a session's new time is
picked uses after its proposal went (`lily/App/AppDependencies+NewTime.swift`). That page, `NewTimeDestination`,
is one more entry on the same path, pushed by the session's page it stands over.
Beside it (2026-12-02) `InviteLinkRouter` keeps the group chat invite link the
app was opened with until its sheet is done with it; the root presents the sign-in and join sheets from its state
(`lily/Features/GroupChats/Views/InviteLinkPresenter.swift`). Since 2026-12-11 (Phase 2) the directory also holds
`AssociatedLink`, the one shape of a link on the app's associated domain (`https://api.iskra.red/...`; two
domains since 2026-12-13: links are written on `https://iskra.red/...` and taken on both): what makes
a URL one of the app's own and how one is spelled, shared by the group chat invite link (`GroupChatInviteLink`) and
the link to a coach's page (`CoachShareLink`), each of which judges the path and the fragment itself. A coach's
link is not kept and has no router here: `CoachLinkRouter` (`lily/Features/Coaches/Services/CoachLinkRouter.swift`)
shows the coach's page through `showCoaches(_:pushing:)`, and the links the app is opened with reach both routers
through `AppDependencies.receiveLink(_:)` (`lily/App/AppDependencies+CoachShare.swift`), the invite links' first
(since 2026-12-18 once the launch's session check has settled, through `openLink(_:)`; see that date below).

Since 2026-12-15/16 (the improvements round; the owner, after booking a session on the committed build: "When
I book a session and press 'Done' it teleports me to the 'My sessions' window instead of smoothly hiding the
panel") the landing on the Coaches root is two calls: `landOnCoaches(_:for:)`, the landing alone with every
sheet left where it stands, and `showCoaches(_:for:)`, which lowers the shell's sheets first and then lands.
A request that went through is led on by the first, under its own sheet, which then leaves over My sessions.
A landing may be made for a request (`SentRequest`): it is kept in `coachesLandedFor` until the pane has shown
that request's card, once. The sheets of a session request and of "Get a pack", which the Coaches tab
presents above its stack, yield with the shell's own sheets: `lowerShellSheets()` also calls
`lowersRequestSheets`, set by the composition root.

Since 2026-12-18 (the fix wave before `staging` was merged into `main`) the directory has two children,
[Interfaces](./Interfaces/EGM.md) (`PlaceKeeping`, `StandingPlace`) and [Implementations](./Implementations/EGM.md)
(`ShellPlaceKeeper`, `NoPlace`): the one check around a wait whose answer opens a screen. A landing or a push
asked for before an `await` is dropped unless the caller, the shell's generation and, for a push, the place
still stand. Until then every such screen navigated unchecked after its wait, or compared the user id alone, so
one caller's page could be left on a tab for the next person to sign in. A fifth file of the type,
`AppNavigation+Place.swift`, holds what the check and the screens over the tabs read of the shell: the stack on
screen, whether the Coaches root is what the tabs show, and a landing that is made only where it does not
stand already.

Since 2026-12-19 (iskra Premium) the type also holds the Premium offer as the shell's one cover: which offer
is up (`premiumOffer`, presented by `MainTabView`), and a sixth file, `AppNavigation+Premium.swift`, with the
one way to raise it (at once, or once the profile sheet has gone where it was asked inside it), to close it,
and to raise the profile once the cover has gone.

## Interface

- `@Observable final class AppNavigation: SessionObserver` (main-actor), `init(sleep: @escaping Sleep =
  systemSleep, tabs: [AppTab] = AppTab.shown)` (`sleep` 2026-12-04: the clock behind the two waits below, so a
  test holds it; `tabs` 2026-12-07: the tabs the shell draws, `AppTab.shown` by the feature flags,
  `lily/Features/Shell/Models/AppTab.swift:AppTab`, so a test builds a model without a tab). State:
  `var selectedTab: AppTab = .explore` (since 2026-12-07, slice Y5, with a `didSet` that lets go of
  `keepsTabBarWhole` when the tab changed),
  `var homePath = NavigationPath()`, `var chatPath = NavigationPath()`, `var explorePath = NavigationPath()`
  (2026-11-24: bound by Explore's root so `animatesTabBar` can fade the bar with a pushed detail; Explore pushes
  value links only, nothing routes here from elsewhere), `var coachesPath = NavigationPath()` (2026-12-06: the
  Coaches stack, bound by `CoachesTab` for the same fade; a coach's page and what it opens are pushed there by
  value, and what a pane of the root opens over itself through `pushOnCoaches(_:)`, never by an item binding;
  since 2026-12-11 (Phase 2) the conversation a session's page or a coach's page opens goes on the path the same
  way, where those two pages pushed it in place by an item binding until then;
  since 2026-12-11 with a `didSet` that forgets `coachesLanded` once the path is no longer the one the landing
  left), `var coachesLanded: (page: AnyHashable, path: NavigationPath)?` (2026-12-11: the page a landing left
  alone on the Coaches path, with the path as it stood then; written by `showCoaches(_:pushing:)` and by that
  `didSet` alone),
  `var coachesSegment: CoachesSegment = .find` (2026-12-06: which pane the Coaches root shows, kept here
  and not in the view so whatever sends the user to the tab can name the pane; the type is
  `lily/Features/Coaches/Models/CoachesSegment.swift`), `var coachesLanding = 0` (2026-12-07,
  slice Y3: counts the landings on the Coaches root asked for from elsewhere; the root keys its scroll view on
  it), `var coachesStack = 0` (2026-12-07, slice Y5: counts the landings that left pushed pages
  behind; `CoachesTab` keys its `NavigationStack` on it), `var keepsTabBarWhole = false`
  (2026-12-07, slice Y5: whether the tab bar stays whole, read by `MainTabView` for the bar's minimize
  behaviour; the three were `private(set)` until 2026-12-11, when the methods that write them moved to the
  extension file `AppNavigation+Coaches.swift`, and still nothing outside the type writes them),
  `var usesSplitChats = false`,
  `var selectedConversation: ConversationSelection?`, `var pendingCreate: CreateIntent?`,
  `var pendingCoachWizard = false` (2026-12-11: the become-a-coach flow asked for from outside the Coaches tab,
  waiting for that tab to present it),
  `var isProfilePresented = false` (the profile sheet `MainTabView` presents; the corner button on every tab root sets
  it, 2026-11-07), `private(set) var isLeavingShell = false` (2026-12-04: whether the landing is drawn over the
  shell ahead of the session's end; the root reads it, and nothing reaches the shell meanwhile; not to be mixed up
  with `InterestsPrompt.coversShell`, which is unrelated), `private(set) var shellGeneration = 0`
  [`lily/Core/Navigation/AppNavigation.swift:AppNavigation`].
- The shell's sheets and tabs (2026-12-07; since 2026-12-15/16, the improvements round, `lowerShellSheets()`
  also calls `lowersRequestSheets`, see that round's item below; since 2026-12-19 it also clears `premiumOffer`,
  the shell's Premium cover, and `showsProfileAfterOffer`): `lowerShellSheets()`, which clears
  `isProfilePresented` and calls `lowersReviewSheet`; `@ObservationIgnored var lowersReviewSheet: () -> Void = {}`, what lowers the shell's
  second sheet (the review of a session), set once by the composition root to `ReviewPrompt.lower()`
  (`lily/App/AppDependencies+Coaches.swift`); `shows(_ tab: AppTab) -> Bool`, whether the shell draws `tab` in
  this build [`AppNavigation.swift:AppNavigation.lowerShellSheets()`,
  `AppNavigation.swift:AppNavigation.lowersReviewSheet`, `AppNavigation.swift:AppNavigation.shows(_:)`].
- Leaving the shell (2026-12-04): `leaveShell() async`, for a sign-out asked for inside the app, run beside the
  session's last word: it returns once the profile sheet has gone and the landing has faded in over the shell;
  `shellLeaveDidSettle()`, called when that sign-out is over, however it ended; `closeProfile() async`, which
  lowers the profile sheet and returns once it has gone; and `profileDidDismiss()`, the sheet's `onDismiss`,
  called by `MainTabView` [`AppNavigation.swift:AppNavigation.leaveShell()`,
  `AppNavigation.swift:AppNavigation.shellLeaveDidSettle()`, `AppNavigation.swift:AppNavigation.closeProfile()`,
  `AppNavigation.swift:AppNavigation.profileDidDismiss()`].
- Opening: `openInHome(_ destination: some Hashable)`, `openInChat(_ destination: some Hashable)`,
  `open(group: SportGroup)`, `open(event: SportEvent)` (2026-11-11, a created game's landing),
  `open(tournament: TournamentDestination)`, `open(chat group: SportGroup)`,
  `openInbox()`, `openFromNotification(_ destination: some Hashable)`, `requestCreate(_ intent: CreateIntent)`
  [`AppNavigation.swift:AppNavigation`]; `showCoaches(_ segment: CoachesSegment)` (2026-12-07, slice Y3 of the
  coaches plan; `showCoaches(_:for:)` since 2026-12-15/16, the improvements round)
  [`AppNavigation+Coaches.swift:AppNavigation.showCoaches(_:)`]; `showCoaches(_ segment:
  CoachesSegment, pushing destination: some Hashable)` (2026-12-11: the pane from its root with one page over
  it) [`AppNavigation+Coaches.swift:AppNavigation.showCoaches(_:pushing:)`]; `var coachesPagePath:
  StackPageRule.Path` (2026-12-11: what the Coaches path says to a page its stack is asked for; the type is
  `lily/Core/UI/Layout/StackPage.swift:StackPageRule.Path`)
  [`AppNavigation+Coaches.swift:AppNavigation.coachesPagePath`]; `pushOnCoaches(_ destination: some
  Hashable)` (2026-12-07: appends to `coachesPath` and nothing else)
  [`AppNavigation+Coaches.swift:AppNavigation.pushOnCoaches(_:)`]; `letTabBarMinimize()` (2026-12-07, slice
  Y5: the landed root tells the model it is being scrolled)
  [`AppNavigation+Coaches.swift:AppNavigation.letTabBarMinimize()`].
- The become-a-coach flow as an intent (2026-12-11): `requestCoachWizard()`, `requestCoachWizardFromProfile()
  async`, `takeCoachWizard() -> Bool`
  [`lily/Core/Navigation/AppNavigation+CoachWizard.swift:AppNavigation.requestCoachWizard()`,
  `AppNavigation+CoachWizard.swift:AppNavigation.requestCoachWizardFromProfile()`,
  `AppNavigation+CoachWizard.swift:AppNavigation.takeCoachWizard()`].
- Resetting: `popHomeToRoot()`, `popChatToRoot()`, `popExploreToRoot()` (2026-11-24), `popCoachesToRoot()`
  (2026-12-06; in the extension file since 2026-12-11)
  [`AppNavigation.swift:AppNavigation.popHomeToRoot()`,
  `AppNavigation+Coaches.swift:AppNavigation.popCoachesToRoot()`].
- One page off the Coaches path (2026-12-12, Phase 3): `@discardableResult popCoaches(from standing:
  NavigationPath) -> Bool`, where `standing` is the path as it stood with the page to pop on top; it answers
  whether the page was popped
  [`lily/Core/Navigation/AppNavigation+CoachesPop.swift:AppNavigation.popCoaches(from:)`].
- Launch: `static func startTab(for state: SessionState) -> AppTab`, `static func startTab(signedIn: Bool) -> AppTab`
  [`AppNavigation.swift:AppNavigation.startTab(signedIn:)`].
- Session callbacks: `sessionDidRestore()`, `sessionDidEnd()` [`AppNavigation.swift:AppNavigation.sessionDidEnd()`].
- `@Observable final class InviteLinkRouter: SessionObserver` (main-actor, 2026-12-02)
  [`lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter`]: `init(navigation: AppNavigation, logger: any Logging, takesLinks: Bool = AppConfig.FeatureFlags.groups && AppConfig.FeatureFlags.chat)`;
  `private(set) var pending: Pending?`; `@discardableResult func receive(_ url: URL) -> Bool`;
  `needsSignIn(in state: SessionState) -> Bool`; `joinable(in state: SessionState) -> Pending?`;
  `signInDismissed(in state: SessionState)`; `drop()`; `sessionDidEnd()`.
- `nonisolated struct Pending: Identifiable, Hashable, Sendable { let id: Int; let link: GroupChatInviteLink }`
  [`lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter.Pending`].
- `nonisolated enum AssociatedLink` (2026-12-11, Phase 2)
  [`lily/Core/Navigation/AssociatedLink.swift:AssociatedLink`]: `static func parts(of url: URL) -> URLComponents?`
  (the parts of a URL that is one of the app's own links, `nil` for any other) and
  `static func url(path: String, fragment: String? = nil) -> URL?` (the link at `path` on the app's host)
  [`AssociatedLink.swift:AssociatedLink.parts(of:)`, `AssociatedLink.swift:AssociatedLink.url(path:fragment:)`].
  Its constants are `AppConfig.AssociatedLinks`: `scheme` (`"https"`), `host` (`"api.iskra.red"`; since
  2026-12-13 `"iskra.red"`, with `formerHost` `"api.iskra.red"` and `acceptedHosts`, both) and
  `copiedDuration` (2 s, how long Copy reads "Copied" on a sheet that hands a link out)
  [`lily/Config/AppConfig+AssociatedLinks.swift:AppConfig.AssociatedLinks`].
- **2026-12-13.** `AssociatedLink`'s two functions keep their signatures. Its constants are now
  `AppConfig.AssociatedLinks.scheme` (`"https"`), `host` (`"iskra.red"`, the host of every link the app writes),
  `formerHost` (`"api.iskra.red"`, the API's host, on which links are in people's hands: the app writes none
  there and opens each one), `acceptedHosts` (`[host, formerHost]`, the associated domains of the app's
  entitlement) and `copiedDuration` [`lily/Config/AppConfig+AssociatedLinks.swift:AppConfig.AssociatedLinks`].
- **2026-12-15/16 (improvements), the landing alone and the request's sheets.**
  `func showCoaches(_ segment: CoachesSegment, for request: SentRequest? = nil)` [`AppNavigation+Coaches.swift:AppNavigation.showCoaches(_:for:)`];
  `func landOnCoaches(_ segment: CoachesSegment, for request: SentRequest? = nil)`
  [`AppNavigation+Coaches.swift:AppNavigation.landOnCoaches(_:for:)`]; `func coachesRequestShown()` [`AppNavigation+Coaches.swift:AppNavigation.coachesRequestShown()`];
  `var coachesLandedFor: SentRequest?` [`AppNavigation.swift:AppNavigation.coachesLandedFor`]; `@ObservationIgnored var
  lowersRequestSheets: () -> Void = {}` [`AppNavigation.swift:AppNavigation.lowersRequestSheets`]. `coachesSegment` gained a
  `didSet`. `SentRequest` is `lily/Features/Coaches/Models/SentRequest.swift:SentRequest` (`.session(id:)`,
  `.pack(id:)`). `showCoaches(_:pushing:)` keeps its signature.
- **2026-12-18, what the shell shows.** `var shownPath: NavigationPath` (the stack of the tab on screen)
  [`AppNavigation+Place.swift:AppNavigation.shownPath`]; `var showsCoachesRoot: Bool` and `func showsCoachesRoot(_ segment:
  CoachesSegment) -> Bool` [`AppNavigation+Place.swift:AppNavigation.showsCoachesRoot`, `AppNavigation.showsCoachesRoot(_:)`];
  `func showCoachesRootUnlessShown(_ segment: CoachesSegment)` [`AppNavigation+Place.swift:AppNavigation.showCoachesRootUnlessShown(_:)`].
  Readers: `ShellPlaceKeeper.stand()` (`shownPath`), `CoachDoor` (`showsCoachesRoot`,
  `lily/Features/Coaches/State/CoachDoor.swift`), the become-a-coach flow's `onCoaching`
  (`showCoachesRootUnlessShown(.coaching)`, `lily/App/AppDependencies+CoachDoors.swift`).
- **2026-12-19, the Premium offer.** `var premiumOffer: PremiumOffer?` (the offer the shell's cover is up for;
  the type is `lily/Features/Premium/Models/PremiumOffer.swift:PremiumOffer`) and `@ObservationIgnored var
  showsProfileAfterOffer = false` [`AppNavigation.swift:AppNavigation.premiumOffer`,
  `AppNavigation.showsProfileAfterOffer`]. In `lily/Core/Navigation/AppNavigation+Premium.swift`: `func
  offerPremium(_ offer: PremiumOffer) async`, the one way up, `func closePremiumOffer(showingProfile: Bool =
  false)` and `func premiumOfferDidDismiss()` [`AppNavigation+Premium.swift:AppNavigation.offerPremium(_:)`,
  `AppNavigation.closePremiumOffer(showingProfile:)`, `AppNavigation.premiumOfferDidDismiss()`]. Callers of
  `offerPremium(_:)`: `HomeOverview` (its card), `UserProfileView` (another member's chip, after its small sheet
  and inside the profile sheet) and `AppDependencies.openPremiumFromProfile()` (Profile's card), the two views
  each in a `Task`. `MainTabView` holds the binding and calls the two closes;
  `AppDependencies.premiumOfferDidDismiss()`, the cover's `onDismiss`, calls `premiumOfferDidDismiss()`.
  `lowerShellSheets()` also clears `premiumOffer` and `showsProfileAfterOffer`.
- Children (2026-12-18): [Interfaces](./Interfaces/EGM.md), [Implementations](./Implementations/EGM.md).
- Since 2026-12-26: `StackPush` (`callAsFunction(_:)` appends a page to the path it was given),
  `EnvironmentValues.stackPush`, `View.pushesByValue(onto:)` [`lily/Core/Navigation/StackPush.swift:StackPush`].

## Invariants

- `openInHome` sets `selectedTab = .home` then appends to `homePath`; `openInChat` sets `.chat` then appends to
  `chatPath`; both, and the split view's `select(_:)`, first call `lowerShellSheets()` (the profile sheet since
  2026-12-01, the review with it since 2026-12-07): a screen asked
  for from inside the profile sheet (a create from a group's detail there, a chat's system row) must not land
  under it (`AppNavigationTests.openingAScreenOnATabTakesTheProfileSheetDown`); `open(group:)`, `open(event:)` and `open(tournament:)` go through `openInHome`
  [`AppNavigation.swift:AppNavigation.openInHome(_:)`, `AppNavigation.swift:AppNavigation.openInChat(_:)`].
- `lowerShellSheets()` (2026-12-07; since 2026-12-15/16, the improvements round, it also calls
  `lowersRequestSheets`, and `showCoaches(_:)` lands through `landOnCoaches(_:for:)`, which does not call it:
  see that round's items at the end of this section) is the one way a route lowers the shell's own sheets:
  it clears `isProfilePresented` and calls `lowersReviewSheet`, so whatever lowers the profile sheet lowers the review of a
  session too, which would otherwise stand over a notification's page or wait behind an invite link's sheet. Its
  callers are `openInHome`, `openInChat`, `open(chat:)` for a chat already on top, `select(_:)`, `showCoaches(_:)`,
  since 2026-12-11 `showCoaches(_:pushing:)` (through `showCoaches(_:)`, and itself for a landing on the page that
  already stands) and `InviteLinkRouter.receive(_:)`; `requestCoachWizard()` lowers them through
  `showCoaches(.find)`; `requestCreate`, `pushOnCoaches(_:)`, `closeProfile()` and `sessionDidEnd()`
  do not call it (the session's end clears the profile flag itself, and `ReviewPrompt` observes the session on its
  own). `lowersReviewSheet` is `{}` until the composition root sets it and is `@ObservationIgnored`; the review's
  log line is `ReviewPrompt.lower()`'s, not this type's (`AppNavigationCoachesTests.everyRouteThatLowersTheProfileSheetLowersTheReview`,
  `aReviewThatIsUpGoesDownForAScreenShownUnderIt`)
  [`AppNavigation.swift:AppNavigation.lowerShellSheets()`, `AppNavigation.swift:AppNavigation.lowersReviewSheet`].
- `shows(_:)` (2026-12-07) answers whether `tab` is among the `tabs` given at `init`. Inside this type
  `showCoaches(_:)` and, since 2026-12-11, `showCoaches(_:pushing:)` and `requestCoachWizard()` ask it; outside,
  `BookingNoticeOpener` and the composition root's review prompt do, and since 2026-12-11 the profile's coaching
  row (`lily/Features/Profile/Views/ProfileView.swift:ProfileView`) and Home's next-session card
  (`lily/Features/Coaches/ViewModels/HomeNextSessionViewModel.swift:HomeNextSessionViewModel`), and since
  2026-12-11 (Phase 2) the coach links' router, which takes no link in a build without the tab
  (`lily/Features/Coaches/Services/CoachLinkRouter.swift:CoachLinkRouter`)
  (`AppNavigationTests.aTabBehindAFlagThatIsOffIsNotShown` for `AppTab.shown(coaches:chat:)`,
  `CoachesFlagTests.aLandingOnATabThatIsNotThereMovesNothing`,
  `AppNavigationCoachesTests.aLandingWithAPageMovesNothingInABuildWithoutTheTab`,
  `theAskGoesWithTheSessionAndABuildWithoutTheTabTakesNone`; `CoachLinkRouterTests.aBuildWithoutCoachesTakesNoLink`)
  [`AppNavigation.swift:AppNavigation.shows(_:)`].
- `open(chat:)`: with `AppConfig.FeatureFlags.chat` off it opens the group on Home instead; with `usesSplitChats` it
  selects `.room(id: group.id)` in the split view's detail; otherwise it pushes `ChatDestination(group:)` on Chats,
  unless a chat this method pushed is still the top of the Chats stack: then it only selects the tab and lowers
  the shell's sheets, so a chat is never pushed over itself on the path. The top is known from `pushedChats`, each
  pushed chat with the path as it stood with the chat on top (a path equal to `chatPath` is the current stack),
  trimmed in `chatPath`'s `didSet` as the stack shortens (`AppNavigationChatStackTests`). A chat pushed in place by
  `chatDestination(item:)` is outside the path and outside this rule; two screens of one room keep it open because
  each holds the open room (`Core/Realtime`)
  [`AppNavigation.swift:AppNavigation.open(chat:)`, `AppNavigation.swift:AppNavigation.chatPath`].
- `openInbox()`: `.inbox` selected on a regular width, `InboxDestination()` pushed otherwise
  [`AppNavigation.swift:AppNavigation.openInbox()`].
- A split-view selection always pops the Chats stack to its root first, so a screen pushed over the previous
  conversation cannot hide the new one [`AppNavigation.swift:AppNavigation.select(_:)`].
- `openFromNotification` lands on Chats when `AppConfig.FeatureFlags.chat` is on, on Home otherwise
  [`AppNavigation.swift:AppNavigation.openFromNotification(_:)`].
- `requestCreate` selects Explore and parks the intent in `pendingCreate` for Explore to consume
  [`AppNavigation.swift:AppNavigation.requestCreate(_:)`].
- The become-a-coach flow is asked for the same way (2026-12-11). `requestCoachWizard()` returns at once in a
  build without the tab; otherwise it lands on Find (`showCoaches(.find)`: the sheets lowered, the tab selected,
  the path emptied) and sets `pendingCoachWizard`. The model presents nothing: the Coaches tab's door takes the
  intent once it is on screen (`takeCoachWizard()`, which answers whether one was waiting and leaves none
  behind) and decides what the caller gets, the flow, the sign-in sheet or the Coaching pane a coach already has
  (`lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.settle()`). `requestCoachWizardFromProfile()` is the
  ask made on the profile sheet, its one caller the profile's "Coach on iskra" row
  (`lily/Features/Profile/Views/ProfileView.swift:ProfileView`): it reads `shellGeneration`, awaits
  `closeProfile()` and asks only if the generation is still the same, so the flow is asked for once the sheet
  has gone (the tab presents it, and a presentation begun under a sheet still on its way down is refused), and a
  session that ended meanwhile took the ask with it. `sessionDidEnd()` clears `pendingCoachWizard`
  (`AppNavigationCoachesTests.askingForTheCoachFlowLandsOnFindAndIsTakenOnce`,
  `theAskGoesWithTheSessionAndABuildWithoutTheTabTakesNone`, `anAskMadeOnTheProfileWaitsForTheSheetToHaveGone`,
  `anAskMadeOnTheProfileIsDroppedWhenTheSessionEndsMeanwhile`; through the composition root
  `theAskOpensTheFlowForACallerWhoIsNoCoachAndThePaneForACoach`)
  [`AppNavigation+CoachWizard.swift:AppNavigation.requestCoachWizard()`,
  `AppNavigation+CoachWizard.swift:AppNavigation.requestCoachWizardFromProfile()`,
  `AppNavigation+CoachWizard.swift:AppNavigation.takeCoachWizard()`,
  `AppNavigation.swift:AppNavigation.pendingCoachWizard`].
- `showCoaches(_:)` (2026-12-07, slice Y3; superseded 2026-12-15/16, the improvements round, in two points:
  the landing itself is `landOnCoaches(_:for:)`, which a request that went through calls alone, and the
  schedule page's `onBooked` and the pack request's `onDone` are gone, the request sheets' hosts leading on
  instead; see that round's items at the end of this section) is the landing on the Coaches root, and every
  route to the Coaches tab ends in it: `requestCoachWizard()` (above) and `showCoaches(_:pushing:)` (the next bullet; a page that already
  stands excepted) go through it since 2026-12-11. In a build without
  the tab (`shows(.coaches)` false) it returns at once and nothing moves: not the tab, the sheets, the segment,
  the counters or the bar's flag (`CoachesFlagTests.aLandingOnATabThatIsNotThereMovesNothing`). Otherwise it
  lowers the shell's sheets (`lowerShellSheets()`), selects `.coaches`, empties `coachesPath`, sets
  `coachesSegment` to the segment given
  and increments `coachesLanding`, so the user lands on the tab's root with the named pane showing, whatever was
  pushed there; since slice Y5 it also increments `coachesStack` when the path held pages (read before the path
  is emptied) and, last, sets `keepsTabBarWhole` (their bullets below). Its callers are three closures the
  composition root wires
  (`lily/App/AppDependencies+Coaches.swift`): the schedule page's `onBooked` passes `showCoaches(.mySessions)`,
  where a request just sent takes the user (`AppDependencies.makeCoachScheduleViewModel`; since 2026-12-11
  (Phase 2) the page calls it once the request's sheet, which then says the request was sent, has closed:
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift`), and, since 2026-12-07
  (slice Y4), the become-a-coach flow's `onDone` and the coach's own schedule page's `onOpenRequest` both pass
  `showCoaches(.coaching)`: where a coach just stored, and a tap on a requested half hour, take the coach
  (`AppDependencies.makeCoachWizardModel`, `AppDependencies.makeCoachingScheduleViewModel`). Since 2026-12-11
  a fourth caller is the profile's "My coaching" row, which passes `showCoaches(.coaching)`
  (`lily/Features/Profile/Views/ProfileView.swift:ProfileView`).
  `BookingNoticeOpener.open(for:bookingID:from:tellingTheLists:)`
  (`lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener`; the last parameter since
  2026-12-11 (Phase 2), until then `open(for:bookingID:from:)`, which the protocol `BookingNoticeOpening` still
  offers for a notice that tells the lists), where a notice about a booking
  leads however it arrived (an inbox card, a tapped notification, a session's card in a conversation: the
  request's card and, since 2026-12-11 (Phase 2), the cards of what became of it), called
  this method from 2026-12-07 (slice Y5) and calls `showCoaches(_:pushing:)` since 2026-12-11 (the next
  bullet). No `open` method
  selects `.coaches`. `coachesPath` is moved by the tab's stack and its value links, since 2026-12-07 by
  `pushOnCoaches(_:)`, which appends the destination and touches nothing else (no tab, no sheet): the way a pane
  of the root opens a page over itself, and since 2026-12-11 by `showCoaches(_:pushing:)`. The callers of
  `pushOnCoaches(_:)` are the Coaching pane's `onConversation`, which pushes
  `ChatDestination(group:)` for the conversation with whoever booked
  (`AppDependencies.makeCoachingDashboardViewModel`), and, since 2026-12-11, My sessions, whose cards push the
  session's page and the conversation with its coach
  (`lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.open(_:)`,
  `MySessionsViewModel.message(_:)`), and the become-a-coach flow's `onSchedule`, which pushes
  `CoachingDestination.schedule` over the Coaching pane for a new coach who leaves the flow's end that way
  (superseded 2026-12-18: `onSchedule` is `showCoaches(.coaching, pushing: CoachingDestination.schedule)`, a
  landing, since a link or a notice may have taken the tab under the flow; see that date below)
  (`AppDependencies.makeCoachWizardModel`). Since 2026-12-11 (Phase 2) two more callers are the `onConversation`
  of a session's page and of a coach's page, each of which pushes `ChatDestination(group:)` for the conversation
  the page's Message opens
  (`lily/App/AppDependencies+Sessions.swift:AppDependencies.makeSessionPageViewModel(for:)`,
  `lily/App/AppDependencies+Coaches.swift:AppDependencies.makeCoachPageViewModel(for:)`); until then the two
  pages pushed that chat in place by an item binding (`chatDestination(item:)`), beside the path. Since
  2026-12-12 (Phase 3) one more caller is the session page's `onNewTime`, which pushes a `NewTimeDestination`
  (`lily/Features/Coaches/Models/NewTimeDestination.swift`) for the page where the session's new time is picked
  (`lily/App/AppDependencies+Sessions.swift:AppDependencies.makeSessionPageViewModel(for:)`;
  `AppDependenciesNewTimeTests.aNewTimeIsPickedOverTheSessionsPageAndTheProposalLeadsBackToIt`), so a landing
  finds that page on the path as it finds a chat. Why not an
  item binding on the root: `showCoaches(_:)`
  judges by this path whether the root is on top, and a page presented beside the path would leave a landing on
  a stack whose chat still hides the tab bar; and why not on a page over the root: `showCoaches(_:pushing:)`
  judges by the same path whether its page stands alone (the next bullet)
  (`AppNavigationCoachesTests.aPageOpenedByAPaneStandsOnThePathSoALandingStartsANewStack`,
  `theCoachingPanesChatIsPushedOnThePath`, `theNewCoachsEndLeadsOnToTheScheduleOverTheCoachingPane`; for a
  session's page through the composition root,
  `AppDependenciesSessionPageTests.aRequestOpensTheConversationWithItsCoachAndIsWithdrawnFromItsPage`; the same
  wiring of a coach's page is pinned by no test)
  [`AppNavigation+Coaches.swift:AppNavigation.pushOnCoaches(_:)`].
  `coachesSegment` is written by `showCoaches(_:)`, by `showCoaches(_:pushing:)` for a page that already stands
  (2026-12-11), by `sessionDidEnd()` and by the tab's own: the root's picker and its fallback, My sessions'
  "Find a coach" (`lily/Features/Coaches/Views`), and, since 2026-12-11, the tab's door for a caller who asks to
  become a coach and is one already (to `.coaching`; `lily/Features/Coaches/State/CoachDoor.swift:CoachDoor`)
  (`AppNavigationTests.showCoachesLandsOnTheRootWithTheSegment`)
  [`AppNavigation+Coaches.swift:AppNavigation.showCoaches(_:)`, `AppNavigation.swift:AppNavigation.coachesPath`,
  `AppNavigation.swift:AppNavigation.coachesSegment`].
- `showCoaches(_:pushing:)` (2026-12-11) lands on the Coaches root with the segment showing and `destination`
  the one page over it, whatever was pushed there, so Back leads to the pane. In a build without the tab it
  returns at once and nothing moves or is recorded
  (`AppNavigationCoachesTests.aLandingWithAPageMovesNothingInABuildWithoutTheTab`). Otherwise it is
  `showCoaches(_:)` (the sheets, the tab, the path emptied, the segment, both counters by their rules, the bar's
  flag), then the destination appended to `coachesPath`, then the record: `coachesLanded` takes the destination
  (as `AnyHashable`) and the path as it now stands. So `coachesStack` moves only when the path held pages at the
  call, and a landing over a root that was on top keeps its stack and pushes the page onto it. A destination equal to
  the page `coachesLanded` holds is not pushed over itself: the shell's sheets are lowered, the tab is selected
  and `coachesSegment` is set, and nothing else moves (no counter, no new stack, the path as it was). Such a
  page stands alone and on top (2026-12-11, Phase 2): the two kinds of page a landing leaves there, a session's
  page and a coach's page, push what they open on the path (their value links, and their conversation through
  `pushOnCoaches(_:)`, the bullet above), and a path that moved on is no longer the landing's, so a page that
  is covered is never taken for one that stands. A landing on a page its own conversation covers (a session's
  card tapped in the conversation that session's page opened) therefore lands anew: `showCoaches(_:)` starts a
  new stack, and the page is alone over its pane, the conversation gone. Until then the two pages pushed their
  conversation in place by an item binding, which the path does not hold. Its
  callers are `BookingNoticeOpener.open(for:bookingID:from:tellingTheLists:)`, which passes
  `SessionDestination(bookingID:role:)`
  over `.coaching` for a coach's notice once the caller's coach is known and over `.mySessions` otherwise,
  Home's next-session card, which passes `SessionDestination(booking:role:)` over `.mySessions`
  (`lily/Features/Coaches/ViewModels/HomeNextSessionViewModel.swift:HomeNextSessionViewModel.open(_:)`), and,
  since 2026-12-11 (Phase 2), `CoachLinkRouter.receive(_:)`, which passes `CoachDestination(id:)` over `.find`
  for a coach's share link (`CoachShareLink(url:)` read it; a guest and a signed-in caller alike, the page being
  a public read), so the coach's page stands alone over Find and Back leads to the other coaches; the same link
  handed over twice, as the system may hand one universal link over both as a URL and as a user activity, finds
  the page standing and pushes nothing (`lily/Features/Coaches/Services/CoachLinkRouter.swift:CoachLinkRouter`)
  (`AppNavigationCoachesTests.aLandingWithAPageShowsThePaneFromItsRootWithThatPageAloneOverIt`,
  `aLandingOnThePageThatStandsShowsItAndPushesNothing`, `aLandingOnAPageCoveredByWhatItPushedLandsAnew`;
  `BookingNoticeTests`, the Verification section; `CoachLinkRouterTests.aCoachLinkShowsTheCoachsPageAloneOverFind`,
  `theSameLinkAgainPushesNothingAndAnotherCoachsTakesItsPlace`)
  [`AppNavigation+Coaches.swift:AppNavigation.showCoaches(_:pushing:)`].
- `coachesLanded` (2026-12-11) is the page a landing left alone on the Coaches path, with the path as it stood
  then: a `NavigationPath`'s entries cannot be read back, and a path equal to the recorded one holds that page
  and no other. The `didSet` of `coachesPath` clears it as soon as the path is any other: a page pushed over the
  landed one, the way back to the root, a landing on the bare root, the session's end (which empties the path).
  It is not restored when the path comes back to the landed page by a pop: from the first move on, pages are
  built as before. `coachesPagePath` is what the stack's pages are judged by: `StackPageRule.Path(holdsPages:
  !coachesPath.isEmpty, landing: coachesLanded?.page)`, read by every coach destination through `StackPage`
  (`lily/Features/Coaches/Views/CoachDestinationsModifier.swift`). Why the record: a landing over pushed pages
  replaces the stack (`coachesStack`), and SwiftUI asks the new stack once for the page the old one had on top;
  with the path empty that page is not built, and with the landed page on the path only the landed page is
  (`docs/egm/lily/Core/UI/Layout/EGM.md`, `StackPageRule`)
  (`AppNavigationCoachesTests.theLandedPageIsRecordedOnlyWhileThePathIsTheLandings`;
  `StackPageRuleTests.afterALandingWithAPageTheOldTopPageIsNotBuiltAndTheLandedOneIs`,
  `aPushAfterTheLandingBuildsAsBefore`, `theLandedPageIsForgottenOnceThePathIsEmptied(by:)`;
  `BookingNoticeTests.theStackThatTakesAnothersPlaceBuildsTheSessionAndNotTheOldTopPage`)
  [`AppNavigation.swift:AppNavigation.coachesLanded`, `AppNavigation.swift:AppNavigation.coachesPath`,
  `AppNavigation+Coaches.swift:AppNavigation.coachesPagePath`].
- `coachesLanding` (2026-12-07) counts the landings on the Coaches root asked for from elsewhere. Only
  `showCoaches(_:)` moves it: a pane picked on the root (a plain write of `coachesSegment`) is no landing, nor
  is `showCoaches(_:pushing:)` for a page that already stands (2026-12-11), and
  `sessionDidEnd()` does not reset it. The Coaches root keys its scroll view on it
  (`lily/Features/Coaches/Views/CoachesView.swift`), so a landing gets a new scroll view and shows the pane from
  its top, however far the root was scrolled before. Nothing outside this type writes it (the setter is no
  longer private since 2026-12-11, the Interface section)
  (`AppNavigationTests.showCoachesLandsOnTheRootWithTheSegment`,
  `AppNavigationCoachesTests.aLandingOnThePageThatStandsShowsItAndPushesNothing`)
  [`AppNavigation.swift:AppNavigation.coachesLanding`].
- `coachesStack` (2026-12-07, slice Y5) counts the landings that left pushed pages behind: `showCoaches(_:)`
  increments it only when `coachesPath` is not empty at the call, and nothing else moves it (`sessionDidEnd()`
  does not reset it; nothing outside this type writes it). `CoachesTab` keys its `NavigationStack` on it
  (`lily/Features/Coaches/Views/CoachesTab.swift:CoachesTab`), with the tab bar's fade inside the keyed view. Why:
  a root whose scroll view is replaced (`coachesLanding`) under a pushed page comes back with the title it was
  left with, small over a list at its top, and a bar the old stack's fade had hidden stays hidden; a new stack's
  root comes up at rest under a large title. A landing on a root that was already on top keeps the stack, and
  with it whatever that root presents (`AppNavigationTests.aLandingOverPushedPagesStartsANewStack`)
  [`AppNavigation.swift:AppNavigation.coachesStack`, `AppNavigation+Coaches.swift:AppNavigation.showCoaches(_:)`].
- `keepsTabBarWhole` (2026-12-07, slice Y5) says whether the tab bar stays whole. A landing shows a root at
  rest, and a bar the list before had minimised would stay a circle over it, so `showCoaches(_:)` sets it, after
  it selected the tab: the `didSet` of `selectedTab` clears the flag whenever the tab changed, so the order
  leaves it set whichever tab the landing came from. It is let go three ways: by `letTabBarMinimize()`, which the
  Coaches root calls when the user starts to scroll it (`lily/Features/Coaches/Views/CoachesView.swift`, a
  scroll phase of `.interacting`) and which writes only when the flag is set, so an ordinary scroll writes
  nothing and invalidates no view; by a change of tab (`selectedTab`'s `didSet`; the same tab set again is no
  change and keeps it); and by `sessionDidEnd()`. Only `MainTabView` reads it, as
  `.tabBarMinimizeBehavior(.never)` while it holds and `.onScrollDown` otherwise
  (`docs/egm/lily/Features/Shell/Views/EGM.md`). Nothing outside this type writes it
  (`AppNavigationTests.aLandingKeepsTheTabBarWholeUntilTheRootIsScrolled`)
  [`AppNavigation.swift:AppNavigation.keepsTabBarWhole`,
  `AppNavigation+Coaches.swift:AppNavigation.letTabBarMinimize()`,
  `AppNavigation.swift:AppNavigation.selectedTab`].
- `popCoaches(from:)` (2026-12-12, Phase 3) removes the last entry of `coachesPath` only while the path still
  equals `standing`, the path as its caller read it when the page to pop was on top. A `NavigationPath`'s
  entries cannot be read back, so the comparison of whole paths is how "this page is still on top" is told. A
  path that moved on since is left as it is and the method answers `false`: another page stands over it, the
  caller went back, or a landing took the stack. An empty `standing` pops nothing, so the root is never popped.
  It touches nothing else: no tab, no pane, no sheet, no counter, and it records no landing. Its one caller is
  the `onLeave` of the page where a session's new time is picked: the composition root reads `coachesPath`
  when it builds that page's model, which is when the page's entry is on top, hands the booking as the page
  leaves it to the session's page first, and then pops
  (`lily/App/AppDependencies+NewTime.swift:AppDependencies.makeNewTimeViewModel(for:)`). So a proposal that
  lands after the caller went back pops nothing more, and the session's page takes the booking all the same
  (`AppDependenciesNewTimeTests.aPageIsPoppedOnlyWhileItStandsOnTop`,
  `aProposalThatLandsAfterItsPageWasLeftPopsNothing`)
  [`AppNavigation+CoachesPop.swift:AppNavigation.popCoaches(from:)`].
- `startTab(signedIn:)` is `.home` for a signed-in user and `.explore` for everyone else; `startTab(for:)` reads
  `state.isSignedIn`; `sessionDidRestore()` selects the signed-in start tab
  [`AppNavigation.swift:AppNavigation.startTab(signedIn:)`, `AppNavigation.swift:AppNavigation.sessionDidRestore()`].
- `sessionDidEnd()` increments `shellGeneration` (the root keys the shell on it), selects Explore, clears
  `selectedConversation`, `pendingCreate` and `isProfilePresented`, and empties all four paths, the Coaches stack
  with them since 2026-12-06, when it also returns `coachesSegment` to `.find`, so the next user starts on Find
  (walked by
  `AppNavigationTests.signOutResetsTheTabAndTheStacks`); since 2026-12-07 (slice Y5) it also clears
  `keepsTabBarWhole`, and leaves the two counters `coachesLanding` and `coachesStack` as they are
  (`AppNavigationTests.aLandingKeepsTheTabBarWholeUntilTheRootIsScrolled`); since 2026-12-11 it also clears
  `pendingCoachWizard`, and the emptied Coaches path forgets `coachesLanded`
  (`AppNavigationCoachesTests.theAskGoesWithTheSessionAndABuildWithoutTheTabTakesNone`,
  `StackPageRuleTests.theLandedPageIsForgottenOnceThePathIsEmptied(by:)`); since 2026-12-04 it first lets go
  whoever still waits
  for the profile sheet and clears `isLeavingShell`
  (`AppNavigationLeavingTests.aRaisedSheetAndASessionEndBothLetTheWaitGo`,
  `leavingTheShellCoversItUntilTheSheetHasGoneAndTheFadeHasRun(fadeFirst:)`)
  [`AppNavigation.swift:AppNavigation.sessionDidEnd()`].
- `closeProfile()` (2026-12-04) returns at once when the sheet is neither up nor on its way down
  (`isProfilePresented || isProfileClosing`). Otherwise it marks the sheet as closing, clears
  `isProfilePresented` and waits to be told the sheet has gone: `profileDidDismiss()`, the sheet's `onDismiss`,
  lets every waiter go. A second ask while the sheet is on its way down waits for the same dismissal. Neither a
  sheet raised again before it had gone (the `didSet` of `isProfilePresented`) nor the session's end is followed
  by that callback, so both let every waiter go as well. The wait is bounded by
  `Deadline.within(AppConfig.Shell.profileDismissalWait)` (1 s, twice a sheet's dismissal) on the injected
  `sleep`: a sign-out must never hang on a view's callback, so the wait ends by the callback on any device and by
  the clock only if it never comes. When the deadline wins, the wait is over for everyone, not only for the
  caller whose deadline it was: the closing flag clears and every parked waiter is let go, so a later ask with
  the sheet down returns at once. The waiters and the closing flag are `@ObservationIgnored`: no view redraws
  for them. The model still presents and dismisses nothing itself: the sheet's animation and the `onDismiss` call
  are SwiftUI's, through `MainTabView` (`AppNavigationLeavingTests.closingTheProfileReturnsOnceTheSheetHasGone`,
  `closingAProfileThatIsNotUpReturnsAtOnce`, `aRaisedSheetAndASessionEndBothLetTheWaitGo`,
  `aDismissalNeverToldHoldsTheCallersOnlyUntilTheDeadline`)
  [`AppNavigation.swift:AppNavigation.closeProfile()`, `AppNavigation.swift:AppNavigation.profileDidDismiss()`,
  `AppNavigation.swift:AppNavigation.isProfilePresented`].
- `leaveShell()` (2026-12-04) sets `isLeavingShell` at once, then lowers the profile sheet (`closeProfile()`) and
  sleeps `DesignTokens.Duration.landingFade` (0.6 s, the root's cross-fade) side by side, and returns when both are
  done, in whichever order they come. It ends no session: it is the preparation
  `SessionController.signOut(after:)` runs beside the observers' last word, so the session ends once the shell is
  covered (`docs/egm/lily/Core/Auth/EGM.md`). `isLeavingShell` stays set after it returns and is cleared by
  `sessionDidEnd()` or, for a sign-out that stood down, by `shellLeaveDidSettle()`, which then leaves the shell in
  view; `shellLeaveDidSettle()` is the caller's to call, and only for the leave it started. While the flag is set
  the root draws the landing over the shell, which keeps its content but takes no touches, and the shell's
  keyboard shortcuts are refused (`docs/egm/lily/App/EGM.md`): the landing over it is inert until the session has
  ended, so a touch would otherwise fall through to a live shell that still holds a valid token (a tab, the
  profile corner, the map panel's Join). Why the cover at all: a
  session ended in view empties the shell in one frame (its stores clear and the tabs hold nothing under the
  landing) under a landing that has only begun its fade, and a session ended under the profile sheet tears the
  sheet down in one frame, which the owner saw as a teleport. A first version of 2026-12-04 lowered the sheet and
  only then signed out; filmed, it left about half a second of the signed-in shell and then that one-frame
  emptying (`docs/notes/shell-and-navigation.md`, 2026-12-04 round 4)
  (`AppNavigationLeavingTests.leavingTheShellCoversItUntilTheSheetHasGoneAndTheFadeHasRun(fadeFirst:)`,
  `aLeaveThatSettledWithoutTheSessionEndingUncoversTheShell`)
  [`AppNavigation.swift:AppNavigation.leaveShell()`, `AppNavigation.swift:AppNavigation.shellLeaveDidSettle()`,
  `AppNavigation.swift:AppNavigation.isLeavingShell`].
- `isProfilePresented` is only state: the model presents nothing itself. It is cleared with the session like every
  per-user state, and by whatever shows a screen under the sheet (a push onto a tab, a landing on Coaches, an
  invite link's sheet; all through `lowerShellSheets()`): an
  ancestor cannot present over a live descendant presentation. The mount is `MainTabView`'s
  (`docs/egm/lily/Features/Shell/Views/EGM.md`) [`AppNavigation.swift:AppNavigation.isProfilePresented`].
- `usesSplitChats` is set by the shell from the window's layout; the model never reads a size class
  [`AppNavigation.swift:AppNavigation.usesSplitChats`].
- `InviteLinkRouter.receive(_:)` keeps a URL only when `GroupChatInviteLink(url:)` parses it; any other URL changes
  nothing and answers `false`. With `takesLinks` off (the groups or the chat flag off: a group chat needs both, and
  such a build has no screen to join into) a link is logged and ignored the same way, and nothing yields to it.
  The link that is already pending answers `true` and changes nothing, since the
  system may hand one universal link over both as a URL and as a user activity. Another link replaces the pending
  one under the next `id` (a count of the links kept, never the token) and calls
  `navigation.lowerShellSheets()` (2026-12-07; `isProfilePresented` alone before), so the profile sheet and the
  review of a session both go down, since the root's sheet takes the place of a sheet a screen under it has up
  [`lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter.receive(_:)`]. Its callers are the root's
  `InviteLinkPresenter` (a universal link, as a URL or a user activity), `-open-url` in a debug build and, since
  2026-12-03, an invite link tapped in a chat message (`MessageLinkOpener.takes(_:)`,
  `lily/Features/Chat/Services/MessageLinkOpener.swift`: only a URL that `GroupChatInviteLink(url:)` reads gets
  here), which reads the answer: `true` keeps the tap in the app,
  `false` hands the link to the system's browser — so what `receive(_:)` answers for an invite link decides
  whether that tap leaves the app. A kept link tapped in a chat inside the profile sheet therefore closes that
  sheet (known and accepted). Since 2026-12-11 (Phase 2) the first two call it through
  `AppDependencies.receiveLink(_:)` (`lily/App/AppDependencies+CoachShare.swift`), which is
  `inviteLinks.receive(url) || coachLinks.receive(url)` (since 2026-12-18 that expression is `openLink(_:)`'s,
  run after `sessionController.restore()`, and `receiveLink(_:)` starts it in a task and answers nothing; the
  order of the two routers is unchanged): every URL the app is opened with is still asked of this
  router first, and one it answers `false` for (no invite link, or one in a build without group chats) is offered
  to the coach links, which take a coach's share link and no other (`CoachLinkRouter.receive(_:)`); the answer
  is whether either took it. The path decides between the two kinds (`/join` and `/coach/<id>`), so no URL is
  both, and a coach's link disturbs nothing of a waiting invite link. In a chat message an address that is no
  invite link, or an invite link this router refused, is likewise offered to the coach links where the opener
  was given them (the transcript gives it `AppDependencies.coachLinks`) before it goes to the browser; until
  then it went to the browser unasked
  (`CoachLinkRouterTests.aSignedInCallerIsShownTheCoachAndAnInviteLinkKeepsItsRouter`,
  `aDebugLaunchOpensTheCoachsPage`; `MessageLinkOpenerTests.aCoachsShareLinkOpensTheirPageInTheApp`,
  `theCoachLinksLeaveEveryOtherLinkWhereItWent`, `aCoachLinkNobodyTakesGoesToTheBrowser`)
  [`lily/App/AppDependencies+CoachShare.swift:AppDependencies.receiveLink(_:)`,
  `lily/Features/Chat/Services/MessageLinkOpener.swift:MessageLinkOpener.takes(_:)`].
- `needsSignIn(in:)` is a pending link with nobody signed in (a guest and a signed-out visitor alike);
  `joinable(in:)` is the pending link once someone is. `signInDismissed(in:)` drops the link only when the state is
  still not signed in: the sign-in sheet closing itself after a sign-in keeps it for the join sheet. `drop()` and
  `sessionDidEnd()` clear it. Nothing here joins a chat
  [`lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter.signInDismissed(in:)`].
- `AssociatedLink.parts(of:)` (2026-12-11, Phase 2) answers the `URLComponents` of a URL that stands on the app's
  own ground and `nil` for any other: the scheme, lower-cased, is `AppConfig.AssociatedLinks.scheme` (`https`); the
  host as written (`encodedHost`), lower-cased, is `AppConfig.AssociatedLinks.host` (`api.iskra.red`; one of
  `acceptedHosts` since 2026-12-13, see that date at the end of this section), so a
  percent-encoded spelling (`api%2Eiskra.red`) and a trailing dot are refused; and there is no port (the scheme's
  own, `:443`, included), no user and no password. The path, the query and the fragment are not judged: they are
  handed over as written (`percentEncodedPath`, `percentEncodedQuery`, `percentEncodedFragment`), and what they
  must hold is each kind of link's own rule: `GroupChatInviteLink.init(url:)` (the path exactly
  `AppConfig.InviteLinks.path`, the fragment a token; `lily/Features/GroupChats/Models/GroupChatInviteLink.swift`)
  and `CoachShareLink.init(url:)` (the path `AppConfig.CoachLinks.pathPrefix` and one segment that is an id;
  `lily/Features/Coaches/Models/CoachShareLink.swift`), the only two callers. `url(path:fragment:)` spells a link
  from the same two constants, `path` and, where one is given, `fragment`; its callers are
  `GroupChatInviteLink.url(carrying:)` and `CoachShareLink.url`. What it spells, `parts(of:)` takes back. A link
  may carry a secret (an invite link's token), so the type keeps nothing and logs nothing. Until then
  `GroupChatInviteLink` held both halves itself, over `AppConfig.InviteLinks.scheme` and `host`, which moved to
  `AppConfig.AssociatedLinks` with `copiedDuration`; `AppConfig.InviteLinks` keeps `path`, `tokenPattern` and
  `redacted` (`lily/Config/AppConfig+GroupChats.swift:AppConfig.InviteLinks`)
  (`AssociatedLinkTests.anHttpsURLOnTheAssociatedHostIsOneOfTheAppsLinks(text:)`,
  `anythingElseIsNoLinkOfTheApps(text:)`, `whatFollowsTheHostIsHandedOverAsWritten`,
  `aLinkIsSpelledOnTheAssociatedHostAndTakenBack`; renamed 2026-12-13, see Verification)
  [`AssociatedLink.swift:AssociatedLink.parts(of:)`, `AssociatedLink.swift:AssociatedLink.url(path:fragment:)`,
  `lily/Config/AppConfig+AssociatedLinks.swift:AppConfig.AssociatedLinks`].
- **2026-12-13, two hosts.** `AssociatedLink.parts(of:)` takes a URL whose host as written, lower-cased, is
  contained in `AppConfig.AssociatedLinks.acceptedHosts`, compared whole: `iskra.red` or `api.iskra.red` in
  whatever letter case, and nothing else, so a subdomain (`www.iskra.red`, `api.api.iskra.red`), a look-alike
  (`evil-iskra.red`, `iskra.red.co`, `iskra.re`), a host that only appears in the path or as credentials, a
  percent-encoded spelling, a trailing dot and a port are refused as before. The path, the query and the
  fragment are handed over as written and mean the same on either host, so each kind of link judges them
  without knowing which host it came on. `url(path:fragment:)` spells a link on `host` alone, the site's: what
  it spells `parts(of:)` takes back, and what `parts(of:)` takes on the former host is never spelled. The
  callers are unchanged (`GroupChatInviteLink`, `CoachShareLink`), so the routers and the chat's message
  opener took the second host through them. A link's identity is what its kind keeps (an invite link's token,
  a coach's id), not its host: the same token or coach on the other host is the same link to the routers
  [`lily/Core/Navigation/AssociatedLink.swift:AssociatedLink.parts(of:)`, `lily/Core/Navigation/AssociatedLink.swift:AssociatedLink.url(path:fragment:)`,
  `lily/Config/AppConfig+AssociatedLinks.swift:AppConfig.AssociatedLinks.acceptedHosts`]. Why the links moved,
  and what a phone does with one per build: `docs/notes/shell-and-navigation.md` and `docs/notes/groups.md`,
  2026-12-13.
- **2026-12-15/16 (improvements), `landOnCoaches(_:for:)`.** The landing alone: in a build without the tab it
  returns at once and nothing moves; otherwise it selects `.coaches`, increments `coachesStack` when the path
  held pages (read before the path is emptied), empties `coachesPath`, sets `coachesSegment`, increments
  `coachesLanding`, sets `keepsTabBarWhole` and, last, writes `coachesLandedFor = request`. It lowers no
  sheet: not the profile, not the review, not a request's. That is what a request that went through needs:
  the stack it was made on is replaced out of sight, under the request's own sheet, and the sheet's leaving
  then uncovers My sessions in place [`AppNavigation+Coaches.swift:AppNavigation.landOnCoaches(_:for:)`].
- **2026-12-15/16 (improvements), `showCoaches(_:for:)`.** `guard shows(.coaches)`, then `lowerShellSheets()`,
  then `landOnCoaches(segment, for: request)`: every landing made with it is the landing it was, the sheets
  over the tabs yielding first. `showCoaches(_:pushing:)` still goes through it (with no request) except for
  a page that already stands [`AppNavigation+Coaches.swift:AppNavigation.showCoaches(_:for:)`, `AppNavigation.showCoaches(_:pushing:)`].
- **2026-12-15/16 (improvements), `coachesLandedFor`: asked once.** It holds the request a landing was made
  for until the pane has shown its card. It is written by every `landOnCoaches` (so a landing made for none
  drops what an earlier one asked), cleared by `coachesRequestShown()`, which My sessions calls as it asks
  its page to show the request's section, and cleared by `coachesSegment`'s `didSet` when the pane
  changes to another one: another pane is not the one the landing was made for. The session's end clears it
  that way (`sessionDidEnd()` sets `coachesSegment = .find`). An ordinary visit therefore scrolls nowhere:
  the tab's own landing, a notice's landing with its page, a pane chosen by hand, the next caller
  [`AppNavigation.swift:AppNavigation.coachesLandedFor`, `AppNavigation.coachesSegment`, `AppNavigation+Coaches.swift:AppNavigation.coachesRequestShown()`,
  `lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.landedSection(in:)`].
- **2026-12-15/16 (improvements), `lowersRequestSheets`.** `lowerShellSheets()` clears `isProfilePresented`,
  calls `lowersReviewSheet` and then `lowersRequestSheets` (since 2026-12-19 it also clears `premiumOffer`, the
  entry of that date below). The closure is `{}` until the composition root
  sets it (`CoachDependencies.makeRequestSheets(over:logger:)`: both hosts' `yield()`), and it is
  `@ObservationIgnored`. So every route that lowers the shell's sheets lowers the sheet of a session request
  and "Get a pack" too: a page on Home or Chats, a notification's page, a landing on Coaches with or without
  a page, an invite link. Without it the screen shown would land out of sight under a sheet that the tab,
  not the shell, presents. The navigation holds the hosts through that closure; they hold it weakly, so the
  two go away together [`AppNavigation.swift:AppNavigation.lowerShellSheets()`, `AppNavigation.lowersRequestSheets`,
  `lily/App/AppDependencies+CoachRequest.swift:CoachDependencies.makeRequestSheets(over:logger:)`].
- **2026-12-15/16 (improvements), who calls which.** `landOnCoaches(.mySessions, for:)` has one caller, the
  hosts' `leadsOnUnderSheet`, inside `withoutAnimation`; `showCoaches(.mySessions, for:)` is their `leadsOn`,
  for a request that went through with no sheet of the host's up. Every other caller of `showCoaches`
  passes no request [`lily/App/AppDependencies+CoachRequest.swift:CoachDependencies.makeRequestSheet(over:logger:)`].
- **2026-12-18, an answer is for the caller who asked, where they asked.** Nothing in `AppNavigation` checks
  who calls it: `openInHome`, `openInChat`, `openFromNotification`, `pushOnCoaches` and the landings move the
  shell for whoever is signed in. A caller that navigates after an `await` therefore takes a `StandingPlace`
  before the wait and asks `PlaceKeeping` after it ([Interfaces](./Interfaces/EGM.md)): `isStillCaller` before
  a landing or before keeping what was answered, `stillStands` before a push over the page the caller stood
  on. The caller's half rests on `shellGeneration`, which `sessionDidEnd()` moves for every ended session, so
  the same person signed out and in again is another caller
  [`lily/Core/Navigation/Implementations/ShellPlaceKeeper.swift:ShellPlaceKeeper`,
  `AppNavigation.swift:AppNavigation.sessionDidEnd()`].
- **2026-12-18, `shownPath`.** The path of the selected tab: `homePath`, `explorePath`, `coachesPath` or
  `chatPath`. It is the only stack a place holds, so a page pushed on a tab that is not on screen moves no
  place [`AppNavigation+Place.swift:AppNavigation.shownPath`].
- **2026-12-18, `showsCoachesRoot`.** True only while the Coaches tab is selected and `coachesPath` is empty;
  `showsCoachesRoot(_:)` also asks that `coachesSegment` is the segment. It says nothing of what stands over
  the tabs: a reader that cares asks that itself (`CoachDoor` adds `!isProfilePresented`)
  [`AppNavigation+Place.swift:AppNavigation.showsCoachesRoot`, `AppNavigation.showsCoachesRoot(_:)`].
- **2026-12-18, `showCoachesRootUnlessShown(_:)`.** Lands with `showCoaches(segment)` unless the tabs show just
  that pane's root already. It is for a screen over the tabs that leaves onto a landing it made earlier,
  which a link or a notice may have taken since: the become-a-coach flow lands on Coaching when the coach is
  stored and offers "Open my coaching" on its end page, and that exit must lead where it says whatever landed
  under the flow meanwhile. A landing that still stands is left as it is, so nothing is made anew under the
  screen that leaves (no counter moves). The flow's other exit, to the schedule, is
  `showCoaches(.coaching, pushing: CoachingDestination.schedule)`, which always lands
  [`AppNavigation+Place.swift:AppNavigation.showCoachesRootUnlessShown(_:)`,
  `lily/App/AppDependencies+CoachDoors.swift:AppDependencies.makeCoachWizardModel()`].
- **2026-12-18, a link is routed after the session check.** `InviteLinkRouter.receive(_:)` and the coach
  links are asked by `AppDependencies.openLink(_:)` only after `sessionController.restore()` has returned: a
  link can open the app, the first frame then stands on the cached session, and a link routed before the
  check was swept with a session the pool no longer had, or left under the tab a restored one starts on. The
  routers themselves are unchanged
  [`lily/App/AppDependencies+CoachShare.swift:AppDependencies.openLink(_:)`].
- **2026-12-19, `offerPremium(_:)`, the one way up.** By the become-a-coach flow's recipe: it reads
  `shellGeneration`, awaits `closeProfile()`, and sets `premiumOffer` to the offer it was given only if the
  generation still stands. With no profile sheet up `closeProfile()` returns at once and the offer is raised in
  the same turn; asked inside the profile sheet, the sheet goes down first and the offer is raised once it has
  gone (its dismissal, or the bounded wait), because a cover raised under a sheet on its way down is refused. A
  session that ended meanwhile took the ask with it. So one call serves every asker, wherever it stands: Home's
  card, another member's chip from the `onDismiss` of its small sheet or, on a profile pushed inside the profile
  sheet (`\.memberMarkOpensOffer`), from the tap itself, and Profile's card through
  `AppDependencies.openPremiumFromProfile()`. It lowers the profile sheet and nothing else: it does not call
  `lowerShellSheets()`, so the review of a session and the request sheets are not its to lower
  [`AppNavigation+Premium.swift:AppNavigation.offerPremium(_:)`,
  `AppNavigation.swift:AppNavigation.closeProfile()`,
  `AppNavigation+CoachWizard.swift:AppNavigation.requestCoachWizardFromProfile()`,
  `lily/Features/People/Views/UserProfileView.swift:UserProfileView.openMemberMark`,
  `UserProfileView.memberMarkDismissed`].
- **2026-12-19, closing the cover.** `closePremiumOffer(showingProfile:)` records the wish in
  `showsProfileAfterOffer` and clears `premiumOffer`; `premiumOfferDidDismiss()`, called once the cover has
  gone, raises the profile sheet only if the wish was recorded, and clears it. So "See my profile" on the offer's
  welcome raises the sheet once the cover has gone, never under it, and a plain close raises nothing. The
  wish is `@ObservationIgnored`: no view draws from it.
- **2026-12-19, the session's end.** `sessionDidEnd()` clears `premiumOffer` and `showsProfileAfterOffer` with
  the rest of the per-user state, so a cover does not outlive its caller and no profile is raised for the next
  one [`AppNavigation.swift:AppNavigation.sessionDidEnd()`].
- **2026-12-19, the cover yields with the shell's sheets.** `lowerShellSheets()` also sets `premiumOffer = nil`
  and `showsProfileAfterOffer = false`, after `isProfilePresented` and before the two closures. So every route
  that lowers the shell's sheets lowers the cover: a page on Home or Chats, a notification's page, a landing on
  Coaches, an invite link. Without it the screen shown would land out of sight under the offer. The wish to see
  the profile goes with it, so a cover taken down this way raises no profile over the screen that was asked for
  [`AppNavigation.swift:AppNavigation.lowerShellSheets()`].
- **2026-12-19, what is not here.** The welcome offer of an account that just registered is not this type's:
  the root draws it over the shell (`lily/App/AppRootView.swift:AppRootView.showsWelcomeOffer`), and
  `lowerShellSheets()` does not reach it. What else the cover's going sets off (the welcome's kept offer) is the
  composition root's, which hands `MainTabView` its own `premiumOfferDidDismiss()` and calls this type's from it
  (`lily/App/AppDependencies+Premium.swift:AppDependencies.premiumOfferDidDismiss()`).
- 2026-12-26. `pushesByValue(onto:)` goes on the `NavigationStack` itself, so the pages it holds read it; the
  six stacks that bind a path set it (Home, Chats, the split view's detail, Explore, Coaches, the profile sheet).

## Side Effects

- Mutates its own observable state only; no I/O, no logging. Reads `AppConfig.FeatureFlags.chat` and, through
  the default of `init`'s `tabs`, `AppTab.shown`
  [`AppNavigation.swift:AppNavigation`]. Since 2026-12-07 `lowerShellSheets()` also runs the one closure it was
  given, `lowersReviewSheet` (in the app `ReviewPrompt.lower()`, which clears the review on screen and logs it
  under `.coaches`) [`AppNavigation.swift:AppNavigation.lowerShellSheets()`]. Since 2026-12-04 it also waits: `closeProfile()` suspends its caller on a
  continuation until the sheet's dismissal, a raised sheet, the session's end or the deadline
  (`AppConfig.Shell.profileDismissalWait`), and `leaveShell()` sleeps `DesignTokens.Duration.landingFade`, both on
  the `sleep` given at `init` (`systemSleep` in the app); since 2026-12-11 `requestCoachWizardFromProfile()`
  waits the same way, through `closeProfile()`. It still ends no session and, `lowersReviewSheet`
  apart, runs no caller's code
  [`AppNavigation.swift:AppNavigation.closeProfile()`, `AppNavigation.swift:AppNavigation.leaveShell()`,
  `AppNavigation+CoachWizard.swift:AppNavigation.requestCoachWizardFromProfile()`].
- `InviteLinkRouter` lowers the shell's sheets through `navigation.lowerShellSheets()` and logs under `.groups` without ever naming a URL or a
  token: info "Invite link received (<n> this run)" and "Invite link dropped: the sign-in was closed", "Invite link ignored: group chats are switched off in this build", debug
  "Ignored a URL that is no invite link" and "Invite link received again; its sheet stands"; it reads
  `AppConfig.FeatureFlags.groups` and `.chat` through its `takesLinks` default [`lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter`].
- `AssociatedLink` (2026-12-11, Phase 2) has none: two pure functions over `URLComponents` that read
  `AppConfig.AssociatedLinks`; no state, no I/O, no logging [`AssociatedLink.swift:AssociatedLink`].
- **2026-12-15/16 (improvements).** `lowerShellSheets()` runs a second closure it was given,
  `lowersRequestSheets` (in the app both request sheets' `RequestSheetHost.yield()`, which logs under
  `.coaches` when a sheet was up). `landOnCoaches(_:for:)` writes navigation state only and logs nothing;
  `coachesSegment`'s `didSet` clears `coachesLandedFor` on a change of pane
  [`AppNavigation.swift:AppNavigation.lowerShellSheets()`, `AppNavigation+Coaches.swift:AppNavigation.landOnCoaches(_:for:)`].
- **2026-12-18.** The four readings of `AppNavigation+Place.swift` write nothing except
  `showCoachesRootUnlessShown(_:)`, which is `showCoaches(_:)` or nothing. The drops of an answer are logged by
  the keeper, not by this type ([Implementations](./Implementations/EGM.md))
  [`AppNavigation+Place.swift:AppNavigation.showCoachesRootUnlessShown(_:)`].
- **2026-12-19.** The three functions of `AppNavigation+Premium.swift` write navigation state only
  (`premiumOffer`, `showsProfileAfterOffer`, `isProfilePresented`) and log nothing. `offerPremium(_:)` waits as
  `closeProfile()` waits, on the `sleep` given at `init`, and runs neither closure `lowerShellSheets()` was
  given. `lowerShellSheets()` writes `premiumOffer` and `showsProfileAfterOffer` too, so each of its callers may
  take a cover down [`AppNavigation+Premium.swift:AppNavigation.offerPremium(_:)`,
  `AppNavigation.swift:AppNavigation.lowerShellSheets()`].

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/Navigation`)
- `lilyTests/Navigation/AppNavigationLeavingTests.swift` (suite `AppNavigationLeavingTests`, 2026-12-04), for
  leaving the shell; `AppNavigationTests` holds none of these. Every test runs on a held clock (`HeldSleep`), so
  a wait that ends was ended by what the test did, never by the real deadline; with `profileDidDismiss()` broken
  on purpose two of them fail (an earlier set on the real clock could not).
  `closingTheProfileReturnsOnceTheSheetHasGone` (two asks parked under their deadlines, both let go by the one
  dismissal), `closingAProfileThatIsNotUpReturnsAtOnce` (no sleep is asked for),
  `aRaisedSheetAndASessionEndBothLetTheWaitGo`, `aDismissalNeverToldHoldsTheCallersOnlyUntilTheDeadline` (the
  clock released: both callers return, and the next ask with the sheet down returns at once),
  `leavingTheShellCoversItUntilTheSheetHasGoneAndTheFadeHasRun(fadeFirst:)` (both orders: covered at once, held
  while either the fade or the dismissal is still out, still covered until `sessionDidEnd()`) and
  `aLeaveThatSettledWithoutTheSessionEndingUncoversTheShell` (`shellLeaveDidSettle()` for a sign-out that stood
  down). The sheet's `onDismiss` wiring and the order on screen are walked by
  `LilySettingsTests.testSigningOutFromSettingsReturnsToTheLanding` (`./scripts/ci.sh ui`) and were filmed: the
  sheet slides down while the landing fades in over the shell as it stands, with no beat on the shell and no
  empty shell (`sign-out-after-frames.png`; before the round `sign-out-before-frames.png`; the first version's
  faults `sign-out-intermediate-empty-shell-frames.png`; all under
  `~/.claude/projects/<project>/reviews/2026-12-04-corrections/round4/`). No test taps the shell while
  it is leaving; the two refusals are `AppRootView`'s and `ShellCommands`'. Open: on a stalled network the inert
  landing stands until the session's last word is said; an expired session and an account deletion's
  acknowledgment end the session without `leaveShell()`.
- `lilyTests/Navigation/AppNavigationTests.swift` (suite `AppNavigationTests`), for the landing on the Coaches
  root (2026-12-07, slice Y3): `showCoachesLandsOnTheRootWithTheSegment` (from Home with two screens pushed on
  the Coaches stack and the profile sheet up: the tab is selected, the stack is empty, the segment is the one
  named, the sheet is down and `coachesLanding` is 1; a plain write of `coachesSegment` afterwards leaves the
  count at 1). The same landing through the composition root is
  `AppDependenciesCoachTests.aRequestFromTheSchedulePageLandsOnMySessions` (`lilyTests/App`), and on a
  simulator `LilyCoachBookingTests.testARequestedSessionWaitsForApprovalAndCanBeWithdrawn` (`./scripts/ci.sh
  ui`), which books a coach far down Find's list, so the root is scrolled, and finds the picker in reach once
  the request has landed on My sessions. Since 2026-12-07 (slice Y5), in the same suite:
  `aLandingOverPushedPagesStartsANewStack` (a landing on an empty stack leaves `coachesStack` at 0 with
  `coachesLanding` at 1; one over a pushed page makes them 1 and 2 and empties the path) and
  `aLandingKeepsTheTabBarWholeUntilTheRootIsScrolled` (set by a landing, kept when the same tab is set again,
  cleared by `letTabBarMinimize()`, by another tab and by `sessionDidEnd()`). The notice's landing is
  `lilyTests/Coaches/BookingNoticeTests.swift` (since 2026-12-11
  `aBookersNoticeOpensTheSessionOverMySessionsAndMarksTheListsStale`,
  `aCoachsNoticeOpensTheSessionOverCoachingOnceTheCoachIsKnown`, `aCoachsNoticeAsksAgainWhenTheStoreKnowsOfNoCoach`,
  `someoneWhoIsNoCoachLandsOnMySessions`, `theStackThatTakesAnothersPlaceBuildsTheSessionAndNotTheOldTopPage` and
  `aNoticeAboutTheSessionThatStandsShowsItAndPushesNothing`: the session's page alone on `coachesPath` over the
  pane of the side the notice named, a new stack only over pushed pages, a second notice about the session that
  stands pushing nothing; and, since 2026-12-11 (Phase 2),
  `aConversationsCardOpensTheSessionAndMarksNothingStale`: a session's card in a conversation lands the same
  way, over a pushed page with a new stack, and tapped again while the session stands alone it pushes nothing,
  `coachesLanding` and `coachesStack` both left at 1). On a
  simulator the
  UI test above also holds that the picker stands at its resting height under the large title and that the
  Home tab's button is hittable once the request has landed (the whole bar, not the minimised circle), and
  `LilyCoachReviewTests.testARequestsNoticeOpensItsSessionOverCoachingAndItsConversationShowsTheRequest` (renamed
  2026-12-11) walks a notice's landing on its session over the Coaching pane.
- `lilyTests/Navigation/AppNavigationCoachesTests.swift` (suite `AppNavigationCoachesTests`, 2026-12-07), for
  the Coaches path and the shell's two sheets: `aPageOpenedByAPaneStandsOnThePathSoALandingStartsANewStack`
  (`pushOnCoaches(_:)` puts one entry on the path, and the next landing empties it and counts a new stack),
  `theCoachingPanesChatIsPushedOnThePath` (through the composition root: the pane's chat is on `coachesPath`, and
  a notice's landing leaves `coachesStack` at 1 and, since 2026-12-11, the session's page alone on the path),
  `everyRouteThatLowersTheProfileSheetLowersTheReview` (eight routes since 2026-12-11, a landing with a page and a
  landing on the page that stands among them, and an invite link each call `lowersReviewSheet` once and clear
  `isProfilePresented`) and
  `aReviewThatIsUpGoesDownForAScreenShownUnderIt` (through the composition root: `ReviewPrompt.presented` is `nil`
  after `openFromNotification`). The build without the tab: `CoachesFlagTests.aLandingOnATabThatIsNotThereMovesNothing`
  (`lilyTests/Coaches/CoachesFlagTests.swift`: a model built with `AppTab.shown(coaches: false, chat: true)`
  keeps its tab, its segment, its counter, the profile sheet and the bar's flag through `showCoaches(.coaching)`).
  Since 2026-12-11, in the same suite, a landing with a page:
  `aLandingWithAPageShowsThePaneFromItsRootWithThatPageAloneOverIt` (from Home, two pages pushed and the profile
  sheet up: the tab, the segment, the one page on the path, the sheet down, both counters at 1, the bar's flag,
  and `coachesPagePath` naming the page), `theLandedPageIsRecordedOnlyWhileThePathIsTheLandings` (a push over the
  landed page ends the record, and the pop back to it does not restore it; an emptied path ends it),
  `aLandingOnThePageThatStandsShowsItAndPushesNothing` (the tab, the pane and the sheet move, no counter does;
  another booking's page is a landing), `aLandingWithAPageMovesNothingInABuildWithoutTheTab` and, 2026-12-11
  (Phase 2), `aLandingOnAPageCoveredByWhatItPushedLandsAnew` (a second landing on the page that stands alone
  leaves `coachesStack` at 0 and `coachesLanding` at 1; a conversation pushed on the path ends the record,
  `coachesLanded` `nil` over two entries; the next landing on the same page makes the two counters 1 and 2 and
  leaves that page alone on the path); and the
  become-a-coach intent: `askingForTheCoachFlowLandsOnFindAndIsTakenOnce`,
  `theAskGoesWithTheSessionAndABuildWithoutTheTabTakesNone`, `anAskMadeOnTheProfileWaitsForTheSheetToHaveGone` and
  `anAskMadeOnTheProfileIsDroppedWhenTheSessionEndsMeanwhile` (both on a held clock, `HeldSleep`), and through the
  composition root `theAskOpensTheFlowForACallerWhoIsNoCoachAndThePaneForACoach` and
  `theNewCoachsEndLeadsOnToTheScheduleOverTheCoachingPane` (the flow's `onSchedule` puts one page on
  `coachesPath` over the Coaching pane). How the Coaches stack judges its pages by `coachesPagePath` is
  `lilyTests/UI/StackPageRuleTests.swift` (`docs/egm/lily/Core/UI/Layout/EGM.md`). On a simulator
  (`./scripts/ci.sh ui`): `LilyProfileTests.testTheCoachingRowOnProfileStartsTheCoachFlow` (the ask from the
  profile sheet) and `LilySmokeTests.testHomeShowsTheNextSessionAndItsBodyOpensTheSessionsPage` (Home's landing
  with a page). Since 2026-12-11 (Phase 2) also
  `LilyCoachBookingTests.testAConfirmedSessionsCardInTheConversationOpensTheSession`
  (`lilyUITests/LilyCoachBookingTests+ChatCards.swift`: the session's page opens its conversation, and the
  session's card tapped there puts the conversation away and shows the session's page again, the landing anew
  on a page its own conversation covered, with Back leading to My sessions) and
  `LilyCoachesTests.testACoachLinkOpensThatCoachsPageForAGuestAndBackLeadsToFind`
  (`lilyUITests/LilyCoachesTests+Link.swift`: launched with `-open-url` and a coach's link, a guest stands on
  that coach's page and Back leads to Find). No test lands on a coach's page that its conversation covers.
- `popCoaches(from:)` (2026-12-12, Phase 3) has no suite under `lilyTests/Navigation`; it is pinned through the
  composition root in `lilyTests/App/AppDependenciesNewTimeTests.swift` (suite `AppDependenciesNewTimeTests`):
  `aPageIsPoppedOnlyWhileItStandsOnTop` (on a bare `AppNavigation`: with another page over it nothing is
  popped and the path keeps its three entries; once that page is gone the page is popped; a second call with
  the same `standing` and a call with an empty path pop nothing),
  `aNewTimeIsPickedOverTheSessionsPageAndTheProposalLeadsBackToIt` (the session's page pushes the
  `NewTimeDestination` on `coachesPath`, and a proposal that landed leaves the session's page alone on it) and
  `aProposalThatLandsAfterItsPageWasLeftPopsNothing` (the entry removed before the proposal lands: the path
  keeps the session's page). In `lilyTests/App/AppDependenciesNewTimeMoveTests.swift`,
  `AppDependenciesNewTimeMoveTests.aProposalThatMeetsTheOtherSidesLeadsBackToTheSessionsPageWithItsCard` pins
  that a refused proposal which leaves the page pops it too. No test pops under a landing that took the stack meanwhile.
- `lilyTests/Navigation/InviteLinkRouterTests.swift` (`anyoneElseSignsInFirstAndTheLinkIsKept`,
  `closingTheSignInDropsTheLink`, `aSecondLinkReplacesTheFirstAndTheSameLinkAgainChangesNothing`,
  `aBuildWithoutGroupChatsIgnoresTheLink`, `noLineNamesTheLink`).
- `lilyTests/Navigation/AssociatedLinkTests.swift` (suite `AssociatedLinkTests`, 2026-12-11, Phase 2):
  `anHttpsURLOnTheAssociatedHostIsOneOfTheAppsLinks(text:)` (four URLs, one in capitals and one with no path),
  `anythingElseIsNoLinkOfTheApps(text:)` (fifteen URLs: another scheme or none, another host, the host
  percent-encoded or with a trailing dot, a port, the scheme's own included, and credentials),
  `whatFollowsTheHostIsHandedOverAsWritten`
  (the path, the query and the fragment keep their percent-encoding) and
  `aLinkIsSpelledOnTheAssociatedHostAndTakenBack` (with and without a fragment, and the two constants' values).
  (As of 2026-12-13 the suite's cases are the ones under that date at the end of this section.)
  The two kinds of link pin their own shape over it: `lilyTests/GroupChats/GroupChatInviteLinkTests.swift`
  (`theOneShapeIsALinkAndItsFragmentIsTheToken`, `anythingElseIsNoLink(text:)`, `theHostIsTheProductionAPIs`, which is
  `theLinksAreWrittenOnTheSiteAndTheAPIsHostIsStillOpened` since 2026-12-13) and
  `lilyTests/Coaches/CoachShareLinkTests.swift` (`theLinkOfACoachIsTheHostsCoachPathAndTheirId`,
  `theOneShapeIsAcceptedAndGivesItsId(text:coachID:)`, `anythingElseIsNoCoachLink(text:)`). Where a link the app
  is opened with goes is `lilyTests/Coaches/CoachLinkRouterTests.swift` (the router over this navigation:
  `aCoachLinkShowsTheCoachsPageAloneOverFind`, `theSameLinkAgainPushesNothingAndAnotherCoachsTakesItsPlace`,
  `aBuildWithoutCoachesTakesNoLink`, `anyOtherAddressIsLeftAlone`; through `AppDependencies.receiveLink(_:)`:
  `aGuestIsShownTheCoachByTheLink`, `aSignedInCallerIsShownTheCoachAndAnInviteLinkKeepsItsRouter`,
  `aDebugLaunchOpensTheCoachsPage`, `aLinkToNobodyOpensAPageThatFindsNoCoach`) and, for a link tapped in a chat
  message, `lilyTests/Chat/MessageLinkOpenerTests.swift`.
- **2026-12-13.** `lilyTests/Navigation/AssociatedLinkTests.swift`:
  `anHttpsURLOnAnAssociatedHostIsOneOfTheAppsLinks(text:)` (URLs on both hosts, one in capitals and one with
  no path each), `anythingElseIsNoLinkOfTheApps(text:)` (for each host: plain http, the host as a prefix of
  another, in the path, as credentials, with a trailing dot, with a port, the scheme's own included, and with
  credentials; and the look-alikes: another scheme, subdomains, near spellings and percent-encoded spellings
  of either host), `whatFollowsTheHostIsHandedOverAsWritten(host:)`, `aLinkIsSpelledOnTheSitesHostAndTakenBack`
  and `theAppWritesOnTheSiteAndTakesTheAPIsHostToo` (the constants' values).
  `lilyTests/Navigation/LinkHostsRoutingTests.swift` (suite `LinkHostsRoutingTests`): where a link lands is the
  same on either host, over the real routers and this navigation: `aCoachLinkOnEitherHostOpensTheCoachsPage(host:)`,
  `aCoachsLinkOnTheOtherHostShowsThePageThatStands`, `anInviteLinkOnEitherHostWaitsForItsJoinSheet(host:)`,
  `theSameTokenOnTheOtherHostKeepsTheSheetThatStands`, `aHostThatOnlyLooksLikeTheAppsLandsNowhere(origin:)`
  (seven strangers, a custom scheme among them), `aLinkInAMessageIsTakenOnEitherHost(host:)`,
  `aDebugLaunchOpensALinkOfEitherHost(host:)` and `theMocksHandOutLinksOnTheSitesHost`. On a simulator:
  `LilyCoachesTests.testACoachLinkOnTheFormerHostOpensThatCoachsPage`
  (`lilyUITests/LilyCoachesTests+FormerHostLink.swift`) and
  `LilyGroupChatTests.testAnInviteLinkOnTheFormerHostOpensTheJoinSheet`
  (`lilyUITests/LilyGroupChatTests+FormerHostLink.swift`); the older link walks launch with `iskra.red` links.
- **2026-12-15/16 (improvements).** `lilyTests/Navigation/AppNavigationRequestSheetTests.swift` (suite
  `AppNavigationRequestSheetTests`): `everyRouteThatLowersTheShellsSheetsLowersTheRequestsSheet` (a page on
  Home, on Chats, a notification's page, a landing on Coaches, one with a page, one on the page that stands,
  and an invite link through `InviteLinkRouter`, each calling `lowersRequestSheets` once),
  `theLandingAloneLowersNothing` (neither closure called, the profile flag kept, the tab, the pane, the
  emptied path, `coachesStack` and `keepsTabBarWhole` as any landing leaves them; nothing in a build without
  the tab), `theNavigationAndTheHostsOfItsSheetsGoAwayTogether`, `aLandingMadeForARequestAsksThePaneToShowItOnce`
  and `anOrdinaryVisitAsksNothing`. Through the root: `AppDependenciesRequestSentTests`
  (`theCallerIsLedOnUnderASheetThatStays`, `aSwipeBeforeTheSheetStoodWholeLandsOnceItHasGone`,
  `aNoticeTappedWhileTheRequestsSheetStandsLowersIt`) and `AppDependenciesPlayerPackTests.aNoticeTappedWhileGetAPackStandsLowersIt`
  (`lilyTests/App`). On a simulator the walks' helpers `passRequestSent` and `passPackRequestSent` assert My
  sessions under the sheet before Done (`assertMySessionsStandsUnderTheSheet(leaving:)`,
  `lilyUITests/LilyUITestCase+RequestSent.swift`, `LilyCoachesTests+Packs.swift`). Not pinned by a test here:
  that a landing on a page that already stands, on the same pane, leaves `coachesLandedFor` as it is.
- **2026-12-18.** `lilyTests/Navigation/ShellPlaceKeeperTests.swift` (the keeper over this navigation, seven
  tests; [Implementations](./Implementations/EGM.md)) and `lilyTests/Navigation/AwaitedAnswerCallerTests.swift`
  (ten: an acceptance answered after the caller's session, a tournament's and an event's acceptance left
  during their second wait, the group behind a notice, the game and the tournament behind a reminder, a
  conversation and a room not kept, and a room placed for the caller who asked). The become-a-coach flow's
  exits: `lilyTests/Coaches/CoachWizardExitTests.swift`
  (`openMyCoachingLandsOnTheCoachingPaneWhateverLandedUnderTheFlow`,
  `blockSingleDaysLandsOnTheScheduleOverTheCoachingPaneWhateverLandedUnderTheFlow`,
  `aLandingThatStillStandsIsLeftAsItIs`). A link at a cold launch:
  `lilyTests/App/AppDependenciesOpenedLinkTests.swift`; `lilyTests/Navigation/LinkHostsRoutingTests.swift` now
  waits for the check before it reads where a debug launch's link went. The merge gate of 2026-12-18.
  `showsCoachesRoot` has no test by name: `CoachDoor`'s suites read through it.
- **2026-12-19.** `lilyTests/Navigation/AppNavigationPremiumTests.swift` (suite `AppNavigationPremiumTests`):
  `withNoSheetUpTheOfferGoesUpAtOnce`, `anAskFromInsideTheProfileSheetWaitsForTheSheetToGo` (the sheet is
  lowered at once and the offer, `.memberMark`, is raised only after `profileDidDismiss()`),
  `anAskIsDroppedWhenTheSessionEndsWhileTheSheetGoesDown`, `aPageShownUnderTheCoverLowersIt` (a notification's
  page) and `seeMyProfileRaisesTheProfileOnceTheCoverHasGone` (asked for once). Not pinned: that a session's end
  clears a cover that is up and the wish, and that `lowerShellSheets()` clears the wish (pinned since the merge
  review of 2026-12-20 by `aPageShownWhileTheCoverGoesTakesTheProfilesPlace`: "See my profile", then a
  notification's page before the cover has gone, and no profile is raised over the page). On a simulator
  `lilyUITests/LilyPremiumTests.swift` (`./scripts/ci.sh ui`) walks the cover:
  `testProfilesCardLeadsThroughTheOfferToAPurchaseAndTheMark` (the profile sheet down, the cover up, and "See my
  profile" bringing the sheet back once the cover has gone), `testAnotherMembersMarkOpensItsSheetAndThenTheOffer`
  (the cover after the small sheet, and Close returning to the profile under it) and
  `testAnEndedTrialIsSaidOnHomeAndLeadsBackToTheOffer` (Home's card). Walked by no UI test: the chip on a profile
  inside the profile sheet, and a screen opened under the cover while it is up.

- **2026-12-26, the low bucket (T3).** `AppNavigation.holdsShellSheet`: the profile sheet or the Premium cover stands over the
  tabs; `ShellCommands` reads it, so a keyboard shortcut does nothing under either. Not known here: another
  screen's wizard, the review and request sheets, an invite link's sheet
  [`lily/Core/Navigation/AppNavigation.swift:AppNavigation.holdsShellSheet`]. Test (unrun):
  `AppNavigationPremiumTests.theProfileSheetAndTheOffersCoverStandOverTheTabs`.

### The follow-up after the merge, 2026-12-26 (part 11)

- `ShellCommandGate` (`nonisolated struct`, `Equatable`): `showsShell`, `isLeavingShell`, `isUnderAPage`,
  `holdsShellSheet`, `isPresenting`; `allows` is true only when the first holds and none of the others
  [`lily/Core/Navigation/ShellCommandGate.swift:ShellCommandGate.allows`]. Built per command by
  `ShellCommands`. Tests (unrun): `lilyTests/Navigation/ShellCommandGateTests.swift` (3).
