> The contract of `lily/Features/Tournaments/Views` as it stood on 2026-12-26: an append-only history kept for its reasons and dates; superseded entries are NOT marked reliably.
> The present contract is `docs/egm/lily/Features/Tournaments/Views/EGM.md`.

# Tournaments: Views

Source: `lily/Features/Tournaments/Views/`

## Overview

The SwiftUI surfaces of the Tournaments feature, all `import SwiftUI` structs. Lists: the Explore carousel
(`TournamentCarousel`, `TournamentTile`), Discover (`DiscoverTournamentsView`), a group's segment
(`GroupTournamentsSegment`) and the shared card (`TournamentCard`, `TournamentCardList`, `TournamentStatusChip`), all
reading a `TournamentListViewModel`. On the Explore map (2026-12-04) a tournament's page of the pull-up panel is
`TournamentMapPanelPage`, around a `TournamentDetailViewModel` of its own. The detail (redesigned 2026-11-27):
`TournamentDetailView` keeps the wiring while
`TournamentDetailView+Content.swift` draws the blocks — the centered `DetailHeader` with `TournamentOutcomeLine`,
`TournamentFacts`, the People card, the caller's own `TournamentTeamCard` (2026-11-29; `TournamentTeamPlaceholder`
in its place while a previewed detail of an entered team tournament loads), the About card, a results |
matches picker over `TournamentResultsSegment`
(bracket, standings or matches) and the pinned `DetailActionBar` (chat and invite icons beside the
join/create-team/leave control; since 2026-11-30 the chat is the primary where there is nothing to enter or leave,
and since 2026-12-01 the state line reads in the header's status chip, the bar's notice the day before) — hosting
the edit, team-name, add-player, match, invite and report sheets and the
confirmations (centered `.alert`s since 2026-11-29; `.confirmationDialog` bottom sheets before), around a
`TournamentDetailViewModel`; who entered is the pushed `TournamentPeopleView` (an "Organised by"
row over `TournamentEntriesSegment`, 2026-11-28), and `TournamentMenu` keeps the organiser's Start and Edit, Report
and, last, the organiser's Cancel (that order since 2026-11-29)
(`TournamentHeader`, `TournamentActionRow` and `TournamentParticipationControl` deleted that day). Writes: `MatchSheet`
with its pushed `MatchScheduleView`, `TeamNameSheet`, and `AddPlayerSheet` (2026-11-29). The draft form `TournamentDraftForm<Model:
TournamentDraftEditing>` (+Schedule) recomposes its standalone section contents (`TournamentScheduleFields` and
`TournamentEntriesFields`, extracted 2026-11-10 for the creation wizard's pages; the create-only
`TournamentBasicsControls` and `TournamentWhoMayJoinControls` deleted 2026-11-11 — the wizard's cards own type,
format and who-may-join, and the edit shows the hosting group read-only through the shared `HostingGroupRow`) and
sits in `TournamentDraftSheet`, wrapped by `EditTournamentSheet` (creating walks the
wizard since slice 3, 2026-11-11; the create wrapper is gone). View models are in [`../ViewModels/EGM.md`](../ViewModels/EGM.md); layout math and
validation come from the models ([`../Models/EGM.md`](../Models/EGM.md): `BracketLayout`, `MatchScoreDraft`,
`MatchScheduleDraft`, `TeamNameIssue`). No file here branches on `LayoutMode` or `AppConfig.FeatureFlags`; wide
screens are handled with `readableColumn()`, `inReadableColumn()` and the bracket inset.

## Interface

- `[lily/Features/Tournaments/Views/TournamentCarousel.swift:TournamentCarousel]`: `TileCarousel` of
  `viewModel.visibleTournaments`, title `AppBranding.Tournaments.title`, "See all" to
  `DiscoverTournamentsDestination()`, identifiers `tournamentCarousel`, `tournamentsSeeAll`, `tournamentRow(id)`;
  `TournamentTile(tournament:fillsWidth:)` draws a `glassTile` with the type avatar (an `AvatarCircle` with the
  `.sport` tint, the maroon-to-accent fill and white glyph, since 2026-11-06; amber glass before), name and entries
  caption [`lily/Features/Tournaments/Views/TournamentCarousel.swift:TournamentTile`].
- `[lily/Features/Tournaments/Views/DiscoverTournamentsView.swift:DiscoverTournamentsView]`: `init(dependencies:
  AppDependencies)`, owns a `@State` `TournamentListViewModel` for `scope: .upcoming`, started in `init` from what
  Explore's carousel shows (`viewModel.start(from: dependencies.lists.exploreTournaments)`, 2026-11-30), so the push
  lands on content; `ContentScreen` with a
  `TypeFilterButton` (`tournamentsTypeFilter`) in the toolbar, an invisible `LoadingSpace` while `isInitialLoad`
  (a `ProgressView` until 2026-12-10), else a
  refreshable `TournamentCardList` (the cards nearest first around a position, like the backend's ranked answer, and
  by start without one) or an `EmptyStateView` (`EmptyStateView.loadFailed` after a failed load, as in
  `GroupTournamentsSegment` and `TournamentDetailView`).
- `[lily/Features/Tournaments/Views/GroupTournamentsSegment.swift:GroupTournamentsSegment]`: `ListSegment(state:
  viewModel.listState)` around a single-column, unpadded `TournamentCardList`.
- `[lily/Features/Tournaments/Views/TournamentCard.swift:TournamentCard]`: `GlassCard` with `CardHeader` chips
  (`EventTypeChip`, `TournamentStatusChip`, `GroupBadge` when hosted), name, `PlaceLine`, `EntriesBar`;
  `TournamentCardList(tournaments:distance:horizontalPadding:singleColumn:)` is an `AdaptiveCardGrid` of
  `NavigationLink(value: tournament.destination)` stamped `tournamentRow(id)`.
- `[lily/Features/Tournaments/Views/TournamentMapPanelPage.swift:TournamentMapPanelPage]` (2026-12-04):
  `init(tournament: Tournament, listing: TournamentListViewModel, isExpanded: Binding<Bool>, chrome:
  MapPanelChrome)` — one tournament in the Explore map's panel (`EventMapPanel`,
  [Events Views](../../Events/Views/EGM.md)), a `PullUpPanel`
  ([Components](../../../Core/UI/Components/EGM.md)) whose summary, details and actions it fills. It owns a
  `TournamentDetailViewModel` in `@State`, made in `init` through
  `chrome.host.dependencies.makeTournamentDetailViewModel(for: tournament.destination, onChange:
  listing.replace)`; its `distance` is `listing.distanceText(for: tournament)`, read in `init`.
