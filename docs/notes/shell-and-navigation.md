# Shell, navigation and the composition root

> The tabs and their retitling, `AppNavigation`, where things go in the composition root. Moved out of `README.md` and `CLAUDE.md` on 2026-10-17 and kept as written. The reference part describes the feature as the README did; the dated notes record decisions, lessons and the evidence behind them, newest last, so an older sentence can be superseded by a later one or by a marker such as "(removed 2026-10-14)". Read this file before touching the area; the rules that apply everywhere are in `AGENTS.md`.

## Reference (from the README)

- Tabbed shell with three tabs (Home, Explore, Chats; since 2026-12-06 four, with Coaches between Explore and Chats behind `AppConfig.FeatureFlags.coaches`, its glyph `stopwatch` (`figure.2` since 2026-12-11): the coaches to find, the caller's sessions and, for a coach, their own side, see `coaches.md` and the dated notes of 2026-12-06 and 2026-12-07 below; the profile is not a tab — a corner button on each tab's root presents it as a sheet; Home is the caller's events, tournaments and groups behind a segmented picker — one list at a time, each segment with its own create button (since 2026-11-14) — Explore the public feed with the groups to discover above it, Chats the inbox and the group rooms; the Groups tab went on 2026-09-28 and Chats arrived on 2026-09-29). The tab icons are light outline glyphs (`house`, `binoculars`, `message`), chosen by eye from rendered variants on 2026-09-29 (superseded 2026-12-03: bold outline glyphs, `house`, `magnifyingglass`, `message`; `design-and-ui.md`) and drawn from `UIImage` symbols because the iOS 26 tab bar honours no other weight (see `MainTabView`). Explore switches between a list (with distance from the user) and a map that opens on the user's position at the filter's radius, whatever the criteria match, with one glass pin per matching event; selecting a pin shows a preview card that opens the event detail (superseded 2026-12-04: a selected pin pulls up a panel with the event's facts and Join or Leave, Directions and Invite on it, and a link to the event's page once pulled up; see `events.md`). A filter panel drops down from the Explore toolbar and narrows list and map by event type (multi-select, including "Other"), distance from the user's position (10 km by default), a maximum price you type in, skill level, a date range and open spots (superseded, marked 2026-12-26: the filter is a full-screen form sheet since 2026-11-05, and since the rework of 2026-11-26 it has no price and has a distance slider, an attendee floor and times of day beside the types, the level, the dates and open spots; `events.md`, both dates); the filter is remembered between launches (everything but the date range, which would go stale; `-reset-session` forgets it), and the backend ranks the feed around the position the app sends. An event may carry optional details: a description, who the host is looking for, a skill level and a per-person price; the detail screen shows whichever are set, and list cards and preview cards show the price of paid games. Home asks a guest to sign in instead of requesting user-scoped lists.


## Dated notes

- **Shell (2026-09-28, the same day the tabs were retitled twice):** tabs are Home, Explore, Profile in `AppTab` bar order; `AppNavigation.homePath` is the Home stack (`openInHome`, `popHomeToRoot`; `open(chat:)`/`open(group:)` push there), and the app still starts on Explore because the landing's button ("Explore events" since 2026-10-15) promises events. Home (`HomeTab` -> `HomeView` -> `HomeOverview`, `Features/Shell/Views`) is the caller's groups (`GroupRowList`, rows open the chat) above their games (`EventListViewModel(scope: .joined)`, `EventCardList`) (superseded 2026-11-14, see below: a segmented picker shows one list at a time) with a "Join with code" button (`groups-join-code`) in the toolbar; creating games and groups lives only under the "+" menu on Explore (the user removed creation from Home, 2026-09-28) (superseded 2026-11-14, see below: creation returns to Home as the segment's create button); `HomeContent` sends a guest to the sign-in prompt, and `HomeView` loads in one `.task(id: LoadKey(userID, eventsVersion))` guarded by `content == .overview`, so a guest never fires the user-scoped `.joined` request (a 401 popup against Laurel) and a sign-in made from Home loads at once. `AppNavigation.startTab(for:)` lands a restored user on Home, everyone else on Explore. Explore (`ExploreTab`) is `EventListView<Header>` with `GroupCarousel` as the header: two `LazyHGrid` rows of `GroupTile`s over the Discover view model that `ExploreTab` owns, hidden until Discover answered (an `if` at the body's root, so an empty carousel adds no stack gap), refreshed by Explore's pull-to-refresh (`refreshHeader`) and by `.task(id: groupChanges.version)` (`GroupListViewModel.loadIfStale` (removed 2026-10-14) re-searches when `store.changesVersion` moved), with `reportsSearchFailures = false` because the events list reports its own; `listTitle` puts an "Events" heading (`AppBranding.Events.eventsSection`; "Games" until 2026-09-30) over the cards while the carousel shows; and "See all" pushes `DiscoverGroupsDestination` -> `DiscoverGroupsView` (registered in `.groupDestinations`, its own view model, search field always shown via `.navigationBarDrawer(displayMode: .always)`). The Groups tab is gone with `GroupsTab`, `GroupsRootView`, `GroupListView`, `GroupsContent`, `CreateGroupButton` (removed by 2026-09-29), `MyEventsTab` (removed by 2026-09-29) and `MyEventsContent` (removed by 2026-09-29); older notes here that name them describe history. Map mode always shows `EventsMapView`, never an empty state: `MapFraming.initialRegion` (pure, tested) opens it on the user at the filter's diameter times `mapRegionPadding`, `.userLocation(fallback: .automatic)` while the position is unknown, and the camera moves to the user once when it arrives (`hasCenteredOnUser`) unless `positionedByUser`. `EventListView` and `HomeView` run `loadIfStale` in `.task(id: eventChanges.version)`, so a list reloads while a detail pushed on its own stack changes a game (a create from a group opened from the carousel), not only on the next appearance. UI tests: `openHomeTab()`, tiles and rows share `group-row-<id>`, `groups-see-all`, the add menu's items are tapped by label. Rendering notes from the screenshots: a 220pt tile truncated "Tempelhof Runners", 250pt fits every fixture name; the second column peeks in at the right edge, which is the intended Meetup-like hint to scroll.
- **Where things go:** `App/AppDependencies.swift` is the only place that knows concrete types. `SessionController` owns the session state machine. `ErrorCenter` is the single funnel for user-facing errors. `AppBranding` holds product copy (`AppBranding.Events` the shared event copy: capacity, price, level, "Looking for"; `AppBranding.Events.Filter` the filter panel), `AppConfig` non-visual constants, `DesignTokens` visual ones, `AccessibilityIdentifiers` (`Config/AccessibilityIdentifiers.swift`) every `accessibilityIdentifier` the views set; the UI tests mirror those literals, as they do the launch arguments, so a rename there must be repeated in `lilyUITests`. `LocationUpdateSource` is the seam in front of CoreLocation and `CachedLocationService` the only place a location result is remembered. `HomeContent` decides whether Home shows a guest the sign-in prompt or the overview. `EventDraft` (`Features/Events/Models`) is the create form's state and its validation (`issues(now:)`, in form order, against `AppConfig.Events.Creation`), `CreateEventPayload` the `POST /api/events` body, `CreateEventViewModel` the sheet's flow; its copy is `AppBranding.Events.Create`.
- **The tab bar slides away and back with a room's push and pop (2026-10-18, on the user's report that the bar "just appears" when a chat is left).** (Superseded 2026-12-04, below: on iOS 26.5 the system's hide is a cut one frame long, so the root fades the bar by its opacity first and hides it after.) Before, `hidesTabBarOnCompact()` set `toolbarVisibility(.hidden, for: .tabBar)` on the room and the inbox themselves, and a pushed screen's preference leaves with the screen: a 30 fps recording of the committed build showed the room sliding out over an empty bottom for about a quarter second and the bar then drawn whole in one frame, and vanishing in one frame on the push. Flipping that preference inside `withAnimation` from the screen's `onAppear`/`onDisappear` (the first attempt) cannot help, because `onDisappear` fires after the pop has finished. Now the stack root owns the visibility: `animatesTabBar(depth:)` (`Core/UI/Layout/TabBarHiding.swift`) on the Home and Chats `NavigationStack`s puts a `TabBarHiding` registry and the path's count (`\.navigationDepth`) in the environment, `hidesTabBarOnCompact()` registers the screen's depth there on its first appearance (`hide(_:at:)` keeps the first depth: a screen appearing again after the pop of what covered it may read a stale one), the root forgets every registration deeper than the path's count when the path shrinks (`prune(above:)`: a popped screen, while a covered screen keeps its place, so the bar hides again when the group detail pushed over a room is popped; the first cut released on disappear instead and the review's recording caught the bar staying over the room after that pop), and the root sets `toolbarVisibility` from `hides(at: depth) && !layoutMode.isRegular` inside `withAnimation(.easeInOut(duration: DesignTokens.Duration.normal))` whenever that value changes (superseded 2026-12-04, below: through `fadeOutThenHide()` and `showThenFadeIn()`), so a pop (the path shrinks), a push over a room (the new top has no registration) and a room's own push all flip the bar as the transition starts (superseded 2026-10-26, below: a screen pushed over a room keeps the bar hidden). Two screens at one depth hold separate tokens and either keeps the bar hidden; the path is only ever appended to or shrunk, never replaced at the same count, which is what lets a registration stand for the screen at its depth (`TabBarHidingTests`). A stack without the root modifier (Explore, Profile, the split view's detail, where the bar never hides anyway) keeps the old static visibility. Evidence (`/tmp/lily-tabbar`, 2026-10-18): the strip under the content measured per frame (`signalstats` YAVG) moved in one frame at the pop in the committed build and over five to eight frames in the new one, and the contact sheets showed the bar fading in under the room as it slides out and fading out as a room slides in, and a second recording (room, its group detail pushed over it, back, back) showed the bar returning with the detail's push, hiding again with the pop back onto the room and returning with the room's pop; the system picks the bar's own fade, shorter than the `withAnimation` duration asked for.
- **A screen pushed over a room keeps the bar hidden (2026-10-26, on the user's "when I open a user's profile from the chat and swipe back, I see the chat's input above the bottom menu, and it jumps to the bottom when I'm back, as there is no menu there").** `TabBarHiding.hides(at:)` answered for the exact depth only, so a profile, a group, a game or a tournament pushed over a room brought the bar back (animated, as the 2026-10-18 note has it) and the swipe back to the room had to hide it again, which `toolbarVisibility` does only once the pop has ended: through the whole swipe the room was laid out above the bar, and its composer dropped to the bottom at the end. `hides(at:)` now answers for any registration at or under the depth: once a screen on the stack hides the bar, everything pushed over it stays in its flow without the bar, and nothing changes at the pop. The same screens keep the bar on Home and Explore, where no room is under them. `TabBarHidingTests` pins both; a recording of the swipe back from a profile to Sunday Padel Crew shows the composer at the bottom throughout (see `chat.md`, same date).
- **The bar survives a language change (2026-10-26).** `MainTabView` rebuilds each tab's tree with `.id(language)` and re-renders its own titles; the `TabView` keeps its identity, so its indicator stays on the selected tab and the glyphs keep their outline weight. Before, `AppRootView`'s `.id` on the whole tree recreated the bar (details and evidence in `localization.md`, same date).
- **A tab never opens empty (2026-10-30, on the user's "when I first open the app and navigate between Home, Explore and so on, the screens are empty and the content appears after one or two seconds; going from Home to Explore, 'Nothing yet' shows after a second, like a blink").** Each tab built its list view models on its first appearance and loaded them from the network then (`HomeView` and `EventListView` held them as `@State`; Home's loads also waited for the Cognito check), so the first open of every tab per process showed a spinner for a round trip and then swapped to the content, and `EventListScreenState` and `ListState` showed the spinner whatever the list held. Three changes. **Snapshots:** `ListSnapshotStore` (`Core/Changes/Interfaces`; `ListSnapshotKey` is a list name plus the caller) with `FileListSnapshotStore` (`Implementations`; one JSON file per list and caller under `Caches/ListSnapshots`, `AppConfig.Lists.snapshotDirectoryName`, in `APIJSONCoding`'s coding so the wire types round-trip, reads and writes synchronous because a list is a few kilobytes) and `NoOpListSnapshotStore`. `EventListViewModel`, `TournamentListViewModel`, `MyGroupsStore` and `DiscoverGroupsViewModel` take a `snapshots:` store (the no-op by default): the list is seeded from the caller's snapshot in `init` (a hint for the first frame, not a load: `ContentFreshness` still says "never loaded", `MyGroupsStore.loadVersion` stays, `DiscoverGroupsViewModel.hasSearched` stays false) and every change is saved as the next one (a `didSet` on the list for the first three, declared **without a default value** because `@Observable` runs `didSet` for an assignment in `init` when the property has one, verified with a scratch file; Discover saves a plain browse's first page only) **(the events and tournament lists replaced 2026-10-31: explicit saves through `keep(_:for:)` under the caller the content belongs to, see the merge review entry)**. Keys: the scopes' `snapshotList` (`events-upcoming`, `events-joined`, `tournaments-upcoming`, `tournaments-mine`, a group's with its id, never kept), `AppConfig.Lists.mineGroupsSnapshot`, `discoverGroupsSnapshot`; file names end in the Cognito sub or `guest`. The store is a `SessionObserver` registered last, so a sign-out sweeps the directory after the stores wrote their cleared lists; `-reset-session` clears it like the session and the choices; a mock run (`-mock-events`) gets the no-op, so UI tests never start from a real backend's leftovers (`AppDependencies.makeListSnapshotStore`, `+Shell.swift`). The identity is now wired to the controller **before** `GroupDependencies` is built, since Mine reads the caller for its snapshot in `init`. **Ownership:** `ShellLists` (`Features/Shell/Services`) holds Home's `.joined` events and `.mine` tournaments and Explore's `.upcoming` events, Discover and `.upcoming` tournaments, built once by `AppDependencies.makeShellLists()` as a lazy `lists` (the carousels' view models keep failures to the log, as `ExploreTab` set them before); `HomeView`, `ExploreTab` and `EventListView` read them (`EventListView(listTitle:viewModel:dependencies:refreshHeader:header:)`), so a tree rebuilt for a language change keeps its content, and a group's segments keep view models of their own. **Warm-up:** `ShellSync.run` takes `lists` and runs `ShellLists.loadExploreIfStale()` as an `async let` alongside its chain, after the session check like everything else, for a guest as for a signed-in user but **never for a signed-out visitor** (they are on the landing, may never pass it, a sign-in reloads by caller anyway, and the position the list asks for would put the permission alert over the intro; the review caught the first cut doing exactly that), with the position alongside as the tab's own tasks run it (position first since 2026-10-31, below), the carousels behind their flags; a cancelled run cancels the loads with it, and within the lists' TTL a later run asks nothing. **Outliving the session** (the review's other two must-fixes): `ShellLists` is a `SessionObserver` registered before the snapshot store, whose `sessionDidEnd` calls the new `clear()` of every list (empty, freshness reset, Discover's search generation bumped), so the next caller never sees the last one's games or "Joined" flags; and the events and tournament lists' `performLoad` drop a signed-in caller's answer landing after they signed out (the stores already did through `StoreLoader`), since the `didSet` would otherwise keep it as the next caller's snapshot, while a guest's answer landing after a sign-in is still shown and reloaded by caller as before (`EventListChangeTests` pins it); Discover needs no such guard, since a sign-out goes through its `clear()`, which bumps the search generation the page is checked against, and its snapshot is written under the caller the page was fetched for. `DiscoverGroupsViewModel.loadIfStale` joins a search in flight instead of starting a second one (the first cut spent two requests when Explore opened during the warm-up), and `MyGroupsStore`'s multi-step changes (`applyMine`, `add`, a room moved by a message) and `EventListViewModel.replace` build the next array locally and assign once, so each change is one encode and one write. **The state rules** changed so held content wins: `ListState` and `EventListScreenState.resolve` show the cards whenever the list holds any, the spinner only over nothing, so a snapshot shows through the first load (`HomeOverviewState` (removed by 2026-11-14) already judged content first). Cost: one request per Explore list per launch when the user never opens the tab, judged worth the tab opening with content. Tests: `ListSnapshotStoreTests`, `EventListSnapshotTests`, `TournamentListSnapshotTests`, `MyGroupsStoreSnapshotTests`, `DiscoverGroupsSnapshotTests`, `ShellListsTests`, `ShellSyncExploreTests` (the sync helpers moved to `Support/ShellDoubles.swift`, since `ShellSyncTests` was at the type-body limit), `AppDependenciesSnapshotTests`, the reworded cases in `ListStateTests` and `EventListScreenStateTests`; `InMemoryListSnapshotStore` in `TestDoubles.swift`. Evidence (`~/.claude/projects/<project>/reviews/2026-10-30-tab-lists/`, a signed debug build on the iPhone 17 Pro simulator against `https://api.iskra.red` as the seeded tester account, driven by a throwaway UI test deleted afterwards): on a 10 fps recording of a cold launch the first frame after the system's black launch screen (2.9 s after `simctl launch`) already shows Home's six groups and the tournament card, fading in with the aurora reveal, no spinner in any frame, only the distance ("1,8 km") arriving a few frames later with the position; Explore screenshotted right after the tab's tap shows the groups carousel and the event cards, pixel-identical to the screenshot three seconds later; Chats right after its tap shows the inbox row and every room. The snapshot files were six JSON files of 2 B to 6 KB under `Caches/ListSnapshots`, named by list and sub. On the first cut a sign-out through Profile left the guest's Explore files behind, written by the warm-up the landing's run made; the final cut asks nothing for a signed-out visitor and sweeps the directory after the lists cleared (pinned by `theSessionEndingClearsTheListsAndTheSnapshots`), so a sign-out leaves `Caches/ListSnapshots` empty. One precision on the guest: `AppRootView`'s `SyncKey` carries the user id, which is `nil` for signed-out and guest alike, so "Explore events" tapped on the landing starts no new run; a cached guest launch is warmed, and a guest arriving from the landing is loaded by Explore's own appearance task, which is on screen at that moment anyway. Two lessons for the probe itself: the CI build is unsigned (`CODE_SIGNING_ALLOWED=NO`), so Amplify finds no Keychain entitlement on the simulator and a real sign-in fails with `authFailed`; a build with signing on is needed to sign in on a simulator. And `-reset-session` clears the device's cache only: the pool's session in the Keychain survives it and the restore check signs the cached-out user back in, so a probe that resets and expects the landing finds the shell.
- **One tab bar for the app's lifetime (2026-10-30, on the user's "when I open the app for the first time the Chats icon is bold filled" and "it opens on Home then quickly moves to Explore, which blinks").** Both are what the 2026-10-26 language note recorded for an iOS 26 tab bar built while the app is on screen: it slides its indicator in from the first tab and draws its glyphs at its own heavy weight until a tab is tapped. `AppRootView` switched between `LandingView` and `MainTabView` on the session, so every way out of the landing (a sign-in, "Explore events", a restore that found a pool session the cache missed, which is what a reinstall over a Keychain that kept Amplify's session gives (no longer, 2026-12-25: a fresh install ends that session and starts signed out, `auth-and-backend.md`; a sign-in cut short between the pool's answer and the user's read is what still restores)) built a new bar on Explore, the signed-out start tab, in view. Neither symptom reproduced on the simulator (mock auth, a 30 fps recording of a guest launch, of a sign-in from the landing and of a signed-in cold launch, the badge included), so the fix removes the cause rather than a symptom seen. The root now draws `MainTabView` always, the landing over it while signed out, the crossfade on `showsShell`: the bar is built once, at launch behind the system's launch screen, and a sign-in reveals it settled. While the landing covers it, `MainTabView(showsContent: false)` puts `Color.clear` with `.toolbarVisibility(.hidden, for: .tabBar)` in every tab, so nothing loads or asks for the position behind the landing and the bar is out of the accessibility tree (an `.accessibilityHidden` on the `TabView` did not reach the UIKit bar: `testSigningOutReturnsToTheLanding` still found it); the fill is `.animation(nil, value: showsContent)`, or the bar would slide up into view under the fading landing. A sign-out bumps `AppNavigation.shellGeneration` in `sessionDidEnd`, which the root keys the shell on, so the next session's bar is built under the landing too. Sign-in from the landing still lands on Explore (59 UI tests sign in that way and several pin it). Evidence (`~/.claude/projects/<project>/reviews/2026-10-30-tab-bar/`, a scratch iPhone 17 Pro, mock auth, simulator screenshots taken in a loop, since `simctl io recordVideo` dropped every frame after the sign-out tap on two runs): after a sign-in, every frame of the bar shows Explore selected and the four light outlines, the Chats badge included. A sign-out still lets the outgoing shell update during the crossfade (one frame of Profile's guest version and of Explore under the landing at its start), as the removed `MainTabView` did before; not changed here. `testSigningOutReturnsToTheLanding` now waits for the bar to leave (`waitForNonExistence`), since it goes once the crossfade ends. The restore's own tab move went the same way: `ShellSync.restore` set Home one `await` after the check had signed in a user the cache lacked (a reinstall, where the Keychain kept Amplify's tokens and the app's defaults were wiped), so a render could reveal the shell on Explore first; the controller now tells its observers `sessionDidRestore()` in the same turn as that state change (`SessionObserver` gained it with an empty default), `AppNavigation` selects Home there, and `ShellSync` lost its navigation dependency. Tests: `onlyASignOutStartsANewShellGeneration`, `aRestoreThatSignsInLandsOnHome`, `aRestoreThatSignsInTellsTheObserversInTheSameTurn`; `restoreMovesTheTabOnlyWhenTheCheckChangedTheState` registers the navigation with the controller.
- **The shell waits for its selected tab (2026-10-30, on the user's "not signed in: open the app, go to events without signing in, close it entirely, open it again: it opens on Home and switches to Explore right away"; installed by Xcode Run over the app, and the Home seen is the guest's sign-in prompt).** The one-bar change above did not cure it. On the simulator the same cold launch of a cached guest never shows Home: `onAppear` logs on the tabs reported only Explore's (three launches, and again with Explore's first body slowed by a 0.6 s pause), and screenshot loops show Explore from the first frame. So the iPhone's tab view shows its first tab before it applies the selection, which nothing in the code asks for: the start tab is Explore from `AppDependencies.init` and nothing writes Home for a guest. `MainTabView` now keeps the `TabView` at opacity 0 until the selected tab's screen has appeared (`showsSelectedTab`, set in `tabAppeared(_:)` from each tab's `onAppear`); another tab appearing first logs `Tab home appeared before the selected tab explore; shell kept hidden` under `.ui` at debug, so the phone's console says whether the detour still happens. The gate applies only while the tabs hold their screens (`showsContent`): at opacity 0 the empty tabs' hidden bar under the landing stayed in the accessibility tree and `testSigningOutReturnsToTheLanding` failed. The launch's black and the landing cover the hidden moment. **Still the same on the phone** (same day): the selected tab's `onAppear` evidently fires while the first tab is still on screen (a cross-fade from it), so the gate no longer depends on the order of events. `visibleTabs` follows every tab's `onAppear` and `onDisappear`; `.task(id: visibleTabs)` settles the shell once the selected tab is the only one on screen and has stayed so for `DesignTokens.Duration.tabSettle` (80 ms, so a tab that shows and then cross-fades away never gets a frame), a change within that starting it over; `.task(id: showsContent)` settles it after `tabSettleFallback` (1 s) whatever the tabs reported, at warning, so a report that never comes cannot keep the shell hidden. Any tab on screen beside the selected one logs `Tabs on screen [...] with explore selected; shell kept hidden` under `.ui` at debug: the phone's console says what the tab view does. **(Removed 2026-10-31: the hypothesis was wrong, see the next entry; the gate, `visibleTabs`, `DesignTokens.Duration.tabSettle` and `tabSettleFallback` are gone.)**
- **Explore's first request carries the position (2026-10-31, on the user's "not fixed, still the same" with a screen recording and a log from the iPhone on iOS 27.0.1).** The recording settles what the two entries above guessed at: Explore is the selected tab in every frame, nothing of Home ever shows. What the user called "opens on Home then switches to Explore" is Explore's content changing under them: the first content frame is the **filtered-out state** ("Nothing matches", "Show all events") with the groups and tournaments carousels full, and about a second later everything collapses to "Nothing yet" with the carousels gone. The log says why: Explore's lists asked the backend in parallel with the position (`loadIfStale()` and `loadUserLocation()` as sibling tasks, both in `ShellLists.loadExploreIfStale` and on the tab), so the first `GET /api/events` went out **without a position** and the backend answered the Berlin fixtures; the fix landed a moment later, the 10 km radius hid all of them (the user is hundreds of kilometres away), the position made the content stale and the reload with the position answered zero events, zero groups, zero tournaments. The simulator never showed it because its fix comes from the cache in a few milliseconds and the mock run answers the Berlin fixtures around the Berlin position. Three changes. **Position first:** `HeadStart.give(_:sleep:to:then:)` (`Core/Concurrency`) gives `work` a head start of at most a timeout before `then` runs and, unlike `Deadline.within`, cancels only the timer: a `work` still running goes on to its end (a task group, `then` running once the first child finishes). `EventListViewModel`, `TournamentListViewModel` and `DiscoverGroupsViewModel` gained `loadIfStaleNearTheUser()`, which gives `loadUserLocation()` a head start of `AppConfig.Location.firstFixWait` (1.5 s) before `loadIfStale()`, so with a fix in time the first request carries it and no answer for no position is ever shown; a fix that takes longer lands through `loadUserLocation`, which reloads once for it as before. `ShellLists.loadExploreIfStale`, `EventListView`, `ExploreTab`, `DiscoverGroupsView` and `DiscoverTournamentsView` call it in place of the two sibling tasks; the three view models take a `sleep:` for the tests. **No verdict before the answer:** `EventListViewModel.awaitsAnswerForPosition` (in `+Filter.swift`) is true while the position is known and the content is not the answer for it (the snapshot before any load, or an answer loaded for no position or another one, `ContentFreshness.positionReason`), and false after a failed load; `EventListScreenState.resolve` takes it and shows the spinner, not "Nothing matches", when the filter hides everything meanwhile, since the answer for the position may hold other events, or none. **Snapshots of an older build are swept:** `FileListSnapshotStore` writes a `format` marker (`AppConfig.Lists.snapshotFormat`, now 2, `snapshotFormatFileName`) into the directory with the first save and, at init, sweeps a directory whose marker is missing or differs (`List snapshots of format <n> swept for format 2` under `.cache`), so the Berlin lists a 2026-10-30 build kept on the user's phone do not show once more. The settle gate of the two entries above is removed with its tokens; `MainTabView.content(_:)` is back to the plain `showsContent` switch. Evidence (`~/.claude/projects/<project>/reviews/2026-10-31-explore-first-request/`, a scratch iPhone 17 Pro, the unsigned debug build as a guest against `https://api.iskra.red` with the simulator's location set by `simctl location`): in every launch the log shows `Location fix acquired` about 150 ms after the location request and the only `Sending GET /api/events` after it, answered `Loaded 8 events for scope upcoming; with position: true` in Berlin and `Loaded 0 events ...; with position: true` in Kraków; no request without a position goes out. The recording `launch.mp4` is a Kraków relaunch over a Berlin snapshot (the user's case on the phone: the lists kept for one place, the fix for another); its 84 frames at 10 fps, judged by a separate agent: 1.1 s of the system's black launch screen, then Explore with the Berlin snapshot (the groups carousel and the Tempelhof Runners and Park Tennis Club cards, no distances yet) for 0.2 s, then the events replaced by the spinner while the group cards gain their distances ("532 km", 0.2 s), then "Nothing yet" with the carousel gone from 4.3 s to the end. **"Nothing matches" and "Show all events" appear in no frame.** The 0.2 s of the Berlin snapshot is the case of a user who moved 500 km between launches; a snapshot written by this build is the answer for the user's own position and stays. One thing the judge saw that is not this bug: the tab bar's selection pill sits under Home in the first frame after the launch screen and slides to Explore over the next (the iOS 26 slide-in the 2026-10-26 language note recorded, here on a cold launch where the bar is built behind the launch screen); the user's phone recording shows Explore selected in its first frame, so it is noted, not chased. The phone's own evidence (the user's video and log) is under `~/.claude/jobs/465ac97d/tmp/phone/`. Tests: `HeadStartTests`, `EventListPositionFirstTests` (the fix in time, the fix past the wait, no fix, the spinner over a hidden snapshot until the answer for the position, a failed load ending the wait), `everythingFilteredOutWhileTheAnswerForThePositionIsOutIsLoading`, `snapshotsOfAnotherFormatAreSweptWhenTheStoreStarts`, and `loadsExploreAndNotHome` pins the first request's position. Lesson: two "fixes" (605e6e9, 43bdb9e, 9d919a5) were built on a hypothesis the simulator could neither confirm nor refute; the user's recording settled it in a minute. **Ask for a recording before theorising about what a phone shows.**
- **The tab bar's pill is placed, not slid, at launch (2026-10-31, on the user's "still not fully fixed" with a second recording: "the pointer on the bottom that shows which view is selected is moving from Home to Explore on app open").** The entry above noted it and left it; the user sees it. An iOS 26 tab bar built at launch, in view from its first frame, places its selection pill on the first tab and slides it to the selected one over its first frames, whatever the selection was when it was built (the 2026-10-26 language note recorded the same for a bar built while the app is on screen; the one-bar change of 605e6e9 covers a bar built under the landing, which a sign-in reveals settled, not the bar a cached guest's or user's cold launch shows at once). Two variants were tried on a scratch iPhone 17 Pro with 30 fps recordings and the tab bar cropped from every frame into one sheet (`/tmp/pill-probe`): a `.transaction { $0.disablesAnimations = true }` on the `TabView` changed nothing (the pill under Home in the bar's first frame, between the tabs in the next two, on Explore in the fourth, as in the baseline); UIKit's animations switched off from the app delegate until the shell's first frame had committed put the pill under Explore in the bar's first, faint frame, the Home glyph white from the start. So `LaunchAnimations` (`Core/UI/Effects`): `freeze()` from `LilyAppDelegate.application(_:didFinishLaunchingWithOptions:)` calls `UIView.setAnimationsEnabled(false)`; `resumeAfterFirstFrame()` from `AppRootView.onAppear` turns them back on in the next turn of the main run loop, after the frame being built has committed; `AppConfig.Launch.animationsResumeFallback` (3 s, longer than a phone's cold start) turns them on regardless, since an app without UIKit animations would be a worse fault than the slide. SwiftUI's own animations (the reveal, the crossfades) are not UIKit's and run as before; nothing else of ours animates in the first frame. Test: `LaunchAnimationsTests`. Evidence: `~/.claude/projects/<project>/reviews/2026-10-31-explore-first-request/pill-*.png` (the bar crops of the baseline, the transaction variant and the fix, side by side) and `pill-final.mp4`.
- **An empty snapshot is content (2026-10-31, on the user's "it works better now, but when I open the app it shows 'Nothing yet', then the loading icon, then 'Nothing yet' again; it looks very off", third recording).** The user has no events within reach, so Explore's snapshot is an empty list. `EventListViewModel.isInitialLoad` was `isLoading && !hasLoaded && !loadFailed`: at the first frame nothing loads yet (the position gets its head start), so the empty list read as "Nothing yet"; the load started and, with no answer in this process, the spinner replaced it; the answer came and "Nothing yet" returned, a flip of one to three frames each way on the phone (a judge counted it in four of seven launches on the second recording, and the third shows it plainly). Now a list that began from a snapshot, empty or not, is never an initial load: `startedFromSnapshot` (set in `init` when the store had a file, cleared by `clear()`), and `isInitialLoad` is `!startedFromSnapshot && !hasLoaded && !loadFailed`, no `isLoading` in it, so a list with no snapshot at all spins from the first frame through the location wait and the load instead of saying "nothing yet" and then spinning. `TournamentListViewModel` follows the same rule (Home's `hasAnswered` reads it: a user with no tournaments gets the empty row at once rather than a spinner and then the row). The Explore carousels show nothing while empty and never spun, so they are unchanged. Tests: `anEmptySnapshotSaysNothingYetFromTheFirstFrameAndThroughTheReload`, `anEmptySnapshotIsTheEmptyStateFromTheFirstFrame`, and `withoutASnapshotTheFirstLoadShowsTheSpinnerAndIsKept` pins the spinner before the load. Evidence: `~/.claude/projects/<project>/reviews/2026-10-31-explore-first-request/empty-snapshot-*.png`, a Kraków guest relaunch on the simulator against `api.iskra.red` with the content area of the first frames tiled. Seen in the second recording and not chased: the swipe up into the app switcher shows a spinner over "Nothing yet" for one to four frames in four of six exits, as the card starts to shrink; nothing in the code reloads on `.inactive` (`ShellSync.run` finds the lists fresh), so a log from the phone is needed before guessing, and a finger landing on the Chats tab as the system gesture begins lit the pill under Chats for three frames once (the bar's touch highlight, not a selection).
- **Merge review of the eight staging commits (2026-10-31).** Three review agents, one per slice, before `staging` merged into `main`; what they found and what changed. **A latched load.** A load still out when the session ended could hold the next caller's first load: `load()` dropped the new call on `isLoading`, and the old answer, dropped for a signed-out caller, ended with no reload, so a guest tapping "Explore events" within a slow request's flight spun until the tab was left and re-entered (new since the lists outlive the session; the tab's own view model used to be rebuilt). `EventListViewModel` and `TournamentListViewModel` now carry a `loadGeneration` that `clear()` bumps while it also resets `isLoading`; a load whose generation moved returns without touching the flag or reloading, as Discover's search generation already did. Pinned by `aLoadInFlightWhenTheSessionEndsDoesNotHoldTheNextCallersLoad` in both snapshot suites. **The snapshot's caller.** The `didSet` saved under `identity.currentUserID` at save time, so a guest's answer landing after a sign-in was written as the new user's snapshot (then reloaded by caller, unless that failed or the process died). The two lists save explicitly through `keep(_:for:)`: an answer under the caller it was requested for, a local change under the caller who made it, and `clear()` writes nothing (the store sweeps right after, which also removes the four `.guest.json` writes a sign-out made first); the lists have default values again. Pinned by `aGuestsAnswerAfterASignInIsKeptUnderTheGuest`. **A sweep that fails** (`FileListSnapshotStore.holdsAnotherFormat`): the files of another format stay, so nothing is read from them and nothing written beside them until a clear succeeds; `aSweepThatFailsHoldsTheStoreBack` locks the parent directory to prove it. **`HeadStart` and a cancelled caller:** a run replaced by a scene-phase change or a screen gone cancelled the sleep child too, whose early return read as the time being up, so `then` ran a load that URLSession then cancelled, holding `isLoading` for a moment and adding "reloading / cancelled" lines to the phone's log; `Task.isCancelled` is checked before `then` (`aCancelledCallerRunsNoThenAndLetsTheWorkFinish`). **The initial-load rule everywhere:** Home's games line read `hasLoaded || loadFailed` and Discover's own screen `isLoading && !hasSearched`, both the flip the user had reported three times (Discover drew an empty grid through the head start); both read the list's `isInitialLoad`, Discover's now `!hasSearched && groups.isEmpty && !searchFailed`. **Small things:** `AppNavigation.startTab(signedIn:)` is the one place that says where a session lands (the restore read `.home` directly); `LaunchAnimations.freeze(resumingAfter:)` takes the fallback so a test pins it; `AppRootView`'s header lost its history; `SessionController.notifyObservers` serves both notifications; the restore test that checked two rules is two tests; `ListState`'s comment no longer claims the events list needs a load in flight. **Left for later, from the review:** `MyGroupsStore` writes its snapshot on every chat message a room receives (one synchronous encode and write per message; coalescing by a short debounce is the fix); a restore that signs in a user the cache lacked moves the selection Explore to Home under the landing's crossfade and has no pill recording yet (a reinstall over a kept Keychain is the only way there); a cancelled first load with the snapshot hidden by the filter keeps `awaitsAnswerForPosition` until the next trigger (bounded by the return to `.active`).
- **Composition root trimmed (2026-11-02, wave 4 of the 2026-10-31 review).** `AppDependencies+Repositories.swift` holds `Repositories`, `AuthWiring` and the `makeAuthService`/`makeRepositories`/`makeLocationService`/`mockAuthBehavior` factories, so the root's body is back under 150 lines; `listSnapshots` is a stored property of the root (`GroupDependencies.snapshots` is gone, the init parameter still feeds `MyGroupsStore`); the eight `GroupDependencies.xRepository` forwarders are gone and the root's read `groups.repositories.x`; `AppDependencies.sessionStore`, `AppDependencies.tournamentOpener` and `makeMock(authBehavior:)` had no reader and are gone (a preview or test that needs a failing or confirming mock builds `makeDefault(arguments: [...])`, as `makeMockDependencies(extraArguments:)` does). `FileListSnapshotStore.init` requires its `directory:` (the one default lives in `makeListSnapshotStore`), and `GroupRepositories.mock` requires `termsPending:`.
- **Wave 4 simplify (2026-11-02, finding L236).** `MainTabView.tabLabel(for:symbol:)` takes the `AppTab` and reads `AppTab.title`, so the bar and the ⌘1–⌘4 menu (`ShellCommands`) share one tab-to-title mapping (the four `AppBranding.xTitle` calls in the bar are gone); the titles still re-render per body evaluation on a language change, as the 2026-10-26 entry describes. `ExploreTab.refreshCarousels` calls `discover.search()` since `DiscoverGroupsViewModel.refresh()` only forwarded to it (see `groups.md`). Pins: `LilySmokeTests` and every UI test that opens a tab by title (`openTab(titled:)`), `LilyLanguageTests` for the Russian titles.
- **The Profile tab became a corner button and a sheet (2026-11-07, the relocation contract's slice 4, item 26).**
  `AppTab.profile` is gone (debug/Staging bar: Home, Explore, Chats; Release: Home, Explore) and `ShellCommands`
  renumbered by construction to ⌘1–⌘3 (it enumerates `AppTab.shown` by `index + 1`). The shared `ProfileCornerButton`
  (`Features/Shell/Views`) sits at `.topBarLeading` on exactly four stack roots — `HomeView`, `EventListView`
  (Explore's root), `ChatsView` and `ChatsSplitView`'s sidebar column — and raises the new
  `AppNavigation.isProfilePresented`, cleared in `sessionDidEnd()`. The sheet mounts on `MainTabView`'s `TabView`,
  above each tab's `.id(language)` (CUJ 4: a language picked inside re-renders the sheet in place while the tabs
  rebuild underneath; `LilySettingsTests.testPickingALanguageInSettingsRelabelsItInPlace` and the reworked
  `LilyLanguageTests` prove it) and inside the root's `.id(shellGeneration)`. `MainTabView` takes
  `termsPresented: Bool` from `AppRootView`'s `TermsViewModel` (removed by 2026-11-08) and clears the flag the moment it turns true (Pinned
  15), so the root's non-dismissable terms sheet always presents; walked by
  `LilySignInTests.testSignInFromTheProfileSheetYieldsToTheTermsSheet` (removed 2026-11-08 with the terms gate: no
  terms sheet exists to yield to). UI tests migrated from `openProfileTab()` to
  `openProfileSheet()`/`closeProfileSheet()` (`LilyUITestCase+Screens`); the corner's rendering was settled by the
  2026-11-08 design round (the baseline kept; see `design-and-ui.md`), and the Release two-tab screenshot sign-off
  is owed to the owner.
- **Terms-over-sheet yield removed (2026-11-08).** With the terms gate gone (owner decision; `auth-and-backend.md`),
  `MainTabView` lost `termsPresented` and its `onChange` collapse, and `AppRootView` lost the `TermsViewModel` (removed by 2026-11-08) and the
  sheet mount; the profile sheet is the shell's only root-level presentation.
- **Home goes segmented (2026-11-14, the owner's variant-C choice).** Three Home prototypes were rendered and the owner chose variant C over A and B by eye (the renders: `~/.claude/projects/<project>/groups-plan/home-redesign-2026-11-14/`, variant-a / variant-b / variant-c, downscaled copies in small/). Home now shows one of the caller's lists at a time behind a segmented Events | Tournaments | Groups picker (`HomeSegment`, `Features/Shell/Models`; `offered(groups:tournaments:)` drops a flag-gated segment, events always ship), with a full-width create button under the picker seeding the creation wizard with the visible segment's kind — creation returns to Home, reversing the 2026-09-28 decision above — a footnote count line over the list (`%lld` plural keys in `AppBranding+HomeSegments`), per-segment empty and failed states that keep the create button, and pull-to-refresh reloading the visible segment alone (`refreshVisible`; the loads still run all three at once, so a segment switch answers from memory, and a mid-refresh switch finishes the old segment's reload — accepted). The wizard is presented exactly as Explore presents it — a full-screen cover on compact, a `lilyFormSheet()` sheet otherwise — through the new shared `creationWizardPresenter` (`Features/Create/Views/CreationWizardPresenter.swift`), which Explore adopted the same day; a created event or tournament lands in Home's own list (`events.add` / `tournaments.add`, inserted rather than refetched because the by-user index is eventually consistent) before `navigation.open(...)` pushes its detail, and a created group opens its detail with Home's list learning of it through the store. The whole-screen `HomeOverviewState` rule and the empty screen's jump to Explore are gone: a pane's state is the shared `ListState` (`Core/Changes`), each pane reading its owner's own `listState` — `EventListViewModel`, `TournamentListViewModel` and `MyGroupsStore`, which gained the same snapshot-seed fold, so an empty stored Mine shows its hint from the first frame instead of a spinner — and an empty segment shows its hint instead. Pinned by `HomeSegmentTests`, `ListStateTests` and `MyGroupsStoreListStateTests`; identifiers `home-segment` / `home-create`.
- **Detail subpages hide the tab bar on compact (2026-11-24, owner decision).** The event, group and tournament details, their two loaders (`EventLoaderView`, `GroupLoaderView`) and a person's profile (`UserProfileView`) carry `hidesTabBarOnCompact()` beside their inline title, like the rooms and the inbox already did: on an iPhone width the bar slides away with the push and comes back with the pop to a stack's root (superseded 2026-12-04, below: it fades away and back); on a regular width nothing changes (the iPad's tabs are a top bar). Once a screen hides the bar, everything pushed over it keeps it hidden (the 2026-10-26 rule), so the bar returns only at a tab's root. Explore's `NavigationStack` is now bound to `AppNavigation.explorePath` and carries `animatesTabBar(depth:)` like Home's and Chats' — without a root that owns the visibility, a pushed screen's own hide would pop the bar in one frame; nothing routes into that path, and `sessionDidEnd()` empties it with the other two (`AppNavigationTests.signOutResetsTheTabAndTheStacks`). The owner first asked for a contextual bar whose tabs morph into a screen's actions; four propositions were drawn up and the chosen one built for events, then dropped on 2026-11-24 (the system bar cannot animate its items or width in place, and a hand-built bar was judged too costly); the design and that record are in `groups-plan/contextual-bottom-bar-design.md`. Seven UI walks that tapped a tab over a detail changed with it: four now go Back to a root first or assert the bar stays away, and the three tournament walks and the group tab-switch walk select tabs by ⌘ shortcut through `selectTabByShortcut(_:until:)` (`LilyUITestCase+Screens`), which repeats a keystroke dropped mid-transition. Evidence: `groups-plan/hide-bar-2026-11-25/` (the smoke join walk filmed, a 15 fps strip of the push and the pop: the bar leaves within about two frames of the push and fades back over two or three on the pop, as the rooms' slide does).
- **The profile sheet yields to a tab's push, and its stack knows a game (2026-12-01, the merge review).** Activity
  (2026-11-25) made details, groups and in-place chats reachable inside the profile sheet, which exposed three
  holes. `AppNavigation.openInHome` / `openInChat` / `select` now clear `isProfilePresented`: a create from a
  group's detail in the sheet, or a chat's system row there, used to switch the tab and push under the sheet, out of
  sight. The sheet's stack registers `navigationDestination(for: SportEvent.self)` like Home, Explore and Chats: a
  game card on a group's Events segment pushed nothing there. And the Teams list (`TournamentPeopleView`) drew a
  hand-added player as a profile link (`TeamMemberRow` is now shared with the Your team card). Checked and found
  sound: `scenePhase` does reach a screen inside the sheet on iOS 26.5 (a probe on the Notifications screen logged
  inactive, background, inactive, active across a Home press and a return), so that screen's refresh on return
  stays as it is. Left for the owner from the same review: a started but unfinished game offers no Join or Leave and
  reads "Ended" in Activity; the group's bar opened from its chat still ends on circles; the roster and Activity
  reload on every return; the "Who's in" screen flashes the host row before its spinner.
- **The root takes group chat invite links (2026-12-02).** `AppRootView` wears `inviteLinkSheets(dependencies:)`:
  `.onOpenURL` and the browsing-web user activity hand a universal link to `InviteLinkRouter` (`Core/Navigation`,
  beside `AppNavigation`; a session observer, so a sign-out drops the link), and the root presents the sign-in
  sheet for a caller who is not signed in and the join sheet once one is, over the landing and the shell alike.
  The modifier sits on the root's `ZStack`, under the locale, the frozen-aurora flag and the layout provider,
  because a sheet reads the environment above its modifier. The profile sheet yields to a received link, like it
  does to a tab's push. The record is in `groups.md` under the same date.
- **A chat on top of the Chats stack is shown, not pushed again (2026-12-03).** `AppNavigation.open(chat:)` keeps
  the chats it pushed, each with the path as it stood with the chat on top, and pushes nothing when the chat asked for is the stack's
  top (an invite link to the chat on screen); the tab is still selected and the profile sheet still yields. The record and
  the probe are in `groups.md` under the same date.
- **The tab bar fades away before a detail hides it, and fades back in (2026-12-04, the owner from the phone, iOS 27:
  "when I open an event/tournament/group the bottom menu disappears abruptly; make it disappear smoothly by
  opacity").** A 30 fps recording of the committed build on the iOS 26.5 simulator showed the bar cut in one frame
  about five frames into the push: the system's own hide is a cut there, and the "slides" of 2026-10-18 no longer
  holds. `AnimatesTabBar` (`animatesTabBar(depth:)`, `Core/UI/Layout/TabBarHiding.swift`, on the Home, Explore and
  Chats stacks) now keeps two states: `isFaded`, the bar's opacity, and `isHidden`, the system's `toolbarVisibility`,
  which decides the room the screens get. `fadeOutThenHide()` fades first and flips the visibility after
  `DesignTokens.Duration.tabBarFade` (0.15 s), in a task that a pop in that time calls off; `showThenFadeIn()` calls
  off a hide that waits, shows the bar and fades it in. The opacity is UIKit's, the one thing about the bar SwiftUI
  does not reach: `TabBarFade` (`Core/UI/Layout/TabBarFade.swift`, a `UIViewRepresentable` in the stack's background)
  holds a `TabBarFadeAnchor`, a `UIView` that draws nothing, takes no touch and reaches the `UITabBar` through the
  nearest view controller's `tabBarController` (public API all the way), whose `alpha` it animates over the same
  duration. The app has one bar and each tab's stack its own wish, so the anchor applies only while it is in a window
  and re-applies, unanimated, in `didMoveToWindow`: a tab coming on screen puts the bar where its own stack has it,
  and a stack whose tab is not on screen has no say until it is. The dark band the bar floats over (`TabBarUnderlay` (removed 2026-12-10: the band stayed as a dark strip when the bar minimised; the bar now floats over nothing of ours);
  `design-and-ui.md`, same date) fades with it. Which screens hide the bar, and at what depth, is unchanged
  (`TabBarHiding`, `hidesTabBarOnCompact()`, the 2026-10-26 rule), as is a regular width, where the bar never hides.
  Unit tests: `TabBarFadeTests` (`lilyTests/UI`; a tab bar controller on screen with an anchor in each of two tabs):
  `theAnchorFadesTheBarOfTheControllerItsStackSitsIn`, `aTabComingOnScreenPutsTheBarWhereItsOwnStackHasIt`,
  `aTabThatIsNotOnScreenHasNoSay`, `anAnchorOutsideATabBarControllerDoesNothing`. **Known cost, recorded on film:**
  the pushed detail lays out with the bar's safe area until the hide lands, so a pinned bottom bar drops about 0.25 s
  into the push (about 0.17 s before). Making the details lay out against the window's inset from their first frame
  was considered and left for later: twelve screens apply `hidesTabBarOnCompact()` at different depths of their
  modifier chains. (Resolved 2026-12-05, round 6, the entry of that date below: the seven of the twelve with
  something standing on the bottom safe area wear `standsOnTheWindow()`, which stands the page on the window's own
  inset from its first frame: six through `pinnedBottomBar`, for a bar or the composer, and the inbox for its
  list.) Evidence, `~/.claude/projects/<project>/reviews/2026-12-04-corrections/`: the contact
  sheets `rec-before/push-sheet.png`, `rec-after/push-sheet.png` and `rec-after/both.png`. Seen on the simulator only;
  the phone's iOS 27 is not checked. Supersedes the slide of 2026-10-18 and of 2026-11-24 above.
- **Signing out is one motion: the sheet goes down while the landing fades in over the shell, and the session ends
  once the shell is covered (2026-12-04, round 4; the owner: logging out teleports to the landing).** Filmed before
  the round (`sign-out-before-frames.png`): the Settings page inside the profile sheet stood still for about 0.7 s,
  then the landing was there in one frame. The root's 0.6 s cross-fade (`AppRootView`) ran under the full-height
  sheet, and the sheet was then torn down unanimated with the old shell (`shellGeneration`).
  A first version, turned down on film. It lowered the sheet and signed out only once the sheet had gone (a stored
  action run from the sheet's `onDismiss`; it no longer exists). The recording showed two faults
  (`sign-out-intermediate-empty-shell-frames.png`). About half a second of the signed-in shell stood between the
  sheet and the fade, since the dismissal's callback comes about 0.65 s after the dismissal starts and the
  session's last word ran only after it. And then the shell emptied in one frame, under a landing that had only
  begun its 0.6 s fade: the stores are cleared at the session's end and the tabs hold nothing under the landing.
  That emptying was always there; the sheet had hidden it.
  The design that stands. Three things run side by side and the session ends when all are done.
  `SessionController.signOut(after:)` takes the caller's preparation and runs it beside the observers' last word
  (`auth-and-backend.md`, same date). The preparation is `AppNavigation.leaveShell()`: it sets `isLeavingShell`,
  lowers the profile sheet (`closeProfile()`) and sleeps `DesignTokens.Duration.landingFade` (new, equal to `slow`,
  0.6 s, and now the root's animation too), and returns once the sheet has gone and the fade has run, in whichever
  order they come. `AppRootView` draws the landing while `showsLanding`, `!showsShell ||
  navigation.isLeavingShell`, and keys its animation on it; `MainTabView`'s `showsContent` still follows
  `showsShell`, so the shell keeps its content while the landing fades in over it.
  Nothing reaches the shell while it leaves. The landing takes no touches and is hidden from assistive technology
  until the session has ended (`session.state.isSignedIn`, as it already was for a registration's interests
  check), so over a shell that kept its content a touch fell through to a live shell holding a valid token: a
  tab, the profile corner, the map panel's Join (found in review). `AppRootView` now puts
  `.allowsHitTesting(!navigation.isLeavingShell)` on `MainTabView`, and `ShellCommands.inShell` refuses the
  keyboard shortcuts while `isLeavingShell`.
  Only the sign-out that covered the shell uncovers it. `SettingsScreen.signOut()` hands `signOut(after:)` a
  closure that sets a local flag and awaits `leaveShell()`, and calls `shellLeaveDidSettle()` only if that
  closure ran. A second tap is turned away by the session's one sign-out slot before its preparation, and must
  not clear the first one's cover. `shellLeaveDidSettle()` and `sessionDidEnd()` clear `isLeavingShell`, so a
  sign-out that stood down leaves the shell in view.
  `closeProfile()` is async. It clears `isProfilePresented` and returns once `profileDidDismiss()` is called (the
  sheet's `onDismiss` in `MainTabView`), at once with no sheet up. A second ask while the sheet is on its way down
  waits for the same dismissal. Raising the sheet again (the `didSet` of `isProfilePresented`) or `sessionDidEnd()`
  lets every waiter go, since neither is followed by the callback. The wait is bounded by
  `Deadline.within(AppConfig.Shell.profileDismissalWait)` (1 s, twice a sheet's dismissal), because a sign-out must
  never hang on a view's callback; when the deadline wins the wait is over for everyone, the closing flag clears
  and a later ask with the sheet down returns at once. `AppNavigation` takes `init(sleep: Sleep = systemSleep)`
  for the deadline and for the fade.
  Filmed after (`sign-out-after-frames.png`): the sheet slides down while the landing fades in over the shell as it
  stands, the last word runs meanwhile, and the session ends once the shell is covered. One motion, no beat on the
  shell, no empty shell.
  Unit tests. The suite `AppNavigationLeavingTests` (`lilyTests/Navigation/AppNavigationLeavingTests.swift`), all
  on a held clock (`HeldSleep`), so a wait that ends was ended by the test and never by the real deadline:
  `closingTheProfileReturnsOnceTheSheetHasGone`, `closingAProfileThatIsNotUpReturnsAtOnce`,
  `aRaisedSheetAndASessionEndBothLetTheWaitGo`, `aDismissalNeverToldHoldsTheCallersOnlyUntilTheDeadline`,
  `leavingTheShellCoversItUntilTheSheetHasGoneAndTheFadeHasRun(fadeFirst:)` (both orders) and
  `aLeaveThatSettledWithoutTheSessionEndingUncoversTheShell`. The first three ran on the real clock at first and
  could not fail; with `profileDidDismiss()` broken on purpose two tests fail now. `AppNavigationTests` holds
  none of them. `SessionObserverTests.signOutEndsTheSessionOnceTheLastWordAndTheCallersPreparationAreBothDone` and
  `aSignOutTurnedAwayNeverRunsItsPreparation`. UI:
  `LilySettingsTests.testSigningOutFromSettingsReturnsToTheLanding`. No test taps the shell or presses a
  shortcut while it leaves.
  Evidence, `~/.claude/projects/<project>/reviews/2026-12-04-corrections/round4/`: the three contact sheets
  named above. Open: on a stalled network the inert landing stands until the last word is said (the push device's
  unregistration and the statistics flush, up to 3 s each, one after the other); an account deletion's
  acknowledgment and an expired session still end the session without this path, the deletion one under the sheet.
  Seen on the simulator only. Supersedes, for Settings' Sign out, "dismisses it over the landing" of 2026-11-07 in
  `auth-and-backend.md`.
- **A bar pinned at the foot of a pushed screen stands in its place from the first frame (2026-12-05, round 6; the
  owner from the phone: on opening any event, tournament or group the buttons at the bottom stand a bit up and
  "teleport" down once the page is open).** This is the known cost of the 2026-12-04 fade above, seen on the phone.
  Filmed before the change on the simulator (iPhone 17 Pro, iOS 26.5): the detail slides in with its bar 47 pt
  above its resting place, and the bar drops there a moment into the push
  (`sim-before-detail-bar-drops-47pt-frames.png`); a chat's composer does the same
  (`sim-before-chat-composer-drops-frames.png`).
  The cause is the order the fade needs. Since 2026-12-04 (commit 07c42f1) `AnimatesTabBar.fadeOutThenHide()`
  (`Core/UI/Layout/TabBarHiding.swift`) fades the tab bar's opacity first and hides it only after
  `DesignTokens.Duration.tabBarFade` (0.15 s), because the system's own hide is a one-frame cut. For that first
  moment of the push the tab bar still holds its room in the bottom safe area. A bar mounted with
  `safeAreaInset(edge: .bottom)` on the pushed screen therefore stood that room higher, and came down when the tab
  bar was hidden.
  The fix is in `Core/UI/Layout/PinnedBottomBar.swift`, in three pieces. `standsOnTheWindow()` (the private
  `StandsOnTheWindow` modifier) lays a screen that hides the tab bar out against the window's own bottom inset.
  `pinnedBottomBar { … }` is `safeAreaInset(edge: .bottom, content: bar)` under `standsOnTheWindow()`. And
  `WindowFoot` holds the two rules: `applies(onAnimatedStack:layoutMode:)`, where a page stands on the window
  (`onAnimatedStack && !layoutMode.isRegular`), and `room(windowInset:over:)`, `max(windowInset - inset, 0)`, what
  the window's own inset still adds to a page's safe area over the inset already there.
  `pinnedBottomBar` takes the place of `safeAreaInset(edge: .bottom) { … }` on the six screens that hide the tab
  bar and pin something at their foot: `EventDetailView`, `TournamentDetailView`, `GroupDetailView`,
  `GroupChatInfoView`, `UserProfileView`, and `ChatView` for its `MessageComposer` (`chat.md`, same date).
  `InboxView` wears `standsOnTheWindow()` on its list, which is anchored at its end
  (`defaultScrollAnchor(.bottom)`): an inbox shorter than the screen is aligned to the list's end, so its cards
  stand on the same safe area, and they stood higher for the first frames of the push and settled down as a bar
  did (found in this round's review; `inbox-people-and-push.md`, same date). An overlay or a background that
  stands with the content goes before the modifier, as the inbox's placeholder overlay does: one added after is
  laid out on the container's safe area and moves when the tab bar gives up its room.
  Where `WindowFoot.applies` (a stack that animates the tab bar, `\.tabBarHiding` set: Home, Explore and Chats;
  and a compact width), the page ignores the container's bottom safe area and adds `WindowFoot.room` back at its
  foot as a clear bottom inset, a `safeAreaInset` that draws nothing and takes no touch (`safeAreaPadding` until
  2026-12-06, the dated paragraph below). A `GeometryReader`, its content framed to its full size, reads the
  inset at its foot in the same layout pass and under whatever animation moves that inset (the keyboard's). With
  no keyboard the reader's foot is the screen's edge, the inset it reads is zero and the room added is the
  window's whole inset (the home indicator's room), whatever room the tab bar still holds. Under a keyboard the
  reader's foot is the keyboard's top and the inset it reads is the keyboard's whole height: that inset reaches
  down to the screen's edge and so holds the window's within it, and nothing is added. A keyboard on its way up
  meets the window's inset without a hop, the clear inset making up the difference while the keyboard's inset is
  the smaller. So the page's bottom safe area is the window's own from the first frame, or the keyboard's under
  a keyboard, and the composer still rides the keyboard with no gap over it. Elsewhere the safe area is left as
  it is: on a regular width, and on a stack whose root animates no tab bar, which is the profile sheet's (no tab
  bar comes and goes under the page in either). Both cases are one tree, differing only in the edges ignored and
  the clear inset's height, so a window that changes width rebuilds nothing.
  **2026-12-06: the window's room is a clear inset, not padding.**
  `LilyChatTests.testAnInviteLinkInAMessageOpensTheJoinSheet` kept failing on the gate. With `safeAreaPadding`
  outside the composer's `safeAreaInset`, the key typed at the moment the composer takes its second line was
  lost far more often under XCUITest's typing: the 49-character invite link typed 16 times lost a key in 9, 9, 9
  and 6 of 16 typings, against 1, 1 and 2 of 16 on the old mount. Isolated by variants:
  `safeAreaInset(bar).safeAreaPadding(.bottom, 0)` alone 9 of 16; `ignoresSafeArea(.container, [])` alone 2 of
  16; reading the three environment values alone 0 of 16. So with a `safeAreaPadding` around a bar whose height
  changes, UI-test typing lost the key typed as the bar grew, and with a clear `safeAreaInset` of the same
  height it did not. `StandsOnTheWindow` now adds the room as `safeAreaInset(edge: .bottom, spacing: 0)`
  holding `Color.clear` at the room's height with `allowsHitTesting(false)`; that form lost 1, 2 and 1 of 16.
  The reader, the frame, the ignored edge and `WindowFoot` are as described above. This is a finding about
  synthesized typing: whether a person typing would lose a key was not established (a hand is far slower than
  `typeText`). The table is `log-keystrokes-lost-at-the-composers-line-wrap.txt`; how it was measured is in
  `build-test-and-simulator.md`, 2026-12-06.
  The window's inset is a new environment value, `\.windowBottomInset` (`Core/UI/Layout/UsableWidth.swift`, beside
  `\.windowWidth` and `\.windowHeight`). `LayoutModeProvider` (`Core/UI/Layout/LayoutMode.swift`, the root's
  `layoutModeProvider()`) measures it on a clear background that ignores the keyboard's safe area: at the root no
  bar's room counts, and there the keyboard's does not either. It is zero until the root has been measured.
  Unchanged: which screens hide the tab bar and when (`TabBarHiding`, `hidesTabBarOnCompact()`), and the fade
  itself. The other screens that hide the bar were left as they are: the people lists (`GroupMembersView`,
  `EventPeopleView`, `TournamentPeopleView`) and the two loaders until they show their detail. They pin nothing at
  their foot and are not anchored at their end; they are still laid out with the tab bar's room until the hide
  lands, which was not filmed.
  What the fix cost, found by the gate's run on the final tree: a pushed room's bottom inset no longer changes
  during the push, and the glide that change used to start was what left a room just opened following its
  bottom. Without it the chat's scroll policy read the bars settling as a scroll up, and the keyboard then rose
  over the newest rows instead of carrying them up. Fixed in the policy
  (`TranscriptScrollPolicy.isScreenArriving`); the measurements, the rule, the tests and the evidence are in
  `chat.md`, same date. A page that stands on the window has a constant bottom inset through its push, so scroll
  logic that leaned on the change has to be told of the push itself.
  Filmed on the tree as it stands (the same simulator; contact sheets cut from a simulator recording by frame
  index, each named `sim-final-tree-<name>-frames.png`): `detail-push` and `detail-pop` (the event's bar stands in
  place from the first frame of the push); `chat-push`, `chat-keyboard`, `chat-keyboard-down`, `chat-send`,
  `chat-back-from-group` and `chat-keyboard-after-back` (the composer the same, and the rows with it under the
  keyboard: these replace the chat sheets filmed before the regression was found, which showed the composer and
  not the rows) and `chat-pop` (from that earlier film, for the pop only); `inbox-push` and `inbox-pop`; the pops
  are clean. For the inbox's line, an inbox of
  two cards (a scratch cut of the mock, reverted), aligned to the list's end:
  `sim-before-short-inbox-drops-frames.png`, without `standsOnTheWindow()` its cards stand higher for the first
  frames and settle down; `sim-after-short-inbox-in-place-frames.png`, with it they stand in place from the first
  frame. The mock's five-card inbox, at open and scrolled to its end, is identical with and without the modifier
  (`sim-final-tree-long-inbox-open-and-end.png`, `sim-before-long-inbox-open-and-end.png`), and its last card
  clears the home indicator: the re-review asked whether a room the page adds itself would let it sit under the
  indicator, and it does not. Filmed again on the clear-inset form (2026-12-06) and overwritten under the same
  names: `detail-push`, `detail-pop`, `inbox-push`, `chat-push`, `chat-keyboard`, `chat-keyboard-down` and
  `sim-after-short-inbox-in-place-frames.png`; the app's log of that film has no "stopped following" line.
  `chat-send`, `chat-back-from-group`, `chat-keyboard-after-back`, `chat-pop`, `inbox-pop` and the long-inbox
  pair remain from the padding form, the same layout at rest. The earlier sheets
  (`sim-after-detail-bar-in-place-frames.png`,
  `sim-after-chat-composer-in-place-frames.png`, `sim-after-chat-keyboard-rise-frames.png`) remain as the form
  before the review, one private modifier that mounted the bar itself.
  The regular-width path, checked on an iPad at the final review's asking (2026-12-06, iPad Pro 13-inch
  simulator): an event's detail with its bar at the foot, the Chats split view with a room and its composer, and
  the inbox in the detail column, each captured with the modifier and with `StandsOnTheWindow.body` returning
  `content` alone (a scratch pass-through, reverted), differ only in clock text. The difference averages 0.01 to
  0.04 of 255 below the status bar, and the differing boxes are the time captions
  (`sim-final-tree-ipad-detail-bar-and-split-composer.png`; `ipad.md`, same date).
  Unit tests: `WindowFootTests` (`lilyTests/UI/WindowFootTests.swift`), four cases.
  `appliesOnACompactAnimatedStack`: a page stands on the window only on a compact stack whose root fades the tab
  bar away, not on the profile sheet's stack and not on a regular or a wide width. `noKeyboard`: with no inset at
  the page's foot the window's whole inset is added. `keyboard`: under a keyboard nothing is added, and one on
  its way up meets the window's inset without a hop. `homeButton`: a window with no inset of its own adds none.
  The suite was proven by breaking `room` once (it returned `windowInset`): three expectations failed. The
  modifier that applies the rules has no test, and no automated test can see the drop: XCUITest reads frames only
  once the app is idle, which is after it. So the fix itself rests on the films. Nine iPhone UI test classes and
  the iPad class are run on the final tree before the commit: the eight that walk these screens (`LilyChatTests`,
  `LilyTournamentTests`, `LilyGroupsTests`, `LilyPeopleTests`, `LilyGroupChatTests`, `LilyEventEditTests`,
  `LilyRosterTests`, `LilySmokeTests`), which passed on the tree before the review, one test by the clock's luck
  over the chat's regression above; `LilyProfileTests`, which shares the typing helper the gate had corrected
  (`replaceText`; `build-test-and-simulator.md`, same date); and `LilyIPadTests` (`./scripts/ci.sh ui-ipad`).
  Evidence,
  `~/.claude/projects/<project>/reviews/2026-12-05-corrections/`: the sheets named above.
  Open: seen on the simulator only, the phone's iOS 27 is not checked; an inbox taller than the screen opens at
  its oldest card, which is older than this round (`inbox-people-and-push.md`, same date). Resolves the known
  cost of 2026-12-04 above.
- **A fourth tab, Coaches, between Explore and Chats (2026-12-06, slice Y2 of the coaches plan; the feature's
  record is `coaches.md`, same date).** `AppTab` gained `coaches` in bar order (Home, Explore, Coaches, Chats) and
  `AppTab.shown(coaches:chat:)`, the rule `shown` reads the two flags through, so a test pins what a flag takes away
  (`AppNavigationTests.aTabBehindAFlagThatIsOffIsNotShown`). `MainTabView` draws the tab behind
  `AppConfig.FeatureFlags.coaches` with the `stopwatch` glyph (superseded 2026-12-11, see below: `figure.2`)
  through the same `tabLabel(for:symbol:)` as Home and
  Explore (a `UIImage` at `DesignTokens.TabBar.symbolWeight`), rebuilt per language like the others. `ShellCommands`
  numbers by `AppTab.shown`, so the shortcuts are now ⌘1 Home, ⌘2 Explore, ⌘3 Coaches, ⌘4 Chats; the three
  tournament walks that pressed ⌘3 for Chats (four presses) and the group tab-switch walk that pressed ⌘2 for
  Explore name the tab through `TabShortcut` (`LilyUITestCase+Screens.swift`) instead of a digit.
  The tab's root is `CoachesTab`, one `NavigationStack` bound to the new `AppNavigation.coachesPath` with
  `animatesTabBar(depth:)`, like the other three, so a coach's page (`hidesTabBarOnCompact()`, a bar through
  `pinnedBottomBar`) fades the tab bar away and stands on the window from its first frame. The stack registers
  `coachDestinations(dependencies:)`, `groupDestinations(dependencies:)` and `SportEvent`, since the coach's chat is
  pushed in place and a chat leads on to profiles, groups and games. `AppNavigation.coachesSegment` holds the root's
  pane (`CoachesSegment`: Find alone when this slice ended; My sessions since slice Y3 and, for a coach, Coaching
  since Y4, `CoachesSegment.offered(isCoach:)`): it lives on the navigation model, not in the view, so whatever sends
  the user to the tab can name the pane (a request made, an inbox card), and `sessionDidEnd()` returns it to Find and
  empties the path (`AppNavigationTests.signOutResetsTheTabAndTheStacks`). Nothing routed into `coachesPath` from
  elsewhere when this slice ended; since Y3 a landing empties it (`showCoaches(_:)`) and since Y6a the Coaching
  pane pushes its chat on it (`pushOnCoaches(_:)`), the entries of 2026-12-07 below.
  `ShellLists` owns Find's list (`coaches: CoachListViewModel`) and clears it with the session
  (`ShellListsTests.theSessionEndingClearsFindsCoaches`); unlike Explore's lists it is **not** loaded at launch:
  `loadExploreIfStale()` leaves it alone (`loadsExploreAndNotHome` pins that no coaches request goes out), the tab's
  own appearance task loads it, and from the second launch on the tab opens on the last answer kept on the device.
  The cost judged: a user who never opens the tab costs no request per launch; the price is one spinner, on the first
  opening of the tab on a device. `ShellSync.run` loads the caller's bookings and own coach after the block list
  (`ShellSync.Coaching`, `loadBlocksThenCoaching`, behind the flag; `ShellSyncCoachingTests`), which is what lets a
  coach be offered the Coaching pane (slice Y4) and a booker be asked for a review (the prompt on the shell, slice
  Y5) without the tab having been opened first; both stores answer a guest without a request and clear themselves at
  session end. On a regular width the tab is one more button in the iPad's top bar; nothing else of the iPad was
  changed or checked in this slice (the iPad pass is the close-out's, slice Y6b).
- **`AppNavigation.showCoaches(_:)`: the way onto the Coaches root with a named pane (2026-12-07, slice Y3 of the
  coaches plan).** The helper the Y2 entry left for its first caller: it lowers the shell's sheets (the profile
  sheet; since Y6a the review of a session too, `lowerShellSheets()`), selects the Coaches tab, empties
  `coachesPath`, sets `coachesSegment` and counts the landing (`coachesLanding`); in a build whose shell draws no
  Coaches tab it moves nothing (Y6a, the last entry of this date). Its first caller is the schedule page, once a
  request for a session went through (`AppDependencies.makeCoachScheduleViewModel(for:)` hands it to the view
  model as `onBooked`), so the caller lands on My sessions with the request under "Waiting for approval"
  (superseded 2026-12-15/16, the improvements round: the request's sheet stands on the Coaches tab and its
  host leads on, under the sheet, by `landOnCoaches(_:for:)`; see that round's entry at the end of this
  file). The
  later slices' callers: the end of the become-a-coach flow (`makeCoachWizardModel()`, `onDone`) and a tap on a
  requested half hour of the coach's own grid (`makeCoachingScheduleViewModel()`, `onOpenRequest`), both to
  Coaching, and `BookingNoticeOpener`, where an inbox card, a conversation's request card and a tapped
  notification about a booking land. The root now has two panes for everyone (Find, My sessions; a coach has
  Coaching as a third since Y4), so its picker is always drawn. The panes share one scroll view, and the first
  capture after a request
  showed My sessions as far down as Find had been left (the coach's card was at the end of the list). Setting a
  `ScrollPosition` to the top when the pane changed did not help: the root is under the pushed pages when the
  landing is asked for, and it came back at its old offset. So a landing is a new scroll view: `CoachesView` keys
  it on `coachesLanding` (`.id`), which only `showCoaches(_:)` moves; a pane picked on the root itself keeps the
  scroll view, its picker's slide and the cross-fade. `AppNavigationTests.showCoachesLandsOnTheRootWithTheSegment`,
  `AppDependenciesCoachTests.aRequestFromTheSchedulePageLandsOnMySessions`,
  `LilyCoachBookingTests.testARequestedSessionWaitsForApprovalAndCanBeWithdrawn`.
- **A landing on the Coaches root shows it at rest (2026-12-07, slice Y5 of the coaches plan).** After a request
  the root came back under an inline title with the tab bar still minimised to its circle: Find had been scrolled
  to reach the coach, the new scroll view of the landing (above) was made under the pushed pages, where its top
  is the small title's inset, and the bar's state is the tab bar controller's, which nothing had told to change.
  Two parts. A landing that leaves pushed pages behind starts a new stack: `showCoaches(_:)` counts it in
  `coachesStack` when `coachesPath` was not empty, and `CoachesTab` keys the stack on it, so the root comes up
  under its large title as on first open. The key sits outside `animatesTabBar(depth:)`: with the fade's state
  kept across the new stack the bar the old stack's pushed page had hidden never came back (seen on the
  simulator, `evidence/landing-new-stack-under-a-kept-fade-no-tab-bar.png` in the folder named below: no bar at all), so the fade is made again with the
  stack. A landing on a root that is already on top (the end of the become-a-coach flow, a notice from another
  tab) keeps its stack, and with it whatever that root presents; "on top" is judged by the path alone, which is
  why a pane's own page must stand on it (Y6a, the next entry). And every landing sets `keepsTabBarWhole`,
  which the shell's `tabBarMinimizeBehavior` follows (`.never` while it is set): no API expands a minimised bar,
  but a bar that never minimises is whole. The hold is let go by the landed root's next scroll
  (`CoachesView`, `onScrollPhaseChange` to `letTabBarMinimize()`), by a change of tab and by the session's end,
  so the first scroll after a landing leaves the bar whole and the second minimises it as ever. A
  `ScrollPosition` scrolled to the top on the landing was tried once more and left the pane under the bar
  (`evidence/landing-scroll-position-leaves-the-pane-under-the-bar.png`; before any of it,
  `evidence/root-after-a-request-small-title-bar-a-circle.png`).
  `AppNavigationTests.aLandingOverPushedPagesStartsANewStack`,
  `aLandingKeepsTheTabBarWholeUntilTheRootIsScrolled`;
  `LilyCoachBookingTests.testARequestedSessionWaitsForApprovalAndCanBeWithdrawn` (the picker stands where it
  stood when the tab first opened; the bar's other tabs can be tapped). Rendered: `30-after-request.png` (after a
  request) and `06e-coaching-after-notice.png` (after an inbox card's tap from the Chats tab) in
  `~/.claude/projects/<project>/groups-plan/coaches-design-2026-12-06/built/y5/`. Not filmed: the swap
  of the stack under the closing request sheet is a cut, not a pop. (Two other landings were filmed on
  2026-12-07 by slice Y6a, the next entry.)
- **What a pane of the Coaches root opens stands on the path, a route to a tab that is not drawn goes nowhere,
  and the review sheet yields as the profile sheet does (2026-12-07, slice Y6a of the coaches plan: the fixes of
  the five reviews).** Three changes to `AppNavigation`, each from a review finding.
  **The lost tab bar.** Reproduced on the tree as it was: Coaches, Coaching, the chat circle on Piotr's request,
  then the request card in that conversation, and the Coaching root came back with no tab bar at all
  (`evidence/before-the-fix-no-tab-bar-after-the-chats-card.png` in the folder named below). The pane opened the
  chat as an item push (the dashboard's own `.chatDestination(item:)`), which `coachesPath` does not see: the
  landing took the root for the top, kept the stack (the Y5 rule above) and with it the chat's hold on the bar.
  Now the pane's chat is pushed on the stack's path: `pushOnCoaches(_:)`, which
  `AppDependencies.makeCoachingDashboardViewModel()` hands to `CoachingDashboardViewModel` as `onConversation`,
  and the dashboard's item destination is gone. A landing over the chat sees a page, starts a new stack, and the
  hold goes with the old one. The rule for a later pane: what a pane of the root opens over itself goes on the
  path, never through an item binding. A coach's page still opens its chat by an item (`CoachPageView`), which
  is sound, since the page itself stands on the path.
  `AppNavigationCoachesTests.aPageOpenedByAPaneStandsOnThePathSoALandingStartsANewStack`,
  `theCoachingPanesChatIsPushedOnThePath`; UI
  `LilyCoachReviewTests.testARequestsNoticeOpensCoachingAndItsConversationShowsTheRequest`, which now asserts
  that the bar is gone over the chat, that the card's tap leaves the chat behind, and that Home's tab is back,
  can be hit and leads to Home.
  **A build without the tab.** `AppNavigation` takes the tabs the shell draws (`init(sleep:tabs:)`,
  `AppTab.shown` by default, so a test hands it a list without Coaches) and answers `shows(_:)`.
  `showCoaches(_:)` returns before it moves anything when the Coaches tab is not among them: no tab selected,
  no pane set, no landing counted, the profile sheet left up. `BookingNoticeOpener.open` asks the same first and
  logs one warning ("Booking … not opened from …: coaches are switched off in this build"), and the review
  prompt is never raised (`raisesPrompt`, set in `CoachDependencies.init` from `navigation.shows(.coaches)`).
  What the inbox, a tapped notification and a conversation hide in such a build is in
  `inbox-people-and-push.md` and `chat.md`, same date. `CoachesFlagTests.aLandingOnATabThatIsNotThereMovesNothing`,
  `aNoticeOpensNothingAndAsksNothing`. Not rendered: `AppConfig.FeatureFlags.coaches` is a compile constant,
  `true` in every configuration.
  **Two sheets, one rule.** The review of a session (`ReviewPrompt.presented`, mounted on `MainTabView` beside
  the profile sheet) is the shell's second sheet, and nothing lowered it for a screen shown under it.
  `lowerShellSheets()` clears `isProfilePresented` and calls `lowersReviewSheet`, which the composition root
  sets to `ReviewPrompt.lower()` (since 2026-12-15/16, the improvements round, it also calls
  `lowersRequestSheets`, for the sheets the Coaches tab presents; see that round's entry). Every route that cleared the profile flag calls it instead: `openInHome`,
  `openInChat`, `open(chat:)` for a chat already on top, the split view's `select`, `showCoaches` and
  `InviteLinkRouter.receive`; `openInbox` and `openFromNotification` go through them. A review that goes down
  this way logs "Review of booking … lowered for a screen shown under it" and its session stays asked about.
  This widens the rule of 2026-12-01 above (the profile sheet yields to a tab's push) to both sheets.
  `AppNavigationCoachesTests.everyRouteThatLowersTheProfileSheetLowersTheReview` (six routes and an invite
  link), `aReviewThatIsUpGoesDownForAScreenShownUnderIt`. Not rendered: no notification tap or link can be
  produced on a simulator while the sheet is up.
  Filmed on the reserved simulator (iPhone 17 Pro class, iOS 26.5), contact sheets cut by frame index:
  `film/landing-from-the-chat-frames.png` (the chat, a cut to the root, the bar missing on the first root frame
  only and whole from the next recorded frame on) and `film/landing-after-the-flow-frames.png` with `-close.png`
  (the become-a-coach flow's cover leaves and the bar comes up whole with it; the review's finding of a lone
  circle there was not reproduced on this tree, Y5's hold having cured it). Stills `09`, `09b`, `12`, `12b`,
  `12c`. All in `~/.claude/projects/<project>/groups-plan/coaches-design-2026-12-06/built/y6/`.
  Open: seen on the simulator only; one earlier capture of the root after the flow showed the small inline
  title over the whole bar where the later capture and the film show the large one, and what differed was not
  found.
- **The dark band under the tab bar is removed (2026-12-10, the owner's report of a dark line under the collapsed
  bar).** `AnimatesTabBar` no longer mounts `TabBarUnderlay` (deleted from `Core/UI/Layout/TabBarFade.swift`
  with `DesignTokens.TabBar.underlayFade`); the bar's fade and hide are as they were (`TabBarFade`,
  `toolbarVisibility`). See `design-and-ui.md`, same date.
- **`AppNavigation.showCoaches(_:pushing:)`: a pane from its root with one page over it, and a stack that builds
  that page alone (2026-12-11, the first phase of the coaches round; the feature's record is `coaches.md`, same
  date).** A notice about a booking and Home's card of the next session now lead to the session's own page, and
  Back from it must lead to the pane of the side it was opened for. The page therefore goes on the Coaches path
  in the same update as the landing, which is the case the entry of 2026-12-08 in `coaches.md` named as a hole
  ("no caller does"): a landing over pushed pages replaces the stack (`coachesStack`), the new stack is asked
  once for the page the old one had on top, and `StackPage`, which asked only whether the path holds any page,
  would have built that old page beside the landed one, with state of its own and a load of its own, for a
  screen gone a moment later. The review of the phase found it; it is closed.
  **The landing.** `showCoaches(_ segment:, pushing destination:)` runs `showCoaches(segment)` (the shell's sheets
  lowered, the tab selected, a new stack when pages are left behind, the path emptied, the pane set, the landing
  counted, the tab bar held whole), appends the destination, and records it: `coachesLanded` holds the page as an
  `AnyHashable` with the path as it stood then, because a path's entries cannot be read back, and a path that
  still equals that one holds the landed page and no other. `coachesPath`'s `didSet` forgets the record as soon
  as the path is another (a push over the page, a pop, a landing on the bare root, the session's end). A landing
  on the page that already stands alone over the root (the same destination by value: a second tap on a
  conversation's request card, a notice about the session on screen) lowers the sheets, selects the tab and the
  pane, and pushes nothing. In a build whose shell draws no Coaches tab nothing moves, as for `showCoaches(_:)`.
  **The rule.** `StackPage` now takes the destination it was asked for and what the path says
  (`StackPage(destination:path:page:)`, `AppNavigation.coachesPagePath`, a `StackPageRule.Path` of `holdsPages`
  and `landing`), and `StackPageRule.builds(_:on:hasStood:)` reads: a page that stood stays while it is popped;
  with an empty path nothing is built; while the path is a landing's, only the landed page is built; otherwise
  every page the path holds, as before. Once the user pushes over the landed page or comes back to it, links
  build as ever. `groupDestinations` is still every tab's and not wrapped, so a landing over a pushed chat,
  profile or event still builds that page once more (left on 2026-12-08, and still left).
  **Who calls it.** `BookingNoticeOpener.open` (an inbox card, a tapped notification, a conversation's request
  card: the session over Coaching for a coach's notice, over My sessions for a booker's) and
  `HomeNextSessionViewModel.open` (over My sessions). `showCoaches(_:)` alone stays the landing of a request
  just sent, of the become-a-coach flow's end, of the Profile row "My coaching" and of `requestCoachWizard()`.
  **Where the code went.** The Coaches stack's methods (`popCoachesToRoot`, `pushOnCoaches`, the two
  `showCoaches`, `coachesPagePath`, `letTabBarMinimize`) moved to `Core/Navigation/AppNavigation+Coaches.swift`,
  and the intent of the next entry to `AppNavigation+CoachWizard.swift` (`AppNavigation.swift` stood at 296 lines
  on `staging`, of the 300 SwiftLint lets a file have, and is 277 now); `coachesLanding`, `coachesStack` and
  `keepsTabBarWhole` lost `private(set)` for it, and nothing outside `Core/Navigation` writes them.
  `StackPageRuleTests` (`whileThePathIsALandingsOnlyTheLandedPageIsBuilt`,
  `afterALandingWithAPageTheOldTopPageIsNotBuiltAndTheLandedOneIs`, `aLandingWithAPageOverTheBareRootBuildsThatPage`,
  `aPushAfterTheLandingBuildsAsBefore`, `aLandingOnTheBareRootBuildsNoPage`,
  `theLandedPageIsForgottenOnceThePathIsEmptied`, with the three of 2026-12-08 on the new signature);
  `AppNavigationCoachesTests` (`aLandingWithAPageShowsThePaneFromItsRootWithThatPageAloneOverIt`,
  `theLandedPageIsRecordedOnlyWhileThePathIsTheLandings`, `aLandingOnThePageThatStandsShowsItAndPushesNothing`,
  `aLandingWithAPageMovesNothingInABuildWithoutTheTab`); `BookingNoticeTests`
  (`theStackThatTakesAnothersPlaceBuildsTheSessionAndNotTheOldTopPage`,
  `aNoticeAboutTheSessionThatStandsShowsItAndPushesNothing`). On screen the landing is walked by
  `LilyCoachReviewTests.testARequestsNoticeOpensItsSessionOverCoachingAndItsConversationShowsTheRequest` and
  `LilySmokeTests.testHomeShowsTheNextSessionAndItsBodyOpensTheSessionsPage` (Back from the session leads to the
  pane). The round's hand-over records no film of it: a landing with a page over pushed pages is a cut to the
  new stack with the page on it, and how that cut looks was not judged.
- **The become-a-coach flow can be asked for from outside its tab (2026-12-11, same phase).** The owner wanted a
  persistent way into coaching beside Find's card ("or even a persistent button somewhere"), and it is a row on
  the Profile sheet (`ProfileView.coachingRow`). The flow is presented by the Coaches tab, so the row asks
  through navigation, as a shortcut asks Explore for a create (`requestCreate`, `pendingCreate`):
  `requestCoachWizard()` lands on Find (`showCoaches(.find)`) and sets `pendingCoachWizard`;
  `takeCoachWizard()` answers once whether an ask was waiting and leaves none behind; the session's end clears
  it; a build without the tab takes none. The ask made on the Profile sheet is
  `requestCoachWizardFromProfile()`: it lowers the sheet first (`closeProfile()`) and asks once the sheet has
  gone, because the tab presents the flow and a presentation begun under a sheet still on its way down is
  refused; a session that ended while the sheet went down (`shellGeneration` moved) takes the ask with it.
  Who takes the intent is the tab's door (`CoachDoor.settle()`, run by `CoachesTab` as it appears and whenever
  the door's `occasion` moves, of which the pending flag is a part): it decides what the caller gets, the flow,
  or the Coaching pane for someone who is a coach already. The door and the flow are held by `CoachesTab`, above
  the stack's identity (`.id(coachesStack)`) and above both of the presenter's hosts, so neither a landing that
  replaces the stack nor a width change mid-flow makes another flow; before, `CoachesView` owned the flow, and a
  landing over pushed pages made that root again. A coach's row is plain `showCoaches(.coaching)`.
  `AppNavigationCoachesTests` (`askingForTheCoachFlowLandsOnFindAndIsTakenOnce`,
  `theAskGoesWithTheSessionAndABuildWithoutTheTabTakesNone`, `anAskMadeOnTheProfileWaitsForTheSheetToHaveGone`,
  `anAskMadeOnTheProfileIsDroppedWhenTheSessionEndsMeanwhile`,
  `theAskOpensTheFlowForACallerWhoIsNoCoachAndThePaneForACoach`,
  `theNewCoachsEndLeadsOnToTheScheduleOverTheCoachingPane`); UI
  `LilyProfileTests.testTheCoachingRowOnProfileStartsTheCoachFlow` (the sheet gone, the flow on its first page,
  Find under it).
- **Home shows the caller's next session (2026-12-11, same phase; the plan records the owner's answer that the
  next session shows on Home too).** `HomeOverview` draws `HomeNextSession` (`Features/Shell/Views`, over the
  Coaches feature's `NextSessionCard`) between the create button and the segment's content, on every segment,
  and no view at all while there is no confirmed session ahead, for a guest, or in a build without the Coaches
  tab, so Home's spacing is as it was. `HomeView` wraps the overview in `TimelineView(.everyMinute)` and hands it
  the minute: the card is judged against it (`HomeNextSessionViewModel.booking(at:)`, over the bookings store),
  so a session that ended gives way to the next one and at midnight tomorrow's reads as today's, with nothing
  read. Home's `LoadKey` gained the coaches' change version, and `loadIfStale()` joins the bookings store's load
  beside the three lists (four at once, behind `AppConfig.FeatureFlags.coaches`; superseded 2026-12-18 in where:
  the four reads are `HomeLoads.loadIfStale(for:)`, in a task of their own, see the entry of that date);
  `ShellSync` loads the same
  store after launch, and the store keeps a fresh answer, so a return to Home costs no request. The card's body
  is `showCoaches(.mySessions, pushing:)` with the session's page (above). Its Message opens the conversation
  with the coach as a page on Home's own stack (`openInHome`), and only while the caller still looks at Home's
  root (Home selected, its stack at the root, no profile sheet): a conversation that answers after they moved
  on would pull them back to Home and lower what they opened, so it is not opened and stands in Chats. The
  card's coming, going and giving way move the list on the arrival curve under `\.motion`. Not what the plan
  says to the letter ("above the segments' content"; the mock-ups: "beside one's games"): the card stands under
  the create button, and the owner has not been told yet. `HomeNextSessionViewModelTests` (six, among them
  `theCardOpensTheSessionsPageOverMySessions` and `aConversationThatAnswersAfterTheCallerMovedOnOpensNothing`);
  UI `LilySmokeTests.testHomeShowsTheNextSessionAndItsBodyOpensTheSessionsPage` (the card under the create
  button, on the Tournaments segment too, its body opening the session, Back leading to My sessions); capture
  `h1-home.png` under `~/.claude/projects/<project>/reviews/2026-12-11-coaches/shots/`.
- **The Coaches tab's glyph is `figure.2` (2026-12-11, the owner: "Let's do coach and player").** One token,
  `DesignTokens.Symbols.coaches`, drawn by the same `tabLabel(for:symbol:)`; `design-and-ui.md`, same date.
- **What a page over the Coaches root opens goes on the path, so a covered page is never taken for one that
  stands (2026-12-11, the second phase of the coaches round; the feature's record is `coaches.md`, same date,
  "Phase 2").** The first phase's landing (`showCoaches(_:pushing:)`, above) ends on the page that already
  stands alone over the root by pushing nothing, and it knows that page by the path: `coachesLanded` holds while
  the path is still the landing's. A session's page and a coach's page pushed their chat by an item binding
  (`chatDestination(item:)`), which is not on `coachesPath`: the path still equalled the landing's, the page
  counted as standing while its chat covered it, and a tap on a booking's card in the conversation opened from
  that session's own page moved nothing. The phase's review found it. Both pages now hand the conversation on
  (`onConversation` on `SessionPageViewModel` and `CoachPageViewModel`), and the composition root pushes it on
  the tab's path, `pushOnCoaches(ChatDestination(group:))` (`makeSessionPageViewModel(for:)`,
  `makeCoachPageViewModel(for:)`), as My sessions and the Coaching pane do. With the chat on the path the record
  of the landed page is forgotten the moment the chat is pushed (`coachesPath`'s `didSet`), so a landing on that
  session is an ordinary one: a new stack, the session alone over its pane, the conversation gone.
  `AppNavigation` itself did not change for it; `showCoaches(_:pushing:)` gained the sentence of its comment
  that states the rule. A first fix, a counter the landing moved and the standing page followed
  (`coachesForward`, with a `comeForward()` on the session's model), was in the tree for part of the evening and
  was replaced by this; nothing of it is left. `AppNavigationCoachesTests.aLandingOnAPageCoveredByWhatItPushedLandsAnew`;
  `SessionPageWriteTests.messageOpensTheConversationWithTheOtherSide` and
  `CoachPageViewModelTests.theChatCircleOpensTheConversationWithTheCoach` (a page hands its conversation on);
  `AppDependenciesSessionPageTests.aRequestOpensTheConversationWithItsCoachAndIsWithdrawnFromItsPage` (the
  conversation is on the tab's path); on screen
  `LilyCoachBookingTests.testAConfirmedSessionsCardInTheConversationOpensTheSession` (the card opens the
  session, Message on that page opens the conversation again, and the card there leaves the conversation and
  shows the session it was opened from).
- **A coach's share link is one more link the app is opened with, routed after the invite link:
  `AppDependencies.receiveLink(_:)` (2026-12-11, same phase).** A link reaches the app in three ways, and all
  three now end in one call: the root's `onOpenURL` and its `onContinueUserActivity(NSUserActivityTypeBrowsingWeb)`
  (`InviteLinkPresenter`, which called the invite link router itself until now) and a debug launch's
  `-open-url` (`openingLaunchURL(from:)`). `receiveLink` asks the group chat invite link router first
  (superseded 2026-12-18 in when: the routers are asked by `openLink(_:)` once the launch's session check
  has settled, and `receiveLink` starts that in a task; the order of the routers is unchanged)
  (`InviteLinkRouter.receive`, unchanged) and offers any URL it did not take to the coach links
  (`AppDependencies.coachLinks`, a `CoachLinkRouter` made where it is asked for, since it keeps no state); it
  answers whether either took it. The two kinds of link share what makes a URL one of the app's
  (`Core/Navigation/AssociatedLink`: https, the associated host `AppConfig.AssociatedLinks.host` in whatever
  letter case, no port, no credentials, the host read as written; two hosts since 2026-12-13,
  `acceptedHosts`, see that date) and differ in the rest: an invite link is
  `/join` with its token in the fragment, a coach's link is `/coach/` and one segment made of an id's
  characters (`CoachShareLink`, `AppConfig.CoachLinks`), a query or a fragment let through and never read.
  **Where a coach link lands.** `CoachLinkRouter.receive` is `showCoaches(.find, pushing: CoachDestination(id:))`:
  the shell's sheets go down and the coach's page stands alone over Find, so Back leads to the other coaches;
  the same link again finds the page standing and pushes nothing (the system may hand one universal link over
  both as a URL and as a user activity), and another coach's link takes its place. It presents nothing, unlike
  an invite link, whose sheets stay the root's; a waiting invite link keeps its sheet when a coach link arrives.
  A coach's page is a public read, so the link is honoured for a guest as for a signed-in caller, and the page
  reads the coach itself: a link to nobody opens a page that finds no coach and says so. In a build without
  the Coaches tab the router takes no link (one info line). One info line names the coach whose page was
  opened; the id is no secret. A link tapped in a chat message goes the same way (`MessageLinkOpener`,
  `chat.md`, same date).
  **A link received under the landing.** Nothing is presented and nobody is asked to sign in: the router sets
  the tab and the path on the navigation, and the page waits there for whoever comes in, as the router's own
  comment states it. No test pins that case: the suites receive the link as a guest and as a signed-in caller,
  and the UI walk launches as a guest.
  **Which builds the system opens.** The associated domain is in `lily.entitlements` alone, which only the
  Release configuration signs with; Debug and Staging sign with the empty `lily.debug.entitlements`, so a
  universal link opens neither of them, and tests hand the link over with `-open-url`.
  `CoachLinkRouterTests` (`aCoachLinkShowsTheCoachsPageAloneOverFind`,
  `theSameLinkAgainPushesNothingAndAnotherCoachsTakesItsPlace`, `aBuildWithoutCoachesTakesNoLink`,
  `anyOtherAddressIsLeftAlone`, `aGuestIsShownTheCoachByTheLink`,
  `aSignedInCallerIsShownTheCoachAndAnInviteLinkKeepsItsRouter`, `aDebugLaunchOpensTheCoachsPage`,
  `aLinkToNobodyOpensAPageThatFindsNoCoach`), `AssociatedLinkTests`, `CoachShareLinkTests`; UI
  `LilyCoachesTests.testACoachLinkOpensThatCoachsPageForAGuestAndBackLeadsToFind` (`-start-as-guest -open-url`:
  the page, its meeting point, its share action, Back to Find).
- **A page on the Coaches path takes itself off it: `AppNavigation.popCoaches(from:)`, and the New time page
  (2026-12-12, the third phase of the coaches round; the feature's record is `coaches.md`, same date, "Phase
  3").** Nothing is committed by this entry.
  **One more page on the path.** "New time" on a session's page pushes a `NewTimeDestination` on the Coaches
  path (`SessionPageViewModel.onNewTime`, which the composition root wires to `pushOnCoaches(_:)` as it wires
  the page's conversation), and the tab's stack registers it with the other coach destinations, wrapped in
  `StackPage` like them (`CoachDestinationsModifier`: eight destinations now). So a landing finds the page on
  the path and takes the stack, as it does with a chat. The destination is `Hashable` by its booking and the
  caller's side alone; the way back it carries (`SessionHandOver`, which holds the session's page weakly) is
  no part of its identity.
  **The pop.** Until now a page left the Coaches path only by Back, by a pop to the root or by a landing. The
  New time page leaves by itself once its proposal landed, and a `NavigationPath` gives no entry back to
  compare, so the page cannot ask whether it is still on top. `popCoaches(from:)`
  (`AppNavigation+CoachesPop.swift`) takes the path as it stood with the page on top and removes the last
  entry only while `coachesPath` still equals it; an empty path pops nothing, so the root is safe. A path that
  moved on (the caller went back, another page stands over it, a landing took the stack) is left as it is,
  and the method answers `false`. It moves no tab, pane, sheet or counter.
  **The order at the hand-over.** `AppDependencies.makeNewTimeViewModel(for:)` reads `coachesPath` when the
  stack builds the page, which is when the page's entry is on top, and its `onLeave` first hands the booking
  as the page leaves it to the session's page (`SessionPageViewModel.take(_:)`), then pops. The session's page
  therefore shows the proposal's card in the frame it comes back in, before any read of its own, and a caller
  who went back before the proposal landed still gets the booking while nothing more is popped. The page is
  left the same way after a refusal that ends the picking (another proposal met it, the booking was called off
  or has begun, or is gone, which hands over `nil`).
  **Tests.** `AppDependenciesNewTimeTests` (`lilyTests/App`): `aPageIsPoppedOnlyWhileItStandsOnTop`,
  `aNewTimeIsPickedOverTheSessionsPageAndTheProposalLeadsBackToIt`,
  `aProposalThatLandsAfterItsPageWasLeftPopsNothing`;
  `AppDependenciesNewTimeMoveTests.aProposalThatMeetsTheOtherSidesLeadsBackToTheSessionsPageWithItsCard`;
  `SessionPageHandOverTests` (`lilyTests/Coaches`, five, among them
  `aProposalHandedBackStandsBeforeAnyReadAndThroughAFailedOne` and `theWayBackOutlivesItsPageQuietly`). UI:
  `LilyCoachBookingTests.testTheNextSessionIsMovedByHalfAnHourOverItsOwnTime` and
  `LilyCoachingTests.testTheCoachProposesANewTimeFromASessionsPageAndWaitsForTheAnswer` walk the push, the
  proposal and the return to the session's page. No test pops under a landing that took the stack meanwhile,
  and `popCoaches(from:)` has no suite of its own under `lilyTests/Navigation`.
- **The app's links are written on `iskra.red` and opened on two hosts; the system's share goes up from the
  root's one presenter (2026-12-13, corrections after the coaches round on a phone, the owner's point 1: "the
  share button sometimes opens with only second attemp … Then share link leads to the API it's very wrong, it
  should lead to the coach profile, or if app it not installed then to the app store of the app, and if it's
  other device then website iskra.red").** Decided with the owner: links move to `iskra.red`, the backend's
  site host; the app opens links of both hosts, since `api.iskra.red` links are in people's hands; no custom
  URL scheme (asked about the phone build signed without Associated Domains, the owner chose to wait for the
  Apple account). Nothing is committed by this entry. Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`
  **`AssociatedLink` and the accepted hosts.** `AppConfig.AssociatedLinks` holds `host` = `iskra.red` (the host
  of every link the app writes: the site's, where a link that did not open the app lands on a page, never the
  API's base URL), `formerHost` = `api.iskra.red` (the app writes none there and opens each one) and
  `acceptedHosts` = both, the associated domains of the entitlement (`applinks:iskra.red` and
  `applinks:api.iskra.red` in `lily.entitlements`, the file Release signs with). `AssociatedLink.parts(of:)`
  takes a URL whose scheme is `https` and whose host, read as written and lowercased, is one of the accepted
  hosts compared whole, with no port and no credentials; so plain `http`, a subdomain (`www.iskra.red`), a
  look-alike (`iskra.red.evil.example`, `evil-iskra.red`), a port, a percent-encoded spelling and another
  scheme (`iskra://`) are no link of the app's. The path, the query and the fragment are left to the caller
  and mean the same on either host. `AssociatedLink.url(path:fragment:)` spells a link on `host` alone. Both
  routers (`InviteLinkRouter`, `CoachLinkRouter`) and the chat's `MessageLinkOpener` go through `parts(of:)`,
  so each took the second host with no change of its own; the two shapes are unchanged (`/join#<token>`,
  `/coach/<id>`). This supersedes "the associated host" (one host) in the 2026-12-11 entry above.
  **Routing on either host.** A coach's link on either host opens that coach's page; the same coach's link on
  the other host finds the page standing and pushes nothing. An invite link on either host waits for its join
  sheet; the same token on the other host keeps the sheet that stands (the token is the link's identity). A
  link tapped in a message is taken on either host. `-open-url <url>` (debug builds) opens a link of either
  host: `-open-url https://iskra.red/coach/<id>`, `-open-url https://api.iskra.red/join#<token>`. The mocks
  hand out links on the site's host. `LinkHostsRoutingTests` (`aCoachLinkOnEitherHostOpensTheCoachsPage`,
  `aCoachsLinkOnTheOtherHostShowsThePageThatStands`, `anInviteLinkOnEitherHostWaitsForItsJoinSheet`,
  `theSameTokenOnTheOtherHostKeepsTheSheetThatStands`, `aHostThatOnlyLooksLikeTheAppsLandsNowhere` over seven
  strangers, `aLinkInAMessageIsTakenOnEitherHost`, `aDebugLaunchOpensALinkOfEitherHost`,
  `theMocksHandOutLinksOnTheSitesHost`), `AssociatedLinkTests` (`aLinkIsSpelledOnTheSitesHostAndTakenBack`,
  `theAppWritesOnTheSiteAndTakesTheAPIsHostToo`); UI
  `LilyCoachesTests.testACoachLinkOnTheFormerHostOpensThatCoachsPage` and
  `LilyGroupChatTests.testAnInviteLinkOnTheFormerHostOpensTheJoinSheet`, beside the older walks, which now
  launch with `iskra.red` links. What a phone does with a link per build is in `groups.md`, same date.
  **`SharePresenter` in the composition root and the environment.** `AppDependencies.sharePresenter` is one
  `SharePresenter(stage: WindowShareStage(), logger:)` for the app's lifetime (lazy, so the value the
  environment carries never changes from one pass of the root's body to the next), and `AppRootView` writes it
  once: `.environment(\.sharePresenter, dependencies.sharePresenter)`, applied outside
  `inviteLinkSheets(dependencies:)`, so the root's sheets read it too (a sheet reads the environment above its
  modifier). The key (`EnvironmentValues.sharePresenter`, declared beside `ShareButton`)
  is optional: `nil` where nothing was handed down (a preview), and a `ShareButton` there is SwiftUI's own
  link. A share control is `ShareButton(request:)`; a bar item, which is no view of the screen's, calls
  `dependencies.sharePresenter.share(_:from:)` itself (`CoachPageView.share`). Why, and the rule "never the
  system's `ShareLink` for a link", are in `design-and-ui.md`, same date.
  **The seams.** `SharePresenting.share(_:from:)` takes a `ShareRequest` (the link and `subject`, the name a
  log line gives it: ids only; the request's `description` is its subject, so a request interpolated by
  mistake discloses no link) and a `ShareAnchor` (a weak `UIView`, where the sheet points on a regular width).
  `SharePresenter` logs "System share asked for <subject>" at info, hands the link to its `ShareStage`, and
  logs "The system's share sheet could not be presented for <subject>" at error when the stage answers that
  the system did not take it; it keeps nothing between two asks. `ShareStage.present(_:from:done:)` answers
  `done` once, at the end.
  **`WindowShareStage`.** It presents `UIActivityViewController` from the controller on top of what the
  anchor's window presents (the key window when the anchor's view stands in none), leaving out a controller on
  its way out, so the sheet goes up over a sheet as over a page. One at a time: an ask that finds the last
  sheet still up is answered by that one. UIKit drops, without a word, a sheet asked for while another
  presentation is on its way in or out; so when any controller in what the window presents has a transition
  coordinator, the ask goes behind that transition: the coordinator's completion re-enters `present` a turn of
  the main queue later (the controller that left is gone by then), a transition that followed is waited for
  in its turn, and `done` is told once at the end of that chain. A presentation UIKit refused leaves the
  presenter as it was and is answered `false` (the error line). On a regular width the sheet is a popover and
  UIKit refuses one without a source: it points at the anchor's view (`shareAnchor(_:)` marks a control;
  `barShareAnchor(_:)` marks a 44 x 1 pt place under the bar's trailing item, `DesignTokens.Sharing`), or,
  with no anchor on screen, stands in the middle of the presenter's view with no arrow.
  **Tests.** `SharePresenterTests` (six, over `FakeShareStage`: `anAskHandsTheLinkToTheStageAndSaysSoOnce`,
  `aSheetTheSystemDidNotTakeIsLoggedAsAFault`, `noLineCarriesTheLink`, `aRequestPrintsItsSubjectAndNeverItsLink`,
  `nothingIsCalledAFaultBeforeTheStageAnswers`, `everyAskGoesToTheStage`). `WindowShareStageTests` (ten, a
  hosted suite on a real `UIWindow`, see `build-test-and-simulator.md`, same date; among them
  `anAskMadeWhileASheetRisesGoesUpOverItWithOneAnswer`, `anAskMadeWhileASheetLeavesEndsWithTheSheetUpAndOneAnswer`,
  `aPresentationThatFollowsTheOneWaitedForIsWaitedForToo`, `aSecondAskWhileOneIsUpPresentsNoSecondSheet`,
  `anAnchorInNoWindowStillPresentsInTheWindowInFront`, `anAnchorOnScreenIsWhereThePopoverPoints`,
  `anAskWithNoWindowToStandOnEndsUnshownAndIsTheFault`). `AppDependenciesSharingTests`
  (`theRootKeepsOneSharePresenter`, `aPageAndItsSheetShareOneLinkUnderOneName`), `CoachPageShareTests`,
  `InviteLinkShareRequestTests`. UI: `LilyCoachesTests.testTheShareOfACoachsPageRaisesTheSystemsSheetOnTheFirstTap`,
  `testACoachsOwnPageRaisesItsSheetOnTheFirstTapAndTheSheetSharesTheLink`,
  `LilyCoachingTests.testTheCoachingChipsSheetHandsTheLinkToTheSystemsShare`,
  `testTheFlowsEndRowHandsTheNewPageToTheSystemsShare`, and on the iPad
  `LilyIPadTests.testTheBarsShareAndTheQRSheetsShareRaiseTheSystemsShare`.
  **Left.** The lost tap was never reproduced: the simulator (iOS 26.5) raised the sheet on the first tap
  before the change too, so no automated check fails with `ShareLink` put back, and the phone (iOS 27) is the
  proof still owed. No UI walk taps a share control behind a presentation in flight (XCUITest waits for the
  app to idle); the hosted suite covers that with plain controllers in place of the system's sheet. The
  fallback to `ShareLink` where no presenter was handed down is silent. The picture viewer keeps its
  `ShareLink` (a picture, not a link): the owner's call.
- **A landing that is no news waits for no read, and one landing still cuts in (2026-12-14, after the judges
  looked at the round's films).** Nothing is committed by this entry. Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`
  **What is no news lands at once.** `BookingNoticeOpener.land` settles the pane a booking or a pack is opened
  on. For a coach's side it read the caller's own coach before landing; a card in a conversation and a row of
  Activity (`tellingTheLists: false`) were drawn from what the store holds, so with a coach in the store the
  pane is known: the landing now comes first and the coach is read behind it, when stale (quietly since
  2026-12-15, see that date). News (a notice, a
  push) still marks coaches stale and settles the coach before the landing, whose pane follows the answer
  (`BookingNoticeOpenerReadTests`, `lilyTests/Coaches`). The why is in `profile-and-feedback.md`, same date.
  **Known, left for the owner.** A session opened from a conversation's card appears with no push, and the tab
  bar shows until `hidesTabBarOnCompact` fades it: `AppNavigation.showCoaches(_:pushing:)` swaps in a new
  stack. Older than this round (judge 1, defect 2); not changed.
- **A row's landing carries its booking, and the read behind a landing is quiet (2026-12-15, the round's last
  wave; `LAST-FIX-BRIEF.md` Q1 and Q4).** Nothing is committed by this entry. Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`
  `BookingNoticeOpening` gained `openRow(of:as:from:)` beside `open(for:bookingID:from:tellingTheLists:)`: a
  row that drew its booking lands the way a card that is no news does (`AppNavigation.showCoaches(_:pushing:)`,
  the pane and the page one landing) and pushes `SessionDestination(booking:role:)`, so the page opens on what
  the row showed. A notice still knows the id alone and pushes `SessionDestination(bookingID:role:)`. The
  reason is a session the caller gave: their bookings store holds only what they booked, so that page had no
  copy for its first frame (`profile-and-feedback.md`, same date). The coach's read behind a landing that is
  no news is `loadIfStale(quietly: true)`: the page that just opened tells its own failed read, and a failure
  of the coach's read is the Coaching pane's to tell, one popup and not two. Nothing under `Core/Navigation`
  or `App` changed. `BookingNoticeOpenerReadTests` (`lilyTests/Coaches`),
  `AppDependenciesActivityTests.aTakenSessionsRowShowsItsPageOverMySessionsAndLowersTheProfileSheet` and
  `aGivenSessionsRowShowsItsPageOverCoachingWithTheRowsBooking`.
  **Still open.** The landing from a conversation's card that cuts in (2026-12-14 above); the wave's open
  points are listed once in `coaches.md`, same date.
- **A request's sheet stands on the Coaches tab, and the landing under it lowers nothing (2026-12-15/16, the
  improvements round; the owner, on the committed build: "When I book a session and press 'Done' it
  teleports me to the 'My sessions' window instead of smoothly hiding the panel"; asked where they should be
  after Done, they chose My sessions, uncovered by the panel leaving).** Nothing is committed by this entry.
  Verification: the round's gate of 2026-12-16, recorded in `build-test-and-simulator.md`
  **Where the sheet hangs.** The sheet of a session request hung from "Pick a time" and "Get a pack" from the
  coach's page: a landing that replaced the stack took the sheet's presenter with it, so the landing had to
  wait for the sheet to close and then cut in. Both sheets now hang from `CoachesTab`, outside the stack's
  `.id(coachesStack)`, beside the become-a-coach flow that stands there for the same reason. Every route to
  a coach's page lands on the Coaches stack, and "Pick a time" never stands inside another sheet's stack, so
  the tab is the lowest host above everything the landing replaces. What is up is held by a
  `RequestSheetHost`, generic over what stands on it: one for a session's request, one for a pack's
  (`SessionRequestSheetHost`, `PackRequestSheetHost`), both made once by the composition root and held by
  `CoachDependencies` (`AppDependencies+CoachRequest.swift`). The schedule's and the pack request's view
  models see their host behind `RequestSheetRaising` and `PackSheetRaising`, and the host sees what stands
  on it behind `RequestSheetStanding`. The tab mounts each through `requestSheet(of:content:)`, a modifier
  of its own (`RequestSheetPresenter`): what a host raises and lowers runs that modifier's body and not the
  tab's, whose body run again would have its stack compared and laid out anew in the update that raises a
  sheet or takes one down. One layer of sheets holds: neither sheet presents another.
  **Two landings.** `AppNavigation.landOnCoaches(_:for:)` is the landing alone: the tab, the stack counted
  and emptied, the pane, the landing counted, the bar kept whole, and no sheet lowered. `showCoaches(_:for:)`
  lowers the shell's sheets and then lands through it; every landing made before is that one still. The
  hosts lead on with the first under their own sheet (`leadsOnUnderSheet`, without animation, in one frame)
  and with the second when no sheet of theirs is up (`leadsOn`).
  **The sheets yield with the shell's.** `lowerShellSheets()` calls `lowersRequestSheets` after
  `lowersReviewSheet`; the root sets it to both hosts' `yield()`. So a notification's page, an invite link's
  sheet, a page opened on Home or Chats and any landing on Coaches take a request's sheet down as they take
  the profile and the review, or the screen shown would land out of sight under it. A sheet that yields
  leads nowhere: the caller goes where that screen is. The navigation holds the hosts through that closure
  and they hold it weakly.
  **The order after a request went through.** The host waits `DesignTokens.Duration.requestSheetGrowth`
  (0.7 s) after the answer, for "Request sent" to stand whole, then leads on under the sheet. Done and the
  swipe are from then on the sheet's dismissal alone. Done tapped sooner leads on first and closes the
  sheet a frame later (a stack replaced in the update that clears a sheet's item is drawn by the sheet's
  closing); a swipe sooner leads on once the sheet has gone. An answer that arrives after the sheet yielded
  lands nobody (the lists still refresh, and a failure is still told once); an answer after the session
  ended lands nobody; "Get a pack" goes down with its coach's page when that page closes itself. The
  hosts' rules and their tests are in `coaches.md`, same round.
  **The landing shows what was requested.** A landing may carry the request it was made for (`SentRequest`:
  the booking's or the pack's id), kept in `coachesLandedFor`. My sessions brings the heading of the section
  that request's card stands in to the top of its page, without animation while it stands under the sheet,
  and tells the navigation so (`coachesRequestShown()`): once. Any other landing, a pane chosen by hand and
  the session's end drop what was asked, so an ordinary visit scrolls nowhere.
  **Tests.** `AppNavigationRequestSheetTests` (`lilyTests/Navigation`, five:
  `everyRouteThatLowersTheShellsSheetsLowersTheRequestsSheet`, `theLandingAloneLowersNothing`,
  `theNavigationAndTheHostsOfItsSheetsGoAwayTogether`, `aLandingMadeForARequestAsksThePaneToShowItOnce`,
  `anOrdinaryVisitAsksNothing`); through the root `AppDependenciesRequestSentTests`
  (`theCallerIsLedOnUnderASheetThatStays`, `aSwipeBeforeTheSheetStoodWholeLandsOnceItHasGone`,
  `aNoticeTappedWhileTheRequestsSheetStandsLowersIt`) and
  `AppDependenciesPlayerPackTests.aNoticeTappedWhileGetAPackStandsLowersIt`; the hosts'
  `RequestSheetHostTests`, `PackSheetHostTests`, `RequestSheetYieldTests` and `RequestSheetPresenterTests`,
  and `SentRequestTests`, `SessionsLandingRevealTests`, `CoachScheduleLandingTests` (`lilyTests/Coaches`). The
  walks' `passRequestSent` and `passPackRequestSent` assert My sessions under the sheet before Done and the
  request's card hittable after it, with no scroll.
  **Known, for the phone.** On a regular width the page behind the form sheet changes in one frame, dimmed.
  After a swipe the sheet's top stands 0.15 to 0.39 s at the foot before it is gone. A Done tapped while
  the landing's work runs waits for it. VoiceOver and the keyboard shortcuts under the sheet were not
  checked. The raising interfaces still name the two view models (`RequestSheetRaising` takes a
  `CoachScheduleViewModel`, `PackSheetRaising` a `PackRequestViewModel`). The measures are in
  `design-and-ui.md`, same round.
- **An answer that opens a screen is for the caller who asked, where they asked (2026-12-18, the fix wave
  before `staging` was merged into `main`; the review of everything `main` lacked found screens that navigate
  after a wait with nobody asked whether the caller still stood there).** Nothing is committed by this entry.
  Verification: the merge gate of 2026-12-18.
  **What was wrong.** `AppNavigation` moves the shell for whoever is signed in; it does not know who called
  it. A screen that asks the backend and then pushes a page or lands on a tab does so after an `await`. If
  the person signed out inside that wait, the landing was written over the reset the session's end had just
  made, and the next guest or account started on that tab with that page: a conversation, a session, a
  private room placed in their Chats. If they only moved on (went back, changed tab), the page was pushed
  over where they now stood. Some screens compared the user id, which the same person signing in again
  passes.
  **The rule now: one check, taken before the wait.** `PlaceKeeping` (`Core/Navigation/Interfaces`) has
  `stand()`, which answers a `StandingPlace` (the user id, the shell's generation, the tab, that tab's stack,
  the pane of the Coaches root for a caller on that tab, whether the profile sheet is up), and two
  questions. `isStillCaller(at:orDrop:)` asks only that the user and the shell's generation are the ones
  that asked: what a landing needs, since a landing takes the caller from wherever they are, and what is
  asked before anything of the answer is kept. `stillStands(_:orDrop:)` also asks that the place is equal:
  what a push over the caller's page needs. The app's conformer is `ShellPlaceKeeper`
  (`Core/Navigation/Implementations`), built in one place (`AppDependencies.makePlaces`, the root's `places`).
  The generation is `AppNavigation.shellGeneration`, which every ended session moves, so a person who signed
  out and in again is the same user in another shell and not the caller who asked. A dropped answer is
  logged at debug, with ids only: "for a previous caller dropped", "for a session that ended dropped" (both
  `.cache`), "answered after the caller moved on; not opened" (`.ui`).
  **Fail closed.** A view model built without a keeper gets `NoPlace`, for which nothing stands: the route
  opens nothing rather than opening unchecked, and each drop is a warning in the log ("built without its
  place check"), where a button that does nothing is looked for.
  **Who asks what.** By `isStillCaller`: `EventOpener` and `TournamentOpener` (a reminder's card, a tapped
  notification; the popup for a game that is gone is the caller's too), `BookingNoticeOpener` after the
  coach's read it waits for, the inbox's accepted invite and the group behind an ownership notice,
  `ConversationStarter` and `RoomChatOpener`, which keep nothing of an answer for a previous caller (no room
  added to Mine, `nil` back). By `stillStands`: the chat circle of a coach's page, a session's page, My
  sessions, the Coaching pane's two conversations, the packs' way to a coach's schedule, Home's next
  session, and the page behind a chat's tapped system row.
  **What the place is and is not.** Only the stack on screen counts, and the pane of the Coaches root only
  for a caller on that tab (under another tab the root may change pane by itself). A place left and come
  back to stands again. Of the sheets over the tabs only the profile's is part of it.
  **What the shell tells of itself.** `AppNavigation+Place.swift`: `shownPath`, `showsCoachesRoot` and
  `showsCoachesRoot(_:)` (one answer for every screen that asks whether the Coaches root is what the tabs
  show), and `showCoachesRootUnlessShown(_:)`.
  **The become-a-coach flow's exits lead where they say.** The flow lands on Coaching when the coach is
  stored and then offers two ways out on its end page. A link or a notice may take the tab under the flow
  meanwhile, and the exits then left onto whatever stood there. "Open my coaching" is now
  `showCoachesRootUnlessShown(.coaching)`: a landing only where the pane's root no longer stands, so nothing
  is made anew under the leaving flow when it does. The way to the schedule is
  `showCoaches(.coaching, pushing: CoachingDestination.schedule)`, where it pushed on whatever the tab held.
  **Tests.** `ShellPlaceKeeperTests` (seven: nothing dropped while nothing moved; another caller; the same
  person in a new session; each way of leaving a place; the stack that is not on screen; `NoPlace`; the pane
  only on its tab), `AwaitedAnswerCallerTests` (ten, outside Coaches), `SystemRowTapPlaceTests` (two),
  `CoachesAwaitedPlaceTests` and `BookingNoticeOpenerReadTests` (`lilyTests/Coaches`), `CoachWizardExitTests`
  (three).
  **Left open.** A sheet or cover other than the profile's that comes up during the wait is no part of the
  place: the page is pushed under it and found when it closes. The create flows' landing on a created game
  or tournament is not checked by the shell's generation; under a modal flow only an expired session can
  end the session inside that wait. The flow's schedule exit always lands again,
  which makes the root's scroll view anew under the leaving flow: owed a film.
- **A link and a tapped notification wait for the launch's session check (2026-12-18, same wave).** Nothing
  is committed by this entry. Verification: the merge gate of 2026-12-18.
  A link or a tap can open the app. Its first frame stands on the cached session, which `restore()` may
  yet end (the pool no longer has it) or replace. Routed before that check, a coach's link that cold-launched
  the app with an expired session opened nothing: the page was pushed and then swept with the session; with
  a restored session it could be left under the tab that session starts on. A tapped notification read its
  screen for a session about to end. Both now join the check, as every load made for a user does:
  `AppDependencies.receiveLink(_:)` starts `openLink(_:)`, which awaits `sessionController.restore()` and then
  asks the invite links and the coach links, once; `PushCoordinator.handleTap(_:)` keeps the tap, awaits
  `confirmSession` (the same `restore()`, handed in by the root) and then opens what is pending for whoever
  is signed in, or keeps it where nobody is. With the check answered nothing is waited for, so a link or a
  tap in a running app opens as before. `AppDependenciesOpenedLinkTests` (five: a coach's and an invite
  link outlive a cached session the pool no longer has; a link is routed after a restored session took its
  start tab; once for a verified session; at once after the check), `PushTapAtLaunchTests` (four).
  Unconfirmed: two different links handed over before the check answers are routed in the order their
  tasks wake; no test hands over two.
- **The app's stays are counted at the root, and Home's reads run in a task of their own (2026-12-18, same
  wave).** Nothing is committed by this entry. Verification: the merge gate of 2026-12-18.
  **Stays.** `AppStays` (`Core/Changes`) counts the times the app went to the background; `AppRootView` tells
  it (`countsStays`), and the coaches' screens that write on a copy hold the stay they read in against it
  (`coaches.md`, same date). It stands on the root for a reason found while fixing a session's page that
  acted on what it had read before the app was away: SwiftUI runs no `onChange` for a page under a pushed
  chat or under a sheet, so a page that listened to the scene's phase itself heard nothing on the commonest
  path (Message, leave the app, come back, Back). Only the background counts: while the scene is merely
  inactive (Control Centre, a system alert, the app switcher's peek) the app keeps its realtime connection
  and hears what changes; counting those would cost one request per flicker and, offline, one popup each.
  `SessionPageReturnHostedTests`, `CoachesRootReturnHostedTests` (`lilyTests/Coaches`, on a real window).
  **Home's reads.** Home asks on every occasion it has (a new caller, a game, a tournament or a booking
  changed elsewhere), and one often follows another before the first one's reads answered. In the view's
  own task a read was cancelled with its occasion and ended with nothing, and the next occasion's read was
  dropped while the cancelled one was on its way out: the list kept its old rows, or its wait. `HomeLoads`
  (`Features/Shell/Services`, one for the app's lifetime, `AppDependencies.homeLoads`) runs them through a
  `SingleFlight` keyed by the occasion: the same occasion shares the reads, another waits them out and then
  reads what is stale. The position is asked after, outside the flight, since a first fix or the permission
  prompt can take seconds. Reads that outlive the view can fail after their caller signed out; the two list
  view models now drop that failure as they dropped the answer (no popup on the landing, no list marked
  failed for the next caller). `HomeLoadsTests` (five).

- **The low bucket of the 2026-12-22 review in this area (2026-12-26; tests written, not run).**
  - **Shortcuts under the profile sheet (LG2-02, in part).** `AppNavigation.holdsShellSheet` (the profile sheet
    or the Premium cover is up) joins what `ShellCommands` refuses under, so ⌘N and ⌘1... no longer act on a tab
    that is out of sight. Not covered: a wizard another screen has up, the review and request sheets, an invite
    link's sheet; each presenter would have to tell the navigation while it is up. (Covered 2026-12-26 without
    that: the gate asks what is presented, the entry of that date below.)
  - **A clock set back (LG2-06).** `ContentFreshness` read a negative age as fresh and as "still waiting to
    retry" for as long as the jump; it is stale now, reason "clock moved back", and no wait.
  - **`Deadline` has a suite (LG2-08);** `AppDependencies.packRepository`, read by tests alone, is gone (LG2-10).
  - **The mock world is out of Release's wiring (XE-07, in part).** See `build-test-and-simulator.md`, this date
    (and its follow-up of the same date for the rest).
  - **Left:** `ShellSync.run` reading the user off the session after the check (LG2-03: the suites run a
    signed-out `SessionHarness` beside signed-in identity fakes and would have to be re-based); forgetting a
    missing fix at every activation for Home and Coaches (LG2-11: needs a phone for the prompt's timing); the
    command menu's titles after a language change (LG2-12: needs an iPad run).

- **The commands ask what is presented (2026-12-26, LG2-02's rest, part 11; compiled, not run).** ⌘N, ⌘⇧N, ⌘⇧T
  and ⌘1... acted under any screen's wizard or sheet but the shell's own two. The gate is now a value,
  `ShellCommandGate` (`Core/Navigation`), built per command, and one of its parts is `PresentationProbing`
  (anything presented over the window: the seam the review prompt and the coach doors wait on). So nothing a
  screen presents needs to tell the navigation that it is up. `ShellCommandGateTests`. Needs an iPad with a
  keyboard to be seen.

- **The contract of `lily/Features/Shell/Views` rewritten in the present tense (2026-12-26).**
  `docs/egm/lily/Features/Shell/Views/EGM.md` says what the directory does today, file by file, with no dates and
  no account of how it came to. Its append-only history, as it stood on this date, is
  `docs/notes/egm-history/Features-Shell-Views.md` (superseded entries in it are not marked reliably). Why: the
  owner's decision on the review's finding LDOC-13: a contract must fit one read (under 50 KB), so it is
  rewritten when its directory changes, never appended to, and the dated history lives in the notes.

- **The contract of `lily/Core/Navigation` rewritten in the present tense (2026-12-26).**
  `docs/egm/lily/Core/Navigation/EGM.md` covers the ten files of the directory itself (`AppNavigation` and its
  extension files, the links, the command gate, the stack push) as they are today; the two folders below keep
  their own contracts. Its append-only history, as it stood on this date, is
  `docs/notes/egm-history/Core-Navigation.md` (superseded entries in it are not marked reliably). Why: the
  owner's decision on the review's finding LDOC-13, as in the entry above.

- **The contract of `lily/App` rewritten in the present tense, in parts (2026-12-26).** The composition root is
  43 files, so `docs/egm/lily/App/EGM.md` is the head (what the directory is for, the rules every part keeps,
  the index) with three parts beside it, each with its own four sections: `EGM-Root.md` (`AppDependencies`
  itself, the data layer as a set, the launch-argument factories, `LilyApp`, `LilyAppDelegate`, `AppRootView`,
  `ShellCommands`), `EGM-Features.md` (the features' collaborators and view-model factories) and
  `EGM-Coaches.md` (coaches and session packs). Its append-only history, as it stood on this date, is
  `docs/notes/egm-history/App.md` (superseded entries in it are not marked reliably; its first Invariants
  bullet, "No `#if DEBUG` appears in this directory", is one: the mock world stands inside `#if DEBUG` today).
  Why: the owner's decision on the review's finding LDOC-13, as in the entries above.
- **A stack says whether it is a sheet's own (2026-12-27).** `StackPush` gained `standsInSheet`, set by
  `pushesByValue(onto:inSheet:)`; the profile sheet's stack is the one that passes `true`. The rule of one layer
  of sheets needs it: the pages on that stack are the same details every tab pushes, and a detail cannot tell
  from the inside that a sheet is already up (`\.isPresented` is true for a pushed page too). A detail that
  raises a form asks `stackPush`: a sheet's stack gets the form as a pushed page, any other the sheet. First
  user: the game's detail (`eventDetailForms`, `events.md`, this date), where a game that began is reached only
  through Profile's Activity. `\.memberMarkOpensOffer` (2026-12-20) answers the same question for one mark and
  was left as it is.
