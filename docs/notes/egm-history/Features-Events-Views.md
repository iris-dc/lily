> The contract of `lily/Features/Events/Views` as it stood on 2026-12-26: an append-only history kept for its reasons and dates; superseded entries are NOT marked reliably.
> The present contract is `docs/egm/lily/Features/Events/Views/EGM.md`.

# Events Views

Source: `lily/Features/Events/Views/`

## Overview

The SwiftUI screens and components of the Events feature: the Explore screen (`EventListView` with its `+Content`
extension), the event detail with its pushed "Who's in" list (`EventPeopleView`, 2026-11-27), the shared event form and its edit sheet (creating walks the wizard since slice 3 of
the creation-wizard plan, 2026-11-11), the filter button and sheet, the events
map, on which Explore's tournaments stand beside the games (2026-12-04), with the panel its selected pin pulls up
(`EventMapPanel`, `EventMapPanelPage`, `MapPanelChrome`, `EventsMapHost`; 2026-12-04, in place of the deleted
`EventMapCardList` and `EventPreviewCard`; a tournament's page of the panel is `TournamentMapPanelPage`,
[Tournaments Views](../../Tournaments/Views/EGM.md); since 2026-12-10 a pin that stands for several things
opens their pages side by side, `MapPanelPagesRow` over `MapPanelPagesLayout`) and the location picker, and the
cards and rows
other features reuse (`EventCard`, `EventCardList`,
`EventFactsCard`, `EventLocationMap`, `ParticipantRow`, `PlaceFields`, `PlaceNameField`, `PlaceDetailField`,
`PlaceSuggestionRows`,
`HostingGroupRow`, `PlacePickerRow`, `PriceAmountField`,
`SkillLevelPicker`). Since 2026-12-10 Explore says when its filter is on (the button's count and a line of the
criteria with Reset, above the list and over the map) and the filter narrows the tournaments on the map as it
narrows the games; and no screen here draws a spinner: a first load is an invisible `LoadingSpace` and what
arrives fades in (`arrivalFade(on:)`, `LoaderScreen`). Views
draw what the [ViewModels](../ViewModels/EGM.md) decide and call back into them; copy comes from `AppBranding`,
sizes from `DesignTokens`, identifiers from `AccessibilityIdentifiers`, decisions from the
[Models](../Models/EGM.md) enums.

## Interface