- `[lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView]`: `init(viewModel:
  TournamentDetailViewModel, dependencies: AppDependencies)`; `@State section: TournamentDetailSection = .results`,
  `presentedSheet: Sheet?` (`edit`, `teamName`, `invite`, `report`, `match(id:)`, `addPlayer(entryID:)` —
  the last 2026-11-29), `confirmation:
  TournamentConfirmation?`, `contentWidth`; renders `content(shown, isPreview:)` (`+Content.swift`, 2026-11-27) for
  `viewModel.shownDetail` or
  `TournamentEmptyState(phase: viewModel.phase, onRetry: retryLoad)` (same file, shared with
  `TournamentPeopleView`, 2026-12-10; the view's private `emptyState` by `viewModel.state` before: an invisible
  `LoadingSpace` while `.waiting`, a `ProgressView` until 2026-12-10, the "no longer available" `EmptyStateView`
  for `.gone` and the failed state with Try again for `.failed`; it takes the phase as a value, so the state a
  fade is taking away stays what it was; the switch itself is Core's `LoadPhaseRoom(phase:gone:failed:)`,
  [Components](../../../Core/UI/Components/EGM.md), which `LoaderScreen` uses too: `TournamentEmptyState` hands
  it the phase and the tournament's two `EmptyStateView`s and decides nothing else
  [`lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentEmptyState.body`]), the two under one `arrivalFade(on: viewModel.phase)` inside the
  `ContentScreen` (2026-12-10); `retryLoad()` runs `viewModel.load()` for the empty state and the preview's room;
  mounts the pinned bar with `pinnedBottomBar { actionBar }`
  (`lily/Core/UI/Layout/PinnedBottomBar.swift:View.pinnedBottomBar`, 2026-12-05; `safeAreaInset(edge: .bottom)`
  before) and registers
  `navigationDestination(for: TournamentPeopleDestination.self)`; toolbar `TournamentMenu` only while
  `permissions.showsMenu`; the shared
  `chatDestination(item: $viewModel.openedRoom, dependencies:)` (`lily/Features/Chat/Views/ChatDestinations.swift`,
  extracted in the round's review pass from the three identical pushes) pushes `ChatView` in place under the
  presenter's `\.tabBarHideToken`, released when the item binding clears (2026-11-19), so Back returns to the
  detail (the profile precedent, 2026-11-15). Wears `.hidesTabBarOnCompact()` after its inline title (2026-11-24,
  the detail-subpage rule): on a compact width the floating tab bar fades away with the push and back in with the
  pop — the stack root's `animatesTabBar` owns the animation, by the bar's opacity since 2026-12-04 — and nothing
  changes on a regular width. The tab bar holds its room in the bottom safe area until the hide lands, a moment
  into the push, so on a compact width of a tab's stack `pinnedBottomBar` stands the detail on the window's own
  bottom inset from the first frame and the pinned bar is in its place as the detail slides in (2026-12-05; it
  stood that room higher and dropped until then); on a regular width and in the profile sheet the safe area is
  left as it is (the `lily/Core/UI/Layout` contract; filmed, `docs/notes/shell-and-navigation.md`, 2026-12-05).
- `[lily/Features/Tournaments/Views/TournamentDetailView+Content.swift:TournamentDetailView.content]` (2026-11-27,
  replacing `TournamentHeader`): the detail's blocks as an extension — `header` (`DetailHeader` with the sport's
  mark, the name, format · status as the caption and, since 2026-12-01, the private `callerStatus(in:)` as its `status`
  chip, over `TournamentOutcomeLine`), the Details section
  (`TournamentFacts`), `peopleSection` (the People card: one `PeopleSummaryRow` since 2026-11-28 — title
  `AppBranding.People.organisedBy(name:)` over the organiser's name through
  `Tombstone.displayName(tournament.organizerName, deleted: tournament.deleted)` (2026-11-07) with the tombstone as
  `titleMark` for a deleted account, caption `AppBranding.Tournaments.entries(_:of:teamSize:)` of the loaded
  roster's `registeredEntries.count` (the preview's own `entryCount` until the fetch answers), the stack the
  registered entries' names — identifier `peopleRow`, opening `TournamentPeopleDestination` only while
  `permissions.showsEntries && !isPreview`; the organiser's profile link lives in the pushed list now), the
  `TournamentTeamCard` for `viewModel.myTeam` between the People and About cards (2026-11-29) or, while a preview
  of a team tournament the caller entered is still loading, `TournamentTeamPlaceholder` there, `aboutSection` (the
  description card, only when one exists), `sectionPicker` (`tournamentSection`), `segment`, `loadingSlot`
  (`tournamentLoading` on an `.accessibilityElement(children: .contain)` container, so Try again keeps its own
  element; in the shared `TournamentSegmentSlot`, holding `TournamentPreviewRoom(loadFailed:
  viewModel.previewLoadFailed, onRetry: retryLoad)`: an invisible `LoadingSpace` while the fetch is out, a
  `ProgressView` until 2026-12-10, and Try again fading into its room through
  `arrivalFade(on: loadFailed)` once the fetch failed), `bracketInset` and `actionBar`; the
  scroll content wears
  `.detailMorph(on: detail)`, so a landed write slides the cards' reshuffle instead of snapping it (2026-11-29),
  and the loaded `segment` wears `.segmentFade(on: section)`, so the picker's panes cross-fade in place
  (2026-11-30; `lily/Core/UI/Layout/SegmentFade.swift`).
- `[lily/Features/Tournaments/Views/TournamentFacts.swift:TournamentFacts]` (its own file since 2026-11-27): start,
  registration close (only while `status == .registration`), place, the shared `HostedInLine` when hosted in a
  group, team size, `EntriesBar`. Same file: `TournamentOutcomeLine(tournament:, winnerName: String?)` — the winner
  line (`tournamentWinner`: a `Label` whose text is in the primary ink and whose trophy
  `DesignTokens.Symbols.winner` is in `Color.lilyAccent`) only for a completed tournament with a known `winnerName`,
  the `.secondary` cancelled notice for a cancelled one, nothing while it runs.
