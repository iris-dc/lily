# Shell

Source: `lily/Features/Shell/`

## Overview

The main shell around the signed-in and guest experience: the `TabView` of Home, Explore, Coaches (behind
`AppConfig.FeatureFlags.coaches`; 2026-12-06, slice Y2 of the coaches plan) and Chats (behind
`AppConfig.FeatureFlags.chat`), the corner control and the profile sheet mount (the profile is no tab since
2026-11-07, the relocation contract), the Home root and its overview, the Explore and Chats tab wrappers, and the
app-lifetime services behind them. The feature has no direct source files. `Models` holds the tab list, the create
intent, the guest-or-overview rule and the segmented Home's pane list (`HomeSegment`, 2026-11-14); `Services` holds `ShellLists` (the Home and Explore list view models
and, since 2026-12-06, Find's coaches,
owned for the app's lifetime and cleared with the session), `ShellSync` (the ordered per-user sync chain run for every
scene phase and user), `TabBadgeRenderer` (the Chats tab's unread count drawn into its glyph image, cached per
count and colour; 2026-11-12) and, since 2026-12-18, `HomeLoads` (Home's reads in a task of their own, once per
occasion); `Views` draws the tabs and screens from `dependencies.lists` and `dependencies.navigation`. The
screens inside the tabs and the sheet (`ProfileView`, `ChatsView`, `ChatsSplitView`, `EventListView`,
`EventDetailView`, the carousels) belong to other features, and so does the whole Coaches tab (`CoachesTab`,
[`../Coaches/EGM.md`](../Coaches/EGM.md)): this feature mounts it, lists it in `AppTab` and owns its list.

Since 2026-12-22 the corner button's circle wears the signed-in caller's photo, from the profile's snapshot, over
the initials or the glyph ([Views](./Views/EGM.md); `docs/notes/photos.md`).

## Subdirectories & Boundaries

- Models: [./Models/EGM.md](./Models/EGM.md) - `AppTab` (`home`, `explore`, `coaches` (2026-12-06), `chat`;
  `shown` drops `coaches` and `chat` each with its flag off, `shown(coaches:chat:)` taking the flags as
  parameters; `title`), `CreateIntent` (`game`, `group`, `tournament`), `HomeContent` (`signInPrompt` or
  `overview` from `SessionState.isSignedIn`), and `HomeSegment` (2026-11-14: `events`, `tournaments`, `groups`;
  `offered(groups:tournaments:)` under the feature flags with events always kept, plus each segment's copy, glyph
  and wizard seed — the whole-screen `HomeOverviewState` rule was deleted with the segmented redesign; a pane's
  state is the shared `ListState` in `lily/Core/Changes`). All `nonisolated`, pure.
- Services: [./Services/EGM.md](./Services/EGM.md) - `ShellLists: SessionObserver` (`homeEvents`, `homeTournaments`,
  `exploreEvents`, `discover`, `exploreTournaments` and, since 2026-12-06, `coaches`, Find's list, which the
  Coaches tab loads when it first shows and nothing here loads at launch; `loadExploreIfStale()` runs the three
  position-first loads
  concurrently behind their flags; `sessionDidEnd()` clears all six) and `ShellSync` (`restore()` = session check then
  `push.openPendingTap()`; `run(active:user:)` = session check, the interests check (`InterestsPrompt`, 2026-12-01,
  before anything loads: a landing registration's check is waited for, a first-frame page's profile read runs
  alongside, and an account that is not being asked costs no request, 2026-12-02), account,
  realtime `setDesired`, groups, inbox, block list, the caller's bookings and own coach (`ShellSync.Coaching`,
  2026-12-06, behind `AppConfig.FeatureFlags.coaches`), push offer and sync, with
  Explore's loads alongside, a cancellation guard between every step and nothing loaded for a signed-out visitor or
  an inactive phase; Explore's loads and the permission offer are held back while the interests page is due, and
  `interestsDidSettle(active:)` starts the one and makes the other when it goes, unless the app is in the
  background; since 2026-12-19, in a build with Premium, an active run ends with the caller's Premium
  (`ShellSync.Premium`: `PremiumSettling.settle()`, the state once a session and the purchases the store holds,
  then `WelcomeOffering.dropIfMember()`, a member being owed no welcome offer),
  and the two are held back for the Premium welcome offer as for the interests page, `entryIsCovered`),
  and `TabBadgeRenderer` (the badged Chats glyph:
  `icon(symbol:count:glyphColor:badgeColor:)`, `nil` at zero, "99+" cap, one cached composite per count and colour;
  2026-11-12); since 2026-12-18 `HomeLoads` (`loadIfStale(for:)`: the session check, then the caller's games,
  groups, tournaments and bookings alongside through a `SingleFlight` keyed by the occasion, so an occasion
  that follows another cancels no read; the position asked after, outside the flight).
- Views: [./Views/EGM.md](./Views/EGM.md) - `MainTabView` (the `TabView` bound to `AppNavigation.selectedTab`, empty
  with the bar hidden while `!showsContent`, chat badge from `unreadCenter` and `inbox.hasUnread` drawn into the glyph image
  (`TabBadgeRenderer`, 2026-11-12: the system badge is immovable on the iOS 26 bar), outline glyphs via
  `UIImage.SymbolConfiguration`, `usesSplitChats` from `LayoutMode`; mounts the profile sheet above the per-tab
  language identity and reports its dismissal to `AppNavigation.profileDidDismiss()`, 2026-12-04; since
  2026-12-07 it also mounts the Coaches feature's review sheet, once for the shell, on `ReviewPrompt.presented`
  (it goes down with the profile sheet, `AppNavigation.lowerShellSheets()`),
  runs the review prompt's task on every occasion that may make it due, and keeps the tab bar whole while
  `AppNavigation.keepsTabBarWhole`; since 2026-12-19 it presents the Premium offer as the shell's one cover, on
  `AppNavigation.premiumOffer`, with a popup mount of its own),
  `TabBarBareCircle` (the UIKit seam keeping the minimized circle's mirrored glyph plain, so the unread count fades
  with the menu), `ProfileCornerButton` (the shared `.topBarLeading` control at
  the five stack roots, the Coaches root among them since 2026-12-06, initials or the person glyph, raising
  `AppNavigation.isProfilePresented`; 2026-11-07),
  `HomeTab` and `ChatTab` (the stacks bound to
  `homePath` and `chatPath`; the iPad split view for a signed-in regular width), `HomeView` (guest prompt or overview;
  loads after `sessionController.restore()` only for `.overview`, keyed on user id and change versions (since
  2026-12-18 through `HomeLoads`, which the view's task asks); hosts the
  create button's wizard through the shared `creationWizardPresenter` — a cover on compact, a form sheet otherwise;
  2026-11-14),
  `HomeOverview` (the segmented Events | Tournaments | Groups panes, one list at a time with a per-segment create
  button, count line, empty and failed states, and pull-to-refresh of the visible segment alone; 2026-11-14; since
  2026-12-19 Premium's card above the lists while `PremiumMoments` has one), `ExploreTab` (`EventListView` with the
  group and tournament carousels, reloading on `groupChanges` and `tournamentChanges`), `GuestSignInPrompt`.
