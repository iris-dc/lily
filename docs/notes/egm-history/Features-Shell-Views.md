> History, not a contract: the contract of `lily/Features/Shell/Views` as it stood on 2026-12-26, an append-only history kept for its reasons and dates; superseded entries are NOT marked reliably.
> The present contract is `docs/egm/lily/Features/Shell/Views/EGM.md`.

# Shell: Views

Source: `lily/Features/Shell/Views/`

## Overview

The signed-in and guest shell: a `TabView` of Home, Explore, Coaches (flag-gated; 2026-12-06, slice Y2 of the
coaches plan) and Chats (flag-gated), kept by the root for the
app's lifetime and empty while the landing covers it; the profile as a sheet, presented once from the shell root over
the corner control every tab root carries (`ProfileCornerButton`; the Profile tab was removed 2026-11-07, the
relocation contract); the Home root with its guest prompt or the segmented overview (one of the caller's lists at a time behind the
Events | Tournaments | Groups picker, each segment with its own create button seeding the creation wizard; 2026-11-14);
the Explore tab wrapping the shared `EventListView` with the group and tournament carousels, which the sports and
the radius of the screen's filter narrow like the games (2026-12-10); and the Chats tab choosing
between a stack and the iPad split view. Lists are read from `dependencies.lists` (`ShellLists`), navigation from
`dependencies.navigation` (`AppNavigation`), and the screens shown inside (`ProfileView`, `ChatsView`, `ChatsSplitView`,
`EventListView`, `EventDetailView`, `GroupCarousel`, `TournamentCarousel`) belong to other features, as does the
whole Coaches tab (`CoachesTab`, [Coaches Views](../../Coaches/Views/EGM.md)), which this folder only mounts.
Since 2026-12-07 (slice Y5 of the coaches plan) the shell root mounts a second sheet, the review of a finished
coaching session (`CoachReviewSheet`, also Coaches Views), presented once for the whole shell from
`dependencies.reviewPrompt` (`ReviewPrompt`, [Coaches State](../../Coaches/State/EGM.md)), runs the task that lets
that model raise the sheet by itself, and holds the tab bar whole while `AppNavigation.keepsTabBarWhole` says so.
Since 2026-12-11 the Home overview shows the caller's next session with a coach as a card under the create
button, on every segment, while there is one (`HomeNextSession`, over the Coaches feature's `NextSessionCard` and
`HomeNextSessionViewModel`, [Coaches Views](../../Coaches/Views/EGM.md) and
[Coaches ViewModels](../../Coaches/ViewModels/EGM.md)).
Since 2026-12-19 the shell root also presents the Premium offer, as its one full-screen cover, on
`AppNavigation.premiumOffer` (`PaywallScreen`, [Premium Views](../../Premium/Views/EGM.md)), and the Home
overview shows Premium's card above its lists while `PremiumMoments` has one (`PremiumHomeCardView`,
[Premium State](../../Premium/State/EGM.md)).

Files: `lily/Features/Shell/Views/MainTabView.swift`, `lily/Features/Shell/Views/TabBarBareCircle.swift`, `lily/Features/Shell/Views/ProfileCornerButton.swift`,
`lily/Features/Shell/Views/HomeTab.swift`,
`lily/Features/Shell/Views/HomeView.swift`, `lily/Features/Shell/Views/HomeOverview.swift`,
`lily/Features/Shell/Views/HomeNextSession.swift` (2026-12-11),
`lily/Features/Shell/Views/ExploreTab.swift`, `lily/Features/Shell/Views/ChatTab.swift`,
`lily/Features/Shell/Views/GuestSignInPrompt.swift`.

## Interface

- `[MainTabView.swift:MainTabView]`: `dependencies: AppDependencies`, `showsContent: Bool`; reads `\.layoutMode`
  and, since 2026-12-07, `\.scenePhase`.
  `TabView(selection: $navigation.selectedTab)` of `Tab(value: .home)` (`HomeTab`), `.explore` (`ExploreTab`),
  `.coaches` (`CoachesTab` of `lily/Features/Coaches/Views`, 2026-12-06, labelled through `tabLabel(for: .coaches,
  symbol: DesignTokens.Symbols.coaches)`; the symbol is `figure.2` since 2026-12-11, `stopwatch` before) and `.chat`
  (`ChatTab`, its label `chatTabLabel(count:selected:)`: the unread count drawn into the glyph image by the
  `@State`-held `TabBadgeRenderer`, because the bar ignores `UITabBarAppearance.badgePositionAdjustment` (2026-11-12
  probe) and honours only the label's title and `UIImage`; the composite is `.alwaysOriginal`, so the glyph colour
  follows `navigation.selectedTab` — `UIColor(Color.lilyAccent)` selected, `DesignTokens.TabBar.unselectedGlyphColor`
  otherwise — and at zero the plain template `tabLabel` returns. The in-bar capsule overlay was reverted
  2026-11-22 (the owner's verdict after a simulator repro: an expand left the capsule misregistered against the
  glyph, its borders exposed); the minimized circle would draw this composite unscaled and cut the count at its
  rim, so `TabBarBareCircle` keeps the circle's mirrored glyph plain — the count fades with the menu, the
  owner-approved follow-up — see `docs/notes/design-and-ui.md`); every tab's
  tree carries `.id(language)` where
  `language = dependencies.language.language`. The profile sheet mounts on the `TabView` (2026-11-07):
  `.sheet(isPresented: $navigation.isProfilePresented, onDismiss: dependencies.navigation.profileDidDismiss) {
  ProfileView(dependencies:language:) }` (the `onDismiss` since 2026-12-04: once the sheet has gone,
  `AppNavigation.profileDidDismiss()` lets go whoever waits in `closeProfile()`, which a sign-out from Settings
  does through `leaveShell()`, so that the session is not ended under a sheet that would then be torn down in one
  frame; `docs/egm/lily/Core/Navigation/EGM.md`) with
  `.presentationDragIndicator(.visible)` (2026-11-15: the grabber on every swipe-closable sheet) — above each tab's
  `.id(language)` (a language pick rebuilds the tabs while the sheet re-renders in place) and inside the root's
  `.id(shellGeneration)`. `unreadChats =
  dependencies.unreadCenter.count + (dependencies.inbox.hasUnread ? 1 : 0)`, exposed as
  `.accessibilityValue(Text(AppBranding.Chats.unreadChats(unreadChats)), isEnabled: unreadChats > 0)`. Labels pair
  `AppBranding.homeTitle`/`exploreTitle`/`coachesTitle`/`chatsTitle` with `DesignTokens.Symbols.home`/`explore`/
  `coaches`/`chat` through `tabLabel(for:symbol:)`, which reads the title from `AppTab.title`, a
  `UIImage.SymbolConfiguration(weight:
  DesignTokens.TabBar.symbolWeight)`; `.tabBarMinimizeBehavior(navigation.keepsTabBarWhole ? .never :
  .onScrollDown)` (2026-12-07; a plain `.onScrollDown` until then).
