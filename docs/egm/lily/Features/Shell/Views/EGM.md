# Shell: Views

Source: `lily/Features/Shell/Views/`

The shell a signed-in user or a guest lives in: the tab view (Home, Explore, Coaches, Chats), the roots of the Home,
Explore and Chats tabs, the Home overview, the corner control that opens the profile, the guest's sign-in prompt and
the guard that keeps the minimized tab bar's Chats glyph plain. The views here mount other features' screens and wire
them to `AppDependencies`: lists come from `dependencies.lists` (`ShellLists`), navigation state from
`dependencies.navigation` (`AppNavigation`), loads from `dependencies.homeLoads` and the view models.

This directory must never hold business logic, send a request itself, read or write disk, decide by device instead
of `LayoutMode`, or present a sheet over a sheet. It logs one line only (the circle guard's warning).

## Interface

- `MainTabView` (`lily/Features/Shell/Views/MainTabView.swift:MainTabView`): the shell's `TabView`, which the root
  (`AppRootView`) keeps for the app's lifetime. It takes `dependencies` and `showsContent`; with `showsContent` false
  every tab is empty and the bar is hidden. It mounts the shell's three presentations: the profile sheet, the Premium
  offer's cover and the coach review sheet.
- `HomeTab` (`lily/Features/Shell/Views/HomeTab.swift:HomeTab`): the Home tab, one `NavigationStack` bound to
  `AppNavigation.homePath` over `HomeView`.
- `HomeView` (`lily/Features/Shell/Views/HomeView.swift:HomeView`): the Home root: the guest's prompt or the
  overview, the navigation title, the corner button, the group and event destinations of Home's stack, the creation
  wizard's presenter and the task that asks for Home's loads.
- `HomeOverview` (`lily/Features/Shell/Views/HomeOverview.swift:HomeOverview`): the signed-in Home content: the
  Events | Tournaments | Groups picker, the create button, the next session's card, Premium's card and the visible
  segment's list. It takes the groups store, the two list view models, `dependencies`, `moment` (the minute the
  screen's timeline is at) and `onCreate`.
- `HomeNextSession` (`lily/Features/Shell/Views/HomeNextSession.swift:HomeNextSession`): the caller's next session
  with a coach as a card on Home, drawn over the Coaches feature's `NextSessionCard` and
  `HomeNextSessionViewModel`.
- `ExploreTab` (`lily/Features/Shell/Views/ExploreTab.swift:ExploreTab`): the Explore tab: the shared
  `EventListView` with the group and tournament carousels as its header.
- `ChatTab` (`lily/Features/Shell/Views/ChatTab.swift:ChatTab`): the Chats tab: a `NavigationStack` bound to
  `AppNavigation.chatPath` over `ChatsView`, or `ChatsSplitView` on a regular width for a signed-in caller.
- `GuestSignInPrompt` (`lily/Features/Shell/Views/GuestSignInPrompt.swift:GuestSignInPrompt`): what a guest sees
  where a signed-in user's own content stands (Home, Chats, My sessions): the shared empty state with a Sign in
  button that presents `SignInSheet`. It takes `symbolName`, `message` and `dependencies`.
- `ProfileCornerButton` (`lily/Features/Shell/Views/ProfileCornerButton.swift:ProfileCornerButton`): the top-leading
  `ToolbarContent` of every tab root (Home, Explore's list, Coaches, Chats and the split view's list): the caller's
  avatar circle, which raises the profile sheet.
- `TabBarBareCircle` (`lily/Features/Shell/Views/TabBarBareCircle.swift:TabBarBareCircle`): a `UIViewRepresentable`
  mounted behind the tab view on compact widths. It takes `count`, `renderer` (`TabBadgeRenderer`) and `logger`.
  - `lily/Features/Shell/Views/TabBarBareCircle.swift:TabBarBareCircle.isMinimizedCircle(paneWidth:)`: whether a
    pane of the bar is the minimized circle.
  - `lily/Features/Shell/Views/TabBarBareCircle.swift:TabBarBareCircle.isDrawable(_:upTo:)`: whether nothing from a
    view up to, excluding, a boundary view is hidden or transparent.
  - `lily/Features/Shell/Views/TabBarBareCircle.swift:GuardView`: the UIKit view that finds the bar and its circle
    and swaps the mirrored image; `rearmIfDetached()` and `teardown()` are called by the representable alone.

## Invariants

### The tab view

- The Coaches tab exists only under `AppConfig.FeatureFlags.coaches` and the Chats tab only under
  `AppConfig.FeatureFlags.chat` (`lily/Features/Shell/Views/MainTabView.swift:MainTabView.body`).
- Each tab's screen carries `.id(language)`, so a new language rebuilds the tab's tree; the `TabView` itself carries
  no such id, so the bar only re-renders its titles (`lily/Features/Shell/Views/MainTabView.swift:MainTabView.body`).
- While `showsContent` is false a tab holds `Color.clear` with the tab bar hidden, so no screen loads or asks for the
  position behind the landing, and the bar stays built (`lily/Features/Shell/Views/MainTabView.swift:MainTabView.content`).
- The change of `showsContent` is never animated (`.animation(nil, value: showsContent)`): the bar shows at once
  under the landing (`lily/Features/Shell/Views/MainTabView.swift:MainTabView.body`).
- The bar minimizes on a scroll down except while `AppNavigation.keepsTabBarWhole` is true
  (`lily/Features/Shell/Views/MainTabView.swift:MainTabView.body`).
- The shell tells the navigation model which Chats layout is on screen: `usesSplitChats` is written from
  `layoutMode.isRegular`, at the first frame and on every change
  (`lily/Features/Shell/Views/MainTabView.swift:MainTabView.body`).
- The profile sheet has one presentation, here, on `AppNavigation.isProfilePresented`, above each tab's
  `.id(language)`; `ProfileView` takes the language as an input, so it re-renders in place. Its `onDismiss` calls
  `AppNavigation.profileDidDismiss` (`lily/Features/Shell/Views/MainTabView.swift:MainTabView.body`).
- The Premium offer has one presentation, the shell's one full-screen cover, on `AppNavigation.premiumOffer`; the
  cover mounts `.errorPopup` itself and its `onDismiss` calls `dependencies.premiumOfferDidDismiss`
  (`lily/Features/Shell/Views/MainTabView.swift:MainTabView.body`).
- The coach review sheet has one presentation, here, on `ReviewPrompt.presented`
  (`lily/Features/Shell/Views/MainTabView.swift:MainTabView.body`).
- The review prompt's task is keyed by `ReviewOccasion` (the shell being up, the candidate's id, the profile sheet,
  the Premium cover, the scene phase); it calls `ReviewPrompt.offerWhenFree(shellIsUp:)` only while the scene is
  active (`lily/Features/Shell/Views/MainTabView.swift:ReviewOccasion`).