- `[lily/Features/Tournaments/Views/TournamentTeamCard.swift:TournamentTeamCard]` (2026-11-29): `(entry, viewModel,
  teamSize, onInvite: () -> Void, onAddPlayer: () -> Void, onConfirm: (TournamentConfirmation) -> Void)` — the
  "Your team" `DetailSection` (`Copy.yourTeam`) the detail draws for `viewModel.myTeam`: a `GlassCard` with the
  team's name and seed chip, the "N of M players" caption, the roster (one private `row(for:)` per member, the
  person and the management menu side by side: the person is the shared `TeamMemberRow(member:isSelf:isCaptain:)`
  [`lily/Features/Tournaments/Views/TeamMemberRow.swift:TeamMemberRow`] (2026-12-01; the card's private rows
  before), where a real member is a `PersonRow` with their
  profile and the captain chip on the captain; a hand-added member (`isManual`) draws the same shape —
  `participantRow(userId)` — with no link), a management `Menu` beside every non-self member while
  `viewModel.mayRemovePlayers(from: entry)` (`tournamentMemberMenu(userID)`: the destructive Remove from team,
  `tournamentRemovePlayer`, alone since 2026-11-30, running `onConfirm`),
  and under the roster the team's actions on centred rows (`FlowLayout(centersRows: true)`, 2026-11-30; a leading
  `HStack` before), each a fitted glass capsule with a `.subheadline` label, while the caller manages (`mayManage`)
  and the team has a seat left: "Invite players" (`tournamentTeamInvite(id)`, under
  `viewModel.mayInvitePlayers(to:)`) and "Add player" (`tournamentAddPlayer`). The card hands no captaincy over
  (the hand-over was removed 2026-12-01: the team's creator is its captain). It was an item of the member menu
  before 2026-11-30; from then a third action under the roster, the "Change captain" `Menu` (`Copy.changeCaptain`,
  `tournamentChangeCaptain`) listing `viewModel.captainCandidates(in:)` by name; and, earlier on 2026-12-01, a
  "Make captain" button beside the row of every teammate `viewModel.mayMakeCaptain(member, in: entry)` allowed
  (the private `makeCaptainButton(for:)` — `Copy.makeCaptainAction`, `tournamentMakeCaptain(userId)`, running
  `onConfirm(.makeCaptain(...))` — in a private `roster`, a `ViewThatFits(in: .horizontal)` over two forms of the
  rows); all of these are gone. The card is an
  `.accessibilityElement(children: .contain)` container under `tournamentTeamCard`. Same file (2026-11-29):
  `TournamentTeamPlaceholder()`, no parameters — the same "Your team" `DetailSection` over a `GlassCard` holding an
  invisible `LoadingSpace` (a `ProgressView` until 2026-12-10) in a
  `.frame(maxWidth: .infinity, minHeight: DesignTokens.Layout.teamCardPlaceholderHeight)` (112,
  a short roster's height), standing where the card will draw so the page below starts close to where it will stand
  [`lily/Features/Tournaments/Views/TournamentTeamCard.swift:TournamentTeamPlaceholder`].
- `[lily/Features/Tournaments/Views/AddPlayerSheet.swift:AddPlayerSheet]` (2026-11-29): `(viewModel, entry,
  errorCenter)` — the "Add player" form sheet behind the card's button: one name `TextField`
  (`tournamentPlayerName`), a footer of `Copy.playerNameMessage(for:)` for the first `TeamNameIssue` in the typed
  name, else `Copy.addPlayerNote`, a `lilyToolbarTextButton()` Cancel and a `DraftSubmitButton`
  (`tournamentPlayerSubmit`) running `viewModel.addPlayer(named:to:onAdded:)` with `dismiss` as `onAdded`;
  `.presentationDetents([.medium])`, `lilyFormSheet(errorCenter:lockedWhile: viewModel.isBusy)`, the field focused
  on appear.
- `[lily/Features/Tournaments/Views/TournamentEntriesSegment.swift:TournamentEntriesSegment]`: `(viewModel, detail,
  onRemove: (TournamentEntry) -> Void)` (drawn by the pushed `TournamentPeopleView` since
  2026-11-27; its one-day `onInvite` left 2026-11-29 with the own-team "Invite players" button — the caller's team
  is managed on the detail's `TournamentTeamCard` now) lists
  `detail.registeredEntries` as `EntryRow(entry:viewModel:teamSize:)`
  (each member's `PersonRow` takes the per-member `deleted` flag, so a deleted player shows the tombstone and opens
  no profile, 2026-11-07; a team's members are `TeamMemberRow`s since 2026-12-01, so a hand-added player's row
  leads nowhere here too: it pushed a profile that does not exist before, the merge review's find, pinned by
  `LilyTournamentTests.testHandAddedPlayerOpensNoProfileFromTheTeamsList`):
  a `PersonRow` for singles, a `GlassCard` team with seed chip, members, captain chip and a Join team `AsyncButton`
  (`tournamentJoinTeam(id)`; a spinnerless `BusyButton` 2026-11-28, the shared spinner-free type since 2026-11-29);
  identifiers `entryRow(id)`,
  `participantRow(userId)`.
  `TournamentSegmentSlot(alignment:content:)` (same file) fixes one vertical footprint — hidden copies of the
  empty entries line and the failed preview's Try again button (the tallest) under the content (a hidden copy of
  the preview's `LoadingSpace` too until 2026-12-10: at 20 pt it never set the floor),
  `Spacing.xl` vertical padding — shared by the empty entries line and the detail's `loadingSlot`, so the content
  around it keeps its place when the fetch answers or the preview's load fails (2026-11-15).
  `TournamentPreviewRoom(loadFailed: Bool, onRetry: () -> Void)` (same file, 2026-12-10) is what stands under the
  opener's copy where the fetch will bring the rest, for the detail's slot and the entries list alike: a
  `LoadingSpace`, or a fitted glass Try again fading into its room under its own `arrivalFade(on: loadFailed)`
  [`lily/Features/Tournaments/Views/TournamentEntriesSegment.swift:TournamentPreviewRoom`].
- `[lily/Features/Tournaments/Views/TournamentPeopleView.swift:TournamentPeopleView]` (2026-11-27): `(viewModel:
  TournamentDetailViewModel)` (its one-day `dependencies`, `isInviting` and invite sheet left later on 2026-11-29
  with the entries list's own-team button — inviting lives on the detail's team card)
  plus the navigation value `TournamentPeopleDestination { destination: TournamentDestination }` — the full
  entries list the People card's row pushes: an "Organised by" `DetailSection` (`AppBranding.People.organisedByRow`)
  of the organiser's `PersonRow` — identifier `participantRow(organizerUserId)`, `isSelf` by `viewModel.isSelf`,
  the tournament's `deleted` flag, so it opens the organiser's profile and never the caller's own row (2026-11-28,
  where the card's separate organiser link went) — over `TournamentEntriesSegment`, in a
  `ContentScreen { ScrollView }` under the detail's margins. Since 2026-12-10 the two arrive apart: the organiser's
  section draws from `viewModel.tournament` (the opener's copy names the organiser, so a previewed list shows it
  at once), and the entries draw from `viewModel.detail` under their own
  `arrivalFade(on: viewModel.detail != nil)`, `TournamentPreviewRoom` keeping their room until then, so they
  land under an organiser's row that does not move, and a load that failed over the opener's copy
  (`previewLoadFailed`) offers Try again in that room (both read `viewModel.shownDetail` behind one
  `ProgressView` before). The screen stands on `viewModel.phase` as the detail does: the list while there is a
  tournament to draw, else `TournamentEmptyState` ("no longer available" for a tournament that is gone), the two
  under `arrivalFade(on: viewModel.phase)`. No opener starts it with nothing to draw: the detail's row pushes it
  only once the detail is loaded, and a view model built from the pushed value starts from the copy the value
  carries (`Tournament.destination`) or the cache, so `.waiting` and `.failed` are the type's cases, not a path
  from the screen. Titled teams or players by
  `isTeam`, wearing
  `.hidesTabBarOnCompact()`; it owns the organiser's remove-entry confirmation — a centered `.alert(item:)` with an
  explicit Cancel since 2026-11-29 (a `.confirmationDialog(item:)` before; its `run` handles
  `.removeEntry` alone — cancel, leave and start stay with the detail) and reads the detail's own view model, so an
  entry made there is already in the list.
- `[lily/Features/Tournaments/Views/TournamentResultsSegment.swift:TournamentResultsSegment]`: `(showsMatches,
  detail, onSelect, bracketInset: CGFloat)` (no default) chooses `MatchList`, `BracketView` or `StandingsTable`, or an `EmptyStateView`
  (`AppBranding.Tournaments.notStarted`) with no matches.
- `[lily/Features/Tournaments/Views/BracketView.swift:BracketView]`: `(detail, onSelect, contentInset)`, a horizontal
  scroll of `BracketLayout.columns(of:)` with `RoundTitle` and fixed-height `MatchButton`s (`tournamentBracket`).
  `[lily/Features/Tournaments/Views/MatchList.swift:MatchList]`: the same columns stacked vertically with details
  (`tournamentMatches`). `[lily/Features/Tournaments/Views/StandingsTable.swift:StandingsTable]`: rank, name,
  played, won, drawn (when `permitsDraws`), lost, difference, points (`tournamentStandings`, `standing(entryId)`).
- `[lily/Features/Tournaments/Views/MatchCell.swift:MatchCell]`: `(match, detail, showsDetails)` two sides with
  scores, seeds, the accent dispute flag, and a `.secondary` caption of status ("Disputed" too), time and place;
  `MatchButton` wraps it (`match(id)`); `RoundTitle`
  draws `BracketLayout.roundTitle`.
- `[lily/Features/Tournaments/Views/TournamentMenu.swift:TournamentMenu]`: `(viewModel, onStart, onEdit, onCancel,
  onReport)`, the toolbar `Menu` (`tournamentMore`; its items in order `tournamentStart`, `tournamentEdit`,
  `tournamentReport`, `tournamentCancel` — Cancel stood before Report until 2026-11-29), in its own file since
  2026-11-27; its Open chat and Invite items left for the pinned bar
  (`tournament-action-chat` / `tournament-action-invite`; the menu-era `tournamentOpenChat` / `tournamentInvite`
  literals left with their items). The bar's `primaryControl`
  (`TournamentDetailView+Content.swift`, replacing `TournamentParticipationControl`) switches
  `viewModel.participation` into Join (`tournamentJoin`), Join with your team (`Copy.joinWithTeam`,
  `tournamentCreateTeam`; retitled from "Create team" 2026-11-29 — the team-name sheet keeps "Create team" as its
  submit), Leave
  (`tournamentLeave`, asking the leave confirmation), a disabled Full button (`tournamentJoin`), or nothing for
  `.hidden`, `.entered` and `.registrationClosed` (their state lines read in the header's `status` chip since
  2026-12-01; the bar's `notice` from 2026-11-30, `DetailBarNotice`s in the primary slot before that);
  the Join and Full buttons are `AsyncButton`s (2026-11-29; spinnerless `BusyButton`s the day before): no spinner
  and no dimming in flight, the view model's `isBusy` guarding the second tap; Full passes no action, so it is
  disabled.
- `[lily/Features/Tournaments/Views/MatchSheet.swift:MatchSheet]`: `(viewModel, matchID, errorCenter)` in its own
  `NavigationStack`; `MatchCell`, a notice, two score `TextField`s (`matchScoreA`, `matchScoreB`; titled "0", the
  placeholder, with `.accessibilityLabel` the entry's name, so VoiceOver says whose score each takes), a
  `ValidationHint` while the draft is a disallowed draw, and the action
  buttons Record/Report, Confirm, Dispute (each an `AsyncButton(_:write:onSuccess:)` closing the sheet on a write
  that went through; `BusyButton`s with a spinner before 2026-11-29), a walkover `Menu` (`matchWalkover`,
  `matchWalkoverWinner(id)`) and a
  Schedule link (`matchSchedule`) to `MatchScheduleView`.
- `[lily/Features/Tournaments/Views/MatchScheduleView.swift:MatchScheduleView]`: `(viewModel, match, onDone)` (`now`
  is read once in `init`)
  with a `@State MatchScheduleDraft` seeded from `MatchSchedule.proposal`; a `DatePicker` (`matchScheduleTime`),
  `PlaceFields` (`matchLocationName`, `matchPickOnMap`), Clear (`matchScheduleClear`) and a `DraftSubmitButton` Save
  (`matchScheduleSave`).
- `[lily/Features/Tournaments/Views/TeamNameSheet.swift:TeamNameSheet]`: `(viewModel, errorCenter)` with one
  `TextField` (`tournamentTeamName`), a `TeamNameIssue` footer, a `lilyToolbarTextButton()` Cancel and a
  `DraftSubmitButton` (`tournamentTeamSubmit`).
- `[lily/Features/Tournaments/Views/TournamentDraftForm.swift:TournamentDraftForm]`: `struct
  TournamentDraftForm<Model: TournamentDraftEditing>` with `@Bindable viewModel`; sections tournament (name
  `tournamentName`), where (`PlaceFields` with the optional detail line `tournamentLocationDetail` and
  `draft.placeChosen`, round 5 2026-11-12; `tournamentLocationName`,
  `createPickOnMap`; the footer adds `placeNotChosen`), when (start, deadline `tournamentDeadline`, registration close), entries (`tournamentTeamSize`,
  `tournamentMaxEntries`, draws `tournamentDraws`), who (the hosting group read-only through the shared
  `HostingGroupRow`, `createGroup`, shown only when `showsGroupRow`), details (the description over the shared
  `OptionalMarker`, 2026-11-13, the seventh round — wizard and edit form alike);
  the where, when, who and details sections are in
  `[lily/Features/Tournaments/Views/TournamentDraftForm+Schedule.swift:TournamentDraftForm.whenSection]`. The section
  contents the sections recompose are standalone `<Model: TournamentDraftEditing>` views:
  `[lily/Features/Tournaments/Views/TournamentScheduleFields.swift:TournamentScheduleFields]` (start, the deadline
  segments `tournamentDeadline`, the close date) and
  `[lily/Features/Tournaments/Views/TournamentEntriesFields.swift:TournamentEntriesFields]` (team size
  `tournamentTeamSize`, max entries `tournamentMaxEntries`, draws `tournamentDraws`, hidden for single elimination
  where `Tournament.permitsDraws` can never be true, 2026-11-11). The create-only `TournamentBasicsControls` and
  `TournamentWhoMayJoinControls` deleted 2026-11-11 with the `tournamentFormat` and `tournamentVisibility`
  identifiers: the wizard's cards own type, format and who-may-join; the
  sections keep the headers and the first-issue footers. `TournamentDraftSheet<Model>` wraps it in the shared `DraftSheet` (`tournamentFormCancel`, `tournamentSubmit`);
  `EditTournamentSheet` fixes the view-model type and the titles (the create wrapper left with slice 3, 2026-11-11).

## Invariants

- `[lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView.body]`: the preview and the
  loaded detail share one `content` branch keyed on `shownDetail`, so the scroll view keeps its offset when the fetch
  answers; the branch and `TournamentEmptyState` sit under `arrivalFade(on: viewModel.phase)` (2026-12-10), whose
  phase is `.arrived` for the opener's copy and the loaded detail alike, so that answer swaps nothing, while an
  opener that
  knew the id and the name alone (`.waiting`: the title on the bar over a `LoadingSpace`) has the detail fade in,
  as do "no longer available" and the failed first load; the preview's own arrival (the segment in the slot's
  place, the team card in the placeholder's) stays `detailMorph(on: detail)`'s, which already animates it;
  the menu mounts only when `permissions.showsMenu`; the section picker and segment render only when
  `permissions.showsEntries`, and the preview shows `loadingSlot` in the segment's place. A view model that started
  from the session's detail cache is `.loaded` from its first frame (2026-11-29,
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)): `isPreview` is false, so the team card, the entries count and
  the segments draw at once and nothing arrives late.
- `[lily/Features/Tournaments/Views/TournamentDetailView+Content.swift:TournamentDetailView.content]` (2026-11-29):
  between the People and About cards the content draws `TournamentTeamCard` when `viewModel.myTeam` is set, else
  `TournamentTeamPlaceholder` only while the private `showsTeamPlaceholder(for:isPreview:)` holds — `isPreview &&
  tournament.isTeam && tournament.hasEntered && !viewModel.previewLoadFailed` (the cold open: the tap beat the
  preload, the opener's copy holds no entries, the load is out) — else nothing: an individual tournament, a team
  tournament the caller is not in, a loaded detail and a preview whose load failed never draw the placeholder (the
  segment slot below offers Try again then, never a card left empty).
- `[lily/Features/Tournaments/Views/TournamentDetailView+Content.swift:TournamentDetailView.actionBar]`
  (2026-11-27): the bar mounts only when `barPrimary != .none` — an enter/leave control, the chat or the invite is
  offered (2026-12-01; `permissions.showsActionRow || participation != .hidden` before, which also mounted a bar
  for the notice alone) — so a guest, and an outsider once registration closed, get none; the chat icon
  shows under `canOpenChat && barPrimary != .chat` (`tournamentActionChat`, running `openChat()` in a `Task`), the
  invite icon under `canInvite && barPrimary != .invite` (`tournamentActionInvite`, presenting the invite sheet), both `lilyGlassIconButton()`.
  Since 2026-12-01 the state lines are the header's `status` chip (the private `callerStatus(in:)`, passed by
  `header`; the bar's `notice` from 2026-11-30, the private `barNotice`, centred above the buttons;
  `DetailBarNotice`s in the primary slot before that), drawn from `TournamentCallerStanding`
  ([`../Models/EGM.md`](../Models/EGM.md)): `.organizing` reads `Copy.organizingNotice`, `.entered`
  `Copy.enteredNotice` ("You're in"), `.registrationClosed` `Copy.registrationClosed`, `nil` no chip (the bar's
  rule before the chip moved:
  `.entered` reads `Copy.enteredNotice` ("You're in"), `.registrationClosed` reads the organiser's
  `Copy.organizingNotice` by `role.isOrganizer` and `Copy.registrationClosed` for everyone else, every other state
  `nil`. Since 2026-11-30 the primary slot follows
  `DetailBarPrimary(offersAction: participation.offersAction, canOpenChat:, canInvite:)`: `.action` draws
  `primaryControl`, `.invite` draws `inviteButton` (a prominent "Invite" under `tournamentActionInvite`), `.none`
  nothing, and `.chat` (nothing to enter or leave; see [`../Models/EGM.md`](../Models/EGM.md)) means the primary
  slot holds `openChatButton` — a
  `lilyProminentButton()` labelled `DetailBarPrimaryLabel(title: AppBranding.Groups.openChat, systemImage:
  DesignTokens.Symbols.chat)` under the circle's own `tournamentActionChat` identifier, running the same
  `openChat()` — and the circle of whichever action took the slot is not drawn, so the action is never in two slots. The
  bar's mount (`barButtons`, the `if barPrimary != .none`) sits inside `actionBar`'s `.detailMorph(on:)`
  (2026-12-01), so the bar fades when it comes or goes; it is keyed on a private `Equatable` `BarKey` (`participation` plus
  `TournamentPermissions`) and both icon circles `.detailBarIconTransition()`, so a landed entry cross-fades the
  primary and scales the circles in as the layout slides (2026-11-29).
- `[lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView.run]`: cancel, leave, start,
  remove-entry and the team card's remove-player run only from the confirmation (make-captain too from 2026-11-29
  until its removal 2026-12-01) — a centered
  `.alert(item:)` with an explicit Cancel since 2026-11-29 (a bottom-sheet dialog before); callbacks set
  `confirmation`, never call the view model directly; the action button is destructive iff
  `confirmation.isDestructive`; the member case, remove-player, re-reads the entry from `viewModel.detail` before
  running;
  after a start the section switches to results only when `hasMatches`.
- `[lily/Features/Tournaments/Views/TournamentDetailView+Content.swift:TournamentDetailView.segment]`: the bracket
  escapes the readable column only for `.results` with `drawsBracket` and matches, using `bracketInset =
  max(detailMargin, (contentWidth - readableWidth) / 2 + detailMargin)`; everything else is `inReadableColumn()`.
  `results(_:)` passes the computed `bracketInset` in both cases; only the bracket case reads it.
- `[lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView.sheet]`: every sheet receives
  `dependencies.errorCenter` and mounts its own popup: through `lilyFormSheet(errorCenter:lockedWhile:)` for
  `MatchSheet`, `TeamNameSheet` and `AddPlayerSheet` (2026-11-29), locked while `viewModel.isBusy`, and through
  the shared `DraftSheet`, which mounts `.errorPopup` itself and whose page (`DraftScreen`) locks the swipe while
  submitting (2026-12-03; the same overload before); the detail view mounts none; `.addPlayer(entryID:)` renders only while `viewModel.detail` still holds
  the entry. The linked match opens its sheet once (`consumeLinkedMatch`), only when
  no sheet is up; `isGone` dismisses the screen while a first-load `.notFound` keeps the empty state. A dismissed
  `.teamName` sheet with `viewModel.tournament?.hasEntered == true` presents `.invite` from the detail's
  `.onChange(of: presentedSheet)` — naming a team enters the caller alone, so adding players follows; a cancelled
  sheet (nothing entered) opens nothing (2026-11-29; the UI tests' createTeam walk dismisses the auto-opened sheet).
- `[lily/Features/Tournaments/Views/DiscoverTournamentsView.swift:DiscoverTournamentsView.content]`: a
  `LoadingSpace` while
  `isInitialLoad`; empty-state precedence is load failure, then an active `typeFilter`, then the plain empty copy.
  Since 2026-11-30 the screen's view model starts from `dependencies.lists.exploreTournaments` (the carousel's
  list and position, a first-frame hint — the rule is `TournamentListViewModel.start(from:)`'s,
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)), so the wait remains only for a screen opened with nothing to
  start from, the `.task` still loads, and the states cross-fade under
  `.animation(.easeInOut(duration: DesignTokens.Duration.normal), value: viewModel.listState)` on `content`.
- `[lily/Features/Tournaments/Views/TournamentMapPanelPage.swift:TournamentMapPanelPage]` (2026-12-04): the
  tournament drawn is `viewModel.tournament ?? tournament`, the view model's copy first, since it takes a join's
  answer first. The page never loads: its
  view model starts from the copy the destination carries, or the session's cached detail when that is as new,
  and fetches only as part of a write. The panel keys the page by the entry's id (`.id(entry.id)` in
  `EventMapPanel`), so it lives as long as the tournament is the one shown, and `.onChange(of: tournament)` hands
  the list's newer copy (an entry made on the tournament's own page, a reload) to `viewModel.show(_:)`
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)), which does not call the list back.
  Summary: the pager when given, then `MapPanelHeader(symbolName: type.symbolName, title: name, subtitle:,
  onClose: chrome.onDismiss)`, whose subtitle is `AppBranding.Groups.caption([group, organiser])` for a group's
  tournament and `AppBranding.People.organisedBy(name:)` otherwise (the organiser through
  `Tombstone.displayName(organizerName, deleted:)`), then the start (`MapPanelStartFact(startsAt:)`: `startsAt`
  in `LilyTheme.DateStyles.dateTime`, the detail its named, abbreviated relative form), the place
  (`Symbols.location`, `locationName`, the detail `distance`) and the entries, a `MapPanelFillRow`: a
  `CapacityMeter(fillRatio:isFull:isNearlyFull:)`, `entriesText`, and chips for `format.displayName` and, while
  `isTeam`, `Copy.Create.teamSize(teamSize)`, on a row of their own under `Symbols.tournament` where one line
  cannot hold both. Details, drawn only while pulled up: `MapPanelDescription(text: description)` (a rule, then
  the description, up to `Layout.mapPanelDescriptionLines`, when its `nonBlankTrimmed` text is set), a
  `MapPanelFact` of
  `Copy.registrationCloses` with the date when `registrationClosesAt` is set. The page hands the panel
  `hasDetails`, true when the description (`nonBlankTrimmed`) or `registrationClosesAt` is set: a tournament
  with neither has nothing to pull up, and its panel has the one height, a grabber that is a mark only and no
  tap on its words (round 4 of 2026-12-04; until then the way to the page was the last row of the details, led
  by the organiser's avatar and "Organised by …"). The heading with the facts
  (not the pager) wears `pullUpPanelTap(isExpanded:isEnabled: hasDetails)` and the details
  `pullUpPanelTap(isExpanded:)`. Actions, in a `MapPanelFoot(page: shown.destination, pageTitle:
  AppBranding.Events.tournamentPage, action: viewModel.panelAction.drawn, location: shown.location, onInvite:)`
  ([Components](../../../Core/UI/Components/EGM.md); `drawn` reads a guest's `.signIn` as `.join`,
  [`../Models/EGM.md`](../Models/EGM.md)). First the way to the tournament's page, at rest and pulled
  up alike: the foot's `MapPanelPageLink` ("Tournament page", `mapPanelPage`), which the stack's
  `navigationDestination(for: TournamentDestination.self)` answers with the detail. Under it `primary` under
  `mapPanelPrimary`, switching on `viewModel.panelAction` ([`../Models/EGM.md`](../Models/EGM.md)): `.join` and
  `.signIn` are one control (`case .join, .signIn:`), a prominent `AsyncButton(Copy.join)` that calls
  `chrome.host.present(.signIn)` while the action is `.signIn` and `viewModel.join()` otherwise, so a guest's
  join and an entrant-to-be's are the same view and signing in swaps nothing (two buttons until the second
  review of 2026-12-04); `.team` a prominent `NavigationLink(value: shown.destination)` titled
  `Copy.joinWithTeam`, since a team's name is asked for in a sheet the panel does not have; `.full` a prominent
  `AsyncButton(Copy.full)` with no action, so disabled; `.entered` `MapPanelNotice(text: Copy.enteredNotice)` and
  `.closed` `MapPanelNotice(text: Copy.registrationClosed)`, a line in `.secondary`; `.none` a `Spacer`. The
  panel never offers a leave: its confirmation lives on the detail. Then the foot's `MapPanelSideActions(location:
  shown.location, onInvite:)`: Directions (`mapPanelDirections`) → `shown.location.openInMaps()` and, only while
  `viewModel.permissions.canInvite` (the page hands `nil` otherwise), Invite (`mapPanelInvite`) →
  `chrome.host.present(.inviteToTournament(shown.id))`. A join morphs in place (round 4 of 2026-12-04): the
  panel wears `.detailMorph(on: MapPanelMorphKey(subject: shown, action: viewModel.panelAction.drawn,
  canInvite:))` (Components' key, shared with the game's page: the tournament drawn, the panel action as drawn
  and whether the caller may invite), the detail screens' one spring, under which the foot replaces the main
  control as a whole through a blur (`.id(action)`, `.blurReplace`), the Invite circle scales in and the digits
  of the entries roll; nothing moves under Reduce Motion. The control's identity and the morph's key are both the
  action as drawn, so a guest who signs in from the panel keeps the same "Join tournament", and the sign-in alone
  swaps and animates nothing
  [`lily/Features/Tournaments/Views/TournamentMapPanelPage.swift:TournamentMapPanelPage.hasDetails`,
  `TournamentMapPanelPage.actions`]. The header, the facts, the fill row, the foot with its page link, the
  description, the notice and the side actions are [Components](../../../Core/UI/Components/EGM.md)', shared with
  the game's page.
- `[lily/Features/Tournaments/Views/BracketView.swift:BracketView.body]`: `.accessibilityElement(children:
  .contain)` precedes every container identifier (`tournamentBracket`, `tournamentMatches`, `tournamentStandings`,
  the team `entryRow`); a later round's cell is framed to `BracketLayout.slotHeight` so it spans its feeders.
- `[lily/Features/Tournaments/Views/StandingsTable.swift:StandingsTable.row]`: rows keep `detail.standings` order;
  the Drawn column appears only when `permitsDraws`; the caller's own entry is highlighted.
  `[lily/Features/Tournaments/Views/MatchCell.swift:MatchCell.side]`: the dispute flag draws only on side A for an
  open dispute and is the one accent in the cell besides the border, the "Disputed" caption reading `.secondary` with
  the rest of `details`; the winner is semibold, the loser faded; a bye reads `Copy.bye`; the caller's match gets the
  accent border.
- `[lily/Features/Tournaments/Views/MatchSheet.swift:MatchSheet.actionButtons]`: buttons follow
  `viewModel.actions(for:)`: Record or Report (exclusive), Confirm, Dispute, walkover, Schedule; Report/Record is
  disabled unless `scores.canSubmit(permitsDraws:)`, with a draws-not-allowed `ValidationHint` in the caption font;
  the notice is dispute, then
  awaiting the other side, then "reported by"; dismissal is disabled while `isBusy`; a walkover offers only present
  sides.
- `[lily/Features/Tournaments/Views/MatchScheduleView.swift:MatchScheduleView.body]`: Save is enabled only when
  `draft.isValid`; Clear appears only when `match.hasSchedule`; the date picker's range starts at `draft.earliest`.
  `[lily/Features/Tournaments/Views/TeamNameSheet.swift:TeamNameSheet.body]`: Create is enabled only when
  `TeamNameIssue.issue(in:) == nil`; the sheet dismisses through `createTeam(named:onEntered:)`'s `onEntered`, as soon
  as the team exists and before the reminders are offered, and as a fallback once `tournament.hasEntered`.
- `[lily/Features/Tournaments/Views/TournamentDraftForm.swift:TournamentDraftForm.body]`: section order is fixed
  (tournament, where, when, entries, who, details); team size shows
  only when `allowsStructureChanges`; the draws picker only outside single elimination (a knockout never permits a
  draw, 2026-11-11); max entries, draws and the dates are disabled when `isLocked`
  (`[lily/Features/Tournaments/Views/TournamentEntriesFields.swift:TournamentEntriesFields]`,
  `[lily/Features/Tournaments/Views/TournamentScheduleFields.swift:TournamentScheduleFields]`); every footer stays
  in the form and shows the first matching
  `viewModel.issue(for:)`; deadline and draws are segmented pickers, team size and max entries are `Stepper`s; no toggles.
- `[lily/Features/Tournaments/Views/TournamentScheduleFields.swift:TournamentScheduleFields.body]`: start is
  bounded by `earliestStart...`, the close date by `...startsAt` and shown only when set; "at start" clears the
  deadline, "earlier" proposes `proposedDeadline()`.
  `[lily/Features/Tournaments/Views/TournamentDraftForm+Schedule.swift:TournamentDraftForm.whoSection]`: the group
  row is the shared `HostingGroupRow` (`lily/Features/Events/Views`), read-only on an edit (the group cannot
  change); the form offers no visibility choice since 2026-11-11 — who-may-join is fixed on create by the wizard's
  cards, and a group tournament follows its group's visibility.
- `[lily/Features/Tournaments/Views/TournamentMenu.swift:TournamentMenu]`: menu items are gated by `permissions`
  and stand in one order (2026-11-29, the same split on events, groups and tournaments): `showsStart` with Start
  disabled unless `canStart` and subtitled by `startBlockedReason`, `canEdit`, `canReport`, then the destructive
  `canCancel` last. The menu manages the tournament itself; what an entrant does (chat, invite, enter, leave) is the
  bar's and never repeats here — chat and invite since 2026-11-27 — and the primary control is chosen by
  `participation` alone.
  `[lily/Features/Tournaments/Views/TournamentEntriesSegment.swift:TournamentEntriesSegment]`: the Remove entry
  context item appears only when `permissions.canRemoveEntries` (its confirmation asked in `TournamentPeopleView`
  since 2026-11-27, a centered alert since 2026-11-29); Join team only when `viewModel.canJoin(entry)` (the own-team
  "Invite players" button left for the team card, 2026-11-29).
- `[lily/Features/Tournaments/Views/TournamentTeamCard.swift:TournamentTeamCard]` (2026-11-29): the card renders
  only for `viewModel.myTeam` (the caller's own team on a team tournament); the management menu sits beside every
  member but the caller and only while `viewModel.mayRemovePlayers(from: entry)` (the captain or the organiser, the
  entry registered, the tournament still in registration — the deadline is no bar, so Remove from team stays until
  the tournament starts, as the backend's leave allows) and holds Remove from team alone (2026-11-30); nothing
  on the card hands the captaincy over (2026-12-01: the team's creator is its captain, and the captain chip
  follows `entry.isCaptain(_:)`) — the "Make captain" button on the teammate's own row (earlier on 2026-12-01,
  drawn while `viewModel.mayMakeCaptain(member, in: entry)`) and before it the card's Change captain menu under
  the roster (from 2026-11-30, drawn while `viewModel.captainCandidates(in: entry)` was not empty) were removed;
  a hand-added member's row opens no profile; Invite players (under
  `mayInvitePlayers(to:)`) and Add player show only under `mayManage` (the same people while registration is
  open, the deadline included) and
  while the team is not `isFull(teamSize:)`, and the actions row draws only then, so a caller who manages nothing
  and a full team see none (a captain candidate also kept the row until 2026-12-01); the
  member menu only sets `onConfirm`, the write runs from the
  detail's alert. One gate, `mayManage`, covered the menu and both buttons until the round's review pass
  (2026-11-29): past the deadline the menu keeps Remove and the card's actions are
  gone.
  `[lily/Features/Tournaments/Views/AddPlayerSheet.swift:AddPlayerSheet]`: Add is enabled only while
  `TeamNameIssue.issue(in:) == nil` (the backend judges a hand-added name by the team-name limits); the sheet
  dismisses through `addPlayer(named:to:onAdded:)`'s `onAdded`, as soon as the fresh detail lists the player.
- **2026-12-23, the pickers end at the backend's window.** `TournamentScheduleFields`: the start is
  `in: viewModel.earliestStart...viewModel.latestStart`, the deadline `in: viewModel.deadlineRange`
  [`lily/Features/Tournaments/Views/TournamentScheduleFields.swift:TournamentScheduleFields.body`];
  `TournamentDraftForm`'s When footer names `.startsAtTooFar` and `.registrationClosesTooEarly`
  [`lily/Features/Tournaments/Views/TournamentDraftForm+Schedule.swift:TournamentDraftForm.whenSection`];
  `MatchScheduleView`'s picker is `in: draft.earliest...draft.latest`
  [`lily/Features/Tournaments/Views/MatchScheduleView.swift:MatchScheduleView.body`].

- **2026-12-24.** `MatchScheduleView` opens its draft with `stored: match.scheduledAt`, names
  `draft.timeIssue(now: .now)` in the When section's footer (`AppBranding.Tournaments.Schedule.message(for:)`)
  and enables Save on `draft.isValid(now: .now)`
  [`lily/Features/Tournaments/Views/MatchScheduleView.swift:MatchScheduleView`].

- **2026-12-24, the last polish.** `TournamentScheduleFields` gives each picker its range widened to the time the row holds
  (`holding(_:)`): the start's `earliestStart...latestStart` to `draft.startsAt`, the deadline's `deadlineRange`
  to the deadline; a row shows the time the draft holds, locked or not
  [`lily/Features/Tournaments/Views/TournamentScheduleFields.swift:TournamentScheduleFields`].

- **2026-12-25** (review findings LE-01, XB-05, LE-03). The detail's task is keyed on the tournament-changes count
  and the scene being active, and calls `loadIfNeeded()` only while active; a change of segment and a match
  sheet opening call it too (`lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView.body`,
  `.readIfOwed`). The People card's caption counts `viewModel.enteredCount`
  (`lily/Features/Tournaments/Views/TournamentDetailView+Content.swift:TournamentDetailView.peopleSection`).
- 2026-12-26. `TournamentDetailView` carries `watchesRoom(viewModel.destination.id, through: dependencies.roomWatching)`:
  the watch is taken on appear and given back on disappear
  [`lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView`]. Verified by
  `TournamentDetailWatchHostedTests`.
- **2026-12-26.** `[lily/Features/Tournaments/Views/MatchSheet.swift:MatchSheet]`: with `actions.canCorrect` the
  notice is `Copy.correctionNotice`, the score fields open on the standing score, the primary button is "Correct
  result" (`match-correct`), disabled until the score parses, is allowed and does not restate the match
  (`MatchScoreDraft.restates`); the Walkover menu shows for `actions.offersWalkover`, lists
  `MatchCorrection.walkoverSides(of:)` and writes through `viewModel.correct` when correcting.
  `[lily/Features/Tournaments/Views/AddPlayerSheet.swift:AddPlayerSheet]` holds the player's `clientMemberID` (a UUID
  string), renewed when the trimmed name changes.

## Side Effects

- `[lily/Features/Tournaments/Views/DiscoverTournamentsView.swift:DiscoverTournamentsView.body]`: `.task(id:
  dependencies.tournamentChanges.version) { await viewModel.loadIfStaleNearTheUser() }`; pull to refresh calls
  `viewModel.load()`; the filter button writes `viewModel.typeFilter`.
- `[lily/Features/Tournaments/Views/TournamentCard.swift:TournamentCardList.body]`: navigation by value:
  `NavigationLink(value: tournament.destination)` and `TileLink` push `TournamentDestination`; "See all" pushes
  `DiscoverTournamentsDestination`.
- `[lily/Features/Tournaments/Views/TournamentMapPanelPage.swift:TournamentMapPanelPage]` (2026-12-04): builds its
  view model through `makeTournamentDetailViewModel(for:onChange: listing.replace)`; Join calls
  `viewModel.join()`, the detail's own write (refetch, read-back, Mine reload and reminder offer included,
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)), whose answer reaches the list through `replace`; the list's
  newer copy goes to `viewModel.show(_:)`, which tells nobody; the page link
  and "Join with your team" push `TournamentDestination` by value; a guest's Join and Invite go to the screen's
  one sheet slot through `chrome.host.present` (`.signIn`, `.inviteToTournament(id)`); Directions leaves the app
  for Apple Maps (`EventLocation.openInMaps()`); the close button and a drag down call `chrome.onDismiss`. It
  runs no `.task` and never calls `loadIfNeeded`.
- `[lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView.body]`: `.task(id:
  dependencies.tournamentChanges.version) { await viewModel.loadIfNeeded() }`; `.refreshable` and both Try again
  buttons call `viewModel.load()`; `.onChange(of: linkedMatchToShow)` presents the match sheet and calls
  `consumeLinkedMatch()` (switching the picker to `.matches`); `.onChange(of: isGone)` calls `dismiss()`;
  `.onChange(of: presentedSheet)` presents `.invite` after a `.teamName` dismissal that entered (2026-11-29); the bar's
  Open chat runs
  `viewModel.openChat()`, whose `openedRoom` the view pushes through the shared `chatDestination(item:dependencies:)` (2026-11-15);
  the bar's Invite presents the invite sheet; the alert runs `cancel()`, `leave()`, `start()` or
  `removePlayer(_:from:)` (`makeCaptain(_:in:)` too from 2026-11-29 until its removal 2026-12-01; the remove-entry
  question moved to `TournamentPeopleView`, 2026-11-27, whose alert runs `removeEntry(_:)`).
- `[lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView.sheet]`: presenting a sheet
  builds view models through the container: `dependencies.makeEditTournamentViewModel(for:onChange:
  viewModel.accept)`, `makeTournamentInvitePeopleViewModel(for:)`, `makeReportViewModel(for:title:)`.
- `[lily/Features/Tournaments/Views/MatchSheet.swift:MatchSheet.scoreButton]`: `viewModel.report(_:scoreA:scoreB:)`,
  `confirm(_:)`, `dispute(_:)`, `walkover(_:winnerEntryID:)` (the last in a spawned `Task`), each dismissing on
  `true`; `MatchScheduleView` calls `viewModel.schedule(_:_:)` for Save and Clear and runs `onDone` on success.
- `[lily/Features/Tournaments/Views/TeamNameSheet.swift:TeamNameSheet.body]`: `viewModel.createTeam(named:onEntered:)`
  with `dismiss` as `onEntered`;
  focuses the field on appear. `EntryRow` calls `viewModel.joinTeam(entry)`; the
  bar's Join calls `viewModel.join()`. The team card's buttons present the detail's `.invite` and
  `.addPlayer(entryID:)` sheets and its member menu sets `confirmation` (2026-11-29; the hand-over set it too —
  the Change captain menu of 2026-11-30, then the row's Make captain button — until its removal 2026-12-01);
  `AddPlayerSheet` calls `viewModel.addPlayer(named:to:onAdded:)`.
- `[lily/Features/Tournaments/Views/TournamentDraftForm.swift:TournamentDraftForm]`: writes `viewModel.draft` fields
  through `@Bindable`, in the form and its standalone section views (`name`, `type`, `select(format:)`, `teamSize`, `maxEntries`, `allowsDraws`, `startsAt`,
  `registrationClosesAt`, `locationName`, `coordinate`, `group`, `visibility`, `description`); submission belongs to
  the shared `DraftSheet`.
- `[lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView]`: like every view in the
  directory, it performs no network calls, disk access, logging or timers of its own; all effects go through the view
  models above.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/Tournaments`,
  the team card's rules in `TournamentTeamTests` — the two gates in
  `removalOutlivesTheDeadlineWhileAddingDoesNot` (named `removalOutlivesTheDeadlineWhileAddingAndTheCaptaincyDoNot`
  before 2026-12-01) — and the cached first frame behind the placeholder's
  rule in `TournamentDetailCacheTests`, both 2026-11-29; since 2026-11-30 the bar's chat-as-primary rule in
  `TournamentParticipationTests.onlyAStateWithAButtonOffersAnAction` and Discover's start in
  `TournamentListViewModelTests.aPushedListStartsFromWhatTheCarouselShows`;
  `TournamentTeamTests.theCaptaincyCanGoToARealTeammateOnly`, who the captaincy may go to, also of 2026-11-30, was
  removed 2026-12-01 with the hand-over). The card's add-and-remove walk
  (`testOwnTeamCardAddsAndRemovesAHandAddedPlayer`) and the walk on the mock Tempelhof Sevens' standing team, a
  captain removing a teammate with an account through the row's menu
  (`testCaptainRemovesATeammateFromAStandingTeam`, 2026-12-01), run on a simulator in
  `./scripts/ci.sh ui` (`lilyUITests/LilyTournamentTests+Team.swift`); the hand-over walk on the mock Tempelhof
  Sevens (`testChangeCaptainHandsTheTeamOver` of 2026-11-30, `testMakeCaptainHandsTheTeamOver` earlier on
  2026-12-01) was removed 2026-12-01 with the hand-over. The placeholder, the menu's order, the
  spinner-free buttons, the centred action rows and the cross-fades have no test of their own: check them as
  rendered. The entries list's "no longer available" state and the Try again in its entries' room (2026-12-10)
  have no test and were not seen rendered: both need two tournament details on one stack and a cache miss, or a
  cached first frame of a tournament deleted since.
