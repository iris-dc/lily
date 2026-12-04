# Events Views

Source: `lily/Features/Events/Views/`

## Overview

The SwiftUI screens and components of the Events feature: the Explore screen (`EventListView` with its `+Content`
extension), the event detail with its pushed "Who's in" list (`EventPeopleView`, 2026-11-27), the shared event form and its edit sheet (creating walks the wizard since slice 3 of
the creation-wizard plan, 2026-11-11), the filter button and sheet, the events
map, on which Explore's tournaments stand beside the games (2026-12-04), with the panel its selected pin pulls up
(`EventMapPanel`, `EventMapPanelPage`, `MapPanelChrome`, `EventsMapHost`; 2026-12-04, in place of the deleted
`EventMapCardList` and `EventPreviewCard`; a tournament's page of the panel is `TournamentMapPanelPage`,
[Tournaments Views](../../Tournaments/Views/EGM.md)) and the location picker, and the cards and rows
other features reuse (`EventCard`, `EventCardList`,
`EventFactsCard`, `EventLocationMap`, `ParticipantRow`, `PlaceFields`, `PlaceNameField`, `PlaceDetailField`,
`PlaceSuggestionRows`,
`HostingGroupRow`, `PlacePickerRow`, `PriceAmountField`,
`SkillLevelPicker`). Views
draw what the [ViewModels](../ViewModels/EGM.md) decide and call back into them; copy comes from `AppBranding`,
sizes from `DesignTokens`, identifiers from `AccessibilityIdentifiers`, decisions from the
[Models](../Models/EGM.md) enums.

## Interface