- The shell is up while `showsContent` is true and `AppNavigation.isLeavingShell` is false
  (`lily/Features/Shell/Views/MainTabView.swift:MainTabView.isShellUp`).
- The Chats badge counts the rooms with unread messages plus one when the inbox holds something unseen
  (`lily/Features/Shell/Views/MainTabView.swift:MainTabView.unreadChats`).
- A tab's glyph is a `UIImage` with the symbol weight `DesignTokens.TabBar.symbolWeight`, rendered as a template;
  the tab stays findable by `AppTab.title` (`lily/Features/Shell/Views/MainTabView.swift:MainTabView.tabLabel(for:symbol:)`).
- The Chats label draws the unread count into the glyph through `TabBadgeRenderer.icon`; the composite is not tinted
  by the bar, so its glyph colour follows the selection here (accent when selected,
  `DesignTokens.TabBar.unselectedGlyphColor` otherwise); at a count of zero the plain template label stands
  (`lily/Features/Shell/Views/MainTabView.swift:MainTabView.chatTabLabel(count:selected:)`).
- The drawn badge is not in the accessibility tree: the Chats tab carries `AppBranding.Chats.unreadChats(_:)` as its
  accessibility value while the count is above zero (`lily/Features/Shell/Views/MainTabView.swift:MainTabView.body`).
- The `TabBadgeRenderer` is `@State`, kept across body runs, so each count's image is rendered once
  (`lily/Features/Shell/Views/MainTabView.swift:MainTabView.badgeRenderer`).