- The map panel's page (2026-12-04): what its main control offers, and how its view model takes the list's copy,
  are pinned by `lilyTests/Tournaments/TournamentPanelActionTests.swift`; the page is walked by
  `LilySmokeTests.testTheMapPanelEntersATournament` (`lilyUITests/LilySmokeTests+Map.swift`): the mock's Moabit
  Badminton Open reads "Join tournament" and "0 of 8 players", a tap makes it "1 of 8 players" with "You're in"
  and Invite, which opens the invite sheet; the Kickers Cup reads "Join with your team", which opens its page. It
  was looked at by screenshot on the iPhone 17 Pro simulator (iOS 26.5; `docs/notes/tournaments.md`, 2026-12-04).
  No test walks a tournament's page link or a tournament with nothing to pull up; the game's page holds both
  (`testTheMapPanelPullsUpAndSendsAGuestToSignIn`, `testAMapPanelWithNothingToPullUpStaysAtRest`), through the
  shared `MapPanelFoot` and `PullUpPanel`. The morph was looked at on film for a game's join and leave
  (`docs/notes/events.md`, 2026-12-04 round 4).
- **2026-12-23.** On a simulator `LilyTournamentTests.testCreatingATournamentFromExploreShowsItOnHome` and
  `testOrganizerSchedulesAMatchAndTheMatchShowsTheTime` passed over the bounded pickers. No walk picks a date
  at either end of the window.

