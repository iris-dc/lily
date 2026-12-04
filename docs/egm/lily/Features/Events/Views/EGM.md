# Events Views

Source: `lily/Features/Events/Views/`

## Overview

The SwiftUI screens and components of the Events feature: the Explore screen (`EventListView` with its `+Content`
extension), the event detail with its pushed "Who's in" list (`EventPeopleView`, 2026-11-27), the shared event form and its edit sheet (creating walks the wizard since slice 3 of
the creation-wizard plan, 2026-11-11), the filter button and sheet, the events
map and the location picker, and the cards and rows other features reuse (`EventCard`, `EventCardList`,
`EventPreviewCard`, `EventMapCardList`,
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
  both presenters so a mid-flow width-class change re-hosts the wizard), `headerHeight`. Members: `showsMapAlone`,
  `sheetContent(for:)` (sign-in only since 2026-11-14 — the shared presenter hosts the wizard itself),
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
  trailingInset: CGFloat = 0)` (room kept free to the right of the selected cards for a floating button);
  `EventMapPin(type: EventType, isSelected: Bool, count: Int = 1, selectionAnimation: Animation? = nil)` (over 1 it wears the count on an accent badge,
  `DesignTokens.Layout.mapPinBadgeInset`); its private `selectedStackCards` draws
  `EventMapCardList(stack:distanceText: viewModel.distanceText(for:))` padded `Spacing.lg` plus `trailingInset`,
  moving in from the bottom with a fade and leaving by a fade alone (`cardTransition`, 2026-12-04)
  (`lily/Features/Events/Views/EventsMapView.swift:EventsMapView`).
- `MapTapGesture(onTap: (CGPoint) -> Void)` (`lily/Features/Events/Views/MapTapGesture.swift:MapTapGesture`,
  2026-12-04): a `UIGestureRecognizerRepresentable` whose `UITapGestureRecognizer` reports a tap's place in the
  space of the view it is on as the finger lifts; `static isOnAControl(_ view: UIView?) -> Bool` is the touch
  filter (a `UIControl`, or MapKit's `MKUserTrackingButton`, `MKCompassButton`, `MKScaleView`,
  or any view inside one).
- `EventMapCardList(stack: EventMapStack, distanceText: (SportEvent) -> String?)`
  (`lily/Features/Events/Views/EventMapCardList.swift:EventMapCardList`, split out of `EventsMapView` 2026-11-06): the
  selected stack's cards, one `NavigationLink(value:)` per event: a single event is its card alone on the card's own
  glass, several sit in one glass panel (`Radius.card`) headed by the place and the count, each card drawn
  `EventPreviewCard(surface: .inset)`, in Core's `PressFeedbackButtonStyle(motion:)`
  (`lily/Core/UI/Components`; this file's private `MapCardButtonStyle` until 2026-12-02, when the interests
  picker's bubble became its second user: dim `Opacity.pressedCard` plus, when `motion.allowsMovement`, shrink
  `Layout.pressedCardScale` exactly while pressed, animated `.easeOut(Duration.fast)` both ways so the release
  visibly lets go).
- `EventLocationMap(event: SportEvent)` (`lily/Features/Events/Views/EventLocationMap.swift`): the event's spot pinned
  (`EventMapPin`, selected look) at `AppConfig.Location.pickerRegionMeters` scale, `interactionModes: []`, height
  `DesignTokens.Layout.detailMapHeight`, clipped to `Radius.md`, identifier
  `AccessibilityIdentifiers.eventDetailMap`; drawn on the detail after the facts card (2026-11-05, on the user's "I
  should be able to see the map too when opening an event"). Since 2026-11-06 the whole card is a `Button` handing the
  spot to Apple Maps (`MKMapItem(location:address:)`, named after the place, `openInMaps()`), wearing an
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
  `EventPreviewCard(event:detail:surface: = .glass)`
  (`lily/Features/Events/Views/EventPreviewCard.swift:EventPreviewCard`; `Surface` is `.glass`, the card's own
  `Radius.md` glass when it stands alone over the map, or `.inset`, an ink wash at `Opacity.mapPanelCardWash` (0.07) on
  the same radius inside the many-events panel, so glass never sits on glass (2026-11-06); since
  2026-11-06 two rows on that `Radius.md` surface: the sport mark (`AvatarCircle`, `.sport`, `Layout.mapCardMarkSize`), the
  title in `Fonts.itemTitle` and ink, wrapping to `Layout.mapCardTitleLines` (2) rather than cut (its column takes the
  width the mark and the trailing facts leave, and `fixedSize(horizontal: false, vertical: true)` lets it take the
  second line), over the group's name (`Symbols.groups`) or else the place (`Symbols.location`),
  the `detail` (distance) in `.secondary` and the price in ink semibold when not free, trailing; then a footer with the
  abbreviated relative start in an ink capsule (`Opacity.mapCardCapsuleFill`, the `Symbols.time` clock in the accent)
  and the spots beside a `CapacityMeter` `Layout.mapCardMeterWidth` wide when the game has a capacity),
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
  .contain)` before `AccessibilityIdentifiers.exploreMapPane`) with no picker.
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
  `position.positionedByUser`); pins are `viewModel.visibleEvents`; a selection whose stack is gone (the filter hid it, or a reload regrouped the pins) is dropped, through `onChange(of: stacks.map(\.id))`. The pins
  are `EventMapStack.stacks(of: visibleEvents)`: events on one spot (two overlapping pins left the one behind
  unselectable) share a pin labelled with the place and wearing the count, and the selection is the stack's id.
  Selecting one shows a card per member at the bottom leading edge with `trailingInset` kept free on its right, beside
  the floating "+" rather than above it, each a `NavigationLink(value:)` in `PressFeedbackButtonStyle` (`.plain` kept its
  dim after the pop). The selection animates under one implicit `.snappy(Duration.fast)` on `selectedStackID` (nil
  under Reduce Motion, read from `\.motion`); the cards sit at `.zIndex(1)`, so they leave above the map instead of
  sliding out under it; each pin's `onTapGesture` selects at once instead of after MapKit's double-tap wait.
  Since 2026-12-04 the map hears its own taps: `.gesture(MapTapGesture { ... })` on the `Map` inside a `MapReader`
  (`lily/Features/Events/Views/MapTapGesture.swift:MapTapGesture`, a `UIGestureRecognizerRepresentable` over a
  `UITapGestureRecognizer` with `cancelsTouchesInView = false`, recognising simultaneously with every other
  recognizer and refusing a touch for which `MapTapGesture.isOnAControl` holds, so the map's location button
  stays its own).
  It fires as the finger lifts, where MapKit's selection and a SwiftUI tap gesture on a `Map` wait about half a
  second for a double tap to be ruled out. A tap for which `MapTap.isClearOfPins(_:anchors:)` holds, over the pins'
  anchors (`MapProxy.convert(_:to: .local)`), clears `selectedStackID`; a tap on a pin, in MapKit's margin around
  it or in the room of its title is left to the pin's own tap or to MapKit. The first tap of a double-tap zoom
  clears the selection too; a pan, a pinch, the card's own tap and the location button keep it. The cards of each
  stack carry `.id(stack.id)`: another pin's cards replace them as a whole, rising in while the old ones fade where
  they stand over `DesignTokens.Duration.mapCardLeave` (0.1 s), a plain cut under Reduce Motion
  (`cardTransition`). `EventMapPin` takes `selectionAnimation: Animation?` (default `nil`, a cut) and animates its
  selected look on it, since the map draws a pin outside the screen's animation; the map hands it
  `.snappy(Duration.fast)`, `nil` under Reduce Motion. The cards
  are drawn by `EventMapCardList` (2026-11-06; the scroll state moved there from `EventsMapView`). Only the map
  `ignoresSafeArea(edges: .bottom)`.
