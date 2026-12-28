# Core: Navigation

Source: `lily/Core/Navigation/`

The shell's navigation state and the app's own links. `AppNavigation` holds the selected tab, the paths of the four
tabs' stacks, the Coaches root's pane, the split Chats view's selection and the flags of what the shell presents over
its tabs; whatever opens a screen from elsewhere selects a tab and goes through it. `InviteLinkRouter` keeps the group
chat invite link the app is opened with, `AssociatedLink` says what makes a URL one of the app's own,
`ShellCommandGate` says whether a menu command may act, and `StackPush` lets a page push by value onto the stack it
stands on. What a screen that waits for an answer reads of the shell is in the two folders below:
[Interfaces](Interfaces/EGM.md) (`PlaceKeeping`) and [Implementations](Implementations/EGM.md) (`ShellPlaceKeeper`,
`NoPlace`).

This directory must never present anything itself (it is state the shell's views bind), read a size class or a
device, send a request, read or write disk, or log a URL: a link may carry a secret.

## Interface

### `AppNavigation` (`lily/Core/Navigation/AppNavigation.swift:AppNavigation`)

`@Observable`, main-actor, a `SessionObserver`. It is built with a `Sleep` and the tabs the shell draws
(`AppTab.shown` by default).

- State the shell's views bind:
  `lily/Core/Navigation/AppNavigation.swift:AppNavigation.selectedTab`,
  `lily/Core/Navigation/AppNavigation.swift:AppNavigation.homePath`,
  `lily/Core/Navigation/AppNavigation.swift:AppNavigation.chatPath`,
  `lily/Core/Navigation/AppNavigation.swift:AppNavigation.explorePath`,
  `lily/Core/Navigation/AppNavigation.swift:AppNavigation.coachesPath`,
  `lily/Core/Navigation/AppNavigation.swift:AppNavigation.coachesSegment`,
  `lily/Core/Navigation/AppNavigation.swift:AppNavigation.selectedConversation`,
  `lily/Core/Navigation/AppNavigation.swift:AppNavigation.isProfilePresented`,
  `lily/Core/Navigation/AppNavigation.swift:AppNavigation.premiumOffer`.
- State the shell's views read: `usesSplitChats` (written by the shell from the window's layout),
  `keepsTabBarWhole`, `coachesLanding`, `coachesStack`, `coachesLanded`, `coachesLandedFor`, `pendingCreate`,
  `pendingCoachWizard`, `holdsShellSheet`, `isLeavingShell`, `shellGeneration`
  (`lily/Core/Navigation/AppNavigation.swift:AppNavigation.shellGeneration`).
- Hooks the composition root sets once: `lily/Core/Navigation/AppNavigation.swift:AppNavigation.lowersReviewSheet`,
  `lily/Core/Navigation/AppNavigation.swift:AppNavigation.lowersRequestSheets`.
- Opening a screen from elsewhere:
  - `lily/Core/Navigation/AppNavigation.swift:AppNavigation.openInHome(_:)`,
    `lily/Core/Navigation/AppNavigation.swift:AppNavigation.openInChat(_:)`: the tab, with a destination pushed.
  - `lily/Core/Navigation/AppNavigation.swift:AppNavigation.open(group:)`,
    `lily/Core/Navigation/AppNavigation.swift:AppNavigation.open(event:)`,
    `lily/Core/Navigation/AppNavigation.swift:AppNavigation.open(tournament:)`: a detail, on Home.
  - `lily/Core/Navigation/AppNavigation.swift:AppNavigation.open(chat:)`: a group's chat, on the Chats tab.
  - `lily/Core/Navigation/AppNavigation.swift:AppNavigation.openInbox()`: the inbox, on the Chats tab.
  - `lily/Core/Navigation/AppNavigation.swift:AppNavigation.openFromNotification(_:)`: what a notification or the
    inbox asks for.
  - `lily/Core/Navigation/AppNavigation.swift:AppNavigation.requestCreate(_:)`: Explore with its create sheet.
- The roots: `popHomeToRoot()`, `popChatToRoot()`, `popExploreToRoot()`
  (`lily/Core/Navigation/AppNavigation.swift:AppNavigation.popHomeToRoot`),
  `lily/Core/Navigation/AppNavigation+Coaches.swift:popCoachesToRoot`.