- **2026-12-24, the last polish.** `TournamentScheduleFieldsTests` (hosted, 4: the rows' own labels read in a window).
- **2026-12-26** (compiled, not run, not seen on a simulator).
  `LilyTournamentTests.testOrganizerCorrectsARecordedResult` (`LilyTournamentTests+Correction.swift`).

### Corrections of 2026-12-26 (part 11, track t2)

- Interface: none changed.
- Invariants: `TournamentPeopleView`'s task is keyed on `TournamentReadOccasion` (the tracker's version, the scene
  active), as the detail's is, so the list reads a change made elsewhere while it covers the detail
  [`lily/Features/Tournaments/Views/TournamentPeopleView.swift:TournamentPeopleView`]. `TournamentFacts` and
  `TournamentMapPanelPage` draw `Tournament.deadlineCaption(now:)` before the deadline's date ("Registration
  closed" once it passed); `TournamentResultsSegment`'s empty state reads "This tournament was cancelled." for a
  tournament cancelled before its start.
- Side Effects: none.
- Verification: `lilyTests/Tournaments/TournamentPeopleHostedTests.swift`, `TournamentModelTests.swift` (written,
  not run).

### The room of a started tournament, 2026-12-26 (part 11)

- Interface: `TournamentMenu` takes `onLeaveChat: () -> Void` and draws "Leave chat" (destructive,
  `tournament-leave-chat`) for `permissions.canLeaveRoom`, before Cancel
  [`lily/Features/Tournaments/Views/TournamentMenu.swift:TournamentMenu`]. `TournamentEntriesSegment` and
  `EntryRow` take `onRemoveFromChat: (EntryMember) -> Void`
  [`lily/Features/Tournaments/Views/TournamentEntriesSegment.swift:EntryRow`].