- Card list (`EventMapCardList`): one event is its card alone (`surface: .glass`). A stack of more than one is one
  glass panel (`lilyGlass(in: .rect(cornerRadius: Radius.card))`, the app's plain glass over its dark underlay
  since 2026-12-04; the black-tinted glass on 2026-12-03, `.regular` before; padded `Spacing.sm`, at most
  `Layout.mapSelectedCardWidth`) holding a header row, the accent `Symbols.pickedLocation` glyph, the first event's
  `locationName` in ink semibold and `AppBranding.Events.eventsHere(count)` in `.secondary`, combined for
  accessibility, over the cards drawn `surface: .inset` (an ink wash, never glass on the panel's glass). The cards sit
  in a `ScrollView` as tall as its content up to `Layout.mapCardListMaxHeight` (400, about three and a half cards, so
  the cut card says there is more; 352 before 2026-11-06) through `onGeometryChange` into `cardListHeight` (a
  `fixedSize` ignored the cap and overflowed under the "+"), `scrollBounceBehavior(.basedOnSize)`, and scrolled back
  to the top for every selection: since 2026-12-04 the map gives each stack's list its own identity
  (`.id(stack.id)` in `EventsMapView`), so `cardScroll` starts afresh (before, an `onChange(of: stack.id)` on a
  `ZStack` over both branches reset it). Before the first
  measurement the list is `Layout.mapCardListUnmeasuredHeight` (1 pt) tall. The edges come from the scroll geometry, not from which cards are visible: `onScrollGeometryChange` builds
  `MapCardListEdges(offset:contentHeight:containerHeight:)` (see [Models](../Models/EGM.md)), so they hold at
  accessibility type sizes, where one card can be taller than the list. A mask dissolves the top
  `Layout.mapCardListFade` points to clear while `edges.hasMoreAbove` and the bottom ones while `edges.hasMoreBelow`,
  so the cut card fades into the panel (`lily/Features/Events/Views/EventMapCardList.swift:EventMapCardList`). In the panel, while whole
  cards are left below (`MapCardListEdges.cardsBelow(in:visible:)` above zero, so never for a lone card), a "+N more" pill (`Events.moreBelow(MapCardListEdges.cardsBelow(in:visible:))`, `Symbols.moreBelow`,
  `.titleThenIcon`, `LilyTheme.Fonts.caption` as it is; semibold until 2026-12-03, when button labels lost their
  extra weight) sits over the bottom as `lilyProminentButton(sizing: .fitted, controlSize:
  .regular)`, white on the accent prominent glass with a full-size target, and scrolls to the end; it enters from
  `Layout.mapMorePillEntryScale` with a fade. The visible cards for its count come from
  `onScrollTargetVisibilityChange` at `Layout.mapCardVisibleShare` (0.01: any part of a card in view counts, so a
  card taller than the list still counts; 0.5 before 2026-11-06). Both fades and the pill animate under one
  `.animation(_, value: edges)`, `.snappy(Duration.fast)`, nil under Reduce Motion. The `mapSelectedCard` identifier
  is on the inner stack, where it stamps the card links (`app.buttons`); set on the scroll view it reached no element.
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
  a group; `EventPreviewCard` turns each of its two rows into a column at accessibility type sizes (lines up to
  `Layout.accessibilityPreviewLines`, one otherwise) and draws its `detail` (the distance) in `.secondary` like every
  other distance; `SkillLevelPicker` offers
  "Any level" over `SkillLevel.known`, never an unknown level; `EventDraftForm.detailsSection` styles it by
  `lilyMenuPicker()` and `EventFilterSheet.levelRow` the same with its labels hidden, the title drawn on the left like
  the price row's; `ParticipantRow` adds the host chip for
  `participant.isHost`.

## Side Effects

- View-model calls: `loadIfStaleNearTheUser`, `refreshUserLocation`, `load` (pull-to-refresh, after
  `refreshHeader()`), `presentationChanged`, `showEverything`, `updateFilter` / `toggleType` / `clearFilter`,
  `filterPanelOpened` / `filterPanelClosed`, `distanceText`, `recordViewed`, `loadParticipants`, `join`, `leave`,
  `accept`; the form writes `viewModel.draft` through bindings.
- Navigation: `navigationDestination(for: SportEvent.self)` pushes `EventDetailView`, whose own
  `navigationDestination(for: EventPeopleDestination.self)` pushes `EventPeopleView` over the same view model
  (2026-11-27);
  `.groupDestinations(dependencies:)`; `PlacePickerRow` pushes `LocationPickerView`;
  `dependencies.navigation.open(group:)` / `open(event:)` / `open(tournament:)` after a create from Explore;
  `navigation.pendingCreate = nil` when consumed; `LocationPickerView` calls `dismiss()` on Done.
- Sheets and covers: `CreationWizardView` (the wizard case, hosted by the shared `creationWizardPresenter`: a
  full-screen cover on compact, a form sheet otherwise), `SignInSheet` (through `ExploreSheet`'s `sheetContent`) and `EditEventSheet` (`CreateEventSheet`, `CreateGroupSheet`
  and the `CreateTournamentSheet` wrapper left with slice 3, 2026-11-11); `EventDraftSheet` hands `errorCenter` to
  Core's `DraftSheet`.
- `dependencies.tournamentChanges.recordChange()` after a tournament is created from Explore.
- Logging: `.ui` debug when a create shortcut is dropped because a sheet is up; `.auth` info when a guest is sent
  to sign in.
- MapKit: `Map` with `UserAnnotation()` and `MapUserLocationButton()`; `MapReader` / `MapProxy.convert` in the
  picker and, since 2026-12-04, in the events map, which also attaches a UIKit tap recognizer to its `Map`
  (`MapTapGesture`).

## Verification

- Run: `./scripts/ci.sh unit` from the repository root (`lilyTests/Events/EventListScreenStateTests.swift`,
  `MapFramingTests.swift`, `PickerSettlePolicyTests.swift`, and since 2026-12-04 `MapTapTests.swift` and
  `MapTapGestureTests.swift`); the screens are exercised by `./scripts/ci.sh ui`
  (`LilySmokeTests.testATapOnTheMapHidesTheSelectedCard` for a touch on the map with a card up)
  (`lilyUITests`; `LilyEventEditTests.openEditSheet` reaches the edit sheet through "event-more" then "event-edit"
  since 2026-11-29, and a non-host's detail is asserted to have no "event-more").
