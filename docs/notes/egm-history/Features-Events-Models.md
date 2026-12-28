> The contract of `lily/Features/Events/Models` as it stood on 2026-12-26: an append-only history kept for its reasons and dates; superseded entries are NOT marked reliably.
> The present contract is `docs/egm/lily/Features/Events/Models/EGM.md`.

# Events Models

Source: `lily/Features/Events/Models/`

## Overview

The value types of the Events feature, all `nonisolated` and `Sendable`, with no storage or network of their own
(`MapSelectionEcho`, a small main-actor class that remembered one instant, was the one exception for some hours
of 2026-12-04 and was deleted the same day). The
wire-shaped models (`SportEvent`, `EventLocation`, `EventParticipant`, `Price`, the request bodies
`CreateEventPayload` and `UpdateEventPayload`) keep Laurel's key names and omit optionals; `EventType` and `SkillLevel`
are `WireNamedKind` enums that tolerate unknown values. `EventDraft` is the create/edit form model with its `Issue`
list and `Rules`; `EventFilter`, `PersistedEventFilter` and `DateWindow` are the on-device filter, which is
Explore's and not the games' alone since 2026-12-10 (its sports and radius narrow the tournaments and the groups
beside the games, `EventFilter+Explore.swift`), kept between launches with its days, and said in words by
`EventFilterLine`; the rest are small
decision types the view models and views switch on (`EventScope`, `EventListScreenState`, `Participation`,
`EventPanelAction`, `PlayerLimit`, `CreateIntentPolicy`, `PickerSettlePolicy`, `MapFraming`, `EventListLayout`,
`EventsPresentation`, `ExploreSheet`, `PlaceDraft`, `PlacePickingDraft`, `EventMapStack` over `MapEntry`,
`MapTap`, and `MapPanelPaging`, how the map's panel stands the things of one spot side by side (2026-12-10);
`MapCardListEdges` was deleted 2026-12-04 with the map's card list, and `MapSelectionEcho` later that day, when
MapKit's selecting tap was made to stand down for the map's). Limits come from `AppConfig.Events`, copy from
`AppBranding.Events`.

## Interface

