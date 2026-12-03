# Navigation

Source: `lily/Core/Navigation/`

## Overview

The shell's navigation state in one observable object: the selected tab, the `NavigationPath` of the Home, Chats
and Explore stacks (Explore's bound 2026-11-24 so its root can slide the tab bar with a pushed detail; nothing
routes through it from elsewhere), on a regular width the conversation the Chats split view shows, and whether the
profile sheet is up (2026-11-07, the relocation contract). Anything that opens a screen from elsewhere
(a group detail's "Open chat", an accepted invite, a tapped notification, a keyboard shortcut) selects a tab and goes
through this type, so the tab bar and the stack roots are the only views that bind to it. It observes the session so a
sign-out resets every per-user path. Beside it (2026-12-02) `InviteLinkRouter` keeps the group chat invite link the
app was opened with until its sheet is done with it; the root presents the sign-in and join sheets from its state
(`lily/Features/GroupChats/Views/InviteLinkPresenter.swift`).

## Interface

- `@Observable final class AppNavigation: SessionObserver` (main-actor). State: `var selectedTab: AppTab = .explore`,
  `var homePath = NavigationPath()`, `var chatPath = NavigationPath()`, `var explorePath = NavigationPath()`
  (2026-11-24: bound by Explore's root so `animatesTabBar` can slide the bar with a pushed detail; Explore pushes
  value links only, nothing routes here from elsewhere), `var usesSplitChats = false`,
  `var selectedConversation: ConversationSelection?`, `var pendingCreate: CreateIntent?`,
  `var isProfilePresented = false` (the profile sheet `MainTabView` presents; the corner button on every tab root sets
  it, 2026-11-07), `private(set) var shellGeneration = 0` [`lily/Core/Navigation/AppNavigation.swift:AppNavigation`].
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
  `AppNavigationTests.signOutResetsTheTabAndTheStacks`) [`AppNavigation.swift:AppNavigation.sessionDidEnd()`].
- `isProfilePresented` is only state: the model presents nothing itself. The shell also clears it the moment the terms
  sheet must present (the profile sheet yields; the mount and the yield are `MainTabView`'s,
  `docs/egm/lily/Features/Shell/Views/EGM.md`) [`AppNavigation.swift:AppNavigation`].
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
  [`AppNavigation.swift:AppNavigation`].
- `InviteLinkRouter` writes `navigation.isProfilePresented` and logs under `.groups` without ever naming a URL or a
  token: info "Invite link received (<n> this run)" and "Invite link dropped: the sign-in was closed", "Invite link ignored: group chats are switched off in this build", debug
  "Ignored a URL that is no invite link" and "Invite link received again; its sheet stands"; it reads
  `AppConfig.FeatureFlags.groups` and `.chat` through its `takesLinks` default [`lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter`].

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/Navigation`)
- `lilyTests/Navigation/InviteLinkRouterTests.swift` (`anyoneElseSignsInFirstAndTheLinkIsKept`,
  `closingTheSignInDropsTheLink`, `aSecondLinkReplacesTheFirstAndTheSameLinkAgainChangesNothing`,
  `aBuildWithoutGroupChatsIgnoresTheLink`, `noLineNamesTheLink`).