- `[MainTabView.swift:MainTabView.body]` (2026-12-07, slice Y5 of the coaches plan), the review sheet: `@Bindable
  var reviewPrompt = dependencies.reviewPrompt`, and on the `TabView`, after the profile sheet, `.sheet(item:
  $reviewPrompt.presented) { booking in CoachReviewSheet(viewModel: dependencies.makeCoachReviewViewModel(for:
  booking), errorCenter: dependencies.errorCenter) }`. `ReviewPrompt.presented: Booking?` is the finished session
  the sheet is up for (`lily/Features/Coaches/State/ReviewPrompt.swift`); the sheet and its view model are the
  Coaches feature's (`lily/Features/Coaches/Views/CoachReviewSheet.swift`, `AppDependencies.makeCoachReviewViewModel`
  in `lily/App/AppDependencies+Coaches.swift`).
- `[MainTabView.swift:ReviewOccasion]` (2026-12-07): `private struct ReviewOccasion: Hashable { isShellUp: Bool;
  candidateID: String?; isProfileUp: Bool; phase: ScenePhase }`, what the review prompt is judged by, and
  `[MainTabView.swift:MainTabView.isShellUp]` `= showsContent && !dependencies.navigation.isLeavingShell`. The body
  ends with `.task(id: ReviewOccasion(isShellUp: isShellUp, candidateID: reviewPrompt.candidateID, isProfileUp:
  navigation.isProfilePresented, phase: scenePhase)) { guard scenePhase == .active else { return }; await
  reviewPrompt.offerWhenFree(shellIsUp: isShellUp) }`. Since 2026-12-20 (iskra Premium's review) the struct has
  a fifth value, `isOfferUp: Bool`, after `isProfileUp`, and the task passes `isOfferUp: navigation.premiumOffer
  != nil`.
- `[MainTabView.swift:MainTabView.body]` (2026-12-19), the Premium offer: on the `TabView`, after the profile
  sheet and before the review sheet, `.fullScreenCover(item: $navigation.premiumOffer, onDismiss:
  dependencies.premiumOfferDidDismiss) { offer in PaywallScreen(viewModel:
  dependencies.makePaywallViewModel(for: offer), language: language, onClose: {
  dependencies.navigation.closePremiumOffer() }, onSeeProfile: {
  dependencies.navigation.closePremiumOffer(showingProfile: true) }).errorPopup(dependencies.errorCenter) }`.
  `AppNavigation.premiumOffer: PremiumOffer?` is the offer the cover is up for
  (`lily/Core/Navigation/AppNavigation+Premium.swift`); the screen and its view model are the Premium
  feature's (`lily/Features/Premium/Views/PaywallScreen.swift`, `AppDependencies.makePaywallViewModel(for:)` in
  `lily/App/AppDependencies+Premium.swift`).