- `SportEvent` (`lily/Features/Events/Models/SportEvent.swift`): `Identifiable, Hashable, Codable`. Stored: `id`,
  `title`, `type: EventType`, `startsAt: Date`, `endsAt: Date?` (the optional finish time, 2026-11-11; absent when
  the host set none), `location: EventLocation`, `capacity: Int?`,
  `allowsExtraParticipants: Bool`, `participantCount: Int`, `channelEpoch: Int` (the room's channel mirror, 1 when
  the key is absent; 2026-11-15), `hostName`, `deleted: Bool?` (the host's account was
  deleted — the deletion contract's tombstone, mapped by `Tombstone`; absent unless true), `hostUserId: String?`,
  `isJoined: Bool?`,
  `description?`, `lookingFor?`, `skillLevel: SkillLevel?`, `price: Price?`, `group: EventGroupRef?`. Explicit
  `CodingKeys` and a hand-written `init(from:)`; synthesized `encode(to:)`. Derived: `locationName`, `playerLimit`,
  `spotsLeft`, `isFull`, `isNearlyFull`, `hasPlayersNeeded`, `fillRatio`, `participates`, `isFree`, `isListed`,
  `spotsDescription`, `countDescription`, `priceText`, `availabilityText`, `capacityText`; `isHosted(by:)`,
  `distance(from:) -> Measurement<UnitLength>?`, `updating(with: EventDraft)`, `updatingParticipation(count:isJoined:channelEpoch: Int? = nil)` (2026-11-15).
- `EventScope` (`SportEvent.swift`): `upcoming`, `joined`, `past` (the caller's started games, latest first,
  Profile's Activity screen, 2026-11-25), `group(id: String)`; `wireName: String?` (`"upcoming"`, `"joined"`, `"past"`,
  `nil`), `snapshotList: String` (`AppConfig.Lists.upcomingEventsSnapshot` = `events-upcoming`,
  `joinedEventsSnapshot` = `events-joined`, `pastEventsSnapshot` = `events-past`, `groupEventsSnapshot(id)` =
  `events-group-<id>`).
- `EventLocation` (`EventLocation.swift`): `name`, `coordinate: Coordinate`; `distance(from:)`.
  `EventParticipant` (`EventParticipant.swift`): `userId` (the `id`), `displayName`, `joinedAt`, `isHost`,
  and since 2026-12-22 `var avatar: RemotePhoto?` (their photo, `lily/Core/Media/Models`; the key is absent for
  someone without one, and the synthesised decoding reads an absent key as `nil`).
- `EventType` (`EventType.swift`): `WireNamedKind` with 34 known cases (`football` ... `other`; 14 added
  2026-11-11 — squash, golf, surfing, skateboarding, dance, boxing, rowing, sailing, chess, darts, bowling,
  pickleball, handball, hockey, all single-word wire names, mirrored by Laurel's enum) plus
  `unknown(String)`; `known`, `wireName` (snake_case, e.g. `table_tennis`), `displayName`, `symbolName`, with
  `init(wireName:)` and `isUnknown` from `WireNamedKind`'s defaults. `SkillLevel` (`SkillLevel.swift`): `beginner`,
  `intermediate`, `advanced`,
  `unknown(String)`; `known`, `ifKnown`, `displayName`.
- `Price` (`Price.swift`): `amount: Decimal`, `currencyCode`; `isFree`, `text`, `text(in:)`, `symbol(for:locale:)`,
  `name(for:locale:)`, `inputFormat`, `inputText(_:locale:)`, `parseAmount(_:locale:) -> Decimal?` and, since
  2026-12-07, `static isAcceptable(amount: Decimal) -> Bool` (`Price.swift:Price.isAcceptable(amount:)`; a private
  rule of `EventDraft` before), what the backend accepts for a typed amount.
- `EventDraft` (`EventDraft.swift`): `let clientId`, `title`, `type` (default `.football`), `startsAt`,
  `endsAt: Date?` (the optional finish, default `nil`; 2026-11-11),
  `locationName`, `locationDetail` (the optional second address line, appended to the stored name on the wire;
  2026-11-12), `coordinate: Coordinate?`, `spotPickedOnMap` (whether the user chose the spot; a chosen one is never
  overridden by the typed name, a proposed one is), `suggestedName` (the name whose geocoding produced `coordinate`, so
  it is not geocoded twice), `capacity` (default `AppConfig.Events.Creation.defaultCapacity` = 10),
  `playerLimit` (default `.maximum`), `description`, `lookingFor`, `skillLevel?`, `priceText`, `let locale`,
  `currencyCode` (a `var` since 2026-11-11: seeded with the user's settings currency — the game's own on an edit —
  and rewritten by the Details step's inline picker; the event keeps its own currency on the wire either way),
  `group: EventGroupRef?`. Inits `init(startsAt:currencyCode:locale:clientId:)` and
  `init(editing: SportEvent, currencyCode:locale:)`. Nested `Rules` (`minimumLeadTime`, `minimumCapacity`;
  `.creation`, `.editing(participantCount:)`, `capacityRange(for:)`) and `Issue` (`CaseIterable` since 2026-11-10,
  iterated by the creation wizard's partition test; `titleMissing`, `titleTooLong`,
  `startsAtTooSoon`, `endsBeforeStart` (a set finish at or before the start; 2026-11-11),
  `placeMissing` (neither a name nor a spot; either is enough, the geocoder fills the other on
  submit), `placeNotChosen` (a typed or proposed place never chosen: no tapped suggestion still naming the field and
  no spot set on the map — free text alone creates nothing; round 5, 2026-11-12), `locationNameTooLong` (judged on
  the composed name, plus the detail-reserve rule when only the spot is given), `capacityOutOfRange`,
  `capacityBelowParticipants`, `descriptionTooLong`, `lookingForTooLong`, `priceUnreadable`, `priceOutOfRange`).
  Derived: `capacityIfLimited`, `allowsExtraParticipants`, `trimmedTitle`, `place: PlaceDraft` (over
  `composedLocationName` since 2026-11-12, so the missing rules read the raw name while the length rule and the wire
  read the composed one), `trimmedLocationName` (the typed address alone), `trimmedDescription?`,
  `trimmedLookingFor?`, `isFree`, `hasUnreadablePrice`,
  `price: Decimal? { get set }`, `eventPrice: Price?`; `earliestStart(now:rules:)`, `issues(now:rules:)` (the one
  validity rule; `issues(...).isEmpty` is what the forms read), `makeEvent(hostUserId:hostName:coordinate:)`.
  Place bookkeeping (2026-11-06, moved out of the form; carried by the shared `PlacePickingDraft` since slice 3 of
  the creation-wizard plan, 2026-11-11): `placeSuggestionQuery: String?` (the trimmed name when it has
  at least `AppConfig.Events.placeSuggestionMinimumQuery` code points and is not `suggestedName`, else `nil`: when the
  form asks for suggestions); `mutating func apply(_ suggestion: PlaceSuggestion)` (sets `locationName` and
  `suggestedName` to the title, `coordinate` to its spot and `spotPickedOnMap = false`, so the spot stays a proposal);
  `mutating func pickSpot(_ spot: Coordinate?)` (sets `coordinate`; a non-nil spot also sets `spotPickedOnMap = true`
  and `suggestedName = nil`; `nil` also clears `spotPickedOnMap` — nothing cannot be a chosen spot — and keeps
  `suggestedName`); `func hasSameContent(as other: EventDraft) -> Bool`
  (equality ignoring `spotPickedOnMap` and `suggestedName`, bookkeeping that never reaches the wire;
  `EditEventViewModel.hasChanges` uses it).
- `MapTap` (`MapTap.swift`, 2026-12-04; `lily/Features/Events/Models/MapTap.swift:MapTap`):
  `pin(at location: CGPoint, pins: [Pin]) -> EventMapStack.ID?`, which pin a tap on the Explore map is for: the
  id of that pin's stack, or `nil` for bare map; and the nested `Pin(id: EventMapStack.ID, anchor: CGPoint,
  titleLength: Int)` (`Equatable`), a pin as the map draws it: the stack it stands for, the point it stands on
  (its bottom centre) and how many characters its title has. A pin takes a tap on its body, on the title MapKit
  writes under it and in a margin around the body, as it does for MapKit; the title is not in the view tree, so
  its room is reckoned from its length and reserved whether or not a title shows. The sizes are
  `DesignTokens.Layout` tokens that follow the measurements of MapKit's own selection zone
  (`docs/notes/events.md`, 2026-12-04). Pure geometry, no MapKit import. (Until tournaments crowded the map later
  on 2026-12-04 the type answered `isClearOfPins(_:anchors:) -> Bool`, one 170 by 44 title room for every pin,
  and a tap that was not clear was left to MapKit.) (`MapSelectionEcho`, with `tapAnswered(at:)` and
  `isEcho(at:)`, stood beside it for some hours of 2026-12-04: it told MapKit's late answer to a tap the map had
  already answered, which the map then dropped. It was deleted the same day with its file and its tests: MapKit's
  selecting tap now waits for the map's recognizer to fail, so there is no late answer to tell apart;
  [Views](../Views/EGM.md), `MapTapGesture`.)
- `MapEntry` (`lily/Features/Events/Models/MapEntry.swift:MapEntry`, 2026-12-04): `nonisolated enum`,
  `Identifiable, Equatable, Sendable`; `event(SportEvent)`, `tournament(Tournament)`: one thing a pin of the
  Explore map stands for. `id: String`, `location: EventLocation`, `title: String` (the event's title, the
  tournament's name) and `symbolName: String`, the pin's glyph.
- `EventMapStack` (`EventMapStack.swift`, 2026-11-06): the games and tournaments standing on one spot of the map,
  drawn as one pin
  (`id` the first member's coordinate rounded to `AppConfig.Events.mapStackDecimals` (4), with `:<first entry id>`
  appended when an earlier stack already took that key, so ids stay unique; `coordinate` the first member's spot;
  `entries: [MapEntry]` in the order given, the feed's; `events: [SportEvent]` until tournaments joined the map on
  2026-12-04); `title` is the one member's title alone or the shared `location.name` once there are several;
  `stacks(of: [MapEntry])` puts each entry in the first stack whose first spot lies within
  `AppConfig.Events.mapStackRadiusMeters` (11 m, `Coordinate.distance(to:)`), else opens a new stack, keeping the
  given order between and within stacks; a distance, not a rounded grid, so two spots either side of a rounding
  boundary share one pin (changed 2026-11-06: it grouped by the rounded coordinate). Two overlapping pins left the one
  behind unselectable. `func index(ofShown id: MapEntry.ID?) -> Int`
  (`lily/Features/Events/Models/EventMapStack.swift:EventMapStack.index(ofShown:)`, 2026-12-10; the panel's own
  inline rule before): the member the map's panel shows, a page to each member.
- `MapPanelPaging` (`lily/Features/Events/Models/MapPanelPaging.swift:MapPanelPaging`, 2026-12-10):
  `nonisolated struct`, `Equatable, Sendable`, importing CoreGraphics only; `let count: Int` (the things on the
  spot) and `let width: CGFloat` (the room the pages stand in, margins included). How the map's panel stands
  the things of one spot side by side and reads a sideways drag: each is a page, and with several a page is a
  little narrower than the room, so the edge of its neighbour shows and says there is more. Members:
  `pageWidth: CGFloat`; `restingOrigin(shown: Int) -> CGFloat`, where the leading edge of the shown page rests;
  `origin(of index: Int, shown: Int, pull: CGFloat = 0) -> CGFloat`, the leading edge of any page while `shown`
  rests and the finger has pulled the row by `pull`; and four statics: `offset(pull:shown:count:) -> CGFloat`
  (how far the row follows the finger), `target(from shown: Int, count: Int, pull: CGFloat, predicted: CGFloat)
  -> Int` (the page a finished sideways drag lands on), `window(around shown: Int, count: Int) ->
  ClosedRange<Int>` (the pages worth drawing) and `edgeWidth(leading: Bool, shown: Int, count: Int) -> CGFloat`
  (how much of the row's side lies beside the shown page where a neighbour shows its edge, the strip a tap
  steps from: the neighbour's edge and the gap before it). Read by
  `MapPanelPagesLayout`, `MapPanelPagesRow` and `EventMapPanel` ([Views](../Views/EGM.md)).
- `EventPanelAction` (`lily/Features/Events/Models/EventPanelAction.swift:EventPanelAction`, 2026-12-04):
  `nonisolated enum`, `Equatable`; `join`, `signIn`, `leave`, `full`, `hosting`, `none`;
  `init(event: SportEvent, userID: String?, now: Date = .now)`; `var drawn: EventPanelAction` (2026-12-04,
  later). What the main control of the map's panel offers
  for the event it shows (see [Views](../Views/EGM.md)): the detail's `Participation` with one more case, the
  join a guest is offered, which leads to sign-in; `drawn` is the control as it is drawn.
  (`MapCardListEdges`, the edges and the "+N more" count of the
  map's card list, 2026-11-06, was deleted 2026-12-04 with that list.)
- `PlacePickingDraft` (`PlacePickingDraft.swift`, 2026-11-11): the place bookkeeping every create draft shares —
  requirements `locationName`, `locationDetail` (2026-11-12), `coordinate`, `spotPickedOnMap`, `suggestedName`;
  extension members `placeSuggestionQuery`, `apply(_ suggestion:)`, `pickSpot(_:)` (the rules `EventDraft` carried,
  written once) and, since round 5 (2026-11-12), `placeChosen` (a spot set on the map, or a tapped suggestion whose
  name still reads in the field; typed text alone never counts, and editing the name after a pick drops the choice),
  `composedLocationName` (the address, then the detail line after a comma; the detail never stands alone) and
  `locationDetailReserve` (the wire units the detail appends — what a reverse-geocoded address must leave room for);
  and, since 2026-12-07, for a conformer that is `Equatable`, `isUserEdit(since pristine: Self) -> Bool`
  (`PlacePickingDraft.swift:PlacePickingDraft.isUserEdit(since:)`; `CreationWizardModel`'s private rule before):
  whether the draft differs from `pristine` by the user's doing.
  `EventDraft`, `GroupDraft` and `TournamentDraft` conform, and since 2026-12-07 a coach's draft too (`CoachDraft`,
  `lily/Features/Coaches/Models/CoachDraft.swift`), so the wizards' place pages, the edit forms and the
  dirty rule read every kind the same way.
- `PlaceDraft` (`PlaceDraft.swift`): `name`, `coordinate?`; `Requirement` (`nameAndSpot` for the tournament form,
  `nameOrSpot` for the event form, whose missing half the geocoder fills on submit); `Issue` (`nameMissing`,
  `nameTooLong`, `coordinateMissing`, `placeMissing`); `issues(maxLength:requiring: = .nameAndSpot)`, `location(at:)`. `PlayerLimit` (`PlayerLimit.swift`): `unlimited`,
  `maximum`, `minimum`; `init(capacity:allowsExtraParticipants:)`, `hasCapacity`, `allowsExtraParticipants`.
- `CreateEventPayload` (`CreateEventPayload.swift`): `Encodable`; `clientEventId`, `title`, `type`, `startsAt`,
  `endsAt?` (omitted when the host set no finish, never `null`; 2026-11-11),
  `location: Location` (`name`, `coordinate`), `capacity?`, `allowsExtraParticipants`, `description?`,
  `lookingFor?`, `skillLevel?`, `price?`, `groupId?`; `init?(draft:)`. `UpdateEventPayload`
  (`UpdateEventPayload.swift`): the same minus `clientEventId` and `groupId` (an absent `endsAt` clears it on the
  backend); `init?(draft:)`.
- `EventFilter` (`EventFilter.swift`, reworked 2026-11-26: the price cap left, attendees and time of day arrived):
  `types: Set<EventType>`, `maxDistanceMeters: Double?` (default `AppConfig.Events.defaultFilterRadiusMeters` =
  10,000), `minAttendees: Int?`, `timesOfDay: Set<TimeOfDay>`, `skillLevel?`, `dateWindow: DateWindow?`,
  `openSpotsOnly`; `everything`, `isActive`, `includes(_:)`, `matches(_ event: SportEvent, from:)`,
  `toggle(_: EventType)`, `toggle(_: TimeOfDay)`, `clear()`; and since 2026-12-10 `activeCount: Int` (how many
  criteria stand away from the default, what the filter button counts), `allows(_ type: EventType) -> Bool`
  (whether the selection lets the sport through) and `reaches(_ spot: Coordinate, from origin: Coordinate?) ->
  Bool` (whether the spot lies within the radius), the two criteria a game shares with what stands beside it
  (`lily/Features/Events/Models/EventFilter.swift:EventFilter.activeCount`, `EventFilter.allows(_:)`,
  `EventFilter.reaches(_:from:)`). `EventFilter+Explore.swift` (2026-12-10), a `nonisolated extension`:
  `matches(_ tournament: Tournament, from origin: Coordinate?) -> Bool` and `matches(_ group: SportGroup, from
  origin: Coordinate?) -> Bool`, whether Explore shows the tournament or the group under this filter
  (`lily/Features/Events/Models/EventFilter+Explore.swift:EventFilter.matches(_:from:)`). `TimeOfDay`
  (`TimeOfDay.swift`): `morning | afternoon | evening`,
  `of(_ date:calendar:)` bucketing the start hour at `AppConfig.Events.afternoonStartHour` (12) and
  `eveningStartHour` (18), `displayName` through `localized(_:)`. `PersistedEventFilter`
  (`PersistedEventFilter.swift`): the `Codable` form the filter is kept in between launches, every criterion
  (`timesOfDay` kept as raw strings, an unknown one dropped on read; since 2026-12-10 the days too, as
  `datesStart: Date?` and `datesEnd: Date?`, the first and the last moment of the chosen days, both absent
  while no days are chosen); `init(_ filter:)` and `func filter(now: Date) -> EventFilter`, the filter as the
  list applies it at `now` (the computed `filter`, which never carried days, until 2026-12-10)
  (`lily/Features/Events/Models/PersistedEventFilter.swift:PersistedEventFilter.filter(now:)`). `DateWindow`
  (`DateWindow.swift`): `start`,
  `end`; `contains(_:)`, `days(from:to:calendar:)`, `proposal(from:calendar:)`.
- `EventFilterLine` (`lily/Features/Events/Models/EventFilterLine.swift:EventFilterLine`, 2026-12-10):
  `nonisolated struct`, `Equatable, Sendable`; `init(_ filter: EventFilter, locale: Locale = AppLocale.locale)`,
  `let parts: [String]` and `var text: String`. The filter in words, for the line that says it is on
  (`FilterLineBar`, [Components](../../../Core/UI/Components/EGM.md); the section, `ActiveFilterSection`, since
  2026-12-13, which wraps the words and cuts what does not fit): one part per criterion that stands away
  from the default, in the filter sheet's order, and nothing at the defaults. Read through
  `EventListViewModel.filterLine` ([ViewModels](../ViewModels/EGM.md)).
- Decision types: `EventListScreenState` (`loading`, `failed`, `empty`, `filteredOut`, `list`;
  `resolve(isInitialLoad:loadFailed:hasEvents:isEverythingFilteredOut:awaitsAnswerForPosition:)`), `Participation`
  (`hidden`, `join`, `leave`, `full`, `hosting`; `init(event:userID:)`; `offersAction: Bool`, 2026-11-30),
  `EventPermissions`
  (`canOpenChat`, `canInvite`; `none`; `init(event:userID:now:chatEnabled:context:)`; 2026-11-15; `showsActionRow`
  removed 2026-12-01),
  `EventDestination` (`id`, `name`, `context: GroupDetailContext = .standalone`: an event pushed by id, the event
  room's info-button value, which passes `.fromChat`; 2026-11-15, context 2026-11-23),
  `CreateIntentPolicy`
  (`sheet(for:isSignedIn:)`, `decide(intent:presentedSheet:isSignedIn:) -> Decision(consumes:present:)`),
  `PickerSettlePolicy.isAChoice(_:current:isFirstSettle:minimumMoveMeters:)`,
  `MapFraming.initialRegion(userLocation:radiusMeters:) -> MKCoordinateRegion?`, `EventListLayout`
  (`switchable`, `sideBySide`; `resolve(mode: LayoutMode)`), `EventsPresentation` (`list`, `map`; `title`,
  `symbolName`, `wireValue`), `ExploreSheet` (`wizard(CreationSeed)`, `signIn`, `inviteToEvent(String)` and
  `inviteToTournament(String)` — the invite sheet for the event, or the tournament, with that id, which the map's
  panel asks for, both 2026-12-04; the create-form cases left
  with slice 3, 2026-11-11;
  `Identifiable` by an explicit `id` string now that a case carries a payload ("wizard" whatever the seed,
  "signIn", "inviteToEvent-<id>", "inviteToTournament-<id>"); `init(_ intent: CreateIntent)` maps
  every intent onto a wizard seeded with its kind).
- `nonisolated struct ExploreListTop: Equatable, Sendable` (2026-12-13)
  [`lily/Features/Events/Models/ExploreListTop.swift:ExploreListTop`]: where the list's part starts in Explore's column, with
  what stood on screen when that was measured. `var minY: CGFloat = 0` (how far down the scroll content the
  list's part starts, under the filter's section and the header); `var standing: Standing?` (`nil` before the
  first measure), with `struct Standing: Equatable, Sendable { let state: EventListScreenState; let
  showsFilterSection: Bool }`; `func movedForFilterSection(to next: ExploreListTop) -> Bool`
  [`lily/Features/Events/Models/ExploreListTop.swift:ExploreListTop.movedForFilterSection(to:)`]. Kept in `@State` by
  `EventListView` ([Views](../Views/EGM.md)), where `stateTop: CGFloat` stood. Since 2026-12-15 also `var
  stoodWithoutFilterSection: Bool` [`lily/Features/Events/Models/ExploreListTop.swift:ExploreListTop.stoodWithoutFilterSection`].
- `EventLocation.distance(from:)` (2026-12-13) is `coordinate.distance(from: origin)`, the spot's own rule in
  `Core/Location`, which a coach's distance shares; its answer is unchanged
  [`lily/Features/Events/Models/EventLocation.swift:EventLocation.distance(from:)`].
- `nonisolated struct MapPanelSelection: Equatable, Sendable` (2026-12-18)
  [`lily/Features/Events/Models/MapPanelSelection.swift:MapPanelSelection`]: which member of a spot the map's panel shows, kept
  by its id from the moment the panel opens. `private(set) var shownID: MapEntry.ID?`; `init(openingOn stack:
  EventMapStack)`; `func index(in stack: EventMapStack) -> Int`; `mutating func show(_ index: Int, in stack:
  EventMapStack)`. Kept in `@State` by `EventMapPanel` ([Views](../Views/EGM.md)), where a bare `shownID`
  stood.
- **2026-12-23, the backend's window.** `EventDraft.Issue.tooFarAhead` (after `.endsBeforeStart`);
  `static func latestTime(now: Date) -> Date` (`InstantWindow.forms.latest(now:)`);
  `func finishRange(upTo latest: Date) -> ClosedRange<Date>`
  [`lily/Features/Events/Models/EventDraft.swift:EventDraft.latestTime`, `EventDraft.finishRange`].

- **2026-12-24.** `EventDraft.proposedFinish(upTo latest: Date) -> Date`
  [`lily/Features/Events/Models/EventDraft.swift:EventDraft.proposedFinish`].

- **2026-12-25** (review findings LC-05, LC-06). `PickerSettlePolicy.spotConfirmedByDone(underPin: Coordinate?,
  proposal: Coordinate?) -> Coordinate?` (`lily/Features/Events/Models/PickerSettlePolicy.swift:PickerSettlePolicy.spotConfirmedByDone`).
  `Price.parseAmount(_:locale:)` keeps its signature; what it reads changed (Invariants).

- **2026-12-25, later** (the map's arrival). `PickerSettlePolicy.isAChoice(_ spot: Coordinate, current: Coordinate?,
  movedByUser: Bool, minimumMoveMeters: Double = AppConfig.Location.pickerMinimumMoveMeters) -> Bool`
  (`lily/Features/Events/Models/PickerSettlePolicy.swift:PickerSettlePolicy.isAChoice`) replaces the form that
  took `isFirstSettle`.
- **2026-12-26.** `[lily/Features/Events/Models/SportEvent.swift:EventScope.isPaged]`: `var isPaged: Bool`, true for
  `.joined` and `.past`.

## Invariants

- Decoding (`SportEvent.init(from:)`): `endsAt`, `capacity`, `deleted`, `hostUserId`, `isJoined`, `description`, `lookingFor`,
  `skillLevel`, `price`, `group` may be absent; a missing `allowsExtraParticipants` reads as `false`; the other keys
  are required. Encoding omits `nil` optionals (synthesized), never writes `null`.
- Unknown wire values survive: `WireNamedKind`'s default `init(wireName:)` yields `.unknown(name)` for `EventType` and `SkillLevel`
  and re-encode the same name; `known` excludes `.unknown`; `SkillLevel.ifKnown` is `nil` for it;
  `PersistedEventFilter.filter(now:)` drops unknown types and an unknown level.
- Capacity arithmetic (`SportEvent`): `playerLimit = PlayerLimit(capacity:allowsExtraParticipants:)` (`nil` →
  `.unlimited`, else `.minimum` when extras are allowed, else `.maximum`); `spotsLeft = max(capacity -
  participantCount, 0)`; `isFull` only for `.maximum` with no spots; `isNearlyFull` for `.maximum`, not full, and
  `fillRatio >= AppConfig.Events.nearlyFullRatio` (0.75); `hasPlayersNeeded` iff `participantCount >= capacity`.
- `isHosted(by:)` is true only when `hostUserId != nil && hostUserId == userId`; `participates = isJoined ?? false`;
  `isListed = !(group?.isPrivate ?? false)`; `updating(with:)` keeps `id`, `participantCount`, `hostName`, `deleted`,
  `hostUserId`, `isJoined`, `group` and the old coordinate when the draft has none.
- Draft validation (`EventDraft.issues`), in form order: `.titleMissing` / `.titleTooLong`
  (`trimmedTitle.wireLength > AppConfig.Events.Creation.titleMaxLength` = 80); `.startsAtTooSoon` when
  `startsAt < now + rules.minimumLeadTime` (creation 15 min, editing `AppConfig.Events.Editing.startMargin` = 60 s);
  `.endsBeforeStart` when a set `endsAt` lies at or before `startsAt` (2026-11-11, the optional finish);
  place issues via `PlaceDraft.issues(maxLength: AppConfig.Events.Creation.locationNameMaxLength (120), requiring:
  .nameOrSpot)`, so one half of the place is enough; no capacity issue for
  `.unlimited`, `.capacityOutOfRange` outside `capacityRange` (2...200), `.capacityBelowParticipants` only for
  `.maximum` below `rules.minimumCapacity` (editing: `max(2, participantCount)`); `.descriptionTooLong` (> 1000),
  `.lookingForTooLong` (> 300); `.priceUnreadable` when the text is non-blank but unparseable, `.priceOutOfRange`
  unless `0 <= price < priceLimitExclusive` (10,000,000) with at most two decimals. The range and the decimals are
  `Price.isAcceptable(amount:)` since 2026-12-07 (below `AppConfig.Events.Creation.priceLimitExclusive`, and the
  amount times `priceMinorUnitsPerUnit` a whole number), the one rule an event's price and a coach's offer price
  (`CoachOfferDraft`, [Coaches Models](../../Coaches/Models/EGM.md)) are both judged by; a minus never reaches it,
  `parseAmount` reads it as no amount.
- `PlacePickingDraft.isUserEdit(since:)` (2026-12-07): a flow's own prepare only proposes a spot, so a coordinate
  the user neither picked on the map (`spotPickedOnMap`) nor took from a suggestion (`suggestedName`) is read as
  the pristine draft's before the two are compared; every other difference is the user's edit. It is how a wizard
  tells a draft worth asking about from one it may close silently: `CreationWizardModel.noteDraftChanged` asks it
  of each kind's draft ([Create State](../../Create/State/EGM.md)) and `CoachWizardModel.noteDraftChanged` of the
  coach's ([Coaches ViewModels](../../Coaches/ViewModels/EGM.md)).
- `EventDraft.clientId` is fixed for the draft's lifetime (`let`, default `UUID().uuidString.lowercased()`, the
  event's `id` when editing) and becomes the created `SportEvent.id` in `makeEvent`, which also sets
  `participantCount: 1`, `isJoined: true`. `Rules.capacityRange(for:)` clamps the floor to the upper bound so the
  range never inverts.
- `priceText` is the single source of truth: `price` parses it (`Price.parseAmount`: whole-string match of
  `inputFormat`, 0...2 fraction digits, no grouping, `>= 0`) and its setter rewrites it; `eventPrice` is `nil` when
  free or unparseable. `trimmedDescription` / `trimmedLookingFor` use `nonBlankTrimmed`, so blank text is omitted.
- `CreateEventPayload.init?(draft:)` and `UpdateEventPayload.init?(draft:)` return `nil` without a coordinate;
  `capacity` is `draft.capacityIfLimited` (`nil` lifts the limit), `groupId = draft.group?.id`.
- `EventFilter.matches(_ event:from:)` requires all of: type in `types` (or none chosen), which is
  `allows(event.type)`; distance `<= maxDistanceMeters` from the
  origin, skipped when either is `nil`, which is `reaches(event.location.coordinate, from: origin)`;
  `participantCount >= minAttendees` when a floor is set;
  `TimeOfDay.of(startsAt)` in `timesOfDay` (or none chosen); `skillLevel` equal when both known;
  `dateWindow.contains(startsAt)`; `!openSpotsOnly || !isFull` (2026-11-26; the price criterion is gone). `isActive = self != EventFilter()`, so the default radius alone is inactive and
  `everything` (radius `nil`) is active; `clear()` restores the default radius. `activeCount` (2026-12-10) counts
  one for each of seven criteria that stands away from the default: any sport chosen (one, however many), a
  radius other than the default's (`nil`, "anywhere", included), an attendee floor, any part of the day (one), a
  level, days, open spots only. So it is 0 exactly for `EventFilter()`, 1 for `everything`, at most 7, and
  `isActive == (activeCount > 0)` (`lily/Features/Events/Models/EventFilter.swift:EventFilter.activeCount`).
- The filter beside the games (2026-12-10, `EventFilter+Explore.swift`): a tournament matches when
  `allows(tournament.type) && reaches(tournament.location.coordinate, from: origin)`; a group when its sport is
  allowed, a group of any sport (`type == nil`) under every choice, and its place is in reach, a group that
  named no place (`location == nil`) never being out of reach. The sport and the radius are the criteria the
  two share with a game; the rest (how many are in, the time of day, the level, the days, open spots) is a
  game's own and hides neither. As for a game, the radius is skipped while there is no radius or no origin, so
  nothing is hidden by distance before the position is known. This supersedes the rule of 2026-12-04 that the
  events filter never narrows tournaments
  (`lily/Features/Events/Models/EventFilter+Explore.swift:EventFilter.matches(_:from:)`).
- `PersistedEventFilter` sorts `types` by `wireName` so equal selections encode identically. It stores the days
  (2026-12-10; never before, since a stored range goes stale within days) and restores them only while they
  still lie ahead: `filter(now:)` hands back a `DateWindow(start: datesStart, end: datesEnd)` when both are
  present, `datesStart <= datesEnd` and `datesEnd >= now`, and no window otherwise; a window that lies behind
  would hide every game, so the rest of the kept filter comes back without it. The comparison is inclusive: on
  the last moment of the last chosen day the days still come back, a second later they do not. Both keys are
  optional on the wire of the store (`decodeIfPresent`, like `timesOfDay`), so a filter kept by an older build
  reads as no days chosen instead of failing to decode, and one with no days encodes neither key
  (`lily/Features/Events/Models/PersistedEventFilter.swift:PersistedEventFilter.init(from:)`,
  `PersistedEventFilter.filter(now:)`). `DateWindow.days` starts at the start of `first`, ends one second before
  the day after `last` (a last before
  first collapses to one day); `contains` is inclusive; `proposal` spans `AppConfig.Events.defaultFilterDateSpanDays`
  (7) from today.
- `EventFilterLine` (2026-12-10) builds its parts in the sheet's order, each only for a criterion away from the
  default: the chosen sports in `EventType.known` order (the order the sheet offers them), the first
  `AppConfig.Events.filterLineSportsNamed` (2) by `displayName` joined with `AppBranding.Events.listSeparator`
  (", ") and the rest as a count through `Filter.andMore(_:_:)` (" +N"; both copy's, not literals here, since
  later on 2026-12-10); the
  radius only when it differs from the default's, as `Measurement.roadText(locale:)` or
  `AppBranding.Events.Filter.anywhere` for no radius; `Filter.atLeastGoing(_:)` for an attendee floor ("10+
  going"); the chosen parts of the day in `TimeOfDay.allCases` order joined with the same separator; the level's
  `displayName`; the days as one interval of day and abbreviated month in `locale`; and
  `Filter.openSpotsOnly`. `text` joins the parts with `AppBranding.Events.captionSeparator`; the default filter
  has no parts and an empty text. It is one line: the screen truncates what does not fit. Its criteria are the
  seven `activeCount` counts, so for a filter the sheet can make the line has as many parts as the button's
  count says (a selection of unknown sports alone would count and name nothing; the sheet offers none and the
  store drops them)
  (`lily/Features/Events/Models/EventFilterLine.swift:EventFilterLine.init`, `EventFilterLine.text`,
  `EventFilterLine.sports(of:)`).
- `EventMapStack.index(ofShown:)` (2026-12-10) is `entries.firstIndex { $0.id == id } ?? 0`: the member kept by
  its id while it stands on the spot, else the first (none chosen yet, or the chosen one has left). By id,
  since a reload may reorder the spot and the page must not change hands; a `MapEntry.id` names its kind, so a
  tournament's id never finds a game with the same row id
  (`lily/Features/Events/Models/EventMapStack.swift:EventMapStack.index(ofShown:)`).
- `MapPanelPaging` (2026-12-10), over `DesignTokens.Layout.mapPanelMargin` (8), `mapPanelPageSpacing` (8) and
  `mapPanelPagePeek` (24). `pageWidth` is the room inside the margins, `max(width - 2 * margin, 0)`, for one
  thing, and that less the spacing and the peek, never below zero, for several. `restingOrigin`: the first page
  rests at the leading margin, the last with its trailing edge at the trailing margin, any other in the
  middle, `(width - pageWidth) / 2`; so the first and the last show `margin + peek` of their one neighbour and
  a middle page `margin + (peek - spacing) / 2` of each. `origin(of:shown:pull:)` is the resting origin plus
  `(index - shown)` strides of `pageWidth + spacing` plus `offset(pull:shown:count:)`. `offset`: the row goes
  with the finger one for one towards a neighbour and only leans, by `pull *
  DesignTokens.Layout.mapPanelDragResistance` (0.2), where there is none (a pull to the right on the first
  page, to the left on the last). `target`: over `PullUpPanelDrag.settledTravel(travel: pull, predicted:)`
  ([Layout](../../../Core/UI/Layout/EGM.md): a flick counts for where it was headed), the next page once the
  settled travel is at or past `-mapPanelDragThreshold` (40), the previous one at or past `+threshold`, else
  the shown one, clamped to `0...count - 1`; a drag never skips a page, however far it went. `window`: the
  shown page and `AppConfig.Events.mapPanelPagesDrawnAround` (2) on each side, clamped to the stack, so a page
  that comes or goes does so out of sight. `edgeWidth`: zero for one thing and on a side with no neighbour,
  else the row's side as far as the shown page, which is what the layout leaves of that neighbour in the room
  and the gap before it: `margin + peek + spacing` while the shown page rests at a side and
  `margin + (peek + spacing) / 2` in the middle (the neighbour's edge without the gap until later on
  2026-12-10; a tap in the gap, between two pages, is the row's and not the map's);
  it does not need the room's width, the
  pages being cut to leave it (`lily/Features/Events/Models/MapPanelPaging.swift:MapPanelPaging.pageWidth`,
  `MapPanelPaging.restingOrigin(shown:)`, `MapPanelPaging.origin(of:shown:pull:)`,
  `MapPanelPaging.offset(pull:shown:count:)`, `MapPanelPaging.target(from:count:pull:predicted:)`,
  `MapPanelPaging.window(around:count:)`, `MapPanelPaging.edgeWidth(leading:shown:count:)`).
- `EventListScreenState.resolve`: the no-content cases are `ListState(isInitialLoad:isEmpty: !hasEvents, loadFailed:)`'s
  (`loading`, `failed`, `empty`, each mapped to its own case); `ListState.content` → `list` while any event is visible,
  else `loading` while `awaitsAnswerForPosition`, else `filteredOut`. `loading` is the empty wait, never "nothing
  yet": the screen draws an invisible `LoadingSpace` for it since 2026-12-10 (a spinner before), and fades from
  one case to the next, the case being the fade's key ([Views](../Views/EGM.md)).
- `Participation.init` precedence: `userID == nil` → `hidden`; hosted by the user → `hosting`; `startsAt <= now` →
  `hidden` (2026-11-26: a started game offers nothing to join or leave; the signature gained `now: Date = .now`);
  `participates` → `leave`; `isFull` → `full`; else `join`. `offersAction` is `true` for `join`, `leave` and `full`
  (the control is a button of its own, the full one disabled) and `false` for `hidden` and `hosting`; without one
  the detail's bar gives the primary slot to the chat
  (`lily/Features/Events/Models/Participation.swift:Participation.offersAction`).
- `EventPanelAction.init` (2026-12-04) maps `Participation(event:userID:now:)` case for case (`join`, `leave`,
  `full`, `hosting`) and splits `hidden`: `signIn` when `userID == nil && event.startsAt > now && !event.isFull` (a
  guest looking at an upcoming game with room; a game without a limit or with extras allowed always has room),
  `none` otherwise (a started game for anyone but its host, a guest on a full game). The host of a started game
  still reads `hosting`, as `Participation` answers it
  (`lily/Features/Events/Models/EventPanelAction.swift:EventPanelAction.init`). `drawn` (2026-12-04, later) is
  `.join` for `.signIn` and the action itself otherwise: a guest's join and a member's look the same and are one
  control on the page, so the panel's foot, which replaces the main control whenever its identity changes, and the
  page's morph key are both keyed on `drawn`, and a guest signing in swaps and animates nothing
  (`lily/Features/Events/Models/EventPanelAction.swift:EventPanelAction.drawn`).
- `MapTap.pin(at:pins:)` (2026-12-04) ranks a tap against each pin and answers the best: 0 on the pin's body, the
  square of `mapPinSize * mapPinSelectedScale` (46 pt) about the pin's centre, which is `mapPinSize / 2` above the
  anchor; 1 on the title's room, centred on the anchor and running down from it, `titleLength *
  mapPinTitleCharacterWidth (6) + mapPinTitlePadding (16)` wide but no wider than `mapPinTitleMaxWidth` (170),
  and `mapPinTitleHeight` (34) tall, or `mapPinTitleTwoLineHeight` (44) once `titleLength >
  mapPinTitleWrapLength` (24); 2 in the margin, the body grown by `mapPinTapMargin` (20) on every side; no rank
  outside all three. The lowest rank wins, so a pin's body counts before a neighbour's title and a title before
  a neighbour's margin; of equal ranks the pin whose centre is nearest, so the order of `pins` never decides. A
  tap in nobody's zone, and any tap with no pins, is `nil`
  (`lily/Features/Events/Models/MapTap.swift:MapTap.pin(at:pins:)`).
- `MapEntry.id` (2026-12-04) is `"event:<id>"` or `"tournament:<id>"`: unique across both kinds, since a game
  and a tournament are different rows and may share an id. `symbolName` is `event.type.symbolName` for a game and
  `DesignTokens.Symbols.tournament` (the trophy) for a tournament, whatever its sport, so the two are told apart
  on the map (`lily/Features/Events/Models/MapEntry.swift:MapEntry.id`, `MapEntry.symbolName`).
- `EventPermissions.init` (2026-11-15): involved = a signed-in caller hosting or joined; `canOpenChat = chatEnabled
  && involved && context == .standalone` (2026-11-23: from the room's own chat there is no chat to open — the path
  would cycle), `canInvite = involved && startsAt > now`; `.none` is all false (the guest's and the outsider's
  row). `showsActionRow` (`canOpenChat || canInvite`) was removed 2026-12-01: the detail's bar mounts by
  `DetailBarPrimary` (`lily/Core/UI/Components`), `.none` when neither a join/leave control, the chat nor the
  invite is offered (`lily/Features/Events/Models/EventPermissions.swift:EventPermissions`).
- `CreateIntentPolicy.decide`: no intent → not consumed; an intent while a sheet is up → consumed, nothing presented;
  otherwise consumed with `sheet(for:isSignedIn:)`, which substitutes `.signIn` for a guest. The guest substitution
  and the consume-without-presenting invariant are this policy's sole property; `CreationWizardPolicy` never sees
  sign-in state (2026-11-10, creation-wizard slice 2).
- `PickerSettlePolicy.isAChoice`: without a current spot, only a settle after the first counts; with one, the move
  must be `>= AppConfig.Location.pickerMinimumMoveMeters` (1 m). `MapFraming.initialRegion` is `nil` without a user
  position, else a square of `2 * radius * DesignTokens.Layout.mapRegionPadding` (1.3) metres.
- `EventListLayout.resolve` is `.sideBySide` only for `LayoutMode.wide`.
- `EventDraft(editing:)` starts with `spotPickedOnMap = true` and `suggestedName = nil`, so a reworded name never moves
  a game under its players (`EventDraft.swift:init(editing:currencyCode:locale:)`).
- `ExploreListTop.movedForFilterSection(to:)` (2026-12-13) is true only when both measures have a standing,
  the screen's state is the same in both and `showsFilterSection` differs: the list's part moved because the
  filter's section came or went and for no other reason. The first measure (no standing yet), a measure under
  the same section and a measure under another state are all false. The view animates the one case with the
  section's own animation and cuts the rest: the column animates the section's coming and going, and the
  measure of that move arrives an update later, so without the same animation what is centred under the
  header would jump while the header slides [`lily/Features/Events/Models/ExploreListTop.swift:ExploreListTop.movedForFilterSection(to:)`].
- `ExploreListTop.stoodWithoutFilterSection` (2026-12-15) is true only when the screen was last measured
  standing with no filter's section; `false` before the first measure, while the screen is only being built,
  and where it stood with its section. A section that shows where the value is true arrives in the open,
  where something else stood (the header of a filtered-out screen, say), so the view makes it with
  `arrivesLast:` and it comes in after what stood there has gone; a section that is there from the first
  frame, or was there at the last measure, is drawn at once [`lily/Features/Events/Models/ExploreListTop.swift:ExploreListTop.stoodWithoutFilterSection`].
- `MapPanelSelection` (2026-12-18). `init(openingOn:)` takes the id of the spot's first member as the spot
  holds it then (`nil` for an empty spot), so the page is held by its id from the panel's first frame. Until
  then the id was unset until a step was taken, and "the first entry" was whatever stood first after a reload:
  a filter lifted while a panel was open put other games before the one shown, and the page changed hands
  under the person reading it, with another game's Join. `index(in:)` is `stack.index(ofShown: shownID)`: the
  member with that id wherever it now stands, or the first when it left the spot. `show(_:in:)` takes the id
  of the member at the index clamped to the spot's ends and does nothing for an empty spot
  [`lily/Features/Events/Models/MapPanelSelection.swift:MapPanelSelection.init(openingOn:)`, `MapPanelSelection.index(in:)`,
  `MapPanelSelection.show(_:in:)`].
- **2026-12-23.** `issues(now:rules:)` raises `.tooFarAhead` when `max(startsAt, endsAt ?? startsAt)` is later
  than `latestTime(now:)` (now + `AppConfig.TimeWindow.future`), under the creation and the editing rules alike:
  the backend keeps no stored time of a game out of its window
  [`lily/Features/Events/Models/EventDraft.swift:EventDraft.gameIssues`]. `finishRange(upTo:)` is
  `startsAt...max(startsAt, latest)`, never a range that runs backwards
  [`lily/Features/Events/Models/EventDraft.swift:EventDraft.finishRange`].

- **2026-12-24.** `proposedFinish(upTo:)` is `startsAt + AppConfig.Events.Creation.proposedDuration`, never past
  `finishRange(upTo:)`'s end: what "Add an end time" sets is a time its picker offers.
- `EventPermissions` since 2026-12-25: `init` takes `isGuest` (default `false`); a guest of a private group's game
  (in the game, not in the group) is offered no Invite, whatever else they may do
  [`lily/Features/Events/Models/EventPermissions.swift:EventPermissions`]. Verified by `EventPermissionsTests`
  and `EventDetailPresenceTests.aGuestOfPrivateGroupsGameDoesNotInvite`.

- **2026-12-25.** `spotConfirmedByDone` answers `nil` without a `proposal` (a draft with no spot has nothing to
  confirm), else `underPin`, else the proposal (`PickerSettlePolicy.swift:PickerSettlePolicy.spotConfirmedByDone`).
- **2026-12-25.** `Price.parseAmount` first reads the trimmed text whole in the locale's own form, as before; failing
  that, a text that holds exactly one "." or "," that is not the locale's decimal separator, with at most two
  characters after it, is read with that mark as the decimal separator (`lily/Features/Events/Models/Price.swift:Price.parseAmount`,
  `Price.withForeignDecimalMark`). Three or more characters after the mark, two such marks, or a locale with no
  decimal separator stay unreadable; a grouping separator is never accepted; a negative amount is no amount.

- **2026-12-25, later.** `isAChoice` is false whenever `movedByUser` is false, whatever the distance and whether or
  not there is a `current` spot; with `movedByUser`, a settle with no `current` is a choice and one with a
  `current` is a choice at `minimumMoveMeters` or more from it (`PickerSettlePolicy.swift:PickerSettlePolicy.isAChoice`).
  This supersedes "without a current spot, only a settle after the first counts".

- **2026-12-26.** `EventDraft` reads its title and place, and `PlaceDraft` its name, through `String.asName`
  [`lily/Features/Events/Models/EventDraft.swift:EventDraft`, `lily/Features/Events/Models/PlaceDraft.swift:PlaceDraft`].

## Side Effects

- Clock and randomness: `DateWindow.proposal(from: .now)` and `Calendar.current` defaults; `EventDraft.init` draws
  `UUID()` for the default `clientId` (`DateWindow.swift`, `EventDraft.swift`).
- Locale: `Price` formatting and parsing and `EventDraft`'s default `locale` read `AppLocale.locale`;
  `EventType.displayName` and `SkillLevel.displayName` go through `localized(_:)` (`Price.swift`, `EventType.swift`,
  `SkillLevel.swift`); `EventFilterLine`'s default `locale` is `AppLocale.locale` and its words are
  `AppBranding` copy and the kinds' `displayName`s, read when the line is built (`EventFilterLine.swift`,
  2026-12-10).
- Clock, the filter's days (2026-12-10): `PersistedEventFilter.filter(now:)` reads no clock of its own; the
  caller hands it `now` (`UserDefaultsEventFilterStore`, [Implementations](../Implementations/EGM.md)).
  `MapPanelPaging`, `EventFilter+Explore` and `EventMapStack.index(ofShown:)` read their inputs, `DesignTokens`
  and `AppConfig` alone.
- `MapFraming` builds an `MKCoordinateRegion` (MapKit import, no map interaction); `EventScope.snapshotList` names
  snapshot files but performs no I/O (`MapFraming.swift`, `SportEvent.swift`).

## Verification

- Run: `./scripts/ci.sh unit` from the repository root (`lilyTests/Events/SportEventTests.swift`,
  `EventDraftTests.swift`, `EventDraftPriceTests.swift`, `EventFilterTests.swift`, `EventTypeTests.swift`,
  `SkillLevelTests.swift`, `EventListScreenStateTests.swift`, `CreateIntentPolicyTests.swift`,
  `PickerSettlePolicyTests.swift`, `MapFramingTests.swift`, `PlaceDraftTests.swift`, `CreateEventPayloadTests.swift`,
  `EventMapStackTests.swift`, `MapTapTests.swift` and `EventPanelActionTests.swift`
  (the last two 2026-12-04),
  `EventDraftPlaceTests.swift`,
  `EventPermissionsTests.swift` (2026-11-15; since 2026-12-01 its `aStartedGamesOutsiderIsOfferedNothing` and
  `aDetailReachedFromItsChatOffersNoChat` compare with `.none` where they read `showsActionRow`)).
  `Participation.offersAction` is pinned by
  `lilyTests/Events/EventDetailViewModelTests.swift` (`onlyAStateWithAButtonOffersAnAction`).
- The two rules shared since 2026-12-07 have no suite of their own. `Price.isAcceptable(amount:)` is pinned through
  its two callers: `EventDraftPriceTests` (`pricesWithinTheLimitsPass`, `pricesBeyondTheLimitsAreRefused`) and
  `lilyTests/Coaches/CoachOfferDraftTests.swift`. `PlacePickingDraft.isUserEdit(since:)` is pinned through the
  wizards' dirty rules (`lilyTests/Create/CreationWizardModelTests.swift`, `CreationWizardModelKindsTests.swift`,
  `lilyTests/Coaches/CoachWizardModelTests.swift`) and directly on a coach's draft by
  `CoachDraftEditingTests.aProposedSpotAloneIsNoEditOfTheUsers` (`lilyTests/Coaches/CoachDraftEditingTests.swift`).
- `EventPanelActionTests` (`lilyTests/Events/EventPanelActionTests.swift`, 2026-12-04): `signedIn` (join, leave,
  full and hosting as the detail offers them), `guest` (`signIn` for a game with room, a game without a limit
  included), `drawn` (later that day: `signIn` is drawn as `join`, every other offer as itself),
  `guestOnAFullGame` (`none`), `started` (`none` for a caller who is not the host and for a guest) and
  `throughTheViewModel` (`EventDetailViewModel.panelAction` and `show`, see [ViewModels](../ViewModels/EGM.md)).
  `CreateIntentPolicyTests.anIntentOverAnOpenSheetIsConsumedWithoutPresenting` takes `.inviteToEvent` and
  `.inviteToTournament` among the open sheets since the same day. (The suite of `MapCardListEdges` was deleted
  2026-12-04 with its type.)
- The map's taps and pins (2026-12-04): `MapTapTests` (`lilyTests/Events/MapTapTests.swift`): `onAPinOrAroundIt`
  (19 pt past the body is the pin's), `onATitle` (a 15-character title's room is 106 pt wide and 34 tall; past
  its end and under it are `nil`), `aLongTitle` (41 characters reach the 170 pt cap and two lines; 10 characters
  make a room 76 pt wide), `bareMap` (21 pt past the body, between two pins, and no pins at all are `nil`),
  `crowdedPins` (of two bodies that cover each other's centre the nearest centre wins, in either order) and
  `bodyThenTitleThenMargin` (a pin standing on another's title keeps a tap on its body; a title's end inside a
  neighbour's margin stays the title's; alone, the margin takes the tap). (The suite of `MapSelectionEcho` was
  deleted later on 2026-12-04 with its type.) `EventMapStackTests` (`lilyTests/Events/EventMapStackTests.swift`): beside
  the spot rules of
  2026-11-06, `aTournamentStacksWithAGame` (one pin under the place, two entry ids though the rows share an id)
  and `aTournamentAlone` (its name and the trophy; a game keeps its sport's glyph) and, since 2026-12-10,
  `theShownMemberIsKeptByItsIdAndFallsBackToTheFirst` (`index(ofShown:)`: nothing chosen, an id on the spot,
  one that left it, and a tournament's id that is not a game's).
- The filter beyond the games (2026-12-10), each a suite under `lilyTests/Events/`.
  `EventFilterExploreTests.swift`: `theDefaultsLeaveEveryTournamentAndGroupNearby`,
  `aChosenSportHidesTournamentsOfAnother`, `aChosenSportHidesGroupsOfAnotherAndKeepsGroupsOfAnySport`,
  `theRadiusHidesWhatLiesBeyondItOnceThePositionIsKnown`, `aGroupThatNamedNoPlaceIsNeverOutOfReach`,
  `aGamesOwnCriteriaHideNothingBesideTheGames` (a floor, a part of the day, a level, open spots and days long
  past hide neither a tournament nor a group), `theCountIsOnePerCriterionAwayFromTheDefault` (two sports count
  one, all seven criteria seven, `everything` one) and `activeMeansAtLeastOneCounted` (`isActive == (activeCount
  > 0)` over four filters). `EventFilterLineTests.swift`, in a fixed locale: `theDefaultsSayNothing`,
  `sportsAreNamedInTheSheetsOrderAndCountedPastTheFirstFew` ("Football, Tennis", "Football, Tennis +2"),
  `theRadiusIsSaidOnlyAwayFromTheDefault` ("25 km", "Anywhere", nothing at the default),
  `everyCriterionIsOnePartInTheSheetsOrder` (seven parts, "Football · 50 km · 10+ going" at the head, "Open
  spots only" last, the days naming their first and last) and `eachCriterionAloneIsCountedOnceAndNamedOnce`
  (each of the seven criteria set alone on the defaults: `activeCount` is 1 and the line has one part, so the
  button's count and the line never part over one criterion). The stored days are pinned through the store in
  `EventFilterStoreTests.swift`: `aSavedFilterComesBackWithItsDays`, `daysThatHavePassedAreNotRestored` (the
  rest of the filter comes back), `daysComeBackOnTheirLastDay` (at the window's end, and not a second later),
  `thePersistedShapeSortsTypesAndOmitsAbsentCriteria` (no days chosen, no keys for them) and
  `aFilterFromBeforeTheTimesOfDayKeyStillReads` (a stored value that lacks the keys added since still reads;
  its fixture carries no days either).
- `MapPanelPagingTests` (`lilyTests/Events/MapPanelPagingTests.swift`, 2026-12-10), at a room of 400 pt:
  `aSingleThingTakesTheRoomInsideTheMargins` (one page, a window of itself, no edge strips),
  `withSeveralAPageLeavesTheNeighboursEdgeInView` (the neighbour shows by the peek and the margin it stands
  in), `theLastRestsAtTheTrailingMarginAndAMiddleOneInTheMiddle`,
  `theEdgeStripsReachFromTheRowsSideToTheShownPage` (at 320, 400 and 436 pt, for each of three pages: the
  leading strip ends where the shown page begins and the trailing one begins where it ends, zero on a side
  with no neighbour, and the leading strip is what the layout leaves of that neighbour plus the gap),
  `theRowGoesWithTheFingerTowardsANeighbourAndLeansWhereThereIsNone`,
  `aDragPastTheThresholdLandsOnTheNeighbourAndNeverFurther` (at the threshold either way, a point short of
  it, a flick, a pull of 900 pt that still lands one page on, and nothing before the first or after the last)
  and `onlyThePagesAroundTheShownOneAreDrawn` (at the start, the middle and the end of twenty). The row that
  draws by it is walked by `LilySmokeTests.testAStackedPinPagesThroughItsEvents`
  (`lilyUITests/LilySmokeTests+MapPages.swift`, `./scripts/ci.sh ui`; [Views](../Views/EGM.md)).
- `lilyTests/Events/ExploreListTopTests.swift` (suite `ExploreListTopTests`, 2026-12-13):
  `theSectionLeavingUnderAStateThatStaysMovesWithIt(state:)`, `aMeasureUnderTheSameSectionCuts`,
  `aMeasureUnderAnotherStateCuts`, `theFirstMeasureCuts`. `EventFilterLineTests` gained
  `theDotBetweenTwoCriteriaStaysWithTheOneBeforeIt` (the display form of `text`, `AppBranding.Events.Filter.wrapping`).
- `ExploreListTopTests` gained `aSectionArrivesInTheOpenOnlyWhereTheScreenStoodWithoutOne` (2026-12-15).
- `EventMapStackTests` gained `thePageAPanelOpenedOnDoesNotChangeHandsWhenOthersComeBeforeIt` (2026-12-18): a
  panel opened on a spot narrowed to one game shows that game as the third of three once the spot is whole,
  a step is held to the spot's ends, and a member that left gives way to the first.
  The merge gate of 2026-12-18.
- A participant's photo (2026-12-22): `lilyTests/Media/PhotoWireTests.aPersonCarriesTheirPhotoWhereverTheyAreAnswered`
  decodes an `EventParticipant` with an `avatar`. The absent key is pinned on a `GroupMember` and a `Profile`
  (`aPersonWithoutAPhotoHasNone`), not on a participant.
- **2026-12-23.** `lilyTests/Events/EventDraftWindowTests` (eight cases); `EventDraftTests.eachIssueTriggersAlone`
  carries the new issue's breakage.

- **2026-12-24.** `EventDraftWindowTests.anAddedFinishNeverLiesPastWhatItsPickerOffers`.

- **2026-12-25.** `PickerSettlePolicyTests` (the four `done...`/`aProposalConfirmedByDone...` cases);
  `EventDetailsTests.aForeignSeparatorIsNeverAHundredfold` and
  `thePadsSeparatorReadsAsTheDecimalMarkUnderALanguageFixedInTheApp`.

- **2026-12-25, later.** `PickerSettlePolicyTests.theMapsOwnArrivalIsNoChoiceHoweverFarItSettles`,
  `aPickerWithoutASpotTakesOnlyWhatThePersonMoved`, `aMoveBelowTheMapsPrecisionIsNoChoice`.

- **2026-12-26**: `lilyTests/Validation/NameRuleTests.swift` (`aGamesTitleAndPlaceAreReadAsNames`).

### Corrections of 2026-12-26 (part 11, track t2)

- Interface: `EventFilter.includes(_:)` and `EventPermissions.none` are removed (no caller);
  `EventFilterLine` reads `AppBranding.Events.Filter.atLeastJoined(_:)` ("10+ joined").
- Invariants: `EventMapStack` groups in the order of the entries' ids and takes its id and coordinate from the
  first member by id, so a reordered feed neither renames nor moves a stack; the feed's order is kept between and
  within stacks [`lily/Features/Events/Models/EventMapStack.swift:EventMapStack`]. A member that joins the spot
  with a smaller id than the anchor's still moves it.
- Side Effects: none.
- Verification: `lilyTests/Events/EventMapStackTests.swift` (+2), `EventFilterLineTests.swift`,
  `EventPermissionsTests.swift`, `EventFilterTests.swift` (written, not run).