- `TabBarBareCircle` is mounted only under the chat flag and on a width that is not regular: the iPad's top bar has
  no circle (`lily/Features/Shell/Views/MainTabView.swift:MainTabView.body`).

### The circle guard

- A pane is the minimized circle only when its model width is above zero and at most
  `AppConfig.Shell.tabBarCircleMaxWidth`
  (`lily/Features/Shell/Views/TabBarBareCircle.swift:TabBarBareCircle.isMinimizedCircle(paneWidth:)`).
- A view is drawable when no view from it up to, excluding, the boundary is hidden or has an alpha under
  `AppConfig.Shell.tabBarDrawableAlphaMinimum`
  (`lily/Features/Shell/Views/TabBarBareCircle.swift:TabBarBareCircle.isDrawable(_:upTo:)`).
- The swap is on identity alone: the mirror's image is replaced by the plain template Chats glyph only when
  `TabBadgeRenderer.isComposite` says it is one of the renderer's composites, so another tab's glyph is never touched
  and the replacement does not re-trigger (`lily/Features/Shell/Views/TabBarBareCircle.swift:GuardView.keepPlain`).
- The swap runs synchronously inside the mirror's `image` observation, in the transaction that stamped the composite
  (`lily/Features/Shell/Views/TabBarBareCircle.swift:GuardView.findCircle(in:)`).
- A churn of the bar's panes or of the circle's subviews re-judges the bound mirror (windowed, inside its pane,
  drawable below the pane, the pane still circle-narrow and a subview of the bar); a mirror that fails starts the
  whole search again with a fresh budget (`lily/Features/Shell/Views/TabBarBareCircle.swift:GuardView.mirrorIsValid`).
- The search is bounded: `AppConfig.Shell.tabBarFindAttempts` tries, `AppConfig.Shell.tabBarFindRetryDelay` apart,
  and no polling once a mirror is bound (`lily/Features/Shell/Views/TabBarBareCircle.swift:GuardView.scheduleRetry`).
- A search that spends its budget with no tab bar in the window logs one warning under `.ui`, "Tab bar circle guard
  stood down: no tab bar in the window" (`lily/Features/Shell/Views/TabBarBareCircle.swift:GuardView.scheduleRetry`).
- The representable carries `count` so that its value changes: SwiftUI skips `updateUIView` for an unchanged value,
  and the update is where a guard whose adopted bar left the window re-arms
  (`lily/Features/Shell/Views/TabBarBareCircle.swift:GuardView.rearmIfDetached`).
- Leaving the window, and the representable's dismantling, drop every observation and reference
  (`lily/Features/Shell/Views/TabBarBareCircle.swift:GuardView.teardown`).

### Home

- A guest sees `GuestSignInPrompt` and a signed-in caller the overview, by `HomeContent(for:)` on the session state
  (`lily/Features/Shell/Views/HomeView.swift:HomeView.content`).
- Home's loads run through `dependencies.homeLoads.loadIfStale(for:)` in a task keyed by `LoadKey`: the user id and
  the versions of the event, tournament and coach change trackers (`lily/Features/Shell/Views/HomeView.swift:LoadKey`).
- The overview stands in a `TimelineView(.everyMinute)`, and its `moment` is the one clock the next session's card is
  judged by; the tick starts no task and no request (`lily/Features/Shell/Views/HomeView.swift:HomeView.body`).
- Home's stack declares its one `SportEvent` destination here, and its group destinations through
  `groupDestinations(dependencies:onTournamentChange:)` (`lily/Features/Shell/Views/HomeView.swift:HomeView.body`).
- The create button opens the creation wizard seeded with the visible segment's kind; a created game is added to
  Home's list and opened, a created group is opened, a created tournament is inserted (not refetched) and opened
  (`lily/Features/Shell/Views/HomeView.swift:HomeView.presentCreate`).
- The wizard model is held above the presenter, so a width-class change re-hosts the same flow; `noteClosed()` is
  called on a real dismissal alone (`lily/Features/Shell/Views/HomeView.swift:HomeView.wizardDismissed`).