- `[TabBarBareCircle.swift:TabBarBareCircle]` (2026-11-22, the owner-approved follow-up to the revert):
  `UIViewRepresentable` over `count: Int` (carried only so the representable's value changes with the count —
  SwiftUI skips `updateUIView` on an unchanged value, and the count change is the re-arm's one guaranteed
  channel after a shell swap; filmed: a fresh guard adopted the OUTGOING bar during the sign-out crossfade and
  went permanently silent without it), `renderer: TabBadgeRenderer` and `logger`, mounted in the `TabView`'s
  background behind the chat flag on compact widths only. Its `GuardView` finds the `UITabBar`, then the minimized circle pane — the one
  bar subview no wider than `AppConfig.Shell.tabBarCircleMaxWidth` (`isMinimizedCircle`, a pure pinned rule on
  model bounds, which the collapse morph never moves; the expanded platter and the ~100 pt tab-switch transient
  never qualify) — adopting only a mirror the condemnation standard accepts (`isDrawable`, the pure pinned walk:
  nothing hidden or under `tabBarDrawableAlphaMinimum` up to, excluding, the pane, which hides at rest by
  design) — and keeps that one `UIImageView` mirror on the plain template Chats glyph whenever UIKit has
  mirrored one of our composites into it (`TabBadgeRenderer.isComposite`, identity by instance or backing
  `CGImage`; the replacement is left template, so the circle tints and scales it natively, exactly as it draws
  the other tabs' glyphs, which render just as large there). The swap runs SYNCHRONOUSLY inside the mirror's
  KVO callout, joining the transaction that stamped the composite — a deferred swap could commit one rim-cut
  frame on a count change while minimized; identity bounds the re-entrant callout to one no-op. A churn of the
  bar's panes or of the adopted circle's own sublayers (an image view can be rebuilt inside a persisting pane)
  re-validates the bound mirror by the same standard and re-runs the FULL search with a fresh budget on failure;
  the SwiftUI update re-arms a guard whose adopted bar is gone or windowless (the shell rebuild can swap
  hierarchies under a live guard — its observations die with the outgoing bar and no churn fires again; the
  ferried count is what makes those updates land, and a healthy update re-judges the mirror with the
  condemnation standard — a swap alone would no-op on a mirror that silently died (2026-11-23) — the belt to the
  KVO braces); a stale deferred retry no-ops once a mirror is
  bound; and a search that spends its budget with NO bar logs one `.ui` warning ("Tab bar circle guard stood
  down") — a bar found but no circle yet idles silently, the normal pre-minimize state. No positioning, no
  capsules, no handoffs — a guard that never finds its circle costs only the rim-cut count the owner lived with
  before the seam.
- `[ProfileCornerButton.swift:ProfileCornerButton]` (2026-11-07): `ToolbarContent` over `dependencies`; one
  `.topBarLeading` item under `.sharedBackgroundVisibility(.hidden)` whose button sets
  `navigation.isProfilePresented = true`. The label is an `AvatarCircle` at `DesignTokens.Layout.profileCornerSize`:
  the signed-in caller's initials from `dependencies.profile.displayName` (the snapshot answers at first frame; the
  button itself triggers no request), the `DesignTokens.Symbols.profile` glyph for a guest or while no name is known —
  the profile header's own fallback. Since 2026-12-22 the circle also wears the signed-in caller's photo
  (`photo: dependencies.profile.avatar`, never for a guest), over the initials or the glyph: it comes from the
  same snapshot, so it is asked of the loader at the first frame, and the button still triggers no request of the
  profile's. The button is a plain one, so the bar lays it out as a custom view whatever its label holds and the
  circle stands at the same leading edge with a photo as without; how far it backs out of the hidden capsule is
  tuned by eye (`docs/notes/photos.md`). Accessibility label `AppBranding.profileTitle`, identifier
  `AccessibilityIdentifiers.profileCorner`. Applied at exactly five stack roots, nowhere else: `HomeView`,
  `EventListView` (Explore's root), `ChatsView` and `ChatsSplitView`'s sidebar column (the relocation contract §3;
  four until 2026-12-06) and, since 2026-12-06, `CoachesView`, the Coaches tab's root (`lily/Features/Coaches/Views`).
  The rendering was settled by the 2026-11-08 design round: the hidden capsule and the 36 pt circle kept as rendered
  (`docs/notes/design-and-ui.md` 2026-11-08; shots under
  `reviews/2026-11-07-profile-lifecycle-brainstorm/slice4-shots/design-round/`). An owner correction the same day
  backs the circle out of the hidden capsule's 10 pt content inset (`.padding(.leading,
  -DesignTokens.Layout.profileCornerCapsuleInset)`), so it takes the capsule's own leading edge — flush with the
  large titles' 16 pt margin on the iPhone, the system capsule's own edge on the iPad (`design-and-ui.md` 2026-11-08,
  owner corrections; shots under `reviews/2026-11-07-profile-lifecycle-brainstorm/corrections1-shots/`). Since
  2026-12-22 the button wears `.buttonStyle(.plain)`, and the inset it backs out of is the one a custom view meets
  (`DesignTokens.Layout.profileCornerCapsuleInset`, re-measured and still tuned by eye, so no number is repeated
  here): a bar button of the system's own is laid out by what its label holds and stood further in once the label
  held a photo. A plain button is only as large as its label, so the circle stands in a square of
  `DesignTokens.Layout.controlHeight` with a rectangular content shape: the hit area is a finger's worth while
  the circle keeps its size. The bar stands a view of that size elsewhere than the bare circle, so the leading
  padding is measured for it, not derived, and the circle still takes the capsule's leading edge.
- `[HomeTab.swift:HomeTab]`: `NavigationStack(path: $navigation.homePath) { HomeView(dependencies:) }` with
  `.animatesTabBar(depth: navigation.homePath.count)`. Since 2026-12-04 that modifier, on each of the tab
  stacks (Home, Explore, Chats and, since 2026-12-06, Coaches, whose stack is `CoachesTab`'s over
  `navigation.coachesPath`), also fades the system bar by its opacity before a detail hides it (`TabBarFade`:
  the `lily/Core/UI/Layout` contract). The bar is the system's own and floats over nothing of the app's
  (2026-12-10: the dark band the modifier laid under it on a compact width since 2026-12-04, `TabBarUnderlay`,
  is removed; it stayed a full-width dark strip under a bar minimised to its circle); nothing in this folder
  draws under the bar either.
- `[HomeView.swift:HomeView]`: `dependencies`; `events = dependencies.lists.homeEvents`, `tournaments =
  dependencies.lists.homeTournaments`; `content = HomeContent(for: dependencies.sessionController.state)`; a private
  `LoadKey: Hashable { userID: String?; eventsVersion: Int; tournamentsVersion: Int; coachesVersion: Int }` (the
  last since 2026-12-11: `dependencies.coachChanges.version`); `@State wizardModel:
  AppCreationWizardModel?` and `@State presentedSheet: WizardOnlySheet?` (2026-11-14: the create button's wizard,
  made once per presentation in `presentCreate(_:)` and owned above both presenters, so a mid-flow width-class
  change re-hosts the same flow instead of destroying it). Body: `ContentScreen` showing
  `GuestSignInPrompt(symbolName: DesignTokens.Symbols.home, message: AppBranding.Home.guestMessage, dependencies:)` or
  `HomeOverview(groups: dependencies.myGroups, events:, tournaments:, dependencies:, moment:, onCreate:
  presentCreate)`, the overview since 2026-12-11 inside `TimelineView(.everyMinute)`, whose `timeline.date` is the
  `moment` it is handed;
  `.navigationTitle(AppBranding.homeTitle)`;
  `.toolbar { ProfileCornerButton(dependencies:) }`;
  `.groupDestinations(dependencies:onTournamentChange: tournaments.replace)`; `.navigationDestination(for:
  SportEvent.self)` pushing `EventDetailView(viewModel: dependencies.makeEventDetailViewModel(for:onChange:
  events.replace), dependencies:)`; `.creationWizardPresenter(item: $presentedSheet, model: wizardModel,
  errorCenter:, onDismissed: wizardDismissed)` — the shared host
  ([`../../Create/Views/EGM.md`](../../Create/Views/EGM.md)): a full-screen cover on a compact width, a
  `lilyFormSheet()` sheet otherwise, exactly as Explore presents the wizard; `.task(id: loadKey) { await
  loadIfStale() }`. `presentCreate(_ kind: CreationKind)` builds the model through
  `dependencies.makeCreationWizardModel(seed: CreationSeed(kind:), onCreatedEvent:onCreatedGroup:onCreatedTournament:)`
  and sets `presentedSheet = .wizard`; `wizardDismissed()` books the flow's close (`wizardModel?.noteClosed()`, once
  and never after a create) and drops the model.
- `[HomeOverview.swift:HomeOverview]` (segmented 2026-11-14, the owner's variant-C choice): `groups: MyGroupsStore`,
  `events: EventListViewModel`, `tournaments: TournamentListViewModel`, `dependencies`, `onCreate: (CreationKind) ->
  Void`; since 2026-12-11 also `moment: Date`, the minute the screen's timeline is at, and `@State nextSession:
  HomeNextSessionViewModel`, made once in the view's `init` by `dependencies.makeHomeNextSessionViewModel()`;
  `@State segment: HomeSegment = .events`; reads `\.horizontalSizeClass` and `\.motion`. Renders a refreshable
  scroll of: the segmented `Picker` over `HomeSegment.offered()` (label `AppBranding.Home.segmentPicker`, identifier
  `AccessibilityIdentifiers.homeSegment`, `.readableColumn()`); the full-width create button (`segment.createTitle`
  under `lilyGlassButton(labelColor: .lilyInk)` with the accent on the `DesignTokens.Symbols.create` glyph alone,
  identifier `AccessibilityIdentifiers.homeCreate`) calling `onCreate(segment.creationKind)`; since 2026-12-11,
  under the button and over the segment's content, `HomeNextSession(booking:moment:viewModel:)` while
  `nextSession.booking(at: moment)` answers a session; and `segmentContent` —
  one `slot(state:count:content:)` per segment over `events.listState` / `events.visibleEvents`,
  `tournaments.listState` / `tournaments.visibleTournaments` or `groups.listState` / `groups.communities`,
  drawing `EventCardList(events:distance:)`, `TournamentCardList(tournaments:distance:)` or `groupsList`. A
  `.content` slot puts the `.footnote` `.secondary` count line (`segment.countLine(_:)`) over the list; `.loading`
  an invisible `LoadingSpace` holding the pane's room (a `ProgressView` until 2026-12-10); `.failed` the quiet
  `segment.failedMessage` note; `.empty` an `EmptyStateView(symbolName:
  segment.symbolName, title: segment.emptyTitle, message: segment.emptyMessage)` — the copy all carried by
  `HomeSegment` ([`../Models/EGM.md`](../Models/EGM.md)). The segment switch animates
  `.snappy(DesignTokens.Duration.fast)` only while `motion.allowsMovement`, and `segmentContent` wears
  `.segmentFade(on: segment)` (2026-11-30; `lily/Core/UI/Layout/SegmentFade.swift`): the leaving pane fades out as
  the chosen one fades in, in place, under either motion preference. Inside a pane each slot wears
  `.arrivalFade(on: state)` (2026-12-10; `lily/Core/UI/Layout/ArrivalFade.swift`), keyed by the `ListState` alone:
  a first answer fades into the room kept for it and a list that empties fades to its hint, while rows that
  change under `.content` swap nothing `[HomeOverview.swift:HomeOverview.slot]`. The card's coming, going and
  giving way to the next session animate on `.arrival`, keyed by the session's id, only while
  `motion.allowsMovement` (2026-12-11) `[HomeOverview.swift:HomeOverview.body]`.
- `[HomeOverview.swift:HomeOverview.body]` (2026-12-19), Premium's card: under the next session's card and over
  the segment's content, on every segment, `PremiumHomeCardView(card:onOpen:onClose:)`
  (`lily/Features/Premium/Views/PremiumHomeCardView.swift`) with `.transition(.opacity)` while
  `dependencies.premium.moments.card` answers one; `onOpen` is the private `openPremium(from:)`, `onClose`
  `dependencies.premium.moments.close(card)`. Its coming and going animate on `.arrival`, keyed by the card,
  only while `motion.allowsMovement` `[HomeOverview.swift:HomeOverview.openPremium]`.
- `[HomeNextSession.swift:HomeNextSession]` (2026-12-11): `booking: Booking`, `moment: Date`, `viewModel:
  HomeNextSessionViewModel`. The Coaches feature's `NextSessionCard(booking:moment:onOpen:onMessage:)`
  (`lily/Features/Coaches/Views/NextSessionCard.swift`, the card My sessions opens with) at the screen margin
  under `.readableColumn()`, with `.transition(.opacity)`. `onOpen` is `viewModel.open(booking)`; `onMessage` is
  `nil` unless `viewModel.offersMessage(for: booking)`, and then starts `Task { await viewModel.message(booking)
  }`. What the card shows, and its Directions, are the card's own; which session it is, where its body leads
  and when Message opens anything are the view model's
  (`lily/Features/Coaches/ViewModels/HomeNextSessionViewModel.swift`).
- `[ExploreTab.swift:ExploreTab]`: `dependencies`; `events = dependencies.lists.exploreEvents`, `discover =
  dependencies.lists.discover`, `tournaments = dependencies.lists.exploreTournaments`; body is
  `EventListView(listTitle:, viewModel: events, dependencies:, refreshHeader: refreshCarousels, header:
  carousels)` with `listTitle = AppBranding.Events.eventsSection` when a carousel shows, else `nil`. Since
  2026-12-10 the carousels draw what the screen's filter leaves: `shownGroups =
  events.narrowed(discover.groups)` and `shownTournaments = events.narrowed(tournaments.visibleTournaments)`
  (`EventListViewModel.narrowed`, [Events ViewModels](../../Events/ViewModels/EGM.md)), and `carousels()` is
  `GroupCarousel(viewModel: discover, groups: shownGroups)` (the view model still tells each tile its
  distance) and `TournamentCarousel(tournaments: shownTournaments)` behind their flags (`GroupCarousel(viewModel:
  discover)` and `TournamentCarousel(viewModel: tournaments)`, each drawing its whole list, until then).
- `[ChatTab.swift:ChatTab]`: `dependencies`; reads `\.layoutMode`; `ChatsSplitView(dependencies:)` when
  `showsSplitView`, else `NavigationStack(path: $navigation.chatPath) { ChatsView(dependencies:) }` with
  `.animatesTabBar(depth: navigation.chatPath.count)`.
- `[GuestSignInPrompt.swift:GuestSignInPrompt]`: `symbolName: String`, `message: String`, `dependencies`; `@State
  isSignInPresented`; `EmptyStateView(symbolName:, title: AppBranding.guestProfileTitle, message:, actionTitle:
  AppBranding.signInAction)` under `.readableColumn()`, presenting `SignInSheet(session:errorCenter:)`.

## Invariants

- `[MainTabView.swift:MainTabView.body]`: the Chats tab exists only `if AppConfig.FeatureFlags.chat` and the
  Coaches tab, declared between Explore and Chats, only `if AppConfig.FeatureFlags.coaches` (2026-12-06), the
  same two flags `AppTab.shown` reads, so the bar and the shortcuts agree; while
  `!showsContent` every tab's content is `Color.clear.toolbarVisibility(.hidden, for: .tabBar)`, so no screen loads or
  asks for the position behind the landing or, since 2026-12-01, under the interests page (`AppRootView` passes
  `showsShell && !showsInterests`), and the bar stays built but hidden; `.animation(nil, value: showsContent)`
  keeps the bar from sliding in. `showsContent` follows the session's `showsShell`, not the root's `showsLanding`
  (2026-12-04): while a sign-out asked for inside the app fades the landing in over the shell
  (`AppNavigation.isLeavingShell`), the tabs keep their content, and they empty only when the session has ended,
  under a landing that already covers them. They take no touches meanwhile: the root puts
  `.allowsHitTesting(!navigation.isLeavingShell)` on this view (`docs/egm/lily/App/EGM.md`).
- `[MainTabView.swift:MainTabView.body]`: `.onChange(of: layoutMode.isRegular, initial: true)` writes
  `dependencies.navigation.usesSplitChats`; the navigation model never reads size classes itself.
- `[MainTabView.swift:MainTabView.body]`: the terms-over-sheet yield was removed 2026-11-08 with the terms gate
  (owner decision: the app never prompts to accept terms); the profile sheet is the shell's root-level sheet,
  the only one until 2026-12-07 and one of two since (the review sheet below). A
  session end tears it down twice over: `sessionDidEnd()` clears the flag and the `shellGeneration` bump rebuilds the
  view.
- `[MainTabView.swift:MainTabView.body]` (2026-12-07): the review sheet has one presentation, here, and three ways
  to it, all through `dependencies.reviewPrompt`: the prompt raises it by itself (`offerWhenFree`), and "Rate" in
  My sessions and "Write a review" on a coach's page name their session (`ReviewPrompt.open`, called from
  `lily/Features/Coaches/Views/MySessionsView.swift` and `CoachPageView.swift`; since 2026-12-11 also from
  `SessionPageView.swift`, "Rate your session" on a session's own page, the same call as "Rate"); no screen presents a
  `CoachReviewSheet` of its own. The sheet is up exactly while `ReviewPrompt.presented` is set, takes a view
  model made for that booking and the shared `ErrorCenter`, and closes by `presented` going `nil`: a dismissal
  writes it through the binding, and `ReviewPrompt.lower()` clears it when a screen is shown under or beside the
  shell's sheets. That is `AppNavigation.lowerShellSheets()`, which lowers the profile sheet and calls
  `lowersReviewSheet` (the composition root wires it to `lower()`), on every route that lowers the profile
  sheet: a push onto Home or Chats, a room or the inbox selected, a landing on Coaches, an invite link's sheet
  (`docs/egm/lily/Core/Navigation/EGM.md`). It sits on the `TabView` like the profile sheet, inside the root's
  `.id(shellGeneration)`, so a session end takes it down twice over as well: `ReviewPrompt.sessionDidEnd()` clears
  `presented` and the generation bump rebuilds this view. In a build without the Coaches tab the mount and the
  task stay but the prompt never raises the sheet: the composition root builds it with `raisesPrompt` false
  unless `navigation.shows(.coaches)` (`lily/App/AppDependencies+Coaches.swift`).
- `[MainTabView.swift:ReviewOccasion]` (2026-12-07): the prompt's task runs again whenever one of the four values
  (five since 2026-12-20: also the Premium cover going up or down, `isOfferUp`, so the prompt held back under
  the offer is asked again once the cover has gone)
  moved — the shell came up or went (`isShellUp`), the session the prompt would ask about changed
  (`ReviewPrompt.candidateID`: the bookings loaded, a session finished, one was asked about), the profile sheet
  went up or down, the scene changed phase — and the run before it is cancelled, which `ReviewPrompt` answers by
  raising nothing. A sheet opened by "Rate" or "Write a review" leaves no candidate behind when it closes (the
  session counts as asked about, since 2026-12-08), so its dismissal is no occasion. It asks only while the scene
  is `.active`. `shellIsUp` is false while `!showsContent` (under the
  landing and under the interests page) and while a sign-out fades the landing in
  (`AppNavigation.isLeavingShell`), so the prompt never shows there. Whether a session is due, the wait for
  another presentation to go, once per session, and the sessions that were waiting beside the one asked about
  held back until the next launch or sign-in (`heldBack`, cleared with the session; the once-per-launch flag
  went 2026-12-07) are `ReviewPrompt`'s rules
  ([Coaches State](../../Coaches/State/EGM.md)); this view decides only when to ask.
- `[MainTabView.swift:MainTabView.body]` (2026-12-07): the bar minimizes on a scroll down except while
  `navigation.keepsTabBarWhole`, when the behaviour is `.never`. `AppNavigation.showCoaches(_:)` raises the flag (a
  landing shows a root at rest, and a bar the list before had minimized would stay a circle over it);
  `AppNavigation.letTabBarMinimize()` (the landed root's next scroll, called by `CoachesView`), a change of
  `selectedTab` and `sessionDidEnd()` drop it (`docs/egm/lily/Core/Navigation/EGM.md`). This view only reads it.
- `[MainTabView.swift:MainTabView.chatTabLabel]` (composite-only since the 2026-11-22 revert of the in-bar
  overlay): the unread count is always drawn into the glyph image, on every width; at zero the plain template
  label stands, tinted by the bar. The minimized circle draws bitmaps unscaled and would cut the count
  at its rim; `TabBarBareCircle` swaps OUR composite alone for the plain template glyph there (identity by
  instance or backing `CGImage`), so the count fades out with the menu, the bare circle reads like every other
  tab's circle, and another tab's glyph is never touched (the revert films sit in
  `item2-badge-ride-fix2/fix13-revert/`, the circle films in `fix14-bare-circle/`). The drawn badge is no accessibility element; the tab's
  `accessibilityValue` (`AppBranding.Chats.unreadChats`) stays the one VoiceOver and test seam.
- `[HomeView.swift:HomeView.loadIfStale]` (superseded 2026-12-18: the method and its three static helpers are
  gone; the task calls `dependencies.homeLoads.loadIfStale(for: loadKey)`, and the reads, their order and
  their flags are `HomeLoads`'s, [Services](../Services/EGM.md); see that date at the end of this section):
  `await dependencies.sessionController.restore()` first, then `guard
  !Task.isCancelled, content == .overview else { return }`: a guest asks for nothing and nothing is requested before the
  pool confirmed the cached user. The four loads (`events.loadIfStale()`, `myGroups.loadIfStale()` behind
  `AppConfig.FeatureFlags.groups`, `tournaments.loadIfStale()` behind `AppConfig.FeatureFlags.tournaments` and,
  since 2026-12-11, `dependencies.myBookings.loadIfStale()` behind `AppConfig.FeatureFlags.coaches`, the bookings
  behind the next session's card; three until then) run as
  `async let` children; the position is asked for after them. The `.task(id: loadKey)` restarts on a new user id or a
  bump of `dependencies.eventChanges.version` / `dependencies.tournamentChanges.version` or, since 2026-12-11,
  `dependencies.coachChanges.version` (a booking made, answered or cancelled elsewhere). All three lists load
  although one segment shows (deliberate, 2026-11-14: a segment switch answers from memory at once). The
  bookings store keeps an answer that is fresh, so while it is, a return to Home, or a run started by a change
  to games, costs no bookings request `[lily/Features/Shell/Services/HomeLoads.swift:HomeLoads.loadBookingsIfStale]`.
- `[HomeView.swift:HomeView.body]`, `[HomeOverview.swift:HomeOverview.body]` (2026-12-11): the next session's
  card is judged by one clock, the minute of the screen's `TimelineView(.everyMinute)`, handed down as `moment`.
  The card is the earliest confirmed session that has not ended at that minute
  (`HomeNextSessionViewModel.booking(at:)`, over the bookings store), so a session that ended gives way to the
  one after it or to nothing, and at midnight "Tomorrow" becomes "Today", with nothing read and no timer of the
  app's. It stands on every segment, between the create button and the segment's content, and without a session
  no view is drawn at all, so Home's spacing is as it was. A guest never sees it (the overview is the signed-in
  content, and the view model answers `nil` without a caller), nor does a build without the Coaches tab
  (`navigation.shows(.coaches)` in the view model; the bookings are not loaded here with the flag off). The
  view model is made once per `HomeOverview` and kept in `@State`, so its one messenger drops a second tap on
  Message while a conversation is opening.
- `[HomeNextSession.swift:HomeNextSession]` (2026-12-11): the card's body leaves Home: `HomeNextSessionViewModel.open`
  lands on the Coaches tab's My sessions with the session's page the one page over it
  (`AppNavigation.showCoaches(.mySessions, pushing: SessionDestination(booking:role: .booker))`), so Back leads
  to the caller's other sessions. Message stays on Home: the conversation with the coach is pushed on Home's
  stack (`navigation.openInHome(ChatDestination(group:))`), and only while the caller still looks at what the
  card stands on, Home's tab selected, its stack at the root and no profile sheet up (`showsHomeRoot`); a
  conversation that answers after they moved on, or for a caller who left, opens nothing and stands in Chats.
  No Message is drawn where no conversation is offered (a build without chat, a coach whose account is gone)
  (`lily/Features/Coaches/ViewModels/HomeNextSessionViewModel.swift:HomeNextSessionViewModel.open`,
  `HomeNextSessionViewModel.message`).
- `[HomeOverview.swift:HomeOverview.body]` (2026-11-14): the picker offers only `HomeSegment.offered()`, so a feature
  flag that is off removes its segment (events always ship); every segment keeps the create button, the empty and
  failed states included.
- `[HomeOverview.swift:HomeOverview.segmentContent]`: the per-segment pane state is the shared `ListState` rule
  (`lily/Core/Changes/ListState.swift:ListState`) — every pane reads its owner's own `listState` resolver
  (`events.listState`, `tournaments.listState`, `groups.listState`; the store's fold is contracted in
  [`../../Groups/State/EGM.md`](../../Groups/State/EGM.md)); nothing here re-implements or re-derives the rule.
- `[HomeOverview.swift:HomeOverview.groupsList]`: `sizeClass == .regular` draws the tile grid, any other width the
  row list.
- `[ExploreTab.swift:ExploreTab.showsGroups]`: `AppConfig.FeatureFlags.groups && !shownGroups.isEmpty`;
  `showsTournaments` likewise with `shownTournaments` (2026-12-10; `discover.groups` and
  `tournaments.visibleTournaments` unnarrowed before), so the "Events" heading over the list stands only while
  a carousel is drawn.
- `[ExploreTab.swift:ExploreTab.shownGroups]`, `[ExploreTab.swift:ExploreTab.shownTournaments]` (2026-12-10):
  the filter is the screen's, not the games' alone. The sports and the radius of Explore's filter narrow the
  two carousels as they narrow the games, and nothing else of the filter does (how many are in, the time of
  day, the level, the days and open spots are a game's own): the rule is `EventFilter.matches(_:from:)` for a
  tournament and for a group ([Events Models](../../Events/Models/EGM.md)), judged from the events list's
  `userLocation`, and this view only hands the narrowed lists on. A group of any sport stays under every
  choice and one that named no place is never out of reach. The default radius therefore applies to the
  carousels too, and a carousel the filter empties is not drawn, its "See all" with it (`TileCarousel` renders
  nothing for no items; the owner's call, open: `docs/notes/events.md`, 2026-12-10). The narrowing is on the
  device: the two lists are loaded and refreshed as before, and their own screens behind "See all" are not
  narrowed by it. The same narrowed tournaments stand on Explore's map (`EventsMapView.stacks`,
  [Events Views](../../Events/Views/EGM.md)).
- `[ChatTab.swift:ChatTab.showsSplitView]`: `layoutMode.isRegular && HomeContent(for:
  dependencies.sessionController.state) == .overview`; a guest gets the full-width stack on every width.
- `[HomeView.swift:HomeView.body]`: the one `SportEvent` navigation destination on the Home stack is declared here.
- **2026-12-18, Home's task asks, it no longer reads.** `HomeView.body` ends in `.task(id: loadKey) { await
  dependencies.homeLoads.loadIfStale(for: loadKey) }`. The key is what it was (the user id and the three
  change versions), and a new key still restarts the task; but the task that is cancelled takes no read
  down, because the reads run in `HomeLoads`' own task, and the new one waits for them and then reads what
  is stale. The view keeps no load code of its own
  [`lily/Features/Shell/Views/HomeView.swift:HomeView.body`, `lily/Features/Shell/Services/HomeLoads.swift:HomeLoads.loadIfStale(for:)`].
- **2026-12-19, the shell's one cover.** The Premium offer has one presentation in the shell, here, on
  `AppNavigation.premiumOffer`; Home's card, another member's chip and Profile's card ask for it through the
  navigation and none presents it. The cover stands over the root's popup, so it mounts
  `.errorPopup(dependencies.errorCenter)` itself (the topmost mount draws): a failed purchase draws over the
  offer.
  Both ways out go through the model: Close and Done call `closePremiumOffer()`; "See my profile" calls
  `closePremiumOffer(showingProfile: true)`, and the profile sheet is raised by the cover's `onDismiss`, once
  the cover has gone, never under it. That `onDismiss` is the composition root's `premiumOfferDidDismiss()`:
  the navigation's, which raises the profile where it was asked for, then the welcome's `dropIfMember()`, so a
  caller who subscribed under the cover is owed no welcome offer at the next launch. A third way down is the
  navigation's own: `lowerShellSheets()` clears `premiumOffer`, so a page shown under the cover takes it down
  and the same `onDismiss` runs. The view model is made by the cover's content for the offer in the binding, so
  each showing starts at its first page (the story's until 2026-12-20; since then what Premium adds, or the
  plans at once, by the offer: `PremiumOffer.explainsPremium`). The view decides nothing about who is offered: the welcome
  offer of a new account is the root's, drawn over the shell, not this cover
  [`lily/Features/Shell/Views/MainTabView.swift:MainTabView.body`,
  `lily/App/AppDependencies+Premium.swift:AppDependencies.premiumOfferDidDismiss()`,
  `lily/Core/Navigation/AppNavigation+Premium.swift:AppNavigation.closePremiumOffer(showingProfile:)`].
- **2026-12-19, Home's Premium card.** Drawn only while `PremiumMoments.card` is not `nil`, which the model
  decides (a signed-in caller who is no member, an ended subscription before a milestone); the view adds no
  rule. Opening the offer closes the card first (`moments.close(card)`), so the card has said its piece and
  does not stand again behind the cover, then starts `Task { await navigation.offerPremium(.milestone) }` or
  `.lapsed` by the card's kind (the navigation's one way up; with no profile sheet over Home the cover is raised
  at once; since 2026-12-20 a milestone's offer opens on what Premium adds and an ended subscription's on the
  plans); the card's second button only closes it. Nothing is drawn for a guest, whose Home is the
  sign-in prompt and whose record the model does not hold
  [`lily/Features/Shell/Views/HomeOverview.swift:HomeOverview.openPremium`,
  `lily/Features/Premium/State/PremiumMoments.swift:PremiumMoments.card`].
- 2026-12-26. The stack carries `pushesByValue(onto:)` with its bound path, so a chat a pushed page opens in
  place goes onto that path [`lily/Features/Shell/Views/HomeTab.swift:HomeTab`].
- **2026-12-26.** `[lily/Features/Shell/Views/HomeOverview.swift:HomeOverview]` hands the events list `onReachEnd`:
  while `events.hasMore`, the last card showing starts `events.loadMore()`.

## Side Effects

- Loads (since 2026-12-18 through `dependencies.homeLoads`, which makes the same calls in a task of its own;
  [Services](../Services/EGM.md)): `[HomeView.swift:HomeView.loadIfStale]` calls `sessionController.restore()`, `events.loadIfStale()`,
  `myGroups.loadIfStale()`, `tournaments.loadIfStale()` and, since 2026-12-11, `myBookings.loadIfStale()` (flag;
  `GET /api/me/bookings` for the caller as the person who booked, when the store's answer is stale), then
  `events.loadUserLocation()` and (flag)
  `tournaments.loadUserLocation()` (location permission and fix). `[ExploreTab.swift:ExploreTab.body]` runs
  `.task(id: dependencies.groupChanges.version)` → `discover.loadIfStaleNearTheUser()` and `.task(id:
  dependencies.tournamentChanges.version)` → `tournaments.loadIfStaleNearTheUser()`; `refreshCarousels` calls
  `discover.search()` and `tournaments.load()`.
- `[HomeOverview.swift:HomeOverview.refreshVisible]`: pull-to-refresh reloads the visible segment alone —
  `events.load()`, `tournaments.load()` or `groups.reload()` (2026-11-14; all three until then). It does not
  reload the bookings behind the next session's card (2026-12-11): those follow the store's freshness and the
  coach-changes counter.
- Navigation writes: `[HomeOverview.swift:HomeOverview.groupsList]` `dependencies.navigation.open(group:)` (the
  whole-screen empty state and its Explore jump were removed 2026-11-14 with the segmented redesign);
  `[MainTabView.swift:MainTabView.body]` binds `selectedTab` and `isProfilePresented` (presenting `ProfileView` as the
  profile sheet, which mounts its own `.errorPopup`), calls `navigation.profileDidDismiss()` from that sheet's
  `onDismiss` (2026-12-04: it lets go whoever waits in `AppNavigation.closeProfile()`, a sign-out from Settings,
  and changes nothing after any other dismissal), sets `usesSplitChats`; `[ProfileCornerButton.swift:ProfileCornerButton]` sets `isProfilePresented = true`;
  `[HomeTab.swift:HomeTab]` and `[ChatTab.swift:ChatTab]` bind `homePath` and `chatPath`.
- The next session's card (2026-12-11): `[HomeNextSession.swift:HomeNextSession]` writes nothing itself. Its
  body calls `HomeNextSessionViewModel.open`, which selects the Coaches tab, shows My sessions from its root and
  pushes the session's page (`AppNavigation.showCoaches(_:pushing:)`, lowering the shell's sheets) and logs
  "Session … opened from Home" under `.coaches`; its Message calls `HomeNextSessionViewModel.message`, which
  starts or reopens the direct conversation through the session messenger (`UserRepository.startConversation`
  under `ConversationStarter`, a failure reported to the shared popup there) and then `navigation.openInHome(_:)`;
  its Directions hands the place to Maps (`NextSessionCard`). All three are the Coaches feature's code
  (`lily/Features/Coaches/ViewModels/HomeNextSessionViewModel.swift`,
  `lily/Features/Coaches/Views/NextSessionCard.swift`).
- The review prompt (2026-12-07): `[MainTabView.swift:MainTabView.body]` binds `ReviewPrompt.presented`
  (presenting `CoachReviewSheet`, which mounts the popup itself through `lilyFormSheet(errorCenter:lockedWhile:)`
  with the `ErrorCenter` it is given), builds a
  `CoachReviewViewModel` through `dependencies.makeCoachReviewViewModel(for:)` for the sheet's content, and calls
  `ReviewPrompt.offerWhenFree(shellIsUp:)` from the task. What that call does is the model's: it may sleep
  between looks, write the caller's asked-about list through its `ListSnapshotStore` and log under `.coaches`
  (`lily/Features/Coaches/State/ReviewPrompt.swift`). The view reads `navigation.keepsTabBarWhole` and
  `navigation.isLeavingShell` and writes neither.
- `[MainTabView.swift:MainTabView.tabLabel(for:symbol:)]`: builds `UIImage(systemName:withConfiguration:)` glyphs (UIKit); `chatTabLabel(count:selected:)` asks the `@State` `TabBadgeRenderer` for the badged composite, rendered once per count and colour and cached (2026-11-12).
- `[TabBarBareCircle.swift:TabBarBareCircle.GuardView]`: installs KVO on the bar's and the adopted circle
  pane's layer sublayers and on the circle mirror's `image`, and writes that one image view's `image` (the plain
  template glyph) when it holds our composite — synchronously inside the image callout; bounded find retries, no
  polling once found; logs one `.ui` warning when a search spends its budget with no bar; no network, disk or
  `UserDefaults` access.
- Premium (2026-12-19): `[MainTabView.swift:MainTabView.body]` binds `AppNavigation.premiumOffer` (presenting
  `PaywallScreen` with its own `.errorPopup`), builds a `PaywallViewModel` through
  `dependencies.makePaywallViewModel(for:)` for the cover's content, and calls
  `navigation.closePremiumOffer(showingProfile:)` and, from the cover's `onDismiss`,
  `dependencies.premiumOfferDidDismiss()`, which may raise the profile sheet (the navigation's) and may clear
  the welcome's pending snapshot with one log line (`PremiumWelcome.dropIfMember()`). What the offer does (the store's
  products, its purchase sheet, the claim, its log lines) is the Premium feature's.
  `[HomeOverview.swift:HomeOverview.body]` reads `dependencies.premium.moments.card` and calls
  `PremiumMoments.close(_:)` (a snapshot write and one log line, the model's) and, in a `Task` of its own,
  `navigation.offerPremium(_:)` (the cover raised). Neither view logs.
- `[GuestSignInPrompt.swift:GuestSignInPrompt]`: presents `SignInSheet`, which mounts its own `.errorPopup`.
- `[HomeView.swift:HomeView.body]`: `tournaments.replace` and `events.replace` are handed to the destinations as change
  callbacks that mutate the Home lists.
- `[HomeView.swift:HomeView.presentCreate]` (2026-11-14): builds the wizard model — `onCreatedEvent` runs
  `events.add` then `navigation.open(event:)`, `onCreatedGroup` `navigation.open(group:)`, `onCreatedTournament`
  `tournaments.add` (inserted, not refetched: the by-user index is eventually consistent and could answer without
  the new tournament; `add` still invalidates the sibling lists) then `navigation.open(tournament:)` — and
  `[HomeView.swift:HomeView.wizardDismissed]` books `noteClosed()` on a real dismissal alone, never on a re-host.
- No logging is made directly by these views, and no disk or `UserDefaults` access. The system's minute tick
  (`TimelineView(.everyMinute)` around the overview, 2026-12-11) redraws the overview once a minute while Home
  is on screen; it starts no task and no request.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the segment model these views draw is pinned in
  `lilyTests/Shell/HomeSegmentTests.swift`, the
  the circle guard's pane rule in `lilyTests/Shell/TabBarBareCircleTests.swift` and its identity rule in
  `lilyTests/Shell/TabBadgeRendererTests.swift`, the pane rule in `lilyTests/Changes/ListStateTests.swift`; the screens
  themselves are exercised by the UI tests, `./scripts/ci.sh ui` and `./scripts/ci.sh ui-ipad`).
- The narrowed carousels and the panes' arrival (2026-12-10). Unit: the rule the Explore tab hands its lists
  through is pinned in `lilyTests/Events/EventFilterExploreTests.swift` (a chosen sport hides tournaments and
  groups of another and keeps a group of any sport; the radius hides what lies beyond it once the position is
  known; a group that named no place is never out of reach; a game's own criteria hide nothing beside the
  games) and, through the view model, `lilyTests/Events/EventListNarrowingTests.swift`
  (`theChosenSportNarrowsTournamentsAndGroups`, `theRadiusNarrowsThemOnceThePositionIsKnown`). `ExploreTab`
  itself has no unit test. UI, on the mock world (`./scripts/ci.sh ui`):
  `LilySmokeTests.testTheFilterNarrowsGroupsAndTournamentsToo` (`lilyUITests/LilySmokeTests+Filter.swift`): at
  the defaults a running group stands in the carousel; with football chosen the football group and the
  football tournament stay in the carousels, the running group is gone, and on the map the badminton
  tournament's pin leaves while the football cup's stays. That a carousel the filter empties is not drawn,
  that a single group left takes one carousel row, and Home's `arrivalFade(on:)` are asserted by no test; the
  pane state the fade is keyed by is `lilyTests/Changes/ListStateTests.swift`'s.
- The next session's card (2026-12-11). Unit: the model the card reads is pinned in
  `lilyTests/Coaches/HomeNextSessionViewModelTests.swift`: `theCardShowsTheEarliestConfirmedSessionThatHasNotEnded`
  (no booking, no card; a session under way is still the next one, and one that ended gives way from the
  instant of its end with nothing read), `aGuestAndABuildWithoutCoachesSeeNoCard`,
  `theCardOpensTheSessionsPageOverMySessions` (whatever the Coaches stack held before),
  `messageOpensTheConversationWithTheCoachOnHomesStack` (a second tap while one is opening is dropped),
  `aConversationThatAnswersAfterTheCallerMovedOnOpensNothing` and
  `aFailedStartADeletedCoachAndACallerWhoLeftOpenNothing`; which session is next in
  `lilyTests/Coaches/SessionsAgendaTests.swift` (`theNextSessionIsTheEarliestConfirmedOneThatHasNotEnded`).
  `HomeNextSession`, the timeline around the overview, the fourth load and the load key's `coachesVersion` have no
  unit test: they are view code. UI, on the mock world (`./scripts/ci.sh ui`, shard 4 with `LilySmokeTests`):
  `LilySmokeTests.testHomeShowsTheNextSessionAndItsBodyOpensTheSessionsPage`
  (`lilyUITests/LilySmokeTests+NextSession.swift`): after sign-in Home shows the card (`next-session`), its
  opening part (`next-session-open`) names the mock world's confirmed session with Aylin Demir, the card stands
  under the create button (by their frames) and is still there with the Tournaments segment picked; a tap on
  it opens the page titled "Session" with its status and the coach's name, and Back leads to the Coaches
  root with My sessions selected. The card's Message, its going at the session's end and its fade are asserted
  by no UI test.
- The review sheet and the whole bar (2026-12-07). Unit: the model this view binds and asks is pinned in
  `lilyTests/Coaches/ReviewPromptTests.swift` (`theFirstFinishedSessionIsAskedAboutOnceTheShellIsUp`: nothing with
  `shellIsUp` false; `itWaitsForAnotherPresentationToGo`, `aCancelledWaitRaisesNothing`,
  `rateAndWriteAReviewOpenTheSheetForTheirSession`) and `lilyTests/Coaches/ReviewPromptSessionTests.swift` (a
  second account in the same launch, a session that ended since the prompt, the waiting sessions not asked about
  in a row, a session opened by hand not asked about again), the sheet going down with the profile sheet in `lilyTests/Navigation/AppNavigationCoachesTests.swift`
  (`everyRouteThatLowersTheProfileSheetLowersTheReview`, `aReviewThatIsUpGoesDownForAScreenShownUnderIt`), the
  flag the bar follows in
  `lilyTests/Navigation/AppNavigationTests.swift` (`aLandingKeepsTheTabBarWholeUntilTheRootIsScrolled`), and the
  factory the sheet's content calls in `lilyTests/App/AppDependenciesCoachNoticeTests.swift`
  (`aReviewPostedThroughTheSheetShowsOnTheCoachsPage`). `ReviewOccasion`, the task and the two modifiers have no
  unit test: they are view code. UI, on the mock world (`./scripts/ci.sh ui`, or the shard `UI_SHARDS` of
  `scripts/ci.sh` lists the class in):
  `LilyCoachReviewTests.testThePromptAsksOnceAndAPostedReviewShowsOnTheCoachsPage` (under `-mock-review-prompt` the
  shell raises the sheet after sign-in, "Not now" closes it, the session is not asked about again and "Rate" opens
  the same sheet) and `testWriteAReviewOpensTheSheetAndAReviewCanBeReported` ("Write a review" opens it);
  `LilyCoachBookingTests.testARequestedSessionWaitsForApprovalAndCanBeWithdrawn` asserts that a request sent
  lands on My sessions "over the whole tab bar" (the Home tab's button hittable).
- **2026-12-18.** `lilyTests/Shell/HomeLoadsTests.swift` pins the reads; that `HomeView` hands its key to
  `homeLoads` is read in the source and walked by every UI test that opens Home.
  The merge gate of 2026-12-18.
- **2026-12-19, Premium.** Unit: the card Home draws is pinned in `lilyTests/Premium/PremiumMomentsTests.swift`
  and the offer's model in `PaywallViewModelTests.swift`; the cover, `openPremium(from:)` and the card's place
  in the overview have no unit test: they are view code. UI, on the mock world (`./scripts/ci.sh ui`, the shard
  of `LilyCoachSetupTests`), `lilyUITests/LilyPremiumTests.swift`:
  `testTheTenthJoinedGameIsThankedOnHomeOnce` (`-mock-premium milestone`: after a join Home shows
  `home-premium-card` with "10 games with iskra", and Not now closes it),
  `testAnEndedTrialIsSaidOnHomeAndLeadsBackToTheOffer` (`-mock-premium lapsed`: "Your trial has ended", its
  first button raises the offer, and after Close the card is gone from Home) and
  `testProfilesCardLeadsThroughTheOfferToAPurchaseAndTheMark` (the cover from the profile, and "See my profile"
  raising the profile sheet after it). Asserted by no test: the card's place under the next session's card,
  its fade, and the popup over the cover.
- **2026-12-22, the corner's photo.** View code with no unit test. `lilyUITests/LilyProfileTests+Photo.swift` sets
  and removes the caller's photo through the sheet the corner opens; no test asserts the photo on the corner
  itself or where the circle stands, which is checked as rendered, by screenshot on a simulator per `AGENTS.md`.