- `EventListView<Header: View>` (`lily/Features/Events/Views/EventListView.swift`,
  `EventListView+Content.swift`): `init(listTitle: String?, viewModel: EventListViewModel,
  dependencies: AppDependencies, refreshHeader: @escaping () async -> Void, @ViewBuilder header:)`. State:
  `presentation: EventsPresentation`, `presentedSheet: ExploreSheet?`,
  `wizardModel: AppCreationWizardModel?` (made once per presentation in `present(_:)`, owned above
  both presenters so a mid-flow width-class change re-hosts the wizard), `isMapPanelUp` (2026-12-04, written by
  the map), `headerHeight`. Members: `showsMapAlone`,
  `sheetContent(for:)` (sign-in and, since 2026-12-04, the invite sheet of `.inviteToEvent(id)` and of
  `.inviteToTournament(id)`; the shared presenter hosts the wizard itself, since 2026-11-14),
  `mapHost: EventsMapHost` and `presentFromMap(_ sheet: ExploreSheet)` (2026-12-04, what the map's panel gets),
  `wizardDismissed()`, `consumePendingCreate()`, `presentForUser(_:)`,
  `presentationPicker`, `content`, `listContent`, `eventList`, `filteredOutState`, `loadFailedState`,
  `emptyState`, `stateSlot`, `refreshableScroll`. Its `NavigationStack` is bound to `AppNavigation.explorePath`
  (`@Bindable`) and wears `.animatesTabBar(depth: navigation.explorePath.count)`, so Explore's pushed details
  fade the bar away like Home's and Chats' do (2026-11-24; before, the stack had no bound path and a pushed screen's
  hide would have popped the bar in one frame; a fade by opacity since 2026-12-04, when the system's own hide
  was filmed as a cut), and the same root lays the dark band the bar floats over (`TabBarUnderlay`).
- `EventDetailView` (`lily/Features/Events/Views/EventDetailView.swift`, rewritten 2026-11-27, the detail redesign):
  `init(viewModel: EventDetailViewModel, dependencies: AppDependencies)`; a `ContentScreen { ScrollView }` of
  `DetailHeader` (the sport's mark, the title, the start — joined with "Until …" when the finish is known — as
  the caption, and since 2026-12-01 the host's line as the `status` chip), the Details section (`EventFactsCard`),
  the hosting group's `HostedInCard` when `event.group` is set
  (2026-11-28), the People card, the About section and `EventLocationMap`,
  under `detailMargin` padding and `readableColumn()`; hosts `EditEventSheet` and the invite sheet
  (`InvitePeopleSheet` over `makeEventInvitePeopleViewModel(for: event.id)`) in `.sheet(isPresented:)`; the People
  row pushes `EventPeopleDestination(event:)`, registered at the stack roots (`GroupDestinations`), and the pushed
  `EventPeopleView` owns its own `EventPeopleViewModel` held in `@State` (the registering stack's re-render re-runs
  the destination closure with a fresh model); the detail
  pushes `viewModel.openedRoom`'s chat in place through the shared `chatDestination(item:dependencies:)`
  (2026-11-15); the join/leave control sits in the pinned `DetailActionBar` (`safeAreaInset(edge: .bottom)`) beside
  the chat and invite icon shortcuts — the chat takes the primary slot as "Open chat" where the caller has nothing
  to join or leave (2026-11-30); the host's line reads in the header and the bar holds buttons alone (2026-12-01;
  the bar's `notice` the day before) — and the toolbar holds `EventMenu` under
  `canEdit` (2026-11-29: the host's Edit
  inside the "…" menu, the same bar-and-menu split as a group's and a tournament's; a `lilyToolbarTextButton()` Edit
  item, the private `editButton`, before); wears `.hidesTabBarOnCompact()` right after its inline title (2026-11-24,
  the detail-subpage rule):
  on a compact width the floating tab bar fades away with the push and back in with the pop — the stack root's
  `animatesTabBar` owns the animation (the bar's opacity first, then the system's hide, 2026-12-04) — and nothing
  changes on a regular width. Known cost: the detail is laid out with the bar's safe area until the hide lands, so
  its pinned bar drops about 0.25 s into the push.
- `EventMenu(onEdit: () -> Void)` (`lily/Features/Events/Views/EventMenu.swift:EventMenu`, 2026-11-29): the "more"
  menu of an event, which manages the event itself — one item, the host's Edit (`AppBranding.Events.Edit.action`,
  `DesignTokens.Symbols.edit`, identifier `eventEdit` = "event-edit") — under a `Label(AppBranding.Events.event,
  systemImage: DesignTokens.Symbols.more)` stamped `eventMore` = "event-more". What a player does (chat, invite,
  join, leave) lives in the pinned bar, never here too.
- `EventPeopleView(viewModel: EventDetailViewModel)` and the navigation value `EventPeopleDestination { eventId }`
  (`lily/Features/Events/Views/EventPeopleView.swift`, 2026-11-27): the full "Who's in" list the People card's row
  pushes — Hosting (`participants.filter(\.isHost)`) then Going as `DetailSection`s of
  `ParticipantRow(participant:isSelf:)`, `AppBranding.People.nobodyGoingYet` when nobody joined, a spinner only while
  the first load is out (`isLoadingParticipants` with no participants); titled
  `AppBranding.Events.participantsTitle`, wearing `.hidesTabBarOnCompact()`, loading through the detail's own view
  model (`.task { await loadParticipants() }`), so a join or leave made on the detail is already in the list.
  (`EventActionRow` deleted the same day: the pinned bar carries chat and invite under the same `event-action-chat` /
  `event-action-invite` identifiers.)
- `EventLoaderView(viewModel: EventLoaderViewModel, dependencies:)`
  (`lily/Features/Events/Views/EventLoaderView.swift`, 2026-11-15): the state ladder behind a pushed
  `EventDestination` — a spinner, the detail (`makeEventDetailViewModel`, its `onChange` recording `eventChanges`),
  an `EmptyStateView` for a gone event ("This event is no longer available"), `loadFailed` with Try again; inline
  title, the destination's name on the loading and gone states (2026-11-23; the loaded detail keeps its own look),
  and the destination's `context` handed to the detail, so a loader behind a room's info button offers no Open chat.
  Wears `.hidesTabBarOnCompact()` like the detail (2026-11-24).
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
- `EventFilterButton` (`lily/Features/Events/Views/EventFilterButton.swift`): `viewModel: EventListViewModel`; a
  toolbar button presenting `EventFilterSheet` (`EventFilterSheet.swift`: `viewModel`, `onDone`) as a `lilyFormSheet()`
  (full screen on the iPhone, like the create forms; a dropdown popover before 2026-11-05), the filled/outline glyph and
  the VoiceOver value on the button, one `filterPanelOpened`/`filterPanelClosed` pair per sheet session.
- `EventsMapView` (`lily/Features/Events/Views/EventsMapView.swift`): `init(viewModel: EventListViewModel,
  isPanelUp: Binding<Bool>, host: EventsMapHost)` (2026-12-04; `trailingInset: CGFloat = 0` before, room kept free
  beside the selected cards for a floating button): `isPanelUp` tells the screen whether the selected pin's panel
  is up, `host` is what the panel needs from that screen;
  `EventMapPin(symbolName: String, isSelected: Bool, count: Int = 1, selectionAnimation: Animation? = nil)`
  (`lily/Features/Events/Views/EventsMapView.swift:EventMapPin`; the glyph is its member's, the sport of a game or
  the trophy of a tournament, where it took `type: EventType` before tournaments joined the map on 2026-12-04;
  over 1 it wears the count on an accent badge,
  `DesignTokens.Layout.mapPinBadgeInset`); its private `selectedStackPanel` draws
  `EventMapPanel(stack:events: viewModel, host:onDismiss:)`, whose `onDismiss` clears the selection,
  moving in from the bottom with a fade and leaving by a fade alone (`panelTransition`)
  (`lily/Features/Events/Views/EventsMapView.swift:EventsMapView`).
- `EventsMapHost(dependencies: AppDependencies, tournaments: TournamentListViewModel?, present: (ExploreSheet) ->
  Void)` (`lily/Features/Events/Views/EventsMapHost.swift:EventsMapHost`, 2026-12-04): what the events map needs
  from the screen it stands on: the makers behind its panel, the tournaments that stand on the map beside the
  games (the public ones taking entries; `nil` in a build without tournaments), and the screen's one sheet slot
  for what the panel asks to present (sign-in, the invite sheet).
- `EventMapPanel(stack: EventMapStack, events: EventListViewModel, host: EventsMapHost, onDismiss: () -> Void)`
  (`lily/Features/Events/Views/EventMapPanel.swift:EventMapPanel`, 2026-12-04; the list parameter was `listing`
  until tournaments joined the same day): the panel for the selected spot of the map, one game or tournament at a
  time, with steps between them when several stand on the spot; private state `shownID: MapEntry.ID?` (the entry
  on the page) and `isExpanded`.
- `EventMapPanelPage(event: SportEvent, listing: EventListViewModel, isExpanded: Binding<Bool>, chrome:
  MapPanelChrome)`
  (`lily/Features/Events/Views/EventMapPanelPage.swift:EventMapPanelPage`, 2026-12-04): one event in the panel, a
  `PullUpPanel` ([Components](../../../Core/UI/Components/EGM.md)) whose summary, details and actions it fills. It
  owns an `EventDetailViewModel` in `@State`, made in `init` through
  `chrome.host.dependencies.makeEventDetailViewModel(for: event, onChange: listing.replace)`, and its `distance` is
  `listing.distanceText(for: event)`, read in `init`.
- `MapPanelChrome(host: EventsMapHost, onDismiss: () -> Void, pager: MapPanelPager?)`
  (`lily/Features/Events/Views/MapPanelChrome.swift:MapPanelChrome`, 2026-12-04; nested as
  `EventMapPanelPage.Chrome` until the tournament's page needed it too): what a page of the map's panel takes from
  the panel and the map around it; `pager` is the steps between the things standing on the spot, `nil` for a spot
  with one.
- `MapTapGesture(onTap: (CGPoint) -> Void)` (`lily/Features/Events/Views/MapTapGesture.swift:MapTapGesture`,
  2026-12-04): a `UIGestureRecognizerRepresentable` whose recognizer reports a tap's place in the
  space of the view it is on as the finger lifts; `static isOnAControl(_ view: UIView?) -> Bool` is the touch
  filter (a `UIControl`, or MapKit's `MKUserTrackingButton`, `MKCompassButton`, `MKScaleView`,
  or any view inside one). The recognizer is `MapTapRecognizer`
  (`lily/Features/Events/Views/MapTapGesture.swift:MapTapRecognizer`), a `final class` over `UIGestureRecognizer`
  with no members of its own to call: one finger down and up again that never travelled further than
  `DesignTokens.Layout.mapTapSlop` (a `UITapGestureRecognizer` until a short pan read as a tap, later on
  2026-12-04).
- `EventLocationMap(event: SportEvent)` (`lily/Features/Events/Views/EventLocationMap.swift`): the event's spot pinned
  (`EventMapPin`, selected look) at `AppConfig.Location.pickerRegionMeters` scale, `interactionModes: []`, height
  `DesignTokens.Layout.detailMapHeight`, clipped to `Radius.md`, identifier
  `AccessibilityIdentifiers.eventDetailMap`; drawn on the detail after the facts card (2026-11-05, on the user's "I
  should be able to see the map too when opening an event"). Since 2026-11-06 the whole card is a `Button` handing the
  spot to Apple Maps (`event.location.openInMaps()`, the `EventLocation.openInMaps()` of
  [Services](../Services/EGM.md) that the map's panel shares since 2026-12-04; a private copy before), wearing an
  "Open in Maps" chip at its bottom trailing corner, since the map itself does not pan. The `Map` is keyed by
  `.id(event.location.coordinate)`, because `Map(initialPosition:)` is read once per identity and the detail stays on
  screen through an edit (`EventDetailViewModel.accept`): a saved edit that moves the spot rebuilds the camera on the
  new spot. For VoiceOver the card is one `Button` element (no `.accessibilityElement(children: .contain)`, which made
  it a container), labelled `AppBranding.Events.openInMaps` (a Button, so one element with the button trait), the identifier
  `eventDetailMap` on that button.
- `LocationPickerView` (`lily/Features/Events/Views/LocationPickerView.swift`):
  `init(coordinate: Binding<Coordinate?>, drawsBackground: Bool = true)`; a map under a fixed pin.
  `drawsBackground: false` renders the same layout without the picker's own `ContentScreen`, for the creation
  wizard, whose shell already draws the flow's one aurora (2026-11-11); the edit forms' `PlacePickerRow` keeps the
  default and today's look.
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

## Invariants

- Layout (`EventListView`): `EventListLayout.resolve(mode: layoutMode)`; the toolbar leads with the shared
  `ProfileCornerButton` at `.topBarLeading` (Explore's stack root; `lily/Features/Shell/Views`, 2026-11-07), the
  trailing items unchanged; `.switchable` draws one column with the
  create button floating over it and a segmented list/map `Picker` in the toolbar under
  `.sharedBackgroundVisibility(.hidden)`, its `content` wearing `.segmentFade(on: showsMapAlone)` so the list and
  the map cross-fade in place when the picker flips (2026-11-30; `lily/Core/UI/Layout/SegmentFade.swift`);
  `.sideBySide` draws the content column at
  `DesignTokens.Layout.exploreContentFraction` beside a permanent map pane (`accessibilityElement(children:
  .contain)` before `AccessibilityIdentifiers.exploreMapPane`) with no picker. The create button is in the tree
  only while `!hidesCreateButton` (`showsMapAlone && isMapPanelUp && !layoutMode.isRegular`, 2026-12-04): on a
  compact width, with the map as the whole content and its panel up, the "+" leaves on an opacity transition
  (`.easeInOut(Duration.fast)` on `hidesCreateButton`, at `.zIndex(1)` so it leaves above the map) and comes back
  when the panel goes, since on a phone the panel stands where the "+" floats. On a regular width the panel is a
  column at the leading edge and the two never meet, so the "+" stays; in `.sideBySide` it is over the content
  column whatever the pane's panel does
  (`lily/Features/Events/Views/EventListView.swift:EventListView.withCreateButton`).
- `listContent` (`EventListView+Content`) switches on `viewModel.screenState` (the view model's own
  `EventListScreenState`, see [ViewModels](../ViewModels/EGM.md)): `.loading` a
  `ProgressView`, `.failed` / `.empty` / `.filteredOut` an `EmptyStateView` (filtered-out offers
  `viewModel.showEverything`), `.list` the title and `EventCardList(events: viewModel.visibleEvents, distance:
  viewModel.distanceText)`. Each state has its own `refreshableScroll` under the header; `showsMapAlone` replaces it
  all with the map.
- Triggers (`EventListView`): `.task(id: dependencies.eventChanges.version)` → `loadIfStaleNearTheUser()`;
  `scenePhase` becoming `.active` → `refreshUserLocation()`; `presentation` change → `presentationChanged(to:)`;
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
  its stack `[host] + goingNames`, the joined non-host names behind the host. The toolbar item, `EventMenu`, shows
  only when `canEdit`, so nobody but the host has the menu (its one item sets `isEditing`; the Edit text button it
  replaced 2026-11-29 was gated the same way); `.task` calls `recordViewed()` then
  `loadParticipants()`.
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
  `host.tournaments?.visibleTournaments` (2026-12-04; the events alone before), so the events filter narrows the
  games and never the tournaments; a selection whose stack is gone (the filter hid it, or a reload regrouped the
  pins) is dropped, through `onChange(of: stacks.map(\.id))`. The pins
  are `EventMapStack.stacks(of:)` over those as `MapEntry` values ([Models](../Models/EGM.md)): what stands on one
  spot (two overlapping pins left the one behind unselectable) shares a pin labelled with the place and wearing
  the count, a pin carries the glyph of its first member (`stack.entries[0].symbolName`), and the selection is the
  stack's id.
  Selecting one pulls up its panel (`EventMapPanel`, 2026-12-04; a card per member beside the floating "+" before)
  at the map's bottom, inside the safe area: as wide as the map on a compact width and at most
  `DesignTokens.Layout.mapPanelMaxWidth` (420) while `layoutMode.isRegular`, at the `ZStack`'s bottom leading
  corner, `Layout.mapPanelMargin` (8) from the sides and `Spacing.sm` from the bottom. The selection animates under
  one implicit `.snappy(Duration.fast)` on `selectedStackID` (nil
  under Reduce Motion, read from `\.motion`); the panel sits at `.zIndex(1)`, so it leaves above the map instead of
  sliding out under it. The
  map tells its screen whether the panel is up: `onChange(of: selectedStack != nil, initial: true)` writes
  `isPanelUp`, `onDisappear` sets it `false`, and `onAppear` writes it again, since a page pushed over the map
  makes it disappear with its selection kept.
  Since 2026-12-04 the map answers every tap itself: `.gesture(MapTapGesture { ... })` on the `Map` inside a
  `MapReader`
  (`lily/Features/Events/Views/MapTapGesture.swift:MapTapGesture`, a `UIGestureRecognizerRepresentable` over a
  `MapTapRecognizer` with `cancelsTouchesInView = false`, recognising simultaneously with every other
  recognizer and refusing a touch for which `MapTapGesture.isOnAControl` holds, so the map's location button
  stays its own). `MapTapRecognizer` takes the first touch only when it is the one touch on screen and fails
  for any other; it remembers where that finger landed (in the window's space), fails once the finger is more
  than `DesignTokens.Layout.mapTapSlop` (10 pt) from there at any moment or a second finger joins, ends in
  `touchesEnded`, is cancelled with the touch and forgets the start in `reset()`. It counts no taps and keeps no
  time: each lift within the slop is a tap, a held finger included. UIKit's own tap recognizer stood here first
  and forgave a finger a 36 pt drag, so a short pan read as a tap on bare map and dropped the panel
  (`lily/Features/Events/Views/MapTapGesture.swift:MapTapRecognizer`).
  It fires as the finger lifts, where MapKit's selection and a SwiftUI tap gesture on a `Map` wait about half a
  second for a double tap to be ruled out. `answerTap(at:in:)` makes one `MapTap.Pin(id: stack.id, anchor:,
  titleLength: stack.title.count)` per stack, the anchor from `MapProxy.convert(_:to: .local)` (a stack the
  proxy cannot place is left out); while it can place none though there are stacks it returns, and the tap is
  left to MapKit. Otherwise it sets `selectedStackID` to the stack `MapTap.pin(at:pins:)` names (a tap on a pin's
  body, on the title under it or in the margin around it, in that order where pins crowd, the nearest among
  equals; [Models](../Models/EGM.md)) or to `nil` for bare map, and then calls `echo.tapAnswered(at: .now)`
  (`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.answerTap(at:in:)`). MapKit still reports its
  own pick for the same tap about half a second later, a deselection and then a selection, and for crowded pins
  it may name another pin, so
  `Map(selection:)` is given `mapKitSelection`, not the state: a binding that reads `selectedStackID` and whose
  setter (`guard let reported, !echo.isEcho(at: .now)`) returns without writing for every deselection, whenever
  it comes, and for anything reported while `echo.isEcho(at: .now)` (`MapSelectionEcho`, a `@State`: within
  `AppConfig.Events.mapSelectionEchoSeconds`, 1 s, of the last tap the map answered). It writes only a selection
  outside that window, so MapKit is heard only when it selects a pin unasked (an annotation activated through
  VoiceOver), and whatever it reports within a second of a touch tap is dropped. A deselection is never
  MapKit's to make: it also reports one when it is brought back in line with the map's own pick, which would
  take the panel down, and the selection clears through the map's own tap on bare map, the panel's `onDismiss`
  and the `onChange(of: stacks.map(\.id))` that drops a selection whose pin is gone
  (`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.mapKitSelection`). After a dropped report
  MapKit's own idea of the selection may differ from `selectedStackID`; the pins and the panel are drawn from
  `selectedStackID` alone. A pin has no tap gesture of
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
  2026-11-06 until then): it shows the entry whose id is `shownID`, else the first (`stack.entries.firstIndex {
  $0.id == shownID } ?? 0`): the first entry until a step is taken, and again when the one shown has left the
  spot; by id, because a reload may reorder the spot and the page must not change hands (the stack's members were
  events alone, `stack.events`, until tournaments joined on 2026-12-04). A game is
  one `EventMapPanelPage`, a tournament one `TournamentMapPanelPage`
  ([Tournaments Views](../../Tournaments/Views/EGM.md)) handed `host.tournaments` as its list and drawn only while
  that is set; each is keyed `.id(entry.id)`, so every page holds its own view model, one's
  join never shows on its neighbour, and a newer copy from the list reaches the same page (through its view
  model's `show(_:)`) instead of making a new one. `isExpanded` is the panel's, so the height survives a step
  between entries. Both pages get the same `MapPanelChrome(host:onDismiss:pager:)`: a
  stack of more than one hands a `MapPanelPager(place: stack.entries[0].location.name, position: shown + 1,
  count:)` whose steps set `shownID` to the neighbour's id, the index clamped to the stack; a stack of one hands
  `nil`. Several entries on a spot are never a list. The container is `.accessibilityElement(children:
  .contain)` under `AccessibilityIdentifiers.mapSelectedCard` ("map-selected-card"), so a UI test finds it among
  `app.otherElements` and the children keep their own identifiers (the identifier stamped the card links, buttons,
  before) (`lily/Features/Events/Views/EventMapPanel.swift:EventMapPanel`).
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
  its `nonBlankTrimmed` text is set, and `pageLink`: a `MapPanelPageLink(value: shown, person: hostName, caption:
  People.hostedBy(name:), title: AppBranding.Events.eventPage)` (Components; identifier `mapPanelPage`), a
  `NavigationLink(value:)` that the stack's `navigationDestination(for: SportEvent.self)` answers with the detail. Taps:
  the heading with the facts (not the pager) and the details each wear `pullUpPanelTap(isExpanded:)`, so a tap on
  those words pulls the panel up or folds it and never opens the event, whose page is this one row; the pager's
  steps, the page link and the actions keep their own taps, and a disabled control passes none on to the panel.
  Actions:
  `primary` under `mapPanelPrimary`, switching on `viewModel.panelAction`: `.join` a prominent `AsyncButton` →
  `viewModel.join()`; `.signIn` a prominent `Button` with the same `AppBranding.joinAction` title →
  `chrome.host.present(.signIn)`; `.leave` a glass `AsyncButton` → `viewModel.leave()`, with no confirmation, like
  the detail's; `.full` a prominent `AsyncButton(AppBranding.eventFullAction)` with no action, so disabled;
  `.hosting` `MapPanelNotice(text: AppBranding.hostingNotice)`, the line in `.secondary`; `.none` a `Spacer`.
  Then `MapPanelSideActions(location: shown.location, onInvite:)`: Directions
  (`lilyGlassIconButton()`, `Symbols.directions`, labelled `AppBranding.Events.openInMaps`, `mapPanelDirections`)
  → `shown.location.openInMaps()`, and, only while `viewModel.permissions.canInvite` (the page hands `nil`
  otherwise), Invite
  (`lilyGlassIconButton()`, `Symbols.invite`, labelled `AppBranding.Groups.invite`, `mapPanelInvite`) →
  `chrome.host.present(.inviteToEvent(shown.id))`
  (`lily/Features/Events/Views/EventMapPanelPage.swift:EventMapPanelPage`). The start fact, the description, the
  notice and the side actions are [Components](../../../Core/UI/Components/EGM.md)' since the tournament's page
  shared them (2026-12-04); they were this page's own.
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

## Side Effects

- View-model calls: `loadIfStaleNearTheUser`, `refreshUserLocation`, `load` (pull-to-refresh, after
  `refreshHeader()`), `presentationChanged`, `showEverything`, `updateFilter` / `toggleType` / `clearFilter`,
  `filterPanelOpened` / `filterPanelClosed`, `distanceText`, `recordViewed`, `loadParticipants`, `join`, `leave`,
  `accept`; the form writes `viewModel.draft` through bindings. The map's panel page (2026-12-04) makes its own
  `EventDetailViewModel` through `makeEventDetailViewModel(for:onChange: listing.replace)` and calls its `join`,
  `leave` and `show`, so a join or leave from the panel writes through the detail's path and reaches the list
  through `EventListViewModel.replace`; it never calls `recordViewed` or `loadParticipants`. The map reads
  `host.tournaments?.visibleTournaments` and loads nothing through that list; a tournament's page of the panel
  writes through its own `TournamentDetailViewModel` ([Tournaments Views](../../Tournaments/Views/EGM.md)).
- Navigation: the panel's page link pushes its `SportEvent` by value (2026-12-04);
  `navigationDestination(for: SportEvent.self)` pushes `EventDetailView`, whose own
  `navigationDestination(for: EventPeopleDestination.self)` pushes `EventPeopleView` over the same view model
  (2026-11-27);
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
  `Map` (`MapTapGesture` over `MapTapRecognizer`). The detail's map card and the panel's Directions leave the app
  for Apple Maps through `EventLocation.openInMaps()`.

## Verification

- Run: `./scripts/ci.sh unit` from the repository root (`lilyTests/Events/EventListScreenStateTests.swift`,
  `MapFramingTests.swift`, `PickerSettlePolicyTests.swift`, and since 2026-12-04 `MapTapTests.swift` (which pin a
  tap is for), `MapSelectionEchoTests.swift` (which of MapKit's reports are dropped), `EventMapStackTests.swift`
  (what shares a pin),
  `MapTapGestureTests.swift` (the control filter alone) and, for what the panel's main control offers and `show`,
  `EventPanelActionTests.swift`; the panel's drag is `lilyTests/UI/PullUpPanelDragTests.swift`); the screens are
  exercised by `./scripts/ci.sh ui`
  (`lilyUITests`; `LilyEventEditTests.openEditSheet` reaches the edit sheet through "event-more" then "event-edit"
  since 2026-11-29, and a non-host's detail is asserted to have no "event-more").
- The map's panel (2026-12-04), in `lilyUITests/LilySmokeTests+Map.swift`. The first three zoom the map in
  (`zoomMapIn`, a pinch) and walk "Hills ride", which stands clear of every other pin:
  `testATapOnTheMapHidesTheSelectedCard` (a tap beside the pins and the first tap of a double tap hide the panel;
  a tap on the pin's title, a pan and a pinch keep it), `testTheMapPanelPullsUpAndSendsAGuestToSignIn` (the "+"
  leaves with the panel up and comes back; the grabber shows the description and the page link; the link opens the
  event and Back returns to the pulled-up panel with the "+" still away; a guest's Join presents sign-in; the
  close button sends the panel away) and `testTheMapPanelFollowsADrag` (a drag up by the heading pulls the panel
  up, a drag down folds it, a tap on its words pulls it up again, the grabber folds it, and a drag down from rest
  sends it away). `testTheMapPanelJoinsLeavesAndInvites` keeps the tennis filter and "Doubles, all levels" at the
  opening zoom, among the tournaments' pins (signed in: Join becomes Leave and
  "3 spots left" becomes "2 spots left", Invite appears once joined and opens the invite sheet, Leave becomes Join
  again). `testTheMapPanelEntersATournament` (signed in, zoomed in) joins the "Moabit Badminton Open" from the
  panel ("0 of 8 players" becomes "1 of 8 players", "You're in" and Invite appear, Invite opens the invite sheet),
  then taps "Kickers Cup", which stands half over a game's pin, on its side away from that pin: the panel offers
  "Join with your team", no "Leave" (the neighbouring game's control) may appear within two seconds (MapKit's
  late pick must not take the panel over), a 36 pt pan of the map after it must leave the panel up and the cup's
  (the travel UIKit's tap recognizer forgave; `MapTapRecognizer`'s slop has no unit test, this pan and the 50 pt
  one of `testATapOnTheMapHidesTheSelectedCard` hold it), and the control opens the tournament's page. And
  `lilyUITests/lilyUITests.swift:LilySmokeTests.testMapSelectedCardStaysAboveTheTabBar` (the panel's bottom edge
  against the tab bar's top). `LilySmokeTests+Map` asks for a pin as `app.otherElements[title]`, because the
  panel's heading carries the same words as text. Rendering was looked at by screenshot on the iPhone 17 Pro and
  iPad Pro 13-inch simulators (iOS 26.5; `docs/notes/events.md`, 2026-12-04); not on a phone, and no film of the
  drag exists.