- `EventListView<Header: View>` (`lily/Features/Events/Views/EventListView.swift`,
  `EventListView+Content.swift`): `init(listTitle: String?, viewModel: EventListViewModel,
  dependencies: AppDependencies, refreshHeader: @escaping () async -> Void, @ViewBuilder header:)`. State:
  `presentation: EventsPresentation`, `presentedSheet: ExploreSheet?`,
  `wizardModel: AppCreationWizardModel?` (made once per presentation in `present(_:)`, owned above
  both presenters so a mid-flow width-class change re-hosts the wizard), `mapPanelReach: CGFloat` (2026-12-05: how
  far up the map's panel reaches, zero with none, written by the map; `isMapPanelUp: Bool` for the day before),
  `stateTop: CGFloat` (2026-12-10: how far down the scroll content the list's part starts, under the filter's
  line and the header; `headerHeight`, the header's measured height, before; since 2026-12-13 `listTop:
  ExploreListTop`, the same measure with what it was taken under, beside `isFilterPresented: Bool`, whether
  the filter's form is up). Members: `showsMapAlone`,
  `sheetContent(for:)` (sign-in and, since 2026-12-04, the invite sheet of `.inviteToEvent(id)` and of
  `.inviteToTournament(id)`; the shared presenter hosts the wizard itself, since 2026-11-14),
  `mapHost: EventsMapHost` and `presentFromMap(_ sheet: ExploreSheet)` (2026-12-04, what the map's panel gets),
  `wizardDismissed()`, `consumePendingCreate()`, `presentForUser(_:)`,
  `presentationPicker`, `content`, `listContent`, `eventList`, `filteredOutState`, `loadFailedState`,
  `emptyState`, `stateSlot`, `refreshableScroll`. Its `NavigationStack` is bound to `AppNavigation.explorePath`
  (`@Bindable`) and wears `.animatesTabBar(depth: navigation.explorePath.count)`, so Explore's pushed details
  fade the bar away like Home's and Chats' do (2026-11-24; before, the stack had no bound path and a pushed screen's
  hide would have popped the bar in one frame; a fade by opacity since 2026-12-04, when the system's own hide
  was filmed as a cut). Nothing is laid under the tab bar (2026-12-10: the dark band that root laid there since
  2026-12-04, `TabBarUnderlay`, is removed; [Layout](../../../Core/UI/Layout/EGM.md)).
- `EventDetailView` (`lily/Features/Events/Views/EventDetailView.swift`, rewritten 2026-11-27, the detail redesign):
  `init(viewModel: EventDetailViewModel, dependencies: AppDependencies)`; a `ContentScreen { ScrollView }` of
  `DetailHeader` (the sport's mark, the title, the start — joined with "Until …" when the finish is known — as
  the caption, and since 2026-12-01 the host's line as the `status` chip), the Details section (`EventFactsCard`
  with `EventLocationMap`, the map of the place, under it in the same section since 2026-12-10, the owner's
  report that the map stood last, under People and About),
  the hosting group's `HostedInCard` when `event.group` is set
  (2026-11-28), the People card and the About section,
  under `detailMargin` padding and `readableColumn()`; hosts `EditEventSheet` and the invite sheet
  (`InvitePeopleSheet` over `makeEventInvitePeopleViewModel(for: event.id)`) in `.sheet(isPresented:)`; the People
  row pushes `EventPeopleDestination(event:)`, registered at the stack roots (`GroupDestinations`), and the pushed
  `EventPeopleView` owns its own `EventPeopleViewModel` held in `@State` (the registering stack's re-render re-runs
  the destination closure with a fresh model); the detail
  pushes `viewModel.openedRoom`'s chat in place through the shared `chatDestination(item:dependencies:)`
  (2026-11-15); the join/leave control sits in the pinned `DetailActionBar` (mounted with
  `pinnedBottomBar { actionBar }` since 2026-12-05, `lily/Core/UI/Layout/PinnedBottomBar.swift:View.pinnedBottomBar`;
  `safeAreaInset(edge: .bottom)` before) beside
  the chat and invite icon shortcuts — the chat takes the primary slot as "Open chat" where the caller has nothing
  to join or leave (2026-11-30); the host's line reads in the header and the bar holds buttons alone (2026-12-01;
  the bar's `notice` the day before) — and the toolbar holds `EventMenu` under
  `canEdit` (2026-11-29: the host's Edit
  inside the "…" menu, the same bar-and-menu split as a group's and a tournament's; a `lilyToolbarTextButton()` Edit
  item, the private `editButton`, before); wears `.hidesTabBarOnCompact()` right after its inline title (2026-11-24,
  the detail-subpage rule):
  on a compact width the floating tab bar fades away with the push and back in with the pop — the stack root's
  `animatesTabBar` owns the animation (the bar's opacity first, then the system's hide, 2026-12-04) — and nothing
  changes on a regular width. The tab bar holds its room in the bottom safe area until the hide lands, a moment
  into the push; `pinnedBottomBar` (right after `.hidesTabBarOnCompact()`) stands the detail on the window's own
  bottom inset from the first frame on a compact width of a tab's stack, so the pinned bar is in its place as the
  detail slides in (2026-12-05; until then it stood that room higher and dropped about 0.25 s into the push), and
  leaves the safe area as it is on a regular width and in the profile sheet
  ([Layout](../../../Core/UI/Layout/EGM.md); filmed, `docs/notes/shell-and-navigation.md`, 2026-12-05).
- `EventMenu(onEdit: () -> Void)` (`lily/Features/Events/Views/EventMenu.swift:EventMenu`, 2026-11-29): the "more"
  menu of an event, which manages the event itself — one item, the host's Edit (`AppBranding.Events.Edit.action`,
  `DesignTokens.Symbols.edit`, identifier `eventEdit` = "event-edit") — under a `Label(AppBranding.Events.event,
  systemImage: DesignTokens.Symbols.more)` stamped `eventMore` = "event-more". What a player does (chat, invite,
  join, leave) lives in the pinned bar, never here too.
- `EventPeopleView(viewModel: EventPeopleViewModel)` and the navigation value `EventPeopleDestination { event:
  SportEvent }` (`nonisolated`, `Hashable`; it carries the event itself, so any stack's registration builds the
  right list) (`lily/Features/Events/Views/EventPeopleView.swift:EventPeopleView`, `EventPeopleDestination`,
  2026-11-27): the full "Who's in" list the People card's row
  pushes — Hosting (`viewModel.hosting`) then Going (`viewModel.going`) as `DetailSection`s of
  `ParticipantRow(participant:isSelf:deleted:)` (which hands `participant.avatar` to its `PersonRow` since
  2026-12-22, so a row wears the person's photo), `AppBranding.People.nobodyGoingYet` when nobody joined; titled
  `AppBranding.Events.participantsTitle`, wearing `.hidesTabBarOnCompact()`, loading through its own view model
  held in `@State` (`.task { await viewModel.load() }`; [ViewModels](../ViewModels/EGM.md)). Nothing spins
  (2026-12-10; a spinner stood in the sections' place while the first load was out): the host's row stands from
  the first frame and the Going section fades in.
  (`EventActionRow` deleted the same day: the pinned bar carries chat and invite under the same `event-action-chat` /
  `event-action-invite` identifiers.)
- `EventLoaderView(viewModel: EventLoaderViewModel, dependencies:)`
  (`lily/Features/Events/Views/EventLoaderView.swift`, 2026-11-15): the screen behind a pushed
  `EventDestination`, an event reached by id and name alone. Since 2026-12-10 it is Core's
  `LoaderScreen(title: viewModel.destination.name, phase: viewModel.phase, gone:, failed:)`
  ([Components](../../../Core/UI/Components/EGM.md); its own four-state ladder, which began with a spinner,
  before): the name titles the screen at once over an invisible `LoadingSpace`, the detail
  (`makeEventDetailViewModel`, its `onChange` recording `eventChanges`) fades in when the fetch answers, a gone
  event gets an `EmptyStateView` ("This event is no longer available") and any other failure `loadFailed` with
  Try again; the destination's `context` is handed to the detail, so a loader behind a room's info button offers
  no Open chat. The inline title and `.hidesTabBarOnCompact()` (2026-11-24) are `LoaderScreen`'s.
- `EventDraftForm<Model: EventDraftEditing>` (`lily/Features/Events/Views/EventDraftForm.swift`):
  `@Bindable var viewModel: Model`; a `Form` with game, where, players and details sections, whose contents are
  standalone views the sections recompose (2026-11-10, creation-wizard slice 1):
  `HostingGroupRow(lockedGroup:showsNoEligibleGroups:eligibleGroups:selection:)`
  (`lily/Features/Events/Views/HostingGroupRow.swift:HostingGroupRow`, the one group row of the event and tournament
  forms: a read-only `LabeledContent` for a locked group or no eligible group, else a `Menu` over a `Picker` of the
  eligible groups whose label is the whole row — a `LabeledContent` title in ink with the value and `menuChevron`
  mark in `.secondary` — so a tap anywhere across the row opens the choice (the owner's fourth round, 2026-11-11);
  every shape under `AccessibilityIdentifiers.createGroup`),
  `EventPlayersFields<Model: EventDraftEditing>` (`EventPlayersFields.swift`: the segmented `PlayerLimit` picker
  `createPlayerLimit` and the capacity `Stepper` `createCapacity`, shown only while `draft.playerLimit.hasCapacity`,
  over `viewModel.capacityRange`) and `EventDetailsFields<Model: EventDraftEditing>` (`EventDetailsFields.swift`: the
  description and looking-for fields, `SkillLevelPicker` under `lilyMenuPicker()` and the price row over
  `PriceAmountField` with the inline currency menu, `currencySelection: $draft.currencyCode`, 2026-11-11; each
  leavable field wears the shared `OptionalMarker` below it since 2026-11-13, the seventh round — the level picker
  stays unmarked, its "Any level" value already says it) and the shared optional finish-time control
  (`EventFinishTimeControl.swift:EventFinishTimeControl`, 2026-11-11: the add affordance `create-ends-at-add` — an
  ink `lilyTextButton` with the accent on its plus mark alone, per the small-accent-text rule (the round-3 review,
  2026-11-11) — the shared `OptionalMarker` below the add row (2026-11-13, the seventh round), the
  "Finish time" picker `create-ends-at` floored at the start, the clear button `create-ends-at-remove`; the
  wizard's When page composes the same control, so edit parity holds); headers and first-issue footers stay in the
  form. The game section's type control (2026-11-15) is the compact `EventTypeCompactPicker`, captioned by itself
  since 2026-11-26 (it was `CaptionedControl` over it; the picker owns its whole `Form` row, whose identity folds
  with it — `Core/UI/Components`)
  (`lily/Core/UI/Components/EventTypeCompactPicker.swift:EventTypeCompactPicker`): the `draft-type-search` field, the
  top three types plus the current choice, and the `draft-type-expand` "See all" chip — the flat 34-chip flow stays
  with the other `EventTypeChips` callers (the filter sheet, the group form, Discover's panel); walked by
  `LilyEventEditTests.testEditTypePickerSearchesTheFullListAndExpands`. The form also carries a belt for the
  extracted suggestion machinery: `.onChange(of: focusedField)` on the `Form` itself clears `suggestions` whenever
  the focused field is not `.locationName` — a `Form` culls off-viewport rows, so `PlaceNameField`'s row-level clear
  is not mounted then; the belt is idempotent with it. A still-focused name row scrolled off-viewport and back
  restarts `.task(id: name)` with an unchanged name (one duplicate geocoder search per remount), accepted as a
  bounded cost (`docs/notes/events.md`, 2026-11-10).
- `EventDraftSheet<Model: EventDraftEditing>` (`lily/Features/Events/Views/EventDraftSheet.swift`): `viewModel`,
  `title`, `submitTitle`, `errorCenter`; wraps Core's `DraftSheet` around `EventDraftForm`. `EditEventSheet` (`EditEventSheet.swift`:
  `EditEventViewModel`, `ErrorCenter`) is its titled use — creating walks the wizard since slice 3 (2026-11-11), and
  `CreateEventSheet` is deleted.
- `CreateButton` (`lily/Features/Events/Views/CreateButton.swift`): `onCreate: (CreationKind) -> Void`; the
  floating "+", a menu again since the owner's third design round (2026-11-11): one item per kind
  `CreationWizardPolicy.kindsOffered(flags: .current)` leaves (the per-kind "New ..." titles with the
  `addEvent`/`groups`/`tournament` symbols), each reporting its kind so the wizard opens seeded on that kind's Name
  step; a single offered kind (Release) collapses it to a plain one-tap event button. The unchanged `events-create`
  identifier and `Events.Create.menu` VoiceOver label stay on the control.
- `EventDraftForm+Place.swift` (2026-11-06; recomposed 2026-11-10 from the extracted place parts, slice 1 of the
  creation-wizard plan): the Where section, split out for the form's file limit; the stored state (`suggestions`,
  `focusedField`) stays in `EventDraftForm.swift`. `whereSection` composes, in the pixel-pinned pre-extraction order,
  `PlaceNameField` (the suggesting init, wired `focus: $focusedField, equals: .locationName`,
  `query: { viewModel.draft.placeSuggestionQuery }`, `search: { await viewModel.placeSuggestions(for: $0) }`),
  the optional `detailRow` (`PlaceDetailField` over `OptionalMarker` — below the field since 2026-11-13 —
  `create-location-detail`; 2026-11-12),
  `PlacePickerRow` under `AccessibilityIdentifiers.createPickOnMap` (handed `draft.placeChosen`), then
  `suggestionRows`; the footer surfaces `.placeMissing`/`.placeNotChosen`/`.locationNameTooLong`, else `whereHint`. `pickedCoordinate` is the
  map row's binding, its setter `viewModel.draft.pickSpot($0)` (a non-nil spot becomes the user's: `spotPickedOnMap`,
  `suggestedName = nil`); `suggestionRows` is `PlaceSuggestionRows(suggestions:pick:)`, the pick
  `viewModel.draft.apply(suggestion)` (name, spot and `suggestedName` at once) then clearing the rows and the focus.
- `PlaceNameField<Field: Hashable>` (`lily/Features/Events/Views/PlaceNameField.swift:PlaceNameField`, extracted
  2026-11-10 so the event form and the creation wizard's place pages compose the same parts in either order): the
  place name `TextField` row. Plain inits `init(name:placeholder: = AppBranding.Events.Create.locationNamePlaceholder,
  identifier:, focus: FocusState<Field?>.Binding, equals:)` and, `where Field == Never`, the same without focus (the
  name row inside `PlaceFields`); the suggesting inits (both focus shapes) add `suggestions: Binding<[PlaceSuggestion]>`,
  `query: () -> String?` and `search: (String) async -> [PlaceSuggestion]` and own the machinery: a debounced
  `.task(id: name)` (`AppConfig.Events.placeSuggestionDebounce`, 300 ms) asks only while the field is focused and
  `query()` is non-nil (clearing the rows otherwise), and after the await drops the answer unless the task is live,
  the field is still focused and `query()` still equals the query asked (the geocoder's completer and searches ignore
  cancellation, so a
  late answer would otherwise put rows back under a left field or right after a pick); an `onChange` of the focus
  clears the rows when the field is left. Focus crosses views only as a `FocusState<Field?>.Binding` plus `equals:`
  (never a plain `Binding`); given none the field owns a private `@FocusState`. The suggestions array is the
  composing view's state, because the rows may render anywhere relative to the field.
- `PlaceSuggestionRows(suggestions: [PlaceSuggestion], pick: (PlaceSuggestion) -> Void)` (same file): the geocoder's
  places for the typed name, identical wherever a caller puts them (titles in `Color.primary`, the glyph on the
  button's accent tint; the rows hold semantic styles only, since a generated asset colour stored in them crashed the
  list diff, see `docs/notes/events.md` 2026-11-06; identifiers `AccessibilityIdentifiers.createPlaceSuggestion(index)`;
  the `ForEach` keys by `PlaceSuggestion.id`, which includes the coordinate). What a pick does stays with the caller,
  who owns the suggestions and the focus.
- `PlaceDetailField(detail: Binding<String>, identifier:)` (`PlaceDetailField.swift`, 2026-11-12): the optional
  detail line under the address (apartment, floor, entrance; placeholder
  `AppBranding.Events.Create.locationDetailPlaceholder`), the bare field — callers stack `OptionalMarker` below it
  (one placement everywhere since 2026-11-13, the seventh round). Its text joins the stored name through
  `PlacePickingDraft.composedLocationName` and is never judged as the
  place itself. The round-5 scroll mark (`revealMark`, 2026-11-12) was removed the same day, sixth round: the
  wizard's place pages no longer scroll when suggestions appear, so the field carries no `.id` of its own.
  `PlaceFields` gains `detail: Detail?` (binding plus identifier; `nil` keeps a form without the line,
  the match schedule), `placeChosen: Bool = true` and `nameMarked: Bool = false` (the shared marker below the name
  field exactly while the caller's rules make the place optional — the group form's private visibility, 2026-11-13),
  passed through to `PlaceDetailField` and `PlacePickerRow`;
  `PlacePickerRow(coordinate:placeChosen: = true)` carries the round-5 label rule — `orPickOnMap` ("Or set the spot
  on the map") with "Not set" until `placeChosen`, `pickOnMap` with "Spot set" after — so a proposed spot never
  reads as a choice (2026-11-12).
- `EventFilterButton` (`lily/Features/Events/Views/EventFilterButton.swift`): `viewModel: EventListViewModel`
  (and, since 2026-12-13, `isPresented: Binding<Bool>`, the screen's flag, so the section that says the filter
  is on opens the same sheet); a
  toolbar button presenting `EventFilterSheet` (`EventFilterSheet.swift`: `viewModel`, `onDone`) as a `lilyFormSheet()`
  (full screen on the iPhone, like the create forms; a dropdown popover before 2026-11-05); its label is
  `FilterButtonLabel(title:, activeCount: viewModel.filter.activeCount)` since 2026-12-10
  ([Components](../../../Core/UI/Components/EGM.md); a `Label` with the filled or the outline glyph before): the
  glyph fills in the accent and the number of criteria away from the default stands beside it while the filter
  narrows anything; the VoiceOver value on the button, one `filterPanelOpened`/`filterPanelClosed` pair per
  sheet session.
- `EventsMapView` (`lily/Features/Events/Views/EventsMapView.swift`): `init(viewModel: EventListViewModel,
  panelReach: Binding<CGFloat>, host: EventsMapHost, showsFilterLine: Bool = true)` (the last parameter is
  `showsActiveFilter` since 2026-12-13) (2026-12-05; `isPanelUp:
  Binding<Bool>` on 2026-12-04, and
  before that `trailingInset: CGFloat = 0`, room kept free beside the selected cards for a floating button;
  `showsFilterLine` 2026-12-10):
  `panelReach` tells the screen how far up from the bottom of the safe area the selected pin's panel reaches,
  zero with none, for a screen that floats something where the panel stands; `host` is what the panel needs
  from that screen; `showsFilterLine` is whether the map itself says the filter is on, off where the list
  stands beside the map and already says it (the wide layout's pane);
  `EventMapPin(symbolName: String, isSelected: Bool, count: Int = 1, selectionAnimation: Animation? = nil)`
  (`lily/Features/Events/Views/EventsMapView.swift:EventMapPin`; the glyph is its member's, the sport of a game or
  the trophy of a tournament, where it took `type: EventType` before tournaments joined the map on 2026-12-04;
  over 1 it wears the count on an accent badge,
  `DesignTokens.Layout.mapPinBadgeInset`); its private `selectedStackPanel` draws
  `EventMapPanel(stack:events: viewModel, host:onDismiss:)`, whose `onDismiss` clears the selection,
  moving in from the bottom with a fade and leaving by a fade alone (`panelTransition`)
  (`lily/Features/Events/Views/EventsMapView.swift:EventsMapView`).
- `EventsMapHost(dependencies: AppDependencies, tournaments: TournamentListViewModel?, present: (ExploreSheet) ->
  Void)` (`lily/Features/Events/Views/EventsMapHost.swift:EventsMapHost`, 2026-12-04; a fourth member since
  2026-12-13, `openFilter: () -> Void`, which shows the filter's form as the toolbar's button does): what the events map needs
  from the screen it stands on: the makers behind its panel, the tournaments that stand on the map beside the
  games (the public ones taking entries; `nil` in a build without tournaments), and the screen's one sheet slot
  for what the panel asks to present (sign-in, the invite sheet).
- `EventMapPanel(stack: EventMapStack, events: EventListViewModel, host: EventsMapHost, onDismiss: () -> Void)`
  (`lily/Features/Events/Views/EventMapPanel.swift:EventMapPanel`, 2026-12-04; the list parameter was `listing`
  until tournaments joined the same day): the panel for the selected spot of the map, one game or tournament to
  a page. With several on the spot the pages stand side by side, the next one's edge showing, so a sideways
  drag, the steps in each page's heading or a tap on that edge goes from one to the other (2026-12-10, the
  owner's "it's not intuitive at all that several events were selected"; one page at a time with the heading's
  steps alone before). Private state: `shownID: MapEntry.ID?` (the entry on the shown page; since 2026-12-18
  `selection: MapPanelSelection`, seeded in an `init` of the panel's own, see that date in Invariants),
  `isExpanded` and
  `axisLock: DragAxisLock` (2026-12-10, which way a drag on the panel set off, shared by the row and the pages).
- `MapPanelPagesRow<Pages: View>(count: Int, shown: Int, first: Int, axisLock: DragAxisLock, onShow: (Int) ->
  Void, pages:)`, the last a `@ViewBuilder` closure the `init` runs at once
  (`lily/Features/Events/Views/MapPanelPagesRow.swift:MapPanelPagesRow`, 2026-12-10): the pages of the map's
  panel in one row and what moves between them, a sideways drag and a tap on the edge a neighbour shows;
  `count` is how many stand on the spot, `shown` the index of the shown one, `first` the index of the first
  page drawn, and `onShow` is asked for the index to show next.
- `MapPanelPagesLayout(count: Int, shown: Int, first: Int, pull: CGFloat)`, a `Layout`
  (`lily/Features/Events/Views/MapPanelPagesLayout.swift:MapPanelPagesLayout`, 2026-12-10): lays the drawn
  pages in one row by `MapPanelPaging` ([Models](../Models/EGM.md)); `pull` is the finger's sideways travel
  while it pages.
- `EventMapPanelPage(event: SportEvent, listing: EventListViewModel, isExpanded: Binding<Bool>, chrome:
  MapPanelChrome)`
  (`lily/Features/Events/Views/EventMapPanelPage.swift:EventMapPanelPage`, 2026-12-04): one event in the panel, a
  `PullUpPanel` ([Components](../../../Core/UI/Components/EGM.md)) whose summary, details and actions it fills. It
  owns an `EventDetailViewModel` in `@State`, made in `init` through
  `chrome.host.dependencies.makeEventDetailViewModel(for: event, onChange: listing.replace)`, and its `distance` is
  `listing.distanceText(for: event)`, read in `init`.
- `MapPanelChrome(host: EventsMapHost, onDismiss: () -> Void, pager: MapPanelPager?, axisLock: DragAxisLock?)`
  (`lily/Features/Events/Views/MapPanelChrome.swift:MapPanelChrome`, 2026-12-04; nested as
  `EventMapPanelPage.Chrome` until the tournament's page needed it too): what a page of the map's panel takes from
  the panel and the map around it; `pager` is the steps between the things standing on the spot, `nil` for a spot
  with one; `axisLock` (2026-12-10) is which way a drag set off, shared with the row that pages the spot's
  things, which each page hands its `PullUpPanel`, and `nil` for a spot with one, whose panel reads every drag.
- `MapTapGesture(onTap: (CGPoint) -> Void)` (`lily/Features/Events/Views/MapTapGesture.swift:MapTapGesture`,
  2026-12-04): a `UIGestureRecognizerRepresentable` whose recognizer reports a tap's place in the
  space of the view it is on as the finger lifts; `static isOnAControl(_ view: UIView?) -> Bool` is the touch
  filter (a `UIControl`, or MapKit's `MKUserTrackingButton`, `MKCompassButton`, `MKScaleView`,
  or any view inside one). Three more statics since round 4 of 2026-12-04:
  `isMapSelectionTap(_ recognizer: UIGestureRecognizer) -> Bool`, whether a recognizer is one of MapKit's single
  taps that select and deselect; `isOnMapFurniture(at point: CGPoint, in map: MKMapView) -> Bool`, whether a
  point of a map lies on the "Legal" link or the logo, the views MapKit lays over the map that take no touches of
  their own; and `enclosingMap(of view: UIView?) -> MKMapView?`, the
  `MKMapView` a view sits in. The recognizer is `MapTapRecognizer`
  (`lily/Features/Events/Views/MapTapGesture.swift:MapTapRecognizer`), a `final class` over `UIGestureRecognizer`
  with no members of its own to call: one finger down and up again that never travelled further than
  `DesignTokens.Layout.tapSlop` (a `UITapGestureRecognizer` until a short pan read as a tap, later on
  2026-12-04; the token was `mapTapSlop` until the text buttons' recognizer shared it the same day). Its
  delegate is the nested `MapTapGesture.Coordinator`
  (`lily/Features/Events/Views/MapTapGesture.swift:MapTapGesture.Coordinator`): simultaneous recognition, the
  touch filter (the controls and, since round 4 of 2026-12-04, the map's furniture) and, since the same round,
  the rule that MapKit's selecting tap waits for this recognizer to fail.
- `EventLocationMap(location: EventLocation, symbolName: String, identifier: String =
  AccessibilityIdentifiers.eventDetailMap)` (`lily/Features/Events/Views/EventLocationMap.swift`; it took `event:
  SportEvent` until 2026-12-06, when slice Y2 of the coaches plan gave it a place and a pin glyph instead of an
  event so that a coach's page draws the same card: `EventDetailView` passes `location: event.location, symbolName:
  event.type.symbolName` and keeps the default identifier, `CoachPlaceSection` of `lily/Features/Coaches/Views`
  passes the coach's place (`Coach.place`), the symbol of the coach's first sport
  (`DesignTokens.Symbols.pickedLocation` for a coach who lists none) and `coachMap`): the spot pinned
  (`EventMapPin`, selected look, the annotation titled `location.name`) at `AppConfig.Location.pickerRegionMeters`
  scale, `interactionModes: []`, height
  `DesignTokens.Layout.detailMapHeight`, clipped to `Radius.md`, identifier
  `AccessibilityIdentifiers.eventDetailMap` on an event's detail; drawn on the detail since 2026-11-05 (on the
  user's "I should be able to see the map too when opening an event"), and since 2026-12-10 inside the Details
  section, right under the facts card and above the People card (it stood last on the page, under People and
  About, until then). The same day the tournament's page, which had no map, began drawing the card the same
  way: `TournamentDetailView.detailsSection` passes the tournament's `location`, its sport's symbol and
  `AccessibilityIdentifiers.tournamentDetailMap` ("tournament-detail-map";
  [Tournaments Views](../../Tournaments/Views/EGM.md)). Since 2026-11-06 the whole card is a `Button` handing the
  spot to Apple Maps (`location.openInMaps()`, the `EventLocation.openInMaps()` of
  [Services](../Services/EGM.md) that the map's panel shares since 2026-12-04; a private copy before), wearing an
  "Open in Maps" chip at its bottom trailing corner, since the map itself does not pan. The `Map` is keyed by
  `.id(location.coordinate)`, because `Map(initialPosition:)` is read once per identity and the detail stays on
  screen through an edit (`EventDetailViewModel.accept`): a saved edit that moves the spot rebuilds the camera on the
  new spot. For VoiceOver the card is one `Button` element (no `.accessibilityElement(children: .contain)`, which made
  it a container), labelled `AppBranding.Events.openInMaps` (a Button, so one element with the button trait), the identifier
  (`eventDetailMap` on an event's detail) on that button.
- `LocationPickerView` (`lily/Features/Events/Views/LocationPickerView.swift`):
  `init(coordinate: Binding<Coordinate?>, drawsBackground: Bool = true)`; a map under a fixed pin.
  `drawsBackground: false` renders the same layout without the picker's own `ContentScreen`, for the creation
  wizard, whose shell already draws the flow's one aurora (2026-11-11; since 2026-12-07 the one caller that passes
  it is `WizardMapPage` of `lily/Features/Create/Views/CreationWizardView.swift`, the map page of the creation
  flow and of the become-a-coach flow alike); the edit forms' `PlacePickerRow` keeps the
  default and today's look, and so does the coach's profile editor
  (`lily/Features/Coaches/Views/CoachingEditorViews.swift`), which pushes the picker outside a wizard.
- `PlaceFields<Field: Hashable>` (`lily/Features/Events/Views/PlaceFields.swift`): `init(name:coordinate:
  placeholder: = AppBranding.Events.Create.locationNamePlaceholder, nameIdentifier:pickerIdentifier:
  focus: FocusState<Field?>.Binding, equals:)`, and `where Field == Never` the same without focus; the name row is
  `PlaceNameField` without its suggestion machinery (recomposed 2026-11-10, zero visual change).
  `PlacePickerRow(coordinate:)` (`PlacePickerRow.swift`) is the `NavigationLink` to the picker; its value is
  `Events.Create.spotSet`/`spotNotSet` (human copy since the 2026-11-10 design-judge round — the raw coordinates stay
  on the picker screen, `coordinateText` remaining only the wire's fallback name through `PlaceResolver`).
- Cards and rows: `EventCard(event:distance:)` (`EventCard.swift`), `EventCardList(events:distance:
  horizontalPadding: = DesignTokens.Layout.screenMargin, singleColumn: = false)` (`EventCardList.swift`),
  `EventFactsCard(event:)` (`EventFactsCard.swift`),
  `ParticipantRow(participant:isSelf:)` (`ParticipantRow.swift`), `SkillLevelPicker(selection: Binding<SkillLevel?>)`
  (`SkillLevelPicker.swift`).
- **2026-12-13, the filter's section and the type bubbles** (`docs/notes/events.md`, same date).
  `EventListView` keeps `@State var isFilterPresented = false` and `@State var listTop = ExploreListTop()`,
  reads `\.motion`, and has `func openFilter()` [`lily/Features/Events/Views/EventListView.swift:EventListView`,
  `lily/Features/Events/Views/EventListView+Content.swift:EventListView.openFilter()`]. `EventFilterButton(viewModel:
  EventListViewModel, isPresented: Binding<Bool>)` [`lily/Features/Events/Views/EventFilterButton.swift:EventFilterButton`].
  `EventsMapView.init(viewModel:panelReach:host:showsActiveFilter: Bool = true)`
  [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView`]. `EventsMapHost(dependencies:tournaments:present:openFilter:)`
  [`lily/Features/Events/Views/EventsMapHost.swift:EventsMapHost`]. `EventMapPin` keeps its signature
  [`lily/Features/Events/Views/EventsMapView.swift:EventMapPin`].

- **2026-12-25** (review finding LC-05). `LocationPickerView.init(coordinate: Binding<Coordinate?>, drawsBackground:
  Bool = true, confirmsOnDone: Bool = false)` (`lily/Features/Events/Views/LocationPickerView.swift:LocationPickerView.init`).
- **2026-12-26.** `[lily/Features/Events/Views/EventCardList.swift:EventCardList.onReachEnd]`: `var onReachEnd: (() ->
  Void)?`, called when the last card appears.

## Invariants

- Layout (`EventListView`): `EventListLayout.resolve(mode: layoutMode)`; the toolbar leads with the shared
  `ProfileCornerButton` at `.topBarLeading` (Explore's stack root; `lily/Features/Shell/Views`, 2026-11-07), the
  trailing items unchanged; `.switchable` draws one column with the
  create button floating over it and a segmented list/map `Picker` in the toolbar under
  `.sharedBackgroundVisibility(.hidden)`, its `content` wearing `.segmentFade(on: showsMapAlone)` so the list and
  the map cross-fade in place when the picker flips (2026-11-30; `lily/Core/UI/Layout/SegmentFade.swift`);
  `.sideBySide` draws the content column at
  `DesignTokens.Layout.exploreContentFraction` beside a permanent map pane (`accessibilityElement(children:
  .contain)` before `AccessibilityIdentifiers.exploreMapPane`) with no picker. The create button is always in
  the tree and rides above the map's panel (2026-12-05): `withCreateButton` puts
  `.ridesAbovePanel(reach: panelReachUnderCreateButton, in: floatingAreaHeight)` on `CreateButton`, before its
  trailing padding (`floatingButtonTrailingPadding`), the one padding the screen gives the button: the modifier
  rests it `floatingButtonBottomPadding` above the bottom edge itself, clear of the tab bar's capsule since
  2026-12-11 (`LilySmokeTests.testThePlusStandsClearOfTheTabBar`, `lilyUITests/LilySmokeTests+CreateButton.swift`)
  (`lily/Core/UI/Layout/FloatingButtonLift.swift:View.ridesAbovePanel(reach:in:)`,
  [Layout](../../../Core/UI/Layout/EGM.md)). `panelReachUnderCreateButton` is `mapPanelReach` while
  `showsMapAlone && !layoutMode.isRegular` and zero otherwise; `floatingAreaHeight` is the height of the
  `ZStack` the content and the button share, read by `onGeometryChange`. `onChange(of: showsMapAlone)` on the
  screen's `body`, beside the one for `presentation`, sets `mapPanelReach` to zero when the map leaves the
  screen: the map that told the reach is gone with its panel, and the next one starts with none. It stands on
  `body` and not on the "+", which a change of layout (an iPad window going from compact straight to wide) takes
  away in the same turn, the zero then never being written. So on a compact width, with the map as the whole
  content and its panel up, the "+" stands above the panel's top edge, `DesignTokens.Layout.floatingButtonPanelGap`
  (12 pt) from the edge to the button's layout box, about 9 pt of air as drawn, since on a phone the panel
  stands where the "+" floats: it rises with the panel, keeps above it as it is pulled up, comes down beside it
  as it folds, and comes down after it once it has gone. A page pushed over the map, or another tab, leaves the
  "+" where it is, the reach not being taken back when the map disappears. While it fits it is never hidden and
  a touch reaches it, so creating is as valid with a panel up as without. Where the room above the panel cannot
  hold it under the map's location button (`floatingButtonTopClearance`, 64 pt) it fades away, taking no touch
  until it is back in sight, and comes back when there is room; a faded `Menu` stays in the accessibility tree
  (`.accessibilityHidden(true)` does not take it out). The screen itself puts no opacity, hit-testing or
  animation on the button. Before: on 2026-12-04 the "+" was taken out of the tree on an opacity transition
  while the panel was up, and from round 4 of that day faded in place under `hidesCreateButton`. The owner saw
  it blink on the phone (iOS 27) both ways, and a frame-by-frame cut of the phone's recording showed the fade
  itself steady: what blinks is the corner, where the panel's red Join and round Directions button leave and a
  round red "+" arrives a frame later (`docs/notes/events.md`, 2026-12-05). On a regular width the panel is a
  column at the leading edge and the two never meet, so the "+" stays where it rests; in `.sideBySide` it is
  over the content column whatever the pane's panel does, and the pane's map is handed `panelReach:
  .constant(0)`, nothing floating over it, and since 2026-12-10 `showsFilterLine: false`, the list beside it
  already saying that the filter is on
  (`lily/Features/Events/Views/EventListView.swift:EventListView.withCreateButton`,
  `EventListView.panelReachUnderCreateButton`, `EventListView.mapPane`, `EventListView.body`).
- `listContent` (`EventListView+Content`) switches on `viewModel.screenState` (the view model's own
  `EventListScreenState`, see [ViewModels](../ViewModels/EGM.md)): `.loading` an invisible `LoadingSpace` (a
  `ProgressView` until 2026-12-10), `.failed` / `.empty` / `.filteredOut` an `EmptyStateView` (filtered-out offers
  `viewModel.showEverything`), `.list` the title and `EventCardList(events: viewModel.visibleEvents, distance:
  viewModel.distanceText)`. Each state has its own `refreshableScroll`, so a state change starts the scroll
  afresh, and the whole switch wears `.arrivalFade(on: viewModel.screenState)` (2026-12-10;
  [Layout](../../../Core/UI/Layout/EGM.md)): one state fades into the next, keyed by the state alone, so rows
  that change under `.list` swap nothing; `showsMapAlone` replaces it all with the map
  (`lily/Features/Events/Views/EventListView+Content.swift:EventListView.listContent`).
- The column of Explore's list (2026-12-10, `refreshableScroll`): one `VStack(alignment: .leading, spacing:
  Spacing.xl)` in the `ScrollView` whose plain children are, in order, `FilterLineBar(text: line, onReset:
  viewModel.resetFilter)` (`ActiveFilterSection(text:onOpen:onReset:)` since 2026-12-13, see that date at the
  end of this section) only while `viewModel.filterLine` is set, the caller's `header()` (Explore's
  carousels) and the state's content, so what draws nothing leaves no gap. The line is the first thing on the
  page, plain at the page's margin, and scrolls with it; its Reset is `resetFilter`, the defaults, which
  reports itself. The stack names its own coordinate space and the content reports where it starts in it
  (`onGeometryChange` of its frame's `minY` in that space, which scrolling does not move) into `stateTop`
  (`listTop.minY` since 2026-12-13).
  `stateSlot` centres the wait or an empty state in what the screen leaves under that: a clear floor of
  `max(0, length - stateTop)` of the scroll's height (`containerRelativeFrame(.vertical)`) with the state in a
  `readableColumn()` over it, so the state reads as the screen's with the line and the header in view and
  stands clear of the tab bar at rest; a state taller than the room left keeps its own height and scrolls into
  view. Until 2026-12-10 the floor was reckoned from the header's measured height, `headerHeight`, plus the
  stack's spacing; the list's part is now placed by where it starts, whatever stands above it
  (`docs/notes/events.md`, 2026-12-10). Pull-to-refresh runs `refreshHeader()` and then `viewModel.load()`
  (`lily/Features/Events/Views/EventListView+Content.swift:EventListView.refreshableScroll`,
  `EventListView.stateSlot`).
- Triggers (`EventListView`): `.task(id: dependencies.eventChanges.version)` → `loadIfStaleNearTheUser()`;
  `scenePhase` becoming `.active` → `refreshUserLocation()`; `presentation` change → `presentationChanged(to:)`;
  `showsMapAlone` turning false → `mapPanelReach = 0` (2026-12-05);
  `navigation.pendingCreate` (with `initial: true`) → `consumePendingCreate()`, which applies
  `CreateIntentPolicy.decide` and clears `pendingCreate` when consumed.
- `presentForUser` routes the "+"'s request through `CreateIntentPolicy.sheet(for:isSignedIn:)`: a guest gets
  `.signIn`, logged at info under `.auth`. The wizard case (2026-11-10, creation-wizard slice 2; every kind since
  slice 3, 2026-11-11) presents `CreationWizardView` over
  `dependencies.makeCreationWizardModel(seed:onCreatedEvent:onCreatedGroup:onCreatedTournament:)` — a created game
  lands in the list (`viewModel.add`) and opens through `navigation.open(event:)` (the fourth round, 2026-11-11),
  a created group opens through `navigation.open(group:)`, a created tournament
  records `tournamentChanges` and opens: hosted by the shared `creationWizardPresenter` modifier since 2026-11-14
  (`lily/Features/Create/Views/CreationWizardPresenter.swift`; `ExploreSheet: WizardPresentable`) — a full-screen
  cover on a compact width, a `lilyFormSheet()` sheet otherwise, over the one `presentedSheet` so a width-class
  change mid-flow re-hosts the flow; the model is cleared only after a real dismissal (the presenter's guard runs
  `wizardDismissed()` only when `presentedSheet` is nil, never on a re-host), which also books the flow's close
  (`noteClosed()`, the abandoned log, before the model is dropped), and the wizard mounts its own popup and
  dismissal rules, so the presenter adds sizing only. The detail destination is built with `onChange: viewModel.replace`.
- `presentFromMap(_:)` (2026-12-04) is the map panel's way to the same slot, handed over as `mapHost.present`: it
  does nothing while `presentedSheet != nil` (one sheet at a time) or for a wizard item (`sheet.isWizard`; only
  the "+" makes the wizard's model), logs a `.signIn` at info under `.auth`, then sets `presentedSheet`.
  `sheetContent(for:)` draws `SignInSheet` for `.signIn`, for `.inviteToEvent(id)`
  `InvitePeopleSheet(viewModel: dependencies.makeEventInvitePeopleViewModel(for: id), errorCenter:)` and for
  `.inviteToTournament(id)` the same sheet over `dependencies.makeTournamentInvitePeopleViewModel(for: id)`;
  `.wizard` never reaches it (`lily/Features/Events/Views/EventListView+Content.swift:EventListView.presentFromMap`,
  `EventListView.sheetContent(for:)`). `mapHost` is `EventsMapHost(dependencies:, tournaments:, present:
  presentFromMap)`, whose `tournaments` is `dependencies.lists.exploreTournaments` while
  `AppConfig.FeatureFlags.tournaments` and `nil` otherwise: the list Explore's carousel shows, so the map asks the
  backend for nothing of its own (`lily/Features/Events/Views/EventListView.swift:EventListView.mapHost`).
- Detail (`EventDetailView`, 2026-11-27): the pinned bar mounts only when `barPrimary != .none` — a join/leave
  control, the chat or the invite is offered (2026-12-01; `permissions.showsActionRow || participation != .hidden`
  before, which also mounted a bar for a host with neither chat nor invite, for the notice alone) — so a guest on
  a started game gets none; in it the chat icon shows under `canOpenChat &&
  barPrimary != .chat` (`event-action-chat`, running `openChat()` in a `Task`), the invite icon under `canInvite &&
  barPrimary != .invite` (`event-action-invite`, presenting the invite sheet), both `lilyGlassIconButton()`, and `participationControl`
  switches on `viewModel.participation`: `.hidden` and `.hosting` nothing, `.join` a prominent `AsyncButton` →
  `join()`, `.leave` a glass `AsyncButton` → `leave()`, `.full` a prominent `AsyncButton` with no action, so
  disabled (none of the three draws a spinner or dims in flight, the view model's `isBusy` guarding the second tap;
  spinnerless `BusyButton`s 2026-11-28, `AsyncButton`s since 2026-11-29). Since 2026-11-30 the primary slot follows
  `DetailBarPrimary(offersAction: participation.offersAction, canOpenChat:, canInvite:)`
  ([Components](../../../Core/UI/Components/EGM.md)): `.action` draws `participationControl`, `.invite` draws
  `inviteButton` (a prominent "Invite" under `event-action-invite`, for a detail opened from its chat, where no
  chat is offered) and `.none` nothing; `.chat` (nothing to join or leave: the host, a player of a game that
  started; see [Models](../Models/EGM.md)) means
  the primary slot holds `openChatButton` — a `lilyProminentButton()` labelled
  `DetailBarPrimaryLabel(title: AppBranding.Groups.openChat, systemImage: DesignTokens.Symbols.chat)` under the
  circle's own `event-action-chat` identifier, running the same `openChat()` — and the circle of whichever action took the slot is not
  drawn, so the action is never in two slots. The host's line is the header's `status` chip
  (`AppBranding.hostingNotice` exactly while `participation == .hosting`, `nil` otherwise) since 2026-12-01, and the
  bar passes no notice (the bar's `notice`, centred above the buttons, 2026-11-30; a `DetailBarNotice` in the
  primary slot before that). The bar's mount (`barButtons`, the `if barPrimary != .none`) sits inside `actionBar`'s `.detailMorph(on:)`
  (2026-12-01), so the bar fades when it comes or goes; it is keyed on a private `Equatable` `BarKey`
  (`viewModel.participation` plus `EventPermissions`) and the two icon circles `.detailBarIconTransition()`, so a
  landed write cross-fades the primary (Join into Leave) and scales the circles in and out as the layout slides;
  the scroll content wears `.detailMorph(on:)` too, keyed on a private `ContentKey` (the event plus
  `viewModel.participants`), so the cards' reshuffle (the People stack growing, the capacity panel) slides instead
  of snapping (2026-11-29). The header's caption is the start in `LilyTheme.DateStyles.dateTime`, joined with
  `AppBranding.Events.until(_:)` when `endsAt` is set (the time alone on the start's own day, the full date
  otherwise; the facts card's line until 2026-11-27). The People card is one `PeopleSummaryRow` (`people-row`;
  the Hosting and Going pair until 2026-11-28) opening `EventPeopleDestination` only while `showsParticipants` (names are
  members-level information, so a guest's row is plain); its title is `AppBranding.People.hostedBy(name:)` over the
  host's name through
  `Tombstone.displayName(event.hostName, deleted: event.deleted)` (2026-11-07) with the tombstone as `titleMark`
  for a deleted host, its caption `People.going(_:)` of `max(event.participantCount - 1, 0)` — the event's own
  count minus the host, so it matches the pushed Going section and is right before the roster has answered — and
  its stack `[host] + goingNames`, the joined non-host names behind the host (since 2026-12-22 the private
  `going`, the joined non-host participants, gives the stack their names and, by the same places, their photos:
  `photos` is the host's `avatar` as the roster names it, `nil` until the roster has answered, followed by
  `going.map(\.avatar)`; `EventDetailView.swift:EventDetailView.going`). The toolbar item, `EventMenu`, shows
  only when `canEdit`, so nobody but the host has the menu (its one item sets `isEditing`; the Edit text button it
  replaced 2026-11-29 was gated the same way); `.task` calls `recordViewed()` then
  `loadParticipants()`.
- People list (`EventPeopleView`; nothing spins since 2026-12-10): the Hosting section is drawn whenever
  `viewModel.hosting` is not empty, which is from the first frame for an event that names its host (the view
  model stands the event's own host in until the list answers), the event's tombstone flag marking that row
  (`deleted: viewModel.event.deleted`: no link, the placeholder name); an event that names no host shows the
  section once the list did. The Going section wears `.arrivalFade(on: viewModel.hasLoaded)`: before a fetch
  answered it draws nothing (no rows, and no "nobody going yet", which would be a guess), and when the first
  answer lands the rows, or the `nobodyGoingYet` line, fade in; `hasLoaded` never goes back, so later loads
  swap nothing. The fade is on the section alone: the screen's `.task`, which loads, stands outside it
  (`lily/Features/Events/Views/EventPeopleView.swift:EventPeopleView.body`, `EventPeopleView.goingSection`).
- Loader (`EventLoaderView`, 2026-12-10): the detail is built in `LoaderScreen`'s `detail` closure only while
  `viewModel.event` is set, with `makeEventDetailViewModel(for:context:)` and an `onChange` that records
  `dependencies.eventChanges`, as the Chats stack's own `SportEvent` destination does; `gone` is
  `EmptyStateView(symbolName: Symbols.game, title: AppBranding.Events.unavailable, message:
  AppBranding.Groups.unavailableMessage)` and `failed` `EmptyStateView.loadFailed` with
  `AppBranding.Groups.tryAgain` running `viewModel.load()` in a `Task`. The screen's one `.task` is
  `viewModel.loadIfNeeded()`, on the `LoaderScreen` and so outside its fades: a return from a pushed screen
  finds the event loaded and asks for nothing, and a reload keeps the phase `.arrived`, so the detail on screen
  is neither rebuilt nor faded (`lily/Features/Events/Views/EventLoaderView.swift:EventLoaderView.body`).
- Form (`EventDraftForm`): each section footer shows the first matching `viewModel.issue(for:)`: game
  `.titleMissing` / `.titleTooLong` / `.startsAtTooSoon` / `.endsBeforeStart`, where `.locationNameMissing` / `.locationNameTooLong` /
  `.coordinateMissing`, players `.capacityOutOfRange` / `.capacityBelowParticipants`, details
  `.descriptionTooLong` / `.lookingForTooLong` / `.priceUnreadable` / `.priceOutOfRange`. The date picker is
  bounded below by `viewModel.earliestStart`; the capacity `Stepper` appears only when
  `draft.playerLimit.hasCapacity`, over `viewModel.capacityRange` (both in `EventPlayersFields`); the group row shows
  when `showsGroupRow`, rendered by the shared `HostingGroupRow` (the read-only `lockedGroup`, read-only "No group"
  when `explainsNoEligibleGroups`, else the full-width `Menu` row over `eligibleGroups`, value and
  chevron in `.secondary` and the whole row the tap target — the fourth round, 2026-11-11), and `EventDetailsFields`' `SkillLevelPicker` (a
  default-styled `Picker` that a `Form` draws as a menu) is styled by `lilyMenuPicker()` the same way; the title's
  submit moves focus to the location name; the price is typed as `draft.priceText` through `PriceAmountField`.
- `PriceAmountField` (`lily/Features/Events/Views/PriceAmountField.swift`): `init(text: Binding<String>, placeholder:,
  currencyCode:, label:, identifier:, currencyIdentifier:, currencySelection: Binding<String>? = nil,
  focus: FocusState<Bool>.Binding? = nil)`; an `HStack` of a
  trailing `.decimalPad` `TextField` at `DesignTokens.Layout.priceFieldWidth` (focused through `focus` when given,
  with `label` as its accessibility label and `identifier`) and `Price.symbol(for: currencyCode)` in `.secondary`,
  `fixedSize()`, under `currencyIdentifier`. Given `currencySelection` (2026-11-11) the symbol becomes a compact
  `Menu` under the same identifier — a `Picker` titled `AppBranding.Settings.currency` over
  `AppConfig.Currency.offered` (led by the current code when an edited event carries one no longer offered), each
  option `AppBranding.Settings.currencyChoice(code:name:)`, the label the symbol with an a11y-hidden
  `DesignTokens.Symbols.currencyMenu` mark in `.secondary` — the wizard's Details page and the edit form pass
  `$draft.currencyCode`, the filter's cap stays the read-only fact. The one decimal-pad price field: the form's
  price row (no focus binding) and the filter sheet's cap (focused by the capsule's tap through `isPriceFocused`).
- `CreateButton`: the menu's items come from `CreationWizardPolicy.kindsOffered` — never this view's own flag
  logic beyond that call; one offered kind draws the plain one-tap button (2026-11-11). The `Menu` wears the
  automatic menu style (2026-11-27: `.menuStyle(.button)` washed the whole open platter accent-red the instant an
  outside tap dismissed it, before it shrank — the owner's report; the default fades the menu out in place while the
  red circle fades back, both directions smooth on film).
- Filter (`EventFilterSheet`, reworked 2026-11-26): a `NavigationStack` over a `Form` (sections: type, distance,
  attendees, time of day; level, dates and open spots — the price section is gone), title "Filters" inline, Done in
  `confirmationAction` (closes only; every change applies at once); every change goes through
  `viewModel.updateFilter`, `toggleType`, `toggleTime` or `clearFilter`;
  Reset (`lilyToolbarTextButton()`, top bar leading) shows only while `filter.isActive`; the type section is
  `EventTypeMultiCompactPicker` (2026-11-26: search, the head of the list plus the selection, "See all" and "Show
  less" — `Core/UI/Components`), so the 34 chips no longer open as a wall; the open-spots `Toggle` carries
  `Filter.openSpotsFootnote` under it (`openSpotsRow`, 2026-11-26: what the switch hides); distance is a `Slider`
  (`filter-distance`) over `AppConfig.Events.filterRadiusRangeKilometers` (5...150 km) stepping
  `filterRadiusStepKilometers` (5), its value labelled through `roadText()` beside it, a kept "anywhere" (`nil`)
  shown at the far end, and the whole row replaced by a note while `userLocation == nil`; attendees are one-floor
  chips over `filterAttendeeChoices` (2, 5, 10, 20; `filter-attendees-any` / `filter-attendees-<n>`, re-tapping the
  chosen floor lifts it); times of day are multi-select chips (`filter-time-any` / `filter-time-<raw>`); dates on
  proposes `DateWindow.proposal()`, each end edited as whole days through `DateWindow.days(from:to:)`. `EventFilterButton` reports the sheet's presentation as `filterPanelOpened()` /
  `filterPanelClosed()`.
- Map (`EventsMapView`): opens on `MapFraming.initialRegion(userLocation:radiusMeters: filter.maxDistanceMeters)` or
  `.userLocation(fallback: .automatic)`; a later position recentres once unless the user panned (`hasCenteredOnUser`,
  `position.positionedByUser`); the pins stand for `viewModel.visibleEvents`, then
  `viewModel.narrowed(host.tournaments?.visibleTournaments ?? [])` (tournaments on the map since 2026-12-04, the
  events alone before; narrowed since 2026-12-10): the filter is Explore's, so its sports and its radius narrow
  the tournaments' pins as they narrow the games, and the rest of its criteria, a game's own, hide no
  tournament ([Models](../Models/EGM.md), `EventFilter+Explore`; from 2026-12-04 until then the filter never
  narrowed a tournament's pin, which the owner reported: "I filtered by football but still see the Ping pong
  tournament on the map"); a selection whose stack is gone (the filter hid it, or a reload regrouped the
  pins) is dropped, through `onChange(of: stacks.map(\.id))`. Since what the filter leaves out is not on the
  map, the map says the filter is on (2026-12-10): `filterLine`, an overlay of the `Map` at its top leading
  corner, is `FadingPresence(isShown: showsFilterLine && viewModel.filterLine != nil, animation:
  .easeInOut(duration: Duration.fast))` around `FilterLineBar(text:, onReset: viewModel.resetFilter, floats:
  true)` (since 2026-12-13 `activeFilter`, around `ActiveFilterSection(text:onOpen: host.openFilter, onReset:,
  floats: true)` no wider than `Layout.activeFilterFloatingMaxWidth`), padded `Layout.mapPanelMargin` (8) leading, `Spacing.sm` at the top and `Layout.mapControlsReserve`
  (64) trailing, the room that keeps it clear of the map's own location button in the other corner. It is the
  map's overlay and not the screen's, so a panel that reaches the top stands over it
  (`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.stacks`, `EventsMapView.filterLine`). The pins
  are `EventMapStack.stacks(of:)` over those as `MapEntry` values ([Models](../Models/EGM.md)): what stands on one
  spot (two overlapping pins left the one behind unselectable) shares a pin labelled with the place and wearing
  the count, a pin carries the glyph of its first member (`stack.entries[0].symbolName`), and the selection is the
  stack's id.
  Selecting one pulls up its panel (`EventMapPanel`, 2026-12-04; a card per member beside the floating "+" before)
  at the map's bottom, inside the safe area, at the `ZStack`'s bottom leading corner, `Spacing.sm` from the
  bottom. Since 2026-12-10 the map frames the panel's room and the panel keeps its own side margins, so the
  pages of a spot that holds several run to the screen's edge: the room is as wide as the map on a compact
  width and at most `DesignTokens.Layout.mapPanelColumnWidth` (436: `mapPanelMaxWidth` 420 and a
  `mapPanelMargin` of 8 at each side) while `layoutMode.isRegular`, and a page stands `mapPanelMargin` in from
  the room's sides by `MapPanelPaging` (until then the map capped the panel at `mapPanelMaxWidth` and padded it
  by the margin itself; a single page is drawn where it was). The selection animates under
  one implicit `.snappy(Duration.fast)` on `selectedStackID` (nil
  under Reduce Motion, read from `\.motion`); the panel sits at `.zIndex(1)`, so it leaves above the map instead of
  sliding out under it. The
  map tells its screen how far up the panel reaches (2026-12-05; whether it was up, `isPanelUp`, the day
  before). `panelHeight` is the panel's height with the `Spacing.sm` of air under it, read by `onGeometryChange`
  on the padded panel. It is kept from one pin's panel to the next, so the reach never drops between them, and
  set back to zero when the selection clears (`onChange(of: selectedStack == nil)`): a panel dismissed while
  pulled up would otherwise be told as the next one's reach, sending the screen's button too high and then down
  again. The private `reach` is that height while a stack is selected and zero otherwise, so a first panel's
  reach is told once it has been laid out. `onChange(of: reach, initial: true)` is the one place `panelReach` is
  written: on every change, and never taken back on disappearing. A page pushed over the map, or another tab,
  leaves the panel up, and the screen that floats over it is as it was on the way back (an `onAppear` and
  `onDisappear` pair, as `isPanelUp` had, replayed the button's rise on every return)
  (`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.body`, `EventsMapView.selectedStackPanel`).
  Since 2026-12-04 the map answers every tap itself: `.gesture(MapTapGesture { ... })` on the `Map` inside a
  `MapReader`
  (`lily/Features/Events/Views/MapTapGesture.swift:MapTapGesture`, a `UIGestureRecognizerRepresentable` over a
  `MapTapRecognizer` with `cancelsTouchesInView = false`, recognising simultaneously with every other
  recognizer and refusing a touch for which `MapTapGesture.isOnAControl` holds, so the map's location button
  stays its own). `MapTapRecognizer` takes the first touch only when it is the one touch on screen and fails
  for any other; it remembers where that finger landed (in the window's space), fails once the finger is more
  than `DesignTokens.Layout.tapSlop` (10 pt) from there at any moment or a second finger joins, ends in
  `touchesEnded`, fails when the touch is cancelled (`.failed`, the one legal way out of `.possible` besides
  recognising; it set `.cancelled` until the review of 2026-12-04) and forgets the start in `reset()`. It counts
  no taps and keeps no
  time: each lift within the slop is a tap, a held finger included. UIKit's own tap recognizer stood here first
  and forgave a finger a 36 pt drag, so a short pan read as a tap on bare map and dropped the panel
  (`lily/Features/Events/Views/MapTapGesture.swift:MapTapRecognizer`).
  It fires as the finger lifts, where MapKit's selection and a SwiftUI tap gesture on a `Map` wait about half a
  second for a double tap to be ruled out. A tap it recognises is its alone (round 4 of 2026-12-04): the
  coordinator's `gestureRecognizer(_:shouldBeRequiredToFailBy:)` answers `MapTapGesture.isMapSelectionTap(other)`,
  so MapKit's selecting tap waits for `MapTapRecognizer` to fail and never answers a tap the app has answered.
  `isMapSelectionTap` is true for a `UITapGestureRecognizer` of one tap and one touch whose view sits inside an
  `MKMapView` (`enclosingMap(of:)`) and whose delegate is not itself a gesture recognizer. MapKit's
  `_MKMapContentView` carries three such single taps (probed on a real `MKMapView`, iOS 26.5): two whose delegate
  is the `MKMapView`, the selecting taps, and one whose delegate is `_MKOneHandedZoomGestureRecognizer`, which
  arms the one-handed zoom (a tap, then a drag) and has to go on being recognised. The first version of the rule
  made all three wait, which killed that zoom (found in review). The rule is put in the negative on purpose: if
  a later iOS changes the selecting taps' delegate they still stand down, and the failure it risks instead (the
  one-handed zoom held back) is the milder one. It does not read the view the app's recognizer is on, since
  SwiftUI may not attach a representable's recognizer to a view. MapKit's double tap, pans and pinches are not
  held back. Why the selecting tap must stand down: MapKit ran it about 0.55 s after the app's, and when the
  annotation under it was already selected it moved its selection on to an overlapping neighbour. The app
  dropped that report (`MapSelectionEcho`, deleted), so the panel stayed right, but MapKit's own selection
  decides which pin is drawn on top, and the unselected neighbour covered the selected pin (the owner's report;
  `docs/notes/events.md`, 2026-12-04 round 4)
  (`lily/Features/Events/Views/MapTapGesture.swift:MapTapGesture.Coordinator`,
  `MapTapGesture.isMapSelectionTap(_:)`).
  The map's furniture is MapKit's (round 4 of 2026-12-04). MapKit answers a tap on its "Legal" link inside the
  selecting tap's handler, by where the tap fell; the label and the logo take no touches of their own. With the
  selecting tap standing down the link was dead (found in review; `legal-link-regression-before-fix.log`, the new
  UI test failing on the unfixed tree). So the coordinator's `gestureRecognizer(_:shouldReceive:)`, after the
  control filter, refuses a touch that lies on the furniture: `isOnMapFurniture(at:in:)` is true when the
  point, in the enclosing `MKMapView`, lies within `DesignTokens.Layout.mapFurnitureMargin` (10 pt) of a direct
  subview of that map that takes no touches of its own (`!isUserInteractionEnabled`), is visible (`!isHidden`,
  `alpha > 0`) and has a frame: the "Legal" link and the logo. The stack of the map's controls is interactive and
  is the controls' own (`isOnAControl`), so the margin does not ring the controls; a first version counted every
  visible subview but the one the touch landed in, and did. The
  app's recognizer never receives a touch on the furniture, so nothing waits for it and MapKit alone answers
  there, half a second late as it always did. A touch outside any `MKMapView` is received as before
  (`lily/Features/Events/Views/MapTapGesture.swift:MapTapGesture.isOnMapFurniture(at:in:)`,
  `MapTapGesture.enclosingMap(of:)`).
  `answerTap(at:in:)` makes one `MapTap.Pin(id: stack.id, anchor:,
  titleLength: stack.title.count)` per stack, the anchor from `MapProxy.convert(_:to: .local)` (a stack the
  proxy cannot place is left out); while it can place none though there are stacks it returns, and that tap is
  answered by nobody, MapKit's selecting tap having stood down. Otherwise it sets `selectedStackID` to the stack
  `MapTap.pin(at:pins:)` names (a tap on a pin's
  body, on the title under it or in the margin around it, in that order where pins crowd, the nearest among
  equals; [Models](../Models/EGM.md)) or to `nil` for bare map
  (`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.answerTap(at:in:)`).
  `Map(position:selection:)` takes the plain `$selectedStackID` binding (again since round 4 of 2026-12-04; for
  some hours of that day a binding `mapKitSelection`, whose setter dropped every deselection and whatever MapKit
  reported within `AppConfig.Events.mapSelectionEchoSeconds` of an answered tap). MapKit learns the app's
  selection through it, so the selected pin is the one it draws over its neighbours, and a selection MapKit
  makes unasked (an annotation activated through VoiceOver) reaches the state with no window in which it is
  lost. Nothing filters what MapKit reports, a deselection included; with its selecting tap standing down, a log
  stream showed it reporting nothing after a tap. The selection also clears through the map's own tap on bare
  map, the panel's `onDismiss` and the `onChange(of: stacks.map(\.id))` that drops a selection whose pin is gone
  (`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.map`). A pin has no tap gesture of
  its own (each had an `onTapGesture` from 2026-11-06, and until tournaments crowded the map on 2026-12-04 the
  map's tap only cleared the selection, for a tap `MapTap.isClearOfPins` held for, leaving the margin and the
  title to MapKit). A tap in the margin beside a pin, or under it where its title could be, therefore selects
  that pin, and so does the first tap of a double-tap zoom there; the
  first tap of a double-tap zoom on bare map
  clears the selection; a pan, a pinch and the location button keep it, and a touch on the panel is the
  panel's own. Each stack's panel carries `.id(stack.id)`: another pin's panel replaces it as a
  whole, at rest on its first entry, rising in while the old one fades where it stands over
  `DesignTokens.Duration.mapPanelLeave` (0.1 s; named `mapCardLeave` while the panel was cards), a plain cut under
  Reduce Motion (`panelTransition`). `EventMapPin` takes `selectionAnimation: Animation?` (default `nil`, a cut)
  and animates its selected look on it, since the map draws a pin outside the screen's animation; the map hands it
  `.snappy(Duration.fast)`, `nil` under Reduce Motion. Only the map `ignoresSafeArea(edges: .bottom)`.
- Panel (`EventMapPanel`, 2026-12-04; the scrolling card list `EventMapCardList`, with its "+N more" pill, from
  2026-11-06 until then): the shown page is the entry whose id is `shownID`, else the first
  (`stack.index(ofShown: shownID)`, [Models](../Models/EGM.md)): the first entry until a step is taken
  (superseded 2026-12-18: the id is taken as the panel opens, so the page shown survives a filter that puts
  other entries before it; see that date at the end of this section), and
  again when the one shown has left the spot; by id, because a reload may reorder the spot and the page must
  not change hands (the stack's members were
  events alone, `stack.events`, until tournaments joined on 2026-12-04). A game is
  one `EventMapPanelPage`, a tournament one `TournamentMapPanelPage`
  ([Tournaments Views](../../Tournaments/Views/EGM.md)) handed `host.tournaments` as its list and drawn only while
  that is set. Since 2026-12-10 the panel is a `MapPanelPagesRow` whose pages are a `ForEach` over
  `stack.entries[window]`, `window` being `MapPanelPaging.window(around: shown, count:)`: the shown page and
  `AppConfig.Events.mapPanelPagesDrawnAround` (2) on each side, so a page that comes or goes does so out of
  sight and a spot of many draws at most five (one page at a time, keyed `.id(entry.id)`, until then). The
  `ForEach` is keyed by the entry's id, so every page holds its own view model, one's
  join never shows on its neighbour, and a newer copy from the list reaches the same page (through its view
  model's `show(_:)`) instead of making a new one; a page that falls out of the window is torn down with its
  view model and built anew when it returns. A page enters and leaves the window by `.transition(.identity)`,
  a cut that happens out of sight. Only the shown page takes touches (`.allowsHitTesting(index == shown)`) and
  speaks to VoiceOver (`.accessibilityHidden(index != shown)`): the neighbours are drawn for their edges alone,
  and a touch on an edge is the row's. `isExpanded` is the panel's, one binding for every page, so the height
  survives a step between entries (a page with nothing to pull up stays at its one height,
  `PullUpPanel.isUp`). Every page gets a `MapPanelChrome(host:onDismiss:pager:axisLock:)` of its own index: a
  stack of more than one hands a `MapPanelPager(place: stack.entries[0].location.name, position: index + 1,
  count:)` whose steps call `show(index + step)`, and the panel's one `axisLock`; a stack of one hands `nil`
  for both, so its panel reads every drag as before. `show(_:)`, the one way the shown page changes (the
  heading's steps, the row's drag and its edge taps), sets `shownID` to the id of the entry at the index
  clamped to the stack. Several entries on a spot are never a list. The container is
  `.accessibilityElement(children:
  .contain)` under `AccessibilityIdentifiers.mapSelectedCard` ("map-selected-card"), so a UI test finds it among
  `app.otherElements` and the children keep their own identifiers (the identifier stamped the card links, buttons,
  before) (`lily/Features/Events/Views/EventMapPanel.swift:EventMapPanel.body`, `EventMapPanel.chrome(at:)`,
  `EventMapPanel.show(_:)`).
- The row of pages (`MapPanelPagesRow`, `MapPanelPagesLayout`; 2026-12-10). `MapPanelPagesLayout` proposes
  every drawn page `MapPanelPaging(count:width:).pageWidth` and places it bottom-leading at
  `bounds.minX + origin(of: first + offset, shown:, pull:)`, bottoms on one line (`bounds.maxY`); it is as wide
  as it is offered and as tall as the tallest page in sight, the shown one and the two beside it (`abs(index -
  shown) <= 1`), so a taller page two away does not lift the row. So with several, a page is the room less the
  margins, the spacing (`mapPanelPageSpacing` 8) and the peek (`mapPanelPagePeek` 24), the first rests at the
  leading margin, the last at the trailing one and any other in the middle, and the neighbour's edge shows
  (`lily/Features/Events/Views/MapPanelPagesLayout.swift:MapPanelPagesLayout.sizeThatFits`,
  `MapPanelPagesLayout.placeSubviews`). `MapPanelPagesRow` takes the pages built (its `init` runs the builder
  and stores the result), so a drag re-runs the row alone and never the pages. A sideways drag pages by one: a
  `DragGesture(minimumDistance: Layout.mapPanelDragSlop, coordinateSpace: .global)`, attached as a simultaneous
  gesture and only while `count > 1`, sets the row's `pull` to the drag's `translation.width` while
  `axisLock.axis(of:)` answers `.horizontal` and to zero otherwise, and at its end, if the drag was sideways,
  asks `onShow(MapPanelPaging.target(from: shown, count:, pull:, predicted:))`: the neighbour once the finger,
  or where its flick was headed, passed `mapPanelDragThreshold` (40), never further than one page; the row
  goes with the finger towards a neighbour and only leans where there is none. One drag is read by one
  gesture: the row and each page's `PullUpPanel` ask the same `DragAxisLock` which way the drag set off, the
  first to ask deciding for both, so a sideways drag never pulls the panel up or sends it away and an
  up-and-down drag never pages; the row, which sees every drag on it whichever way it went (`drag.isLive`),
  calls `axisLock.forget()` when the drag is over (`onChange(of: drag.isLive)`) and, later on 2026-12-10, at
  the start of every drag as well, before it asks (`if !drag.isLive { axisLock.forget() }` in `updating`): a
  drag that began and ended within one frame is never seen to end by `onChange`, and the axis it left would
  have judged the next drag. A sideways drag that starts on a button of the shown page
  pages and does not press it: the row's own gesture is simultaneous and takes the touch from nobody, so it is
  the page's `PullUpPanel`, whose drag is its column's high-priority gesture, that cancels the press
  ([Components](../../../Core/UI/Components/EGM.md); walked by `testAStackedPinPagesThroughItsEvents`). That
  holds for a page that fits. Where its words scroll (the largest type sizes) the panel's drag is on its
  grabber and its actions alone, so a sideways drag that sets off on a small button inside the scrolled words
  (the close button, the heading's steps) pages and may still press it: left open.
  A tap on the edge a neighbour shows steps
  to it: two overlays of the row itself, clear strips `MapPanelPaging.edgeWidth(leading:shown:count:)` wide at
  its leading and trailing sides (none on a side with no neighbour), call `onShow(shown - 1)` or `onShow(shown +
  1)`; since later on 2026-12-10 a strip runs from the row's side to the shown page, the neighbour's showing
  edge and the gap before it ([Models](../Models/EGM.md)), so a tap that lands between two pages steps and is
  not the map's, which would have cleared the selection;
  they are hidden from accessibility, VoiceOver stepping through the shown page's heading instead, and
  being strips of the row nothing that lies outside it is a target. A change of `shown`, of `count` and the
  return from a drag (`drag.pull == 0`) animate on `.snappy(duration: Duration.normal)`, `nil`, a cut, unless
  `\.motion.allowsMovement`. On a regular width with several pages the row is clipped at the sides of its
  column (`ColumnSides`: the row's own bounds sideways, `Layout.mapPanelOverdraw`, 4,000 pt, past them above
  and below), so a neighbour shows only as far as the column goes; on a compact width, and for a single page,
  nothing is cut and the screen's own edge ends the neighbour. The top and the bottom are never cut: a page
  dragged down leaves whole
  (`lily/Features/Events/Views/MapPanelPagesRow.swift:MapPanelPagesRow.body`, `MapPanelPagesRow.pagingDrag`,
  `MapPanelPagesRow.edge(leading:)`, `ColumnSides`).
- Panel page (`EventMapPanelPage`, 2026-12-04): the event drawn is `viewModel.event`, not the `event` handed in,
  since the view model takes a join's answer first; `.onChange(of: event)` hands the list's newer copy (a join on
  the event's own page, a reload) to `viewModel.show(_:)`. Summary: the pager when given, then
  `MapPanelHeader(symbolName: type.symbolName, title:, subtitle:, onClose: chrome.onDismiss)`, whose subtitle is
  `AppBranding.Groups.caption([group, hostName])` for a group's game and `AppBranding.People.hostedBy(name:)`
  otherwise (`hostName` is `Tombstone.displayName(hostName, deleted:)`, as on the detail), then three facts: the
  start (`MapPanelStartFact(startsAt:)`: `Symbols.time`, `startsAt` in `LilyTheme.DateStyles.dateTime`, the
  detail its named, abbreviated relative form in `AppLocale.locale`), the place (`Symbols.location`,
  `locationName`, the detail `distance`) and the spots, a `MapPanelFillRow`
  ([Components](../../../Core/UI/Components/EGM.md); the row was this page's own until the tournament's page
  shared it, 2026-12-04): `availabilityText` in ink, led by a
  `CapacityMeter(event:)` only while `playerLimit.hasCapacity`, with a
  `MapPanelChip` for `priceText` when `!isFree` and one for the level's `displayName` when set, the chips on a
  row of their own (`chipsSymbolName: Symbols.level`) where one line cannot
  hold both. Details, which `PullUpPanel` draws only while pulled up: `MapPanelDescription(text: description)`
  (a `Divider` washed at
  `Opacity.mapPanelRule`, then the description, `.subheadline`, up to `Layout.mapPanelDescriptionLines`, 4) and
  `AppBranding.Events.lookingForTitle` over the host's wish (up to `Layout.mapPanelWishLines`, 2), each only when
  its `nonBlankTrimmed` text is set. The page hands the panel `hasDetails`, true when the description or the wish
  is set: a game with neither has nothing to pull up, and its panel has the one height, a grabber that is a mark
  only and no tap on its words (round 4 of 2026-12-04; until then the way to the page was the last row of the
  details, led by the host's avatar and "Hosted by …", so every panel had something to pull up). Taps:
  the heading with the facts (not the pager) wears `pullUpPanelTap(isExpanded:isEnabled: hasDetails)` and the
  details `pullUpPanelTap(isExpanded:)`, so a tap on
  those words pulls the panel up or folds it and never opens the event; the pager's
  steps, the page link and the actions keep their own taps, and a disabled control passes none on to the panel.
  Actions, in a `MapPanelFoot(page: shown, pageTitle: AppBranding.Events.eventPage, action:
  viewModel.panelAction.drawn, location: shown.location, onInvite:)` (Components; `drawn` reads a guest's
  `.signIn` as `.join`, [Models](../Models/EGM.md)). First the way to the event's page,
  at rest and pulled up alike (round 4 of 2026-12-04: the owner asked for a button that opens the full page while
  an event is selected): the foot's `MapPanelPageLink` under `mapPanelPage`, a `NavigationLink(value:)` that the
  stack's `navigationDestination(for: SportEvent.self)` answers with the detail. Under it
  `primary` under `mapPanelPrimary`, switching on `viewModel.panelAction`: `.join` and `.signIn` are one
  control (`case .join, .signIn:`), a prominent `AsyncButton(AppBranding.joinAction)` that calls
  `chrome.host.present(.signIn)` while the action is `.signIn` and `viewModel.join()` otherwise, so a guest's
  Join and a member's are the same view and signing in swaps nothing (two buttons, a plain one for the guest,
  until the second review of 2026-12-04); `.leave` a glass `AsyncButton` → `viewModel.leave()`, with no
  confirmation, like
  the detail's; `.full` a prominent `AsyncButton(AppBranding.eventFullAction)` with no action, so disabled;
  `.hosting` `MapPanelNotice(text: AppBranding.hostingNotice)`, the line in `.secondary`; `.none` a `Spacer`.
  Then the foot's `MapPanelSideActions(location: shown.location, onInvite:)`: Directions
  (`lilyGlassIconButton()`, `Symbols.directions`, labelled `AppBranding.Events.openInMaps`, `mapPanelDirections`)
  → `shown.location.openInMaps()`, and, only while `viewModel.permissions.canInvite` (the page hands `nil`
  otherwise), Invite
  (`lilyGlassIconButton()`, `Symbols.invite`, labelled `AppBranding.Groups.invite`, `mapPanelInvite`) →
  `chrome.host.present(.inviteToEvent(shown.id))`.
  A join and a leave morph in place (round 4 of 2026-12-04, the owner's ask for a smoother switch between Join
  and Leave): the panel wears `.detailMorph(on: MapPanelMorphKey(subject: shown, action:
  viewModel.panelAction.drawn, canInvite:))` (Components' key, shared with the tournament's page: the event
  drawn, the panel action as drawn and whether the caller may invite), the detail screens' one spring. Under it
  the foot replaces the main control as a whole through a blur (`.id(action)`, `.blurReplace`; a plain cross-fade
  read "LeaveJoin" for two frames), the Invite circle scales in and out and the digits of the spots roll; nothing
  moves under Reduce Motion. The control's identity and the morph's key are both the action as drawn, so a
  guest who signs in from the panel keeps the same Join, and the sign-in alone swaps and animates nothing.
  Since 2026-12-10 the page hands its `PullUpPanel` `axisLock: chrome.axisLock`: on a spot of several the
  panel's own drag reads only a drag that set off up or down, the sideways ones being the row's; on a spot of
  one the lock is `nil` and the panel reads every drag
  (`lily/Features/Events/Views/EventMapPanelPage.swift:EventMapPanelPage`, `EventMapPanelPage.hasDetails`,
  `EventMapPanelPage.actions`). The start fact, the description, the
  notice, the foot and the side actions are [Components](../../../Core/UI/Components/EGM.md)' since the
  tournament's page shared them (2026-12-04); all but the foot were this page's own.
- Picker (`LocationPickerView`): converts the map frame's centre through `MapProxy.convert` on
  `.onMapCameraChange(frequency: .onEnd)` and writes `coordinate` only when
  `PickerSettlePolicy.isAChoice(spot, current:, isFirstSettle:)`; a chosen spot opens at
  `AppConfig.Location.pickerRegionMeters` (1,500 m), none follows the user.
- Components: `EventFactsCard` leads with the place (the "Hosted in" row of 2026-11-27 left for the detail's
  `HostedInCard` on 2026-11-28; its time and "Until …" rows left for the detail header's caption on 2026-11-27),
  shows the price only when `!event.isFree` and the level only when `event.skillLevel?.ifKnown` is set, over the
  sliding `CapacityPanel` while `playerLimit.hasCapacity` and the plain `capacityText` caption otherwise (2026-11-28;
  the thin `EntriesBar` before);
  `EventCard` adds a price chip when not free and a `GroupBadge` when hosted in
  a group (`EventPreviewCard`, the map's card, was deleted 2026-12-04); `SkillLevelPicker` offers
  "Any level" over `SkillLevel.known`, never an unknown level; `EventDraftForm.detailsSection` styles it by
  `lilyMenuPicker()` and `EventFilterSheet.levelRow` the same with its labels hidden, the title drawn on the left like
  the price row's; `ParticipantRow` adds the host chip for
  `participant.isHost`.
- **2026-12-13, the section in the list.** `refreshableScroll`'s first child, while `viewModel.filterLine` is
  set, is `ActiveFilterSection(text: line, onOpen: openFilter, onReset: viewModel.resetFilter)`, no wider than
  `DesignTokens.Layout.readableWidth`, padded `Layout.screenMargin` at the sides, with `.transition(.opacity)`.
  The stack animates on `viewModel.filterLine != nil` with `Animation.arrival` while `motion.allowsMovement`
  and with none otherwise, so the section fades while the header and the list make room for it or close over
  it, and under Reduce Motion it cuts. The content reports `ExploreListTop(minY:standing:)` (its frame's
  `minY` in the stack's space, with the screen's state and whether the section shows), and the action stores
  it inside `withAnimation` only when `listTop.movedForFilterSection(to:)`, with that same animation: the
  measure of a move the section made arrives an update after the move, and a state centred under the header
  then moves with the header instead of jumping. `stateSlot`'s floor is `max(0, length - listTop.minY)`
  [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.refreshableScroll(_:)`, `EventListView.stateSlot(_:)`].