- The shell's sheets:
  - `lily/Core/Navigation/AppNavigation.swift:AppNavigation.lowerShellSheets()`: the profile sheet, the Premium
    cover, the review sheet and the request sheets yield.
  - `lily/Core/Navigation/AppNavigation.swift:AppNavigation.closeProfile()`: lowers the profile sheet and returns
    once it has gone.
  - `lily/Core/Navigation/AppNavigation.swift:AppNavigation.profileDidDismiss()`: the sheet's `onDismiss`.
  - `lily/Core/Navigation/AppNavigation.swift:AppNavigation.leaveShell()`,
    `lily/Core/Navigation/AppNavigation.swift:AppNavigation.shellLeaveDidSettle()`: a sign-out asked for inside the
    app.
- The session: `lily/Core/Navigation/AppNavigation.swift:AppNavigation.startTab(for:)`,
  `lily/Core/Navigation/AppNavigation.swift:AppNavigation.startTab(signedIn:)`,
  `lily/Core/Navigation/AppNavigation.swift:AppNavigation.sessionDidRestore()`,
  `lily/Core/Navigation/AppNavigation.swift:AppNavigation.sessionDidEnd()`,
  `lily/Core/Navigation/AppNavigation.swift:AppNavigation.shows(_:)`.
- The Coaches tab (`lily/Core/Navigation/AppNavigation+Coaches.swift`):
  - `lily/Core/Navigation/AppNavigation+Coaches.swift:showCoaches(_:for:)`: lands on the root with a pane showing;
    the shell's sheets yield.
  - `lily/Core/Navigation/AppNavigation+Coaches.swift:landOnCoaches(_:for:)`: the landing alone, every sheet left
    where it stands.
  - `lily/Core/Navigation/AppNavigation+Coaches.swift:showCoaches(_:pushing:)`: the landing with one page over
    the root.
  - `lily/Core/Navigation/AppNavigation+Coaches.swift:pushOnCoaches(_:)`: what a pane of the root opens over it.
  - `lily/Core/Navigation/AppNavigation+Coaches.swift:coachesRequestShown()`: the pane showed the request's card.
  - `lily/Core/Navigation/AppNavigation+Coaches.swift:coachesPagePath`: what the path says to a `StackPage`.
  - `lily/Core/Navigation/AppNavigation+Coaches.swift:letTabBarMinimize()`: the landed root is scrolled.
  - `lily/Core/Navigation/AppNavigation+CoachesPop.swift:popCoaches(from:)`: pops the top page while the path
    still is the one given.
- The become-a-coach flow (`lily/Core/Navigation/AppNavigation+CoachWizard.swift`):
  `lily/Core/Navigation/AppNavigation+CoachWizard.swift:requestCoachWizard()`,
  `lily/Core/Navigation/AppNavigation+CoachWizard.swift:requestCoachWizardFromProfile()`,
  `lily/Core/Navigation/AppNavigation+CoachWizard.swift:takeCoachWizard()`.
- What the shell shows (`lily/Core/Navigation/AppNavigation+Place.swift`):
  `lily/Core/Navigation/AppNavigation+Place.swift:shownPath`,
  `lily/Core/Navigation/AppNavigation+Place.swift:showsCoachesRoot`,
  `lily/Core/Navigation/AppNavigation+Place.swift:showCoachesRootUnlessShown(_:)`.
- The Premium offer (`lily/Core/Navigation/AppNavigation+Premium.swift`):
  `lily/Core/Navigation/AppNavigation+Premium.swift:offerPremium(_:)`,
  `lily/Core/Navigation/AppNavigation+Premium.swift:closePremiumOffer(showingProfile:)`,
  `lily/Core/Navigation/AppNavigation+Premium.swift:premiumOfferDidDismiss()`.

### The links

- `lily/Core/Navigation/AssociatedLink.swift:AssociatedLink.parts(of:)`: the `URLComponents` of a URL that stands
  on the app's own ground, `nil` for any other.
- `lily/Core/Navigation/AssociatedLink.swift:AssociatedLink.url(path:fragment:)`: a link on the host the app
  writes its links on.
- `lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter`: `@Observable`, a `SessionObserver`; the root
  presents the join sheet and the sign-in sheet from its state.
  - `lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter.Pending`: the waiting link with an `id` that
    counts the links kept.
  - `lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter.pending`: the link waiting for its sheet.
  - `lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter.receive(_:)`: keeps a URL that is an invite link
    and answers whether it kept one.
  - `lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter.needsSignIn(in:)`,
    `lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter.joinable(in:)`: which sheet stands.
  - `lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter.signInDismissed(in:)`,
    `lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter.drop()`: the sheets are done with the link.

### The command gate and the stack push