- Invariants. The detail's bar gives its primary slot to "Rejoin chat" (`tournament-rejoin-chat`, the chat's
  glyph, `lilyProminentButton`) when `permissions.canRejoinRoom`; "Open chat" is drawn only for
  `canOpenChat`, so a player out of the chat sees no chat to open, and one the organiser took out sees no chat
  control [`lily/Features/Tournaments/Views/TournamentDetailView+Content.swift:TournamentDetailView.actionBar`].
  The detail asks `.leaveRoom` and `.removeFromRoom` through its one centered alert, with the confirmation's
  message, and dismisses when `viewModel.closesWithItsChat` (a `.fromChat` detail whose chat was left)
  [`lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView`]. In the entries list a
  player's row (an individual's, and each member's row in a team's card) carries a context menu with "Remove
  from chat" (destructive, `tournament-remove-from-chat`) only where `viewModel.mayRemoveFromRoom(member)`; the
  entry's "Remove entry" menu is attached only for `permissions.canRemoveEntries`; a row with neither has no
  menu. `TournamentPeopleView` asks `.removeFromRoom` through its alert, with the message, and runs it.
- Side Effects: none of their own.
- Verification (written, not run): `LilyTournamentTests+Room.swift`
  (`testAPlayerLeavesTheChatOfAStartedTournamentAndKeepsTheirPlace`,
  `testRejoiningTheChatOfAStartedTournamentBringsItBack`,
  `testOrganizerRemovesAPlayerFromTheChatOfAStartedTournament`). Not drawn on a simulator.
