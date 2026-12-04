# Navigation

Source: `lily/Core/Navigation/`

## Overview

The shell's navigation state in one observable object: the selected tab, the `NavigationPath` of the Home, Chats
and Explore stacks (Explore's bound 2026-11-24 so its root can fade the tab bar with a pushed detail; nothing
routes through it from elsewhere), on a regular width the conversation the Chats split view shows, whether the
profile sheet is up (2026-11-07, the relocation contract) and, since 2026-12-04, the way out of the shell for a
sign-out asked for inside the app: the profile sheet lowered and the landing drawn over a shell that takes no
touches meanwhile (`isLeavingShell`) before the session ends. Anything that opens a
screen from elsewhere
(a group detail's "Open chat", an accepted invite, a tapped notification, a keyboard shortcut) selects a tab and goes
through this type, so the tab bar and the stack roots are the only views that bind to it. It observes the session so a
sign-out resets every per-user path. Beside it (2026-12-02) `InviteLinkRouter` keeps the group chat invite link the
app was opened with until its sheet is done with it; the root presents the sign-in and join sheets from its state
(`lily/Features/GroupChats/Views/InviteLinkPresenter.swift`).

## Interface

- `@Observable final class AppNavigation: SessionObserver` (main-actor), `init(sleep: @escaping Sleep =
  systemSleep)` (2026-12-04: the clock behind the two waits below, so a test holds it). State:
  `var selectedTab: AppTab = .explore`,
  `var homePath = NavigationPath()`, `var chatPath = NavigationPath()`, `var explorePath = NavigationPath()`
  (2026-11-24: bound by Explore's root so `animatesTabBar` can fade the bar with a pushed detail; Explore pushes
  value links only, nothing routes here from elsewhere), `var usesSplitChats = false`,
  `var selectedConversation: ConversationSelection?`, `var pendingCreate: CreateIntent?`,
  `var isProfilePresented = false` (the profile sheet `MainTabView` presents; the corner button on every tab root sets
  it, 2026-11-07), `private(set) var isLeavingShell = false` (2026-12-04: whether the landing is drawn over the
  shell ahead of the session's end; the root reads it, and nothing reaches the shell meanwhile; not to be mixed up
  with `InterestsPrompt.coversShell`, which is unrelated), `private(set) var shellGeneration = 0`
  [`lily/Core/Navigation/AppNavigation.swift:AppNavigation`].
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
  [`AppNavigation.swift:AppNavigation`].
- Resetting: `popHomeToRoot()`, `popChatToRoot()`, `popExploreToRoot()` (2026-11-24)
  [`AppNavigation.swift:AppNavigation.popHomeToRoot()`].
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

## Invariants

- `openInHome` sets `selectedTab = .home` then appends to `homePath`; `openInChat` sets `.chat` then appends to
  `chatPath`; both, and the split view's `select(_:)`, first clear `isProfilePresented` (2026-12-01): a screen asked
  for from inside the profile sheet (a create from a group's detail there, a chat's system row) must not land
  under it (`AppNavigationTests.openingAScreenOnATabTakesTheProfileSheetDown`); `open(group:)`, `open(event:)` and `open(tournament:)` go through `openInHome`
  [`AppNavigation.swift:AppNavigation.openInHome(_:)`, `AppNavigation.swift:AppNavigation.openInChat(_:)`].
- `open(chat:)`: with `AppConfig.FeatureFlags.chat` off it opens the group on Home instead; with `usesSplitChats` it
  selects `.room(id: group.id)` in the split view's detail; otherwise it pushes `ChatDestination(group:)` on Chats,
  unless a chat this method pushed is still the top of the Chats stack: then it only selects the tab and takes the
  profile sheet down, so a chat is never pushed over itself on the path. The top is known from `pushedChats`, each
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
- `startTab(signedIn:)` is `.home` for a signed-in user and `.explore` for everyone else; `startTab(for:)` reads
  `state.isSignedIn`; `sessionDidRestore()` selects the signed-in start tab
  [`AppNavigation.swift:AppNavigation.startTab(signedIn:)`, `AppNavigation.swift:AppNavigation.sessionDidRestore()`].
- `sessionDidEnd()` increments `shellGeneration` (the root keys the shell on it), selects Explore, clears
  `selectedConversation`, `pendingCreate` and `isProfilePresented`, and empties all three paths (walked by
  `AppNavigationTests.signOutResetsTheTabAndTheStacks`); since 2026-12-04 it first lets go whoever still waits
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
  per-user state, and by whatever shows a screen under the sheet (a push onto a tab, an invite link's sheet): an
  ancestor cannot present over a live descendant presentation. The mount is `MainTabView`'s
  (`docs/egm/lily/Features/Shell/Views/EGM.md`) [`AppNavigation.swift:AppNavigation.isProfilePresented`].
- `usesSplitChats` is set by the shell from the window's layout; the model never reads a size class
  [`AppNavigation.swift:AppNavigation.usesSplitChats`].
- `InviteLinkRouter.receive(_:)` keeps a URL only when `GroupChatInviteLink(url:)` parses it; any other URL changes
  nothing and answers `false`. With `takesLinks` off (the groups or the chat flag off: a group chat needs both, and
  such a build has no screen to join into) a link is logged and ignored the same way, and nothing yields to it.
  The link that is already pending answers `true` and changes nothing, since the
  system may hand one universal link over both as a URL and as a user activity. Another link replaces the pending
  one under the next `id` (a count of the links kept, never the token) and clears
  `navigation.isProfilePresented`, since the root's sheet takes the place of a sheet a screen under it has up
  [`lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter.receive(_:)`]. Its callers are the root's
  `InviteLinkPresenter` (a universal link, as a URL or a user activity), `-open-url` in a debug build and, since
  2026-12-03, an invite link tapped in a chat message (`MessageLinkOpener.takes(_:)`,
  `lily/Features/Chat/Services/MessageLinkOpener.swift`: only a URL that `GroupChatInviteLink(url:)` reads gets
  here, any other address goes to the browser unasked), which reads the answer: `true` keeps the tap in the app,
  `false` hands the link to the system's browser — so what `receive(_:)` answers for an invite link decides
  whether that tap leaves the app. A kept link tapped in a chat inside the profile sheet therefore closes that
  sheet (known and accepted).
- `needsSignIn(in:)` is a pending link with nobody signed in (a guest and a signed-out visitor alike);
  `joinable(in:)` is the pending link once someone is. `signInDismissed(in:)` drops the link only when the state is
  still not signed in: the sign-in sheet closing itself after a sign-in keeps it for the join sheet. `drop()` and
  `sessionDidEnd()` clear it. Nothing here joins a chat
  [`lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter.signInDismissed(in:)`].

## Side Effects

- Mutates its own observable state only; no I/O, no logging. Reads `AppConfig.FeatureFlags.chat`
  [`AppNavigation.swift:AppNavigation`]. Since 2026-12-04 it also waits: `closeProfile()` suspends its caller on a
  continuation until the sheet's dismissal, a raised sheet, the session's end or the deadline
  (`AppConfig.Shell.profileDismissalWait`), and `leaveShell()` sleeps `DesignTokens.Duration.landingFade`, both on
  the `sleep` given at `init` (`systemSleep` in the app). It still ends no session and runs no caller's code
  [`AppNavigation.swift:AppNavigation.closeProfile()`, `AppNavigation.swift:AppNavigation.leaveShell()`].
- `InviteLinkRouter` writes `navigation.isProfilePresented` and logs under `.groups` without ever naming a URL or a
  token: info "Invite link received (<n> this run)" and "Invite link dropped: the sign-in was closed", "Invite link ignored: group chats are switched off in this build", debug
  "Ignored a URL that is no invite link" and "Invite link received again; its sheet stands"; it reads
  `AppConfig.FeatureFlags.groups` and `.chat` through its `takesLinks` default [`lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter`].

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
  `~/.claude/projects/-Users-makshr-lily/reviews/2026-12-04-corrections/round4/`). No test taps the shell while
  it is leaving; the two refusals are `AppRootView`'s and `ShellCommands`'. Open: on a stalled network the inert
  landing stands until the session's last word is said; an expired session and an account deletion's
  acknowledgment end the session without `leaveShell()`.
- `lilyTests/Navigation/InviteLinkRouterTests.swift` (`anyoneElseSignsInFirstAndTheLinkIsKept`,
  `closingTheSignInDropsTheLink`, `aSecondLinkReplacesTheFirstAndTheSameLinkAgainChangesNothing`,
  `aBuildWithoutGroupChatsIgnoresTheLink`, `noLineNamesTheLink`).