- `lily/Core/Navigation/ShellCommandGate.swift:ShellCommandGate`: a value built per menu command from five facts
  (`showsShell`, `isLeavingShell`, `isUnderAPage`, `holdsShellSheet`, `isPresenting`);
  `lily/Core/Navigation/ShellCommandGate.swift:ShellCommandGate.allows` is the answer.
- `lily/Core/Navigation/StackPush.swift:StackPush`: a callable that appends a page to a bound `NavigationPath`;
  `standsInSheet` says the stack is a sheet's own.
- `lily/Core/Navigation/StackPush.swift:stackPush`: the environment value, `nil` on a stack without a bound path.
- `lily/Core/Navigation/StackPush.swift:pushesByValue(onto:inSheet:)`: the modifier that sets it; `inSheet`
  (default `false`) for the stack a sheet owns.

## Invariants

### Tabs and stacks

- `openInHome` and `openInChat` lower the shell's sheets, select the tab, then append to its path
  (`lily/Core/Navigation/AppNavigation.swift:AppNavigation.openInHome(_:)`).
- `open(chat:)` opens the group on Home while `AppConfig.FeatureFlags.chat` is off; on a split Chats view it
  selects `.room(id:)`; otherwise it pushes a `ChatDestination`
  (`lily/Core/Navigation/AppNavigation.swift:AppNavigation.open(chat:)`).
- A chat this model pushed that is still the top of the Chats stack is shown, never pushed over itself: the model
  keeps each pushed chat with the path as it stood, and forgets those whose path is longer than the current one
  (`lily/Core/Navigation/AppNavigation.swift:AppNavigation.pushedChats`).
- A split-view selection lowers the shell's sheets, selects Chats and pops the Chats stack to its root before it
  sets `selectedConversation` (`lily/Core/Navigation/AppNavigation.swift:AppNavigation.select(_:)`).
- `openInbox()` selects `.inbox` on a split Chats view and pushes `InboxDestination` otherwise
  (`lily/Core/Navigation/AppNavigation.swift:AppNavigation.openInbox()`).
- `openFromNotification` lands on Chats while the chat flag is on, on Home otherwise
  (`lily/Core/Navigation/AppNavigation.swift:AppNavigation.openFromNotification(_:)`).
- `requestCreate` selects Explore and parks the intent in `pendingCreate`; Explore consumes it
  (`lily/Core/Navigation/AppNavigation.swift:AppNavigation.requestCreate(_:)`).
- Nothing routes onto `explorePath` from elsewhere: it is bound so Explore's root can fade the tab bar
  (`lily/Core/Navigation/AppNavigation.swift:AppNavigation.explorePath`).
- A change of `selectedTab` lets go of `keepsTabBarWhole`
  (`lily/Core/Navigation/AppNavigation.swift:AppNavigation.selectedTab`).
- The start tab is Home for a signed-in user and Explore for everyone else; `selectedTab` starts on Explore and a
  restore that signs the user in moves it to Home
  (`lily/Core/Navigation/AppNavigation.swift:AppNavigation.startTab(signedIn:)`,
  `lily/Core/Navigation/AppNavigation.swift:AppNavigation.sessionDidRestore()`).
- The model never reads a size class: the shell writes `usesSplitChats`
  (`lily/Core/Navigation/AppNavigation.swift:AppNavigation.usesSplitChats`).
- `shownPath` is the path of the selected tab (`lily/Core/Navigation/AppNavigation+Place.swift:shownPath`).

### The shell's sheets and the session

- `lowerShellSheets()` clears `isProfilePresented`, `premiumOffer` and `showsProfileAfterOffer` and calls
  `lowersReviewSheet` and `lowersRequestSheets`: whatever shows a screen under or beside the shell's
  presentations calls it first (`lily/Core/Navigation/AppNavigation.swift:AppNavigation.lowerShellSheets()`).
- `holdsShellSheet` is true while the profile sheet is asked up or the Premium offer is set
  (`lily/Core/Navigation/AppNavigation.swift:AppNavigation.holdsShellSheet`).
- `closeProfile()` returns at once when the sheet is neither up nor on its way down; otherwise it clears the flag
  and waits for `profileDidDismiss()`, for at most `AppConfig.Shell.profileDismissalWait`; a wait that runs out
  ends for every waiter (`lily/Core/Navigation/AppNavigation.swift:AppNavigation.closeProfile()`).
- Raising the profile sheet again before it has gone resumes whoever waits for it
  (`lily/Core/Navigation/AppNavigation.swift:AppNavigation.isProfilePresented`).
- `leaveShell()` sets `isLeavingShell` at once, lowers the profile sheet and sleeps
  `DesignTokens.Duration.landingFade`, and returns when both are done; `shellLeaveDidSettle()` clears the flag
  (`lily/Core/Navigation/AppNavigation.swift:AppNavigation.leaveShell()`).