- The picker offers only `HomeSegment.offered()` (`lily/Features/Shell/Views/HomeOverview.swift:HomeOverview.picker`).
- The create button is a glass button with an ink label and the accent on its plus glyph alone
  (`lily/Features/Shell/Views/HomeOverview.swift:HomeOverview.createButton`).
- The next session's card is drawn on every segment, only while `HomeNextSessionViewModel.booking(at:)` returns a
  booking for `moment`; without one no view is drawn (`lily/Features/Shell/Views/HomeOverview.swift:HomeOverview.body`).
- Premium's card is drawn only while `dependencies.premium.moments.card` is not `nil`; opening its offer closes the
  card first (`lily/Features/Shell/Views/HomeOverview.swift:HomeOverview.openPremium(from:)`).
- A segment's pane follows its `ListState`: content with a count line, `LoadingSpace`, a failure note or the
  segment's empty state; the pane fades on the state (`arrivalFade(on:)`), never on the content. The count is
  a total or nothing: the events segment passes `EventListViewModel.totalCount`, which is `nil` while more
  pages stand on the backend; the line then keeps its room, draws nothing and is hidden from VoiceOver, so the
  rows under it do not move when the number goes or comes
  (`lily/Features/Shell/Views/HomeOverview.swift:HomeOverview.slot(state:count:content:)`).
- The events segment tells its list every time its last card shows (`loadMore()`); the list asks for the next
  page when there is one, at once or when the read it has to wait for settles
  (`lily/Features/Shell/Views/HomeOverview.swift:HomeOverview.segmentContent`).
- The groups segment draws the caller's `communities`: a tile grid on a regular width, rows otherwise
  (`lily/Features/Shell/Views/HomeOverview.swift:HomeOverview.groupsList`).
- Pull-to-refresh reloads the visible segment alone (`lily/Features/Shell/Views/HomeOverview.swift:HomeOverview.refreshVisible`).
- The segment switch and the cards' arrival animate only while `MotionPreference.allowsMovement` is true
  (`lily/Features/Shell/Views/HomeOverview.swift:HomeOverview.body`).
- The next session's Message is offered only where `HomeNextSessionViewModel.offersMessage(for:)` is true
  (`lily/Features/Shell/Views/HomeNextSession.swift:HomeNextSession.message`).

### Explore and Chats

- The filter is the screen's: the carousels show `EventListViewModel.narrowed(_:)` of the discovered groups and of
  the visible tournaments (`lily/Features/Shell/Views/ExploreTab.swift:ExploreTab.shownGroups`,
  `lily/Features/Shell/Views/ExploreTab.swift:ExploreTab.shownTournaments`).
- A carousel is mounted only under its feature flag, and the list carries its section title only while a carousel has
  something to show (`lily/Features/Shell/Views/ExploreTab.swift:ExploreTab.showsGroups`).
- Discover reloads when stale on a group change and the tournaments on a tournament change, each in a task keyed by
  the tracker's version (`lily/Features/Shell/Views/ExploreTab.swift:ExploreTab.body`).
- The list's pull-to-refresh also searches Discover again and reloads the tournaments
  (`lily/Features/Shell/Views/ExploreTab.swift:ExploreTab.refreshCarousels`).
- The split view shows only on a regular width for a caller whose `HomeContent` is the overview; a guest sees the
  stack with the prompt at full width (`lily/Features/Shell/Views/ChatTab.swift:ChatTab.showsSplitView`).
- The Home and Chats stacks carry `animatesTabBar(depth:)` and `pushesByValue(onto:)` with their bound paths
  (`lily/Features/Shell/Views/HomeTab.swift:HomeTab.body`, `lily/Features/Shell/Views/ChatTab.swift:ChatTab.body`).

### The corner and the guest's prompt

- The corner shows initials only for a signed-in caller whose profile snapshot names them; otherwise the person
  glyph (`lily/Features/Shell/Views/ProfileCornerButton.swift:ProfileCornerButton.initials`).
- The corner shows the caller's photo only while signed in (`lily/Features/Shell/Views/ProfileCornerButton.swift:ProfileCornerButton.body`).
- The toolbar item hides its shared glass background, the button is plain, the circle stands in a
  `DesignTokens.Layout.controlHeight` square and is moved back by `DesignTokens.Layout.profileCornerCapsuleInset`
  (`lily/Features/Shell/Views/ProfileCornerButton.swift:ProfileCornerButton.body`).