- **2026-12-13, one flag, two ways in.** The filter's sheet is still `EventFilterButton`'s (`.sheet(isPresented:
  $isPresented)`, a `lilyFormSheet()`), but the flag is the screen's `isFilterPresented`: the toolbar's button
  sets it, `openFilter()` sets it for the section's words, and the map gets `openFilter` through
  `EventsMapHost`. The button books a sheet session where the flag changes (`onChange(of: isPresented)`:
  `filterPanelOpened()` / `filterPanelClosed()`), so one session is one interaction whoever opened it. The
  toolbar item is in Explore's bar in every layout and state, so the flag never outlives its presenter
  [`lily/Features/Events/Views/EventFilterButton.swift:EventFilterButton.body`, `lily/Features/Events/Views/EventListView.swift:EventListView.mapHost`].
- **2026-12-13, the section over the map.** (Since 2026-12-14 it starts at `Layout.screenMargin`, not at
  `mapPanelMargin`; see that date below.) `activeFilter` is the map's overlay at its top leading corner:
  `FadingPresence(isShown: showsActiveFilter && viewModel.filterLine != nil, …)` around the floating section,
  no wider than `Layout.activeFilterFloatingMaxWidth` (the map panel's measure), with the paddings the line
  had. Nothing moves for it, so it fades in place under either motion preference. The wide layout's map pane
  passes `showsActiveFilter: false`: the list beside it already says it
  [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.activeFilter`, `lily/Features/Events/Views/EventListView.swift:EventListView.mapPane`].
- **2026-12-13, type bubbles.** `EventFilterSheet`'s types and `EventDraftForm`'s type call the same compact
  pickers as before, which now draw Core's `FoldedTypePicker` (bubbles at a form's size, the fold's toggle
  beside the search; `docs/egm/lily/Core/UI/Components/EGM.md`); the identifiers are unchanged. `EventMapPin`
  draws its glyph in `LilyTheme.Fonts.sportGlyph(size: Layout.mapPinSize)` on `sportSelection(isSelected:in:
  .circle)`: plain glass, and the sport fill once selected, as a chosen type bubble, where it was the accent
  selection glass [`lily/Features/Events/Views/EventFilterSheet.swift:EventFilterSheet.typeChips`, `lily/Features/Events/Views/EventsMapView.swift:EventMapPin.body`].
- **2026-12-14, after the judges looked.** The filter's sheet wears `presentedFromToolbar()` after
  `lilyFormSheet()`: raised from the toolbar's button, it would hand its content the bar's larger image scale
  (the bubbles' glyphs and the search's magnifier were 27 % larger than on the interests page)
  [`lily/Features/Events/Views/EventFilterButton.swift:EventFilterButton.body`]. Over the map the section is padded
  `Layout.screenMargin` (16) at its leading edge, like the controls around it, with the top and trailing
  paddings it had [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.activeFilter`]. In the list the column's
  animation on `viewModel.filterLine != nil` now runs after the section has taken itself away: Core's
  `ActiveFilterSection` fades where it stands and calls `viewModel.resetFilter` in the fade's completion, so
  the header and the list close over an empty place [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.refreshableScroll(_:)`].
  The form's type picker is four across on a phone and keeps a chosen sport in sight while a search is typed
  (Core's rules, `docs/egm/lily/Core/UI/Components/EGM.md`, same date).
- **2026-12-15, the section and the filter's form.** The screen writes `\.filterFormIsUp` from its
  `isFilterPresented` in the two places a section stands: on the list's `ActiveFilterSection` and on
  `EventsMapView`, whose overlay draws the floating one. Core's section reads it and calls a Reset that is
  still fading off when the form comes up, so `viewModel.resetFilter` is never called under the form (a tap
  on Reset and one on the toolbar's filter button in the same moment). In the list the section is made with
  `arrivesLast: listTop.stoodWithoutFilterSection`: where the screen was last measured without a section
  ("Show all events" on a filtered-out screen puts a filter on), the section shows once what stood in its
  place has faded or moved away; a screen built with its filter on draws it at once
  ([Models](../Models/EGM.md), `docs/egm/lily/Core/UI/Components/EGM.md`)
  [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.content`, `EventListView.refreshableScroll(_:)`].
- **2026-12-18, the panel's page is held from its first frame.** `EventMapPanel` has an `init(stack:events:
  host:onDismiss:)` that seeds `@State private var selection` with `MapPanelSelection(openingOn: stack)`
  ([Models](../Models/EGM.md)); `body` reads `selection.index(in: stack)` and `show(_:)` is
  `selection.show(index, in: stack)`. The page was "the first entry until a step is taken": with a filter on,
  a pin stood for the one game that matched, and lifting the filter from the map's own section put the
  spot's other games before it, so the open panel showed another game, with that game's Join, under the same
  selected pin. Now the game the panel opened on stays the page, wherever it stands on the spot
  [`lily/Features/Events/Views/EventMapPanel.swift:EventMapPanel.init(stack:events:host:onDismiss:)`, `EventMapPanel.body`,
  `EventMapPanel.show(_:)`].
- **2026-12-23, the pickers end at the backend's window.** `EventDraftForm`'s start picker is
  `in: viewModel.earliestStart...viewModel.latestTime` and its Game footer names `.tooFarAhead` after
  `.endsBeforeStart` [`lily/Features/Events/Views/EventDraftForm.swift:EventDraftForm.gameSection`];
  `EventFinishTimeControl`'s picker is `in: viewModel.draft.finishRange(upTo: viewModel.latestTime)`
  [`lily/Features/Events/Views/EventFinishTimeControl.swift:EventFinishTimeControl.body`]. `EventFilterSheet`'s
  two day pickers are untouched: they filter the list on the device and send no instant.

- **2026-12-24.** `EventFinishTimeControl`'s "Add an end time" sets `draft.proposedFinish(upTo: viewModel.latestTime)`
  [`lily/Features/Events/Views/EventFinishTimeControl.swift:EventFinishTimeControl`].

- **2026-12-24, the last polish.** The start picker of `EventDraftForm` and the finish picker of `EventFinishTimeControl` take their range
  widened to the time the row holds (`holding(_:)`)
  [`lily/Features/Events/Views/EventDraftForm.swift:EventDraftForm`,
  `lily/Features/Events/Views/EventFinishTimeControl.swift:EventFinishTimeControl`].
- 2026-12-25: `EventDetailView` runs `viewModel.followChanges()` in a task keyed by `dependencies.eventChanges.version`
  and dismisses when `viewModel.isGone` turns true
  [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView`]. `EventPeopleView` lifts a context menu
  with "Remove" (`participant-remove`) on the rows `canRemove` allows, asks in a centered destructive alert
  (the person's name in the title, "They can join again only if you invite them." under it) and dismisses when
  its view model's `isGone` turns true [`lily/Features/Events/Views/EventPeopleView.swift:EventPeopleView`].
  Walked by `LilyPeopleTests.testTheHostRemovesAParticipantAfterConfirming`.

- **2026-12-25.** With `confirmsOnDone`, Done writes `PickerSettlePolicy.spotConfirmedByDone(underPin: settledSpot,
  proposal: coordinate)` through the binding before it dismisses, when that is not `nil`; without it Done only
  dismisses, as before (`LocationPickerView.swift:LocationPickerView.confirmSpot`). The back button never
  confirms. `settledSpot` is where the pin stood at the last settle, `nil` until the first, and replaces the
  earlier flag: a settle is the first while it is `nil` (`LocationPickerView.swift:LocationPickerView.settle`).
  Measured on a simulator, not asserted by a test: in the wizards the map's arrival settles more than a metre
  from the proposal and is stored as a choice (`docs/notes/events.md`, the entry of this date).
- 2026-12-26. The stack carries `pushesByValue(onto:)` with its bound path, so a chat a pushed page opens in
  place goes onto that path [`lily/Features/Events/Views/EventListView.swift:EventListView`].

- **2026-12-25, later** (the map's arrival). `LocationPickerView` holds `movedByUser`, set once the `Map` writes the
  `position` binding (a gesture or the map's location button; the page never writes it after `init`), and
  `movedSpot`, the point under the pin at the last settle while `movedByUser`
  (`LocationPickerView.swift:LocationPickerView.settle`). A settle is written through the binding only when
  `PickerSettlePolicy.isAChoice(spot, current:, movedByUser:)` says so, so the map's arrival writes nothing in
  any host. Done with `confirmsOnDone` writes `spotConfirmedByDone(underPin: movedSpot, proposal: coordinate)`.
  This supersedes `settledSpot` and the sentence that the arrival is stored as a choice in the wizards.
- **2026-12-26.** `[lily/Features/Events/Views/EventDraftForm.swift:EventDraftForm]`: with `viewModel.fixedStart` set
  the Game section shows the start as a `LabeledContent` row (`create-fixed-start`, `LilyTheme.DateStyles.dateTime`)
  in place of the start's `DatePicker`, and its footer adds `AppBranding.Events.Create.startIsFixed`.

## Side Effects

- View-model calls: `loadIfStaleNearTheUser`, `refreshUserLocation`, `load` (pull-to-refresh, after
  `refreshHeader()`), `presentationChanged`, `showEverything`, `updateFilter` / `toggleType` / `clearFilter`,
  `filterPanelOpened` / `filterPanelClosed`, `distanceText`, `recordViewed`, `loadParticipants`, `join`, `leave`,
  `accept`; the form writes `viewModel.draft` through bindings. The map's panel page (2026-12-04) makes its own
  `EventDetailViewModel` through `makeEventDetailViewModel(for:onChange: listing.replace)` and calls its `join`,
  `leave` and `show`, so a join or leave from the panel writes through the detail's path and reaches the list
  through `EventListViewModel.replace`; it never calls `recordViewed` or `loadParticipants`. The map reads
  `host.tournaments?.visibleTournaments` through `viewModel.narrowed(_:)` (2026-12-10) and loads nothing
  through that list; a tournament's page of the panel
  writes through its own `TournamentDetailViewModel` ([Tournaments Views](../../Tournaments/Views/EGM.md)).
  Since 2026-12-10 the list's column and the map also read `viewModel.filterLine`, and the Reset of either
  line calls `viewModel.resetFilter()`, which stores the defaults and records one `.filterApplied`
  ([ViewModels](../ViewModels/EGM.md)); the people list calls `EventPeopleViewModel.load()` and the loader
  `EventLoaderViewModel.loadIfNeeded()` and, from Try again, `load()`.
- The map's panel (2026-12-10): `EventMapPanel` owns one `DragAxisLock` in `@State`; the row and the pages'
  panels write it by asking (`axis(of:)`) and the row clears it (`forget()`) when a drag is over and at the
  start of the next. `shownID` is
  written by `show(_:)` alone. A page that leaves the drawn window takes its view model with it, and one that
  comes into it makes a new one through `makeEventDetailViewModel`
  (`lily/Features/Events/Views/EventMapPanel.swift:EventMapPanel`,
  `lily/Features/Events/Views/MapPanelPagesRow.swift:MapPanelPagesRow.body`).
- Navigation: the panel's page link pushes its `SportEvent` by value (2026-12-04);
  `navigationDestination(for: SportEvent.self)` pushes `EventDetailView`, whose People row pushes
  `EventPeopleDestination(event:)` by value; the stack roots' `groupDestinations` answer it with an
  `EventPeopleView` over its own `EventPeopleViewModel` (`makeEventPeopleViewModel(for:)`;
  `lily/Features/Groups/Views/GroupDestinations.swift`; 2026-11-27);
  `.groupDestinations(dependencies:onTournamentChange: dependencies.lists.exploreTournaments.replace)`
  (2026-12-04; the default, which only records a change, before): a tournament detail pushed on Explore's stack
  hands its change to Explore's list, so an entry made on the tournament's own page is on the map's panel, and
  the carousel, on the way back (`lily/Features/Events/Views/EventListView.swift:EventListView.body`);
  `PlacePickerRow` pushes `LocationPickerView`;
  `dependencies.navigation.open(group:)` / `open(event:)` / `open(tournament:)` after a create from Explore;
  `navigation.pendingCreate = nil` when consumed; `LocationPickerView` calls `dismiss()` on Done.
- Sheets and covers: `CreationWizardView` (the wizard case, hosted by the shared `creationWizardPresenter`: a
  full-screen cover on compact, a form sheet otherwise), `SignInSheet` and, since 2026-12-04, `InvitePeopleSheet`
  for the map panel's Invite, to an event or to a tournament (both through `ExploreSheet`'s `sheetContent`) and
  `EditEventSheet` (`CreateEventSheet`, `CreateGroupSheet`
  and the `CreateTournamentSheet` wrapper left with slice 3, 2026-11-11); `EventDraftSheet` hands `errorCenter` to
  Core's `DraftSheet`.
- `dependencies.tournamentChanges.recordChange()` after a tournament is created from Explore.
- Logging: `.ui` debug when a create shortcut is dropped because a sheet is up; `.auth` info when a guest is sent
  to sign in, from the "+" ("Guest asked to create from Explore; showing sign-in") or, since 2026-12-04, from the
  map panel's Join, of a game or of a tournament ("Guest asked to join from the map; showing sign-in"; no test
  pins either line).
- MapKit: `Map` with `UserAnnotation()` and `MapUserLocationButton()`; `MapReader` / `MapProxy.convert` in the
  picker and, since 2026-12-04, in the events map, which also attaches a UIKit recognizer of the app's own to its
  `Map` (`MapTapGesture` over `MapTapRecognizer`) and, through that recognizer's delegate, makes MapKit's
  selecting taps wait for it to fail, so MapKit's own tap selection does not run for a tap the app took, while
  the tap that arms the one-handed zoom is left alone and a touch on the "Legal" link or the logo is left to
  MapKit whole; the map writes MapKit's selection through the `Map`'s plain `selection` binding. The detail's
  map card and the panel's Directions leave the app for Apple Maps through `EventLocation.openInMaps()`.
- **2026-12-13.** (Since 2026-12-14 Reset calls `resetFilter()` once the section has faded, not at the tap;
  since 2026-12-15 not at all when the filter's form came up meanwhile.)
  The section's words set `isFilterPresented` and nothing else; its Reset calls
  `viewModel.resetFilter()`, which stores the defaults and records one `.filterApplied` only while a filter is
  on ([ViewModels](../ViewModels/EGM.md)). A measure of the list's top writes `listTop`
  [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.openFilter()`, `EventListView.refreshableScroll(_:)`].
- **2026-12-15.** `EventListView` writes `\.filterFormIsUp` for its map and for the list's section; nothing
  else of the screen reads it [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.content`, `EventListView.refreshableScroll(_:)`].

## Verification

- Run: `./scripts/ci.sh unit` from the repository root (`lilyTests/Events/EventListScreenStateTests.swift`,
  `MapFramingTests.swift`, `PickerSettlePolicyTests.swift`, and since 2026-12-04 `MapTapTests.swift` (which pin a
  tap is for), `EventMapStackTests.swift`
  (what shares a pin),
  `MapTapGestureTests.swift` (the control filter and, since round 4 of 2026-12-04, over a real `MKMapView` laid
  out without a window: `selectionTaps`, every recognizer the rule makes wait is a single tap whose delegate is
  the map, the single tap whose delegate is a gesture recognizer, the one-handed zoom's, and every other gesture
  are left alone; `tapsElsewhere`, a single tap on a plain view is nobody to wait for; `furniture`, the middle of
  each subview the map lays over itself that takes no touches is furniture, the map's centre is not, nor is the
  corner the controls stand in, and `enclosingMap(of:)` finds the map; the test file of `MapSelectionEcho` was
  deleted with its type that day) and, for
  what the panel's main control offers and `show`,
  `EventPanelActionTests.swift`; the panel's drag is `lilyTests/UI/PullUpPanelDragTests.swift`, and how far the
  "+" rises above the panel, and when it moves, `lilyTests/UI/FloatingButtonLiftTests.swift`, 2026-12-05); the
  screens are
  exercised by `./scripts/ci.sh ui`
  (`lilyUITests`; `LilyEventEditTests.openEditSheet` reaches the edit sheet through "event-more" then "event-edit"
  since 2026-11-29, and a non-host's detail is asserted to have no "event-more").
- The map's panel (2026-12-04), in `lilyUITests/LilySmokeTests+Map.swift`. Three zoom the map in
  (`zoomMapIn`, a pinch) and walk "Hills ride", which stands clear of every other pin:
  `testATapOnTheMapHidesTheSelectedCard` (a tap beside the pins and the first tap of a double tap hide the panel;
  a tap on the pin's title, a pan and a pinch keep it; the pan goes up, so the pin stays clear of the panel under
  it; and after the double tap the pin's frame has changed, so a double tap still zooms the map),
  `testTheMapPanelPullsUpAndSendsAGuestToSignIn` (the "+" rides above the panel, 2026-12-05: `assertRidesAbove`
  waits for it to be hittable and still and asserts its bottom edge at or above the panel's top and less than
  40 pt over it, so a "+" left too high fails as one under the panel does; the page link is
  there at rest and the description is not; the grabber shows the description, and the "+" has followed the
  panel up; the link opens the event and Back returns to the pulled-up panel with the "+" still above it; a
  guest's Join presents sign-in; the close button sends the panel away and the "+" is back in the frame it rested
  in before the pin was selected; and the pin selected again, the panel having been closed while pulled up, has
  the "+" riding above the next panel as it stands, at rest. Until 2026-12-05 the test asked that no touch reach
  the "+" while the panel was up, through `waitUntilNotHittable` and `staysNotHittable`, both deleted) and
  `testTheMapPanelFollowsADrag` (a drag
  up by the heading pulls the panel
  up, a drag down folds it, a tap on its words pulls it up again, the grabber folds it, and a drag down from rest
  sends it away; pulled up is told by the description, since the page link is there at rest too).
  `testAMapPanelWithNothingToPullUpStaysAtRest` (round 4 of 2026-12-04) leaves the climbing games on the map
  and selects "Bouldering intro", which states neither a description nor a wish: the page link is there, no
  grabber button exists, a drag up and a tap on its place change nothing, and one drag down sends the panel
  away. `keepOnMap(type:)` opens the filter's "See all" when the type's chip is folded behind it.
  `testTheMapsLegalLinkStillOpens` (round 4 of 2026-12-04) taps MapKit's "Legal" on the map and waits for the app
  to go to the background for the page; it fails on a tree whose selecting tap stands down without the furniture
  rule (`legal-link-regression-before-fix.log`).
  `testTheMapPanelJoinsLeavesAndInvites` keeps the tennis filter and "Doubles, all levels" at the
  opening zoom (among the tournaments' pins until 2026-12-10; since then `keepOnMap(type:)` leaves the games
  and the tournaments of the one type) (signed in: Join becomes Leave and
  "3 spots left" becomes "2 spots left", Invite appears once joined and opens the invite sheet, Leave becomes Join
  again). `testTheMapPanelEntersATournament` (signed in, zoomed in) joins the "Moabit Badminton Open" from the
  panel ("0 of 8 players" becomes "1 of 8 players", "You're in" and Invite appear, Invite opens the invite sheet),
  then taps "Kickers Cup", which stands half over a game's pin, on its side away from that pin: the panel offers
  "Join with your team", no "Leave" (the neighbouring game's control) may appear within two seconds (MapKit must
  not take the panel over with a pick of its own; since round 4 of 2026-12-04 because its tap stands down, where
  the app dropped its late report before), a second tap on the cup, already selected, must keep the cup for
  another two seconds (the case in which MapKit handed its selection to the pin under it), a 36 pt pan of the
  map after it must leave the panel up and the cup's
  (the travel UIKit's tap recognizer forgave; `MapTapRecognizer`'s slop has no unit test, this pan and the 50 pt
  one of `testATapOnTheMapHidesTheSelectedCard` hold it), and the control opens the tournament's page. And
  `lilyUITests/lilyUITests.swift:LilySmokeTests.testMapSelectedCardStaysAboveTheTabBar` (the panel's bottom edge
  against the tab bar's top). The map walks ask for a pin as `app.otherElements[title]` (`mapPin(_:)`, with
  `zoomMapIn()` and `selectOnMap(_:showing:)` in `lilyUITests/LilyUITestCase+Map.swift` since 2026-12-10, where
  the iPhone and the iPad classes share them; private to `LilySmokeTests+Map` before), because the
  panel's heading carries the same words as text. Rendering was looked at by screenshot on the iPhone 17 Pro and
  iPad Pro 13-inch simulators (iOS 26.5; `docs/notes/events.md`, 2026-12-04); not on a phone, and no film of the
  drag exists. Round 4 of 2026-12-04 has its own evidence under
  `~/.claude/projects/<project>/reviews/2026-12-04-corrections/round4/`: the selected pin over its
  neighbour (`crowded-pins-selected-on-top.png`), the panel at rest, pulled up and with nothing to pull up
  (`panel-rest.png`, `panel-up.png`, `panel-bare.png`) and the join and the leave on film
  (`join-morph-frames.png`, `leave-morph-frames.png`, `joined.png`). The "+" riding above the panel (2026-12-05)
  has its evidence under `~/.claude/projects/<project>/reviews/2026-12-05-corrections/`: the phone's
  recording cut into frames (`phone-plus-return-frames-30fps.png`, `phone-plus-return-corner-frames.png`, and
  `phone-plus-patch-redness-luma-per-frame.txt`, the "+"'s own fade steady at each of eight returns) and, from
  the simulator, `sim-plus-rides-above-panel.png` (no panel, a panel at rest, pulled up, and closed again),
  `sim-plus-rise-frames.png`, `sim-plus-fall-frames.png`, `sim-plus-follows-pull-up-frames.png` (the "+" keeping
  above the panel as it is pulled up), `sim-plus-stays-on-return-from-tab-frames.png` (back from another tab the
  "+" is already above the panel, with no second rise) and the last two frames of
  `sim-russian-xl-sign-in_sign-up_plus-after-reselect_plus-after-tab.png` (the "+" after the pin was selected
  again, and after the return from the tab). No test pins the order the pins are drawn in, the morph, the "+"'s
  place on the way back from another tab, or its rise, fall and fades as drawn (which move it makes and after
  what wait is `FloatingButtonLiftTests`'; the modifier that runs them is untested); the "+" owes a look on the
  phone (iOS 27), where it blinked. The one-handed zoom itself
  was not verified by hand or on the phone, and XCUITest cannot synthesize it: `MapTapGestureTests.selectionTaps`
  alone pins that its tap is left alone. Open: the selected pin can lie under the panel, and the camera does not
  move to clear it; the lifted "+" can stand over a pin near the panel's top right corner; and where there is no
  room above the panel the faded "+" stays reachable by VoiceOver and Voice Control (a `Menu` cannot be hidden
  from the tree), where what an activation does was not tried.
- The filter on the screen, the pages of a stacked pin, the map on the detail and the screens without a
  spinner (2026-12-10). Unit, `./scripts/ci.sh unit`: the rules these views draw by are pinned in
  `lilyTests/Events/`: `EventFilterExploreTests.swift` and `EventListNarrowingTests.swift` (what the filter
  leaves of the tournaments and the groups, the line, Reset reporting itself), `EventFilterLineTests.swift`
  (the line's words), `EventFilterStoreTests.swift` (the stored days), `MapPanelPagingTests.swift` (the page
  width, where each page rests, the edge strips, the drag's lean and target, the drawn window),
  `EventMapStackTests.theShownMemberIsKeptByItsIdAndFallsBackToTheFirst`,
  `EventLoaderViewModelTests.thePhaseNamesEachState` and `aReloadOfALoadedEventNeverLeavesTheArrivedPhase`,
  `EventPeopleViewModelTests.swift` (the host standing in until a fetch answers) and
  `MockEventRepositoryTests.theSharedVenueFixturesStandOnOneSpotWithAnExistingGame`; and in
  `lilyTests/UI/DragAxisTests.swift` (one answer for the gestures that share a drag). The views themselves
  (`MapPanelPagesRow`, `MapPanelPagesLayout`, the reworked `EventMapPanel`, the list's column, the map's line)
  have no unit test. UI, on the mock world (`./scripts/ci.sh ui`; both files extend `LilySmokeTests`, so they
  run in its shard). `lilyUITests/LilySmokeTests+Filter.swift`: `testTheFilterSurvivesARelaunch` (football
  chosen, the app terminated and launched without `-reset-session`: the basketball game is still filtered out,
  `filter-line-text` names "Football" and `events-filter` reads "On"), `testTheFilterLineSaysWhatIsOnAndResets`
  (no line and "Off" at the defaults; with football the line above the list, then over the map, and "On";
  `filter-line-reset` on the map takes the line away, brings the basketball game's pin back and reads "Off")
  and `testTheFilterNarrowsGroupsAndTournamentsToo` (on the map the badminton tournament's pin leaves and the
  football cup's stays; in the carousels the football group and the football tournament stay and the running
  group goes). `lilyUITests/LilySmokeTests+MapPages.swift`: `testAStackedPinPagesThroughItsEvents` (launched
  with `-mock-shared-venue`: the pin "Tempelhofer Feld" opens on "Sunrise yoga" and "1 of 3" with the second
  page off the screen; a swipe brings "Airfield intervals" and "2 of 3"; a short swipe that starts on the
  "Event page" capsule pages to the third and does not open the event; a further swipe stays on the last; a
  swipe back and the heading's "Previous" return to the first; a tap at the screen's trailing edge, on the
  neighbour's edge, steps to the second; the panel is still there; and a drag down that sets off on the
  "Event page" capsule sends it away and opens no page) and
  `testTheMapStandsUnderTheFactsOnADetailPage` (on a game's page `event-detail-map`, and on a tournament's
  `tournament-detail-map`, ends at or above the top of `people-row`). On an iPad (`./scripts/ci.sh ui-ipad`),
  `LilyIPadTests.testAStackedPinsPanelLeavesTheMapBesideItsColumnAlone` (`lilyUITests/LilyIPadTests+Map.swift`,
  with `-mock-shared-venue`, in landscape, where the map is wider than the column; `waitForOrientation` is
  the class's own, no longer private): the panel of the three stands in its column with "1 of 3", and a tap on
  the map 100 pt past the shown page's capsule, clear of the column's side, where the next page would lie if
  the column did not cut it, lets the selection go and never opens the next page's event. The sheet's own Reset is asked for as
  `app.navigationBars["Filters"].buttons["Reset"]` since the line has one too
  (`lilyUITests/lilyUITests.swift`). XCUITest on the 26.5 simulator lists SwiftUI elements under
  `accessibilityHidden(true)`, so no test asserts that the pages beside the shown one are hidden from
  VoiceOver: the pages test tells the shown page by where its words stand, the element's middle inside the
  app's frame (`docs/notes/build-test-and-simulator.md`, 2026-12-10). Not asserted by any test: the count
  beside the filter button's glyph, the fades (`arrivalFade`, the map line's `FadingPresence`), the wide
  layout's pane showing no line, how the row's clip is drawn at the column's sides (the iPad test asserts the
  touch, not the picture), Reduce Motion's cut,
  and the people list's first frame. Rendering was looked at by screenshot on the simulator, under
  `~/.claude/projects/<project>/reviews/2026-12-10-corrections/shots/`: `01-explore-default.png`,
  `02-explore-filtered.png`, `03-map-filtered.png`, `04-filter-sheet.png`, `05-map-pages-first.png`,
  `06-map-pages-second.png`, `07-map-pages-last.png`, `08-event-detail.png` and `09-tournament-detail.png`
  (the folder holds all nine; `docs/notes/groups.md` and `docs/notes/tournaments.md`, 2026-12-10, name the
  ones they lean on); no film of the paging drag exists and the phone (iOS 27) has not been
  checked. The owner's report that the filter went back to the defaults after reopening the app was not
  reproduced (`docs/notes/events.md`, 2026-12-10).
- **2026-12-13.** On a simulator: `LilySmokeTests.testTheFilterSectionOpensTheFilterAndItsResetTakesANearMiss`
  and `testTheFilterSectionStandsItsWordsOverResetAtTheLargestTextSize`
  (`lilyUITests/LilySmokeTests+ActiveFilter.swift`); `testTheFilterLineSaysWhatIsOnAndResets` and
  `testTheFilterSurvivesARelaunch` (`lilyUITests/LilySmokeTests+Filter.swift`), re-pinned on
  `active-filter-open` and `active-filter-reset`;
  `LilyEventEditTests.testEditTypePickerSearchesTheFullListAndExpands` for the edit form's folded picker. Unit:
  `ExploreListTopTests`, `EventListNarrowingTests.resetWithNoFilterOnReportsNothing`. Not covered: a tap on the
  section's words over the map (`EventsMapHost.openFilter`; covered since 2026-12-14), and whether a centred state moves with the header
  while the section leaves (a film's to show).
- **2026-12-14.** `LilySmokeTests.testTheFilterLineSaysWhatIsOnAndResets` asserts that the section over the
  map starts 16 pt from the screen's edge and that its words open the form there (the map's way in,
  `EventsMapHost.openFilter`), then resets from the map; `LilySmokeTests.testTheSportChipsAreOneHeightAtTheLargestTextSize`
  (`lilyUITests/LilySmokeTests+TypeChips.swift`) opens the form at the largest text size. The section's leaving
  is a film (`shots/films2/filter-section`, `filter-section-empty` in the round's folder).
- **2026-12-15.** Unit: `ExploreListTopTests.aSectionArrivesInTheOpenOnlyWhereTheScreenStoodWithoutOne` and
  Core's `ActiveFilterLeaveTests` (the rule the form calls off). On a simulator:
  `LilyEventEditTests.testEditTypePickerSearchesTheFullListAndExpands` now also searches the unfolded list
  with a choice made there (`assertTheUnfoldedListsSearchKeepsTheChoiceAsItStands`,
  `lilyUITests/LilyEventEditTests+TypeSearch.swift`). Films in the round's folder: `shots/films3/filter-section`
  and `shots/films3/filter-section-arrives`. Not covered by a test: that the screen's flag reaches the section
  (no walk taps Reset and opens the form within the fade), and the section's late arrival.
- **2026-12-18.** `LilySmokeTests.testThePanelKeepsItsGameWhenTheFilterIsLifted`
  (`lilyUITests/LilySmokeTests+MapPagesFilter.swift`, `-mock-shared-venue`: football chosen, the pin's panel
  shows the one football game; Reset on the map's section brings the other two back and the panel still
  shows it, as "3 of 3", with its own controls); the rule in `EventMapStackTests`
  ([Models](../Models/EGM.md)). `LilySmokeTests+Filter.swift` now looks for the badminton tournament's tile
  along the whole tournaments carousel before and after the filter, so "filtered out" is no longer a tile
  that merely stood beyond the screen's edge. The merge gate of 2026-12-18.
- **2026-12-22, photos.** The People card's stack and the rows of "Who's in" draw a participant's photo over
  their initials. View code with no unit test: what the rows are handed is pinned by
  `MockEventRepositoryParticipationTests` and `lilyTests/Media/PhotoWireTests`, and the circles are seen as rendered
  in the event walks of the mock world. No test asserts a photo on these two screens.
- **2026-12-23.** The limits are the model's (`EventDraftWindowTests`); on a simulator the edit walks of
  `LilyEventEditTests` (ten) passed over the bounded pickers. No walk picks a date two years ahead.

- **2026-12-24, the last polish.** `EventDateHintTests.theFormDrawsTheHintUnderItsGameSection` (hosted: the far-date hint's ink under the
  game section, the Starts row's label).

- **2026-12-25.** `lilyUITests/lilyUITests.swift:LilySmokeTests.openWizardMapAndReturn` reads "Not set" before
  the map and "Spot set" after Done.

- **2026-12-25, later.** `lilyUITests/LilyEventEditTests+WizardMap.swift:LilyEventEditTests.testTheWizardsMapChoosesNoSpotByItself`
  (the row reads "Not set" after the map was opened and left by Back, "Spot set" after a drag and Back).
- **2026-12-26** (compiled, not run, not seen on a simulator).
  `LilyEventEditTests.testAGameThatBeganKeepsItsStartAndTakesANewTitle` (`-mock-begun-game`).

### Corrections of 2026-12-26 (part 11, track t2)

- Interface: none changed.
- Invariants: `EventDraftForm` draws the group row when `viewModel.lockedGroup != nil` (what `showsGroupRow` was
  on an edit, its only user since the wizard took the create) and never the "no eligible groups" footer
  [`lily/Features/Events/Views/EventDraftForm.swift:EventDraftForm`]. The filter line's attendee floor reads
  "N+ joined" in English.
- Side Effects: none.
- Verification: the edit form's walk `LilyEventEditTests` (not run in this step).