- `sessionDidEnd()` resumes the profile's waiters, clears `isLeavingShell`, increments `shellGeneration`, selects
  Explore, clears the conversation, both pending intents, the profile flag and the Premium offer, pops the four
  stacks, sets the Coaches pane to Find and lets go of `keepsTabBarWhole`
  (`lily/Core/Navigation/AppNavigation.swift:AppNavigation.sessionDidEnd()`).
- `offerPremium(_:)` lowers the profile sheet, waits for it to go, and raises the offer only if `shellGeneration`
  is the one it started with (`lily/Core/Navigation/AppNavigation+Premium.swift:offerPremium(_:)`).
- `closePremiumOffer(showingProfile:)` records the wish and clears the offer; `premiumOfferDidDismiss()` raises
  the profile sheet once, only when the wish stands
  (`lily/Core/Navigation/AppNavigation+Premium.swift:premiumOfferDidDismiss()`).

### The Coaches tab

- Every route to the Coaches tab does nothing in a build whose tabs do not hold it (`shows(.coaches)`)
  (`lily/Core/Navigation/AppNavigation+Coaches.swift:landOnCoaches(_:for:)`).
- A landing selects the tab, increments `coachesStack` when pages are left behind, pops the stack, sets the pane,
  increments `coachesLanding`, sets `keepsTabBarWhole` and records the request it is made for
  (`lily/Core/Navigation/AppNavigation+Coaches.swift:landOnCoaches(_:for:)`).
- `showCoaches(_:for:)` lowers the shell's sheets before it lands; `landOnCoaches(_:for:)` lowers none
  (`lily/Core/Navigation/AppNavigation+Coaches.swift:showCoaches(_:for:)`).
- `coachesLandedFor` holds the request a landing is made for until the pane has shown its card; a change of pane
  and any landing made for no request clear it
  (`lily/Core/Navigation/AppNavigation.swift:AppNavigation.coachesLandedFor`).
- `showCoaches(_:pushing:)` records the page it leaves alone on the path with the path as it stands; while that
  record holds, the same page asked again is shown (sheets lowered, tab and pane set) and not pushed over itself
  (`lily/Core/Navigation/AppNavigation+Coaches.swift:showCoaches(_:pushing:)`).
- `coachesLanded` is dropped as soon as `coachesPath` is no longer the recorded path
  (`lily/Core/Navigation/AppNavigation.swift:AppNavigation.coachesPath`).
- A pane of the root opens a page through `pushOnCoaches(_:)`, never through an item binding, so the path says
  whether the root is on top (`lily/Core/Navigation/AppNavigation+Coaches.swift:pushOnCoaches(_:)`).
- `popCoaches(from:)` removes the last entry only while the path is not empty and equals the path given; it
  answers whether it popped (`lily/Core/Navigation/AppNavigation+CoachesPop.swift:popCoaches(from:)`).
- `showsCoachesRoot` is true only while the Coaches tab is selected and its path is empty, whatever stands over
  the tabs (`lily/Core/Navigation/AppNavigation+Place.swift:showsCoachesRoot`).
- `showCoachesRootUnlessShown(_:)` lands only when the tabs do not show that pane's root already
  (`lily/Core/Navigation/AppNavigation+Place.swift:showCoachesRootUnlessShown(_:)`).
- `requestCoachWizard()` lands on Find and sets `pendingCoachWizard`; `takeCoachWizard()` answers once and leaves
  none behind (`lily/Core/Navigation/AppNavigation+CoachWizard.swift:takeCoachWizard()`).
- `requestCoachWizardFromProfile()` waits for the profile sheet to go and asks only if `shellGeneration` is the
  one it started with (`lily/Core/Navigation/AppNavigation+CoachWizard.swift:requestCoachWizardFromProfile()`).

### Links

- A URL is the app's own only with the scheme `AppConfig.AssociatedLinks.scheme`, a host (as written,
  lower-cased, compared whole) in `AppConfig.AssociatedLinks.acceptedHosts`, no port and no credentials
  (`lily/Core/Navigation/AssociatedLink.swift:AssociatedLink.parts(of:)`).
- The app writes its links on `AppConfig.AssociatedLinks.host` alone
  (`lily/Core/Navigation/AssociatedLink.swift:AssociatedLink.url(path:fragment:)`).