- The corner carries the identifier `AccessibilityIdentifiers.profileCorner` and the label
  `AppBranding.profileTitle` (`lily/Features/Shell/Views/ProfileCornerButton.swift:ProfileCornerButton.body`).
- The guest's prompt presents the sign-in sheet itself, with the session controller, the error centre and the
  current language (`lily/Features/Shell/Views/GuestSignInPrompt.swift:GuestSignInPrompt.body`).

## Side Effects

- Network, through others: `HomeView` asks `HomeLoads` for Home's loads; `ExploreTab` calls
  `DiscoverGroupsViewModel.loadIfStaleNearTheUser()`, `TournamentListViewModel.loadIfStaleNearTheUser()`,
  `search()` and `load()`; `HomeOverview` calls `load()`, `loadMore()` and `MyGroupsStore.reload()`.
- Navigation writes: `MainTabView` binds `selectedTab`, `isProfilePresented` and `premiumOffer`, writes
  `usesSplitChats` and calls `closePremiumOffer(showingProfile:)`; `HomeTab` and `ChatTab` bind `homePath` and
  `chatPath`; `ProfileCornerButton` sets `isProfilePresented`; `HomeView` calls `open(event:)`, `open(group:)` and
  `open(tournament:)` after a create; `HomeOverview` calls `open(group:)` and `offerPremium(_:)`.
- Other stores: `HomeView` hands `events.replace` and `tournaments.replace` to its destinations and calls `add` on
  both lists after a create; `HomeOverview` calls `PremiumMoments.close(_:)`; `MainTabView` binds
  `ReviewPrompt.presented` and calls `offerWhenFree(shellIsUp:)`.
- `HomeNextSession` calls `HomeNextSessionViewModel.open(_:)` (the session's page on the Coaches tab) and
  `message(_:)` (the conversation on Home's stack) in a task of its own.
- UIKit: `GuardView` observes the tab bar's and the circle pane's layer `sublayers` and the mirror's `image`, and
  writes that one image view's `image`.
- Logs: the circle guard's one `.ui` warning. Nothing else here logs, and nothing reads or writes disk.

## Verification

- `./scripts/ci.sh unit`: `lilyTests/Shell/TabBarBareCircleTests.swift` (the pane rule and the drawable rule),
  `lilyTests/Shell/TabBadgeRendererTests.swift` (the composite's identity), `lilyTests/Shell/HomeSegmentTests.swift`
  and `lilyTests/Shell/HomeContentTests.swift` (the models these views draw), `lilyTests/Shell/HomeLoadsTests.swift`
  (Home's loads), `lilyTests/Changes/ListStateTests.swift` (the pane state),
  `lilyTests/Events/EventFilterExploreTests.swift` and `lilyTests/Events/EventListNarrowingTests.swift` (what the
  carousels are narrowed by), `lilyTests/Coaches/HomeNextSessionViewModelTests.swift` (the next session's card),
  `lilyTests/Coaches/ReviewPromptTests.swift` and `lilyTests/Coaches/ReviewPromptSessionTests.swift` (the prompt the
  shell asks), `lilyTests/Premium/PremiumMomentsTests.swift` (Home's Premium card).
- `./scripts/ci.sh ui`: `lilyUITests/LilySmokeTests+Filter.swift` (the filter narrows the carousels),
  `lilyUITests/LilySmokeTests+NextSession.swift` (the card on Home and where its body leads),
  `lilyUITests/LilyChatTests.swift` (the Chats badge, read through the tab's accessibility value),
  `lilyUITests/LilyLanguageTests.swift` (a language picked on the profile relabels the tabs),
  `lilyUITests/LilyCoachReviewTests.swift` (the review sheet raised by the shell),
  `lilyUITests/LilyPremiumTests.swift` (Home's card and the offer's cover). `./scripts/ci.sh ui-ipad`:
  `lilyUITests/LilyIPadTests.swift` (the split Chats view).
- The views themselves have no unit test. The corner's place, the glyph weights, the minimized circle and the fades
  are checked as rendered, by screenshot or recording on a simulator.