- `receive(_:)` keeps a URL only when `GroupChatInviteLink(url:)` reads it and the build takes links (groups and
  chat both on); the link that is already waiting keeps its presentation; a new link replaces the waiting one,
  takes the next `id` and lowers the shell's sheets
  (`lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter.receive(_:)`).
- The sign-in sheet stands for a waiting link while nobody is signed in, the join sheet once someone is
  (`lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter.needsSignIn(in:)`,
  `lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter.joinable(in:)`).
- A sign-in sheet closed without a sign-in drops the link; closed by a sign-in, the link stays
  (`lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter.signInDismissed(in:)`).
- The router joins nothing and drops the link at the session's end
  (`lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter.sessionDidEnd()`).
- No log line of the router holds a URL or a token; its lines are "Ignored a URL that is no invite link" (debug),
  "Invite link ignored: group chats are switched off in this build" (info), "Invite link received again; its
  sheet stands" (debug), "Invite link received (<n> this run)" (info) and "Invite link dropped: the sign-in was
  closed" (info), all under `.groups` (`lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter.receive(_:)`).

### The command gate and the stack push

- A command may act only while the session shows the shell, the shell is not leaving, no page lies over it, it
  holds no sheet of its own and nothing is presented over the window
  (`lily/Core/Navigation/ShellCommandGate.swift:ShellCommandGate.allows`).
- `pushesByValue(onto:inSheet:)` goes on the `NavigationStack` itself, so every page it holds reads `stackPush`;
  a screen that opens another in place pushes through it, never through an item binding
  (`lily/Core/Navigation/StackPush.swift:pushesByValue(onto:inSheet:)`).
- A sheet never presents another: on a stack whose `stackPush.standsInSheet` is true, a form a page would raise
  as a sheet is a page pushed on that stack. The profile sheet's stack is the one that says so
  (`lily/Core/Navigation/StackPush.swift:StackPush`).

## Side Effects

- Observable state only: the views that bind it present and push. `AppNavigation` logs nothing.
- `closeProfile()` and `leaveShell()` suspend their caller (a continuation resumed by `profileDidDismiss()`, a
  bounded `Deadline`, the injected `Sleep`).
- `lowerShellSheets()` calls the two hooks the composition root sets (the review prompt, the request sheets).
- `InviteLinkRouter` logs under `.groups` and calls `AppNavigation.lowerShellSheets()` when it keeps a link.
- No network, disk or notification anywhere in the directory.

## Verification

- `./scripts/ci.sh unit`, the suites under `lilyTests/Navigation/`:
  - `AppNavigationTests.swift`: tabs, the opens, the split view, the session's end, the start tab;
  - `AppNavigationChatStackTests.swift`: a chat that is the top of the Chats stack is not pushed over itself;
  - `AppNavigationCoachesTests.swift`: the landings, the recorded page, the review sheet lowered with the
    profile's;
  - `AppNavigationRequestSheetTests.swift`: the request sheets yield, and `landOnCoaches` leaves them;
  - `AppNavigationLeavingTests.swift`: `leaveShell()`, `closeProfile()` and its bounded wait;
  - `AppNavigationPremiumTests.swift`: the offer raised, closed, and followed by the profile;
  - `AssociatedLinkTests.swift` and `LinkHostsRoutingTests.swift`: the app's own ground, both hosts;
  - `InviteLinkRouterTests.swift`: the link kept, replaced, dropped;
  - `ShellCommandGateTests.swift`: the gate;
  - `ShellPlaceKeeperTests.swift` and `AwaitedAnswerCallerTests.swift`: the place a waiting screen reads (the
    two folders below).
- Elsewhere: `lilyTests/UI/StackPageRuleTests.swift` (what `coachesPagePath` feeds),
  `lilyTests/Coaches/CoachesAwaitedPlaceTests.swift` and `lilyTests/Coaches/CoachWizardExitTests.swift` (the
  Coaches landings as the feature uses them), `lilyTests/GroupChats/GroupChatInviteLinkTests.swift` and
  `lilyTests/Coaches/CoachShareLinkTests.swift` (the two kinds of link over `AssociatedLink`).
- `./scripts/ci.sh ui`: `lilyUITests/LilyGroupChatTests+FormerHostLink.swift` and
  `lilyUITests/LilyCoachesTests+FormerHostLink.swift` (a link on the former host opens),
  `lilyUITests/LilyGroupsTests+InPlaceChat.swift` (a chat opened in place is pushed on the stack it stands on).
- The tab shortcuts are pressed by the UI tests' `selectTabByShortcut` (`lilyUITests/LilyUITestCase+Screens.swift`);
  that a command is refused under a presentation is pinned by `ShellCommandGateTests.swift` alone.
