# Events: Models

Source: `lily/Features/Events/Models/`

The value types of events: the wire shapes of a game and its place, price, level and type, the host's draft and the
two request bodies it becomes, the rules that decide what a screen offers (join or leave, chat and invites, the map
panel's control, the create sheets), Explore's filter with its stored and spoken forms, and the geometry of the
Explore map (stacked pins, the panel's pages, a tap's pin). Every type is `nonisolated` and pure.

Nothing here reaches the network, the disk, a store or a logger, and nothing reads the clock except through a `now`
parameter's default. Limits and numbers come from `lily/Config`, never from a literal here.

Citations are `lily/<path>/<File>.swift:Symbol`, from the repository root.

## Interface

### The game on the wire

- `SportEvent`: the backend's `Event`, key for key; other directories read its stored fields and build it with the
  memberwise initialiser [`lily/Features/Events/Models/SportEvent.swift:SportEvent`].
- `SportEvent.playerLimit`, `spotsLeft`, `isFull`, `isNearlyFull`, `hasPlayersNeeded`, `fillRatio`: the capacity
  arithmetic every surface shares [`lily/Features/Events/Models/SportEvent.swift:SportEvent.isFull`].
- `SportEvent.participates`, `isHosted(by:)`, `isListed`, `isFree`: the caller's relation to the game and whether
  Explore lists it [`lily/Features/Events/Models/SportEvent.swift:SportEvent.isHosted(by:)`].
- `SportEvent.availabilityText`, `capacityText`, `priceText`, `locationName`, `distance(from:)`: what cards and the
  detail show [`lily/Features/Events/Models/SportEvent.swift:SportEvent.availabilityText`].
- `SportEvent.spotsDescription`, `countDescription`: the limit and the count for log lines, never a name
  [`lily/Features/Events/Models/SportEvent.swift:SportEvent.spotsDescription`].
- `SportEvent.updating(with:)`, `updatingParticipation(count:isJoined:channelEpoch:)`: the event after an edit, a
  join or a leave [`lily/Features/Events/Models/SportEvent.swift:SportEvent.updatingParticipation(count:isJoined:channelEpoch:)`].
- `EventScope`: which slice a list shows (`upcoming`, `joined`, `past`, `group(id:)`), with `wireName`, `isPaged` and
  `snapshotList` [`lily/Features/Events/Models/SportEvent.swift:EventScope`].
- `EventType`: the sport of an event, a group or a tournament, with `known`, `wireName`, `displayName` and
  `symbolName` [`lily/Features/Events/Models/EventType.swift:EventType`].
- `SkillLevel`: the level a host asks for, with `known`, `ifKnown`, `wireName` and `displayName`
  [`lily/Features/Events/Models/SkillLevel.swift:SkillLevel`].
- `PlayerLimit`: `unlimited`, `maximum` or `minimum`, the one place the wire's `capacity` and
  `allowsExtraParticipants` become three states [`lily/Features/Events/Models/PlayerLimit.swift:PlayerLimit`].
- `Price`: an amount in a currency, with `text`, `text(in:)`, `isFree`, `symbol(for:locale:)`, `name(for:locale:)`,
  `inputFormat`, `inputText(_:locale:)`, `parseAmount(_:locale:)` and `isAcceptable(amount:)`
  [`lily/Features/Events/Models/Price.swift:Price`].
- `EventLocation`: a name at a coordinate, the place of events, groups, tournaments and match schedules, with
  `distance(from:)` [`lily/Features/Events/Models/EventLocation.swift:EventLocation`].
- `EventParticipant`: one person in a game as the participants route lists them
  [`lily/Features/Events/Models/EventParticipant.swift:EventParticipant`].
- `CreateEventPayload`, `CreateEventPayload.Location`: the body of `POST /api/events`
  [`lily/Features/Events/Models/CreateEventPayload.swift:CreateEventPayload`].
- `UpdateEventPayload`: the body of `PUT /api/events/{id}`
  [`lily/Features/Events/Models/UpdateEventPayload.swift:UpdateEventPayload`].

### Drafts and places

- `EventDraft`: what a host fills in to create or edit a game; `init(startsAt:currencyCode:locale:clientId:)` for a
  new one, `init(editing:currencyCode:locale:)` for a stored one [`lily/Features/Events/Models/EventDraft.swift:EventDraft`].
- `EventDraft.issues(now:rules:)`, `EventDraft.Issue`, `EventDraft.Rules` (`creation`,
  `editing(participantCount:storedFinish:)`, `storedFinish`, `capacityRange(for:)`): what keeps a draft from being
  sent [`lily/Features/Events/Models/EventDraft.swift:EventDraft.issues(now:rules:)`].
- `EventDraft.price`, `eventPrice`, `isFree`, `hasUnreadablePrice`: the typed price as an amount and as the wire's
  price [`lily/Features/Events/Models/EventDraft.swift:EventDraft.eventPrice`].
- `EventDraft.earliestStart(now:rules:)`, `latestTime(now:)`, `earliestFinish(now:)`, `finishRange(from:upTo:)`,
  `proposedFinish(from:upTo:)`: what the date pickers offer; `scheduleIssues(now:rules:)`: what of the start and the
  finish keeps the draft from being sent
  [`lily/Features/Events/Models/EventDraft+Schedule.swift:EventDraft.proposedFinish(from:upTo:)`].
- `EventDraft.makeEvent(hostUserId:hostName:coordinate:)`, `hasSameContent(as:)`, `place`, `capacityIfLimited`,
  `trimmedTitle`, `trimmedDescription`, `trimmedLookingFor`
  [`lily/Features/Events/Models/EventDraft.swift:EventDraft.makeEvent(hostUserId:hostName:coordinate:)`].
- `PlacePickingDraft`: the place fields and rules the event, group and tournament drafts share: `placeChosen`,
  `placeSuggestionQuery`, `composedLocationName`, `locationDetailReserve`, `apply(_:)`, `pickSpot(_:)`,
  `isUserEdit(since:)` [`lily/Features/Events/Models/PlacePickingDraft.swift:PlacePickingDraft`].
- `PlaceDraft`: a typed name and a picked spot, judged by `issues(maxLength:requiring:)` under a
  `PlaceDraft.Requirement`, stored through `location(at:)` [`lily/Features/Events/Models/PlaceDraft.swift:PlaceDraft`].
- `PickerSettlePolicy`: whether a settle of the location picker's map is a choice (`isAChoice`) and which spot Done
  confirms (`spotConfirmedByDone(underPin:proposal:)`) [`lily/Features/Events/Models/PickerSettlePolicy.swift:PickerSettlePolicy`].

### Rules of the screens

- `Participation`: what the detail's control offers the caller (`hidden`, `join`, `leave`, `full`, `hosting`), with
  `offersAction` [`lily/Features/Events/Models/Participation.swift:Participation`].
- `EventPermissions`: `canOpenChat` and `canInvite` on the detail
  [`lily/Features/Events/Models/EventPermissions.swift:EventPermissions`].
- `AppError.isParticipationConflict` (the 409s that mean the event changed under the caller: worth a fresh
  read) and `AppError.isParticipationRefusal` (those, the host's removal of the caller and a game that is no
  longer there: states the detail shows, logged at warning)
  [`lily/Features/Events/Models/AppError+Participation.swift:AppError.isParticipationRefusal`].
- `EventPanelAction`: what the map panel's main control offers, with `drawn`
  [`lily/Features/Events/Models/EventPanelAction.swift:EventPanelAction`].
- `CreateIntentPolicy`: `sheet(for:isSignedIn:)` and `decide(intent:presentedSheet:isSignedIn:)` with its `Decision`
  [`lily/Features/Events/Models/CreateIntentPolicy.swift:CreateIntentPolicy`].
- `ExploreSheet`: the sheets Explore presents (`wizard`, `signIn`, `inviteToEvent`, `inviteToTournament`)
  [`lily/Features/Events/Models/ExploreSheet.swift:ExploreSheet`].
- `EventDestination`: an event named by id and title for an opener that holds no `SportEvent`
  [`lily/Features/Events/Models/EventDestination.swift:EventDestination`].
- `EventListScreenState`: what Explore's list shows (`loading`, `failed`, `empty`, `filteredOut`, `list`), through
  `resolve` [`lily/Features/Events/Models/EventListScreenState.swift:EventListScreenState`].
- `EventListLayout`: `switchable` or `sideBySide`, through `resolve(mode:)`
  [`lily/Features/Events/Models/EventListLayout.swift:EventListLayout`].
- `EventsPresentation`: list or map, with `title`, `symbolName` and `wireValue`
  [`lily/Features/Events/Models/EventsPresentation.swift:EventsPresentation`].
- `ExploreListTop`: where the list's part starts in Explore's column and what stood on screen at that measure
  [`lily/Features/Events/Models/ExploreListTop.swift:ExploreListTop`].

### The filter

- `EventFilter`: which loaded events a list shows; `matches(_:from:)` for a game, a tournament and a group,
  `allows(_:)`, `reaches(_:from:)`, `toggle(_:)`, `clear()`, `isActive`, `activeCount`, `everything`
  [`lily/Features/Events/Models/EventFilter.swift:EventFilter`].
- `PersistedEventFilter`: the filter as it is kept between launches, restored through `filter(now:)`
  [`lily/Features/Events/Models/PersistedEventFilter.swift:PersistedEventFilter`].
- `EventFilterLine`: the filter in words, as `parts` and `text`
  [`lily/Features/Events/Models/EventFilterLine.swift:EventFilterLine`].
- `DateWindow`: an inclusive range of whole days, with `contains(_:)`, `days(from:to:calendar:)` and
  `proposal(from:calendar:)` [`lily/Features/Events/Models/DateWindow.swift:DateWindow`].
- `TimeOfDay`: `morning`, `afternoon`, `evening`, with `of(_:calendar:)` and `displayName`
  [`lily/Features/Events/Models/TimeOfDay.swift:TimeOfDay`].

### The Explore map

- `MapEntry`: one thing a pin stands for, a game or a tournament, with `id`, `location`, `title`, `symbolName`
  [`lily/Features/Events/Models/MapEntry.swift:MapEntry`].
- `EventMapStack`: the entries standing on one spot, drawn as one pin; `stacks(of:)`, `index(ofShown:)`, `title`
  [`lily/Features/Events/Models/EventMapStack.swift:EventMapStack`].
- `MapPanelSelection`: which member of a spot the panel shows, kept by id
  [`lily/Features/Events/Models/MapPanelSelection.swift:MapPanelSelection`].
- `MapPanelPaging`: where the panel's pages stand and where a sideways drag lands: `pageWidth`,
  `restingOrigin(shown:)`, `origin(of:shown:pull:)`, `offset`, `target`, `window`, `edgeWidth`
  [`lily/Features/Events/Models/MapPanelPaging.swift:MapPanelPaging`].
- `MapTap`: which pin a tap on the map is for, from `MapTap.Pin` values
  [`lily/Features/Events/Models/MapTap.swift:MapTap.pin(at:pins:)`].
- `MapFraming`: the region the events map opens on
  [`lily/Features/Events/Models/MapFraming.swift:MapFraming.initialRegion(userLocation:radiusMeters:)`].

## Invariants

### Wire shapes

- `SportEvent` decodes with `allowsExtraParticipants` read as `false` and `channelEpoch` as 1 when absent; every
  optional key may be absent; the other keys are required [`lily/Features/Events/Models/SportEvent.swift:SportEvent.init(from:)`].
- `SportEvent` encodes through the synthesized encoder, which omits `nil` optionals and never writes `null`
  [`lily/Features/Events/Models/SportEvent.swift:SportEvent.CodingKeys`].
- `EventType` and `SkillLevel` are `WireNamedKind`s: a name this build does not know decodes as `.unknown(name)` and
  goes back out unchanged [`lily/Features/Events/Models/EventType.swift:EventType.unknown`;
  `lily/Core/Networking/Models/WireNamedKind.swift:WireNamedKind`].
- A multi-word type travels in snake_case (`table_tennis`, `martial_arts`, `board_games`)
  [`lily/Features/Events/Models/EventType.swift:EventType.wireName`].
- `EventType.known` and `SkillLevel.known` never hold an unknown value; an unknown type draws as Other and an
  unknown level reads as any level [`lily/Features/Events/Models/EventType.swift:EventType.known`;
  `lily/Features/Events/Models/SkillLevel.swift:SkillLevel.ifKnown`].
- `EventLocation` keeps the coordinate nested, as the backend's `LocationDto` does
  [`lily/Features/Events/Models/EventLocation.swift:EventLocation`].
- Both payloads fail to build (`nil`) for a draft without a coordinate
  [`lily/Features/Events/Models/CreateEventPayload.swift:CreateEventPayload.init(draft:)`;
  `lily/Features/Events/Models/UpdateEventPayload.swift:UpdateEventPayload.init(draft:)`].
- Both payloads omit blank details, an unset finish, a capacity for a game without a limit and a free game's price;
  an update that omits one clears it on the backend
  [`lily/Features/Events/Models/UpdateEventPayload.swift:UpdateEventPayload`].
- The create body carries `clientEventId` (the draft's `clientId`) and `groupId`; the update body carries neither
  [`lily/Features/Events/Models/CreateEventPayload.swift:CreateEventPayload.clientEventId`].
- The wire's place name is `composedLocationName`: the address, then the detail line after a comma
  [`lily/Features/Events/Models/PlacePickingDraft.swift:composedLocationName`].
- `EventScope.wireName` is `nil` for a group's games, which are a resource of their own; only `joined` and `past`
  are paged [`lily/Features/Events/Models/SportEvent.swift:EventScope.isPaged`].
- `EventsPresentation.wireValue` is exactly `list` or `map`, the two values the backend accepts
  [`lily/Features/Events/Models/EventsPresentation.swift:EventsPresentation.wireValue`].

### Capacity and participation

- `PlayerLimit` is `unlimited` without a capacity, else `minimum` when extras are allowed, else `maximum`
  [`lily/Features/Events/Models/PlayerLimit.swift:PlayerLimit.init(capacity:allowsExtraParticipants:)`].
- Only a `maximum` game is ever full, when no spot is left; `isNearlyFull` needs `maximum`, not full and a fill of
  at least `nearlyFullRatio` (0.75) [`lily/Features/Events/Models/SportEvent.swift:SportEvent.isNearlyFull`;
  `lily/Config/AppConfig.swift:nearlyFullRatio`].
- `spotsLeft` and `fillRatio` are zero without a capacity; `fillRatio` never passes one
  [`lily/Features/Events/Models/SportEvent.swift:SportEvent.fillRatio`].
- `isHosted(by:)` is true only for a stored host id equal to the asked one, never for two `nil`s
  [`lily/Features/Events/Models/SportEvent.swift:SportEvent.isHosted(by:)`].
- `isListed` is false only for a private group's game
  [`lily/Features/Events/Models/SportEvent.swift:SportEvent.isListed`].
- `updating(with:)` keeps the id, the count, the host, `deleted`, `isJoined`, the group and the epoch, and the stored
  coordinate when the draft has none [`lily/Features/Events/Models/SportEvent.swift:SportEvent.updating(with:)`].
- `Participation` asks in this order: no user is `hidden`; the host is `hosting`; a started game is `hidden`; a
  participant gets `leave`; a full game `full`; anyone else `join`
  [`lily/Features/Events/Models/Participation.swift:Participation.init(event:userID:now:)`].
- `EventPanelAction` follows `Participation`, and turns `hidden` into `signIn` for a guest looking at a game that
  has not started and is not full; `signIn` draws as `join`
  [`lily/Features/Events/Models/EventPanelAction.swift:EventPanelAction.init(event:userID:now:)`].
- `canOpenChat` needs the chat flag, a host or participant, and a detail that stands alone (not one reached from the
  room's own chat) [`lily/Features/Events/Models/EventPermissions.swift:EventPermissions.init(event:userID:now:chatEnabled:context:isGuest:)`].
- `canInvite` needs a host or participant who is no guest of a private group's game, and a start still ahead
  [`lily/Features/Events/Models/EventPermissions.swift:EventPermissions.canInvite`].
- `availabilityText` and `capacityText` are the one source of the open-seats wording, by `playerLimit`
  [`lily/Features/Events/Models/SportEvent.swift:SportEvent.capacityText`].

### The draft

- `clientId` is fixed for the draft's life, lower-case, and becomes the created event's id; an edit's is the event's
  id [`lily/Features/Events/Models/EventDraft.swift:EventDraft.clientId`].
- `issues(now:rules:)` lists issues in form order: title, start, finish, window, place, capacity, details, price
  [`lily/Features/Events/Models/EventDraft.swift:EventDraft.issues(now:rules:)`].
- Text lengths are judged trimmed and in UTF-16 units (`wireLength`), against `AppConfig.Events.Creation`: title 80,
  place name 120, description 1000, looking-for 300 [`lily/Features/Events/Models/EventDraft.swift:EventDraft.gameIssues(now:rules:)`;
  `lily/Config/AppConfig.swift:titleMaxLength`].
- A create's start must lie `minimumLeadTime` (15 min) ahead; an edit's `Editing.startMargin` (60 s)
  [`lily/Features/Events/Models/EventDraft.swift:EventDraft.Rules.creation`; `lily/Config/AppConfig.swift:startMargin`].
- A set finish at or before the start is `.endsBeforeStart`; a start or finish past `InstantWindow.forms` is
  `.tooFarAhead` [`lily/Features/Events/Models/EventDraft+Schedule.swift:EventDraft.scheduleIssues(now:rules:)`;
  `lily/Core/Validation/InstantWindow.swift:InstantWindow.forms`].
- A set finish earlier than `InstantWindow.forms.earliest(now:)` is `.endsTooFarBack` unless it is
  `rules.storedFinish` sent back unchanged (`InstantWindow.isKept`): the backend keeps a stored finish and takes a
  new one only inside its window. Only the edit of a game that began holds a start that far back; a create's
  rules carry no stored finish
  [`lily/Features/Events/Models/EventDraft+Schedule.swift:EventDraft.scheduleIssues(now:rules:)`].
- The finish picker offers from the start, or from `earliest` where the start lies before it, up to the latest
  time, and its first time alone once that lies past the latest; `earliestFinish(now:)` is
  `InstantWindow.forms.pickerEarliest(now:)`. A proposed finish is the start plus `proposedDuration` (1 h), never
  outside what the picker offers
  [`lily/Features/Events/Models/EventDraft+Schedule.swift:EventDraft.finishRange(from:upTo:)`;
  `lily/Config/AppConfig+Events.swift:proposedDuration`].
- The title and the place name are read through `String.asName`
  [`lily/Features/Events/Models/EventDraft.swift:EventDraft.trimmedTitle`; `lily/Core/Validation/String+Name.swift:asName`].
- The place needs a name or a spot (`.nameOrSpot`); one of them typed or proposed but never chosen is
  `.placeNotChosen` [`lily/Features/Events/Models/EventDraft.swift:EventDraft.placeChoiceIssue`].
- With only a spot given, the detail line must leave `locationNameSpotReserve` (24) units of the name's cap for the
  address the resolver adds [`lily/Features/Events/Models/EventDraft.swift:EventDraft.detailLeavesRoomForTheAddress`;
  `lily/Config/AppConfig+Events.swift:locationNameSpotReserve`].
- A game without a limit has no capacity issue; a capacity outside `capacityRange` (2...200) is
  `.capacityOutOfRange`; only a `maximum` below the rules' floor is `.capacityBelowParticipants`
  [`lily/Features/Events/Models/EventDraft.swift:EventDraft.capacityIssue(rules:)`].
- An edit's capacity floor is the people already in, unclamped; `capacityRange(for:)` clamps the stepper's floor to
  the backend's maximum so the range never inverts [`lily/Features/Events/Models/EventDraft.swift:EventDraft.Rules.capacityRange(for:)`].
- `priceText` is the one source of the price: `price` parses it in the draft's `locale`, and setting `price` rewrites
  the text so it reads back unchanged [`lily/Features/Events/Models/EventDraft.swift:EventDraft.price`].
- Text that is no number is `.priceUnreadable`; a readable amount `Price.isAcceptable` refuses is
  `.priceOutOfRange`; `eventPrice` is `nil` for a free or unreadable price
  [`lily/Features/Events/Models/EventDraft.swift:EventDraft.detailIssues()`].
- `init(editing:)` marks the stored spot as picked on the map, keeps a priced game's currency, and proposes a
  capacity of at least the people in for a game without a limit
  [`lily/Features/Events/Models/EventDraft.swift:EventDraft.init(editing:currencyCode:locale:)`].
- `hasSameContent(as:)` ignores `spotPickedOnMap` and `suggestedName`, which never reach the wire
  [`lily/Features/Events/Models/EventDraft.swift:EventDraft.hasSameContent(as:)`].
- `makeEvent` answers an event the caller hosts and has joined, with a count of one
  [`lily/Features/Events/Models/EventDraft.swift:EventDraft.makeEvent(hostUserId:hostName:coordinate:)`].

### Places

- A place counts as chosen only by a spot set on the map or a tapped suggestion whose name still reads in the field;
  typed text alone never counts [`lily/Features/Events/Models/PlacePickingDraft.swift:placeChosen`].
- `placeSuggestionQuery` is `nil` under `placeSuggestionMinimumQuery` (2) code points and for the name a tapped
  suggestion set [`lily/Features/Events/Models/PlacePickingDraft.swift:placeSuggestionQuery`;
  `lily/Config/AppConfig+Events.swift:placeSuggestionMinimumQuery`].
- `apply(_:)` leaves the spot a proposal (`spotPickedOnMap` false); `pickSpot(_:)` marks it chosen and forgets the
  suggested name; clearing the spot clears the mark [`lily/Features/Events/Models/PlacePickingDraft.swift:pickSpot(_:)`].
- `isUserEdit(since:)` reads a coordinate the user neither picked nor took from a suggestion as the pristine one
  [`lily/Features/Events/Models/PlacePickingDraft.swift:isUserEdit(since:)`].
- The detail line never stands alone: without an address the composed name is empty
  [`lily/Features/Events/Models/PlacePickingDraft.swift:composedLocationName`].
- `PlaceDraft.issues` lists what is missing under the requirement first, then a trimmed name over `maxLength`
  UTF-16 units [`lily/Features/Events/Models/PlaceDraft.swift:PlaceDraft.issues(maxLength:requiring:)`].
- A picker settle the person did not cause is never a choice; one they caused counts when it moved at least
  `pickerMinimumMoveMeters` (1 m) or no spot stands yet
  [`lily/Features/Events/Models/PickerSettlePolicy.swift:PickerSettlePolicy.isAChoice(_:current:movedByUser:minimumMoveMeters:)`;
  `lily/Config/AppConfig.swift:pickerMinimumMoveMeters`].
- Done confirms nothing for a draft without a proposal; otherwise the spot under the pin, else the proposal
  [`lily/Features/Events/Models/PickerSettlePolicy.swift:PickerSettlePolicy.spotConfirmedByDone(underPin:proposal:)`].

### Prices

- `parseAmount` reads the whole trimmed text as one number in the locale's form (at most two decimals, no
  grouping); empty, unreadable or negative text is no amount [`lily/Features/Events/Models/Price.swift:Price.parseAmount(_:locale:)`].
- The one `.` or `,` that is not the locale's decimal mark is read as it when at most two characters follow; three
  or more stay unreadable [`lily/Features/Events/Models/Price.swift:Price.withForeignDecimalMark(_:locale:)`].
- `inputText` and `parseAmount` share `inputFormat`, so a seeded text reads back unchanged in the same locale
  [`lily/Features/Events/Models/Price.swift:Price.inputFormat`].
- `isAcceptable` takes an amount below `priceLimitExclusive` (10,000,000) with at most two decimals
  [`lily/Features/Events/Models/Price.swift:Price.isAcceptable(amount:)`; `lily/Config/AppConfig.swift:priceLimitExclusive`].
- `text(in:)` is "Free" for a zero amount, a whole amount without minor units, anything else in the currency's
  usual form [`lily/Features/Events/Models/Price.swift:Price.text(in:)`].

### The filter

- The default filter limits distance to `defaultFilterRadiusMeters` (10 km); `everything` has no criterion at all
  [`lily/Features/Events/Models/EventFilter.swift:EventFilter.everything`; `lily/Config/AppConfig.swift:defaultFilterRadiusMeters`].
- `isActive` is `self != EventFilter()`; `activeCount` counts each of seven criteria away from the default once
  [`lily/Features/Events/Models/EventFilter.swift:EventFilter.activeCount`].
- A game matches when every criterion lets it through; the distance criterion is skipped while there is no radius
  or no origin [`lily/Features/Events/Models/EventFilter.swift:EventFilter.reaches(_:from:)`].
- The level criterion lets through a game with no level or an unknown one
  [`lily/Features/Events/Models/EventFilter.swift:EventFilter.matchesLevel(_:)`].
- Tournaments and groups are narrowed by sport and radius alone; a group of any sport matches every sport, and a
  group without a place is never out of reach [`lily/Features/Events/Models/EventFilter+Explore.swift:matches(_:from:)`].
- `TimeOfDay.of` buckets the start's hour in the given calendar: before `afternoonStartHour` (12), before
  `eveningStartHour` (18), later [`lily/Features/Events/Models/TimeOfDay.swift:TimeOfDay.of(_:calendar:)`;
  `lily/Config/AppConfig+Events.swift:afternoonStartHour`].
- `DateWindow.days` runs from the start of the first day to one second before the day after the last; a last
  before the first collapses to one day; `contains` is inclusive [`lily/Features/Events/Models/DateWindow.swift:DateWindow.days(from:to:calendar:)`].
- `DateWindow.proposal` spans `defaultFilterDateSpanDays` (7) from today
  [`lily/Features/Events/Models/DateWindow.swift:DateWindow.proposal(from:calendar:)`].
- `PersistedEventFilter` stores types sorted by wire name, so equal selections store the same bytes
  [`lily/Features/Events/Models/PersistedEventFilter.swift:PersistedEventFilter.init(_:)`].
- A stored filter that lacks `timesOfDay`, `datesStart` or `datesEnd` decodes as none chosen
  [`lily/Features/Events/Models/PersistedEventFilter.swift:PersistedEventFilter.init(from:)`].
- `filter(now:)` drops an unknown type, level or part of the day, and days whose last moment lies before `now`
  [`lily/Features/Events/Models/PersistedEventFilter.swift:PersistedEventFilter.filter(now:)`].
- `EventFilterLine` has one part per criterion away from the default, in the sheet's order, and none for the
  default filter [`lily/Features/Events/Models/EventFilterLine.swift:EventFilterLine.init(_:locale:)`].
- The line names the first `filterLineSportsNamed` (2) sports in `EventType.known` order and counts the rest
  [`lily/Features/Events/Models/EventFilterLine.swift:EventFilterLine.sports(of:)`;
  `lily/Config/AppConfig+Events.swift:filterLineSportsNamed`].

### The screen

- `EventListScreenState` is `list` whenever events are held and the filter lets some through, `loading` for a first
  load over nothing, `failed` only while nothing is held and the last load failed
  [`lily/Features/Events/Models/EventListScreenState.swift:EventListScreenState.resolve`].
- Loaded events the filter hides entirely show `filteredOut`, or `loading` while the answer for the user's position
  is awaited [`lily/Features/Events/Models/EventListScreenState.swift:EventListScreenState.filteredOut`].
- `EventListLayout` is `sideBySide` only for `LayoutMode.wide`
  [`lily/Features/Events/Models/EventListLayout.swift:EventListLayout.resolve(mode:)`].
- `CreateIntentPolicy.decide` consumes an intent over a sheet already up without presenting, and presents sign-in
  to a guest [`lily/Features/Events/Models/CreateIntentPolicy.swift:CreateIntentPolicy.decide(intent:presentedSheet:isSignedIn:)`].
- `ExploreSheet.id` is the same for every wizard seed, so one wizard presentation stands at a time
  [`lily/Features/Events/Models/ExploreSheet.swift:ExploreSheet.id`].
- `ExploreListTop.stoodWithoutFilterSection` is true only when the last measure stood without the filter's section,
  and false before the first measure [`lily/Features/Events/Models/ExploreListTop.swift:ExploreListTop.stoodWithoutFilterSection`].
- `ExploreListTop.movedForFilterSection(to:)` is true only for the same screen state with the filter's section come
  or gone, and false before the first measure
  [`lily/Features/Events/Models/ExploreListTop.swift:ExploreListTop.movedForFilterSection(to:)`].

### The map

- `MapEntry.id` names its kind (`event:<id>`, `tournament:<id>`), so a game and a tournament never share one
  [`lily/Features/Events/Models/MapEntry.swift:MapEntry.id`].
- Entries within `mapStackRadiusMeters` (11 m) of a stack's anchor share its pin, by distance, not by a rounded grid
  [`lily/Features/Events/Models/EventMapStack.swift:EventMapStack.stacks(of:)`;
  `lily/Config/AppConfig+Events.swift:mapStackRadiusMeters`].
- Which entries share a pin, where it stands and its id are settled in the order of the entries' ids; the feed's
  order is kept between stacks and within one [`lily/Features/Events/Models/EventMapStack.swift:EventMapStack.stacks(of:)`].
- A stack's anchor is its member first by id, so an entry with a smaller id that joins the spot moves the pin
  [`lily/Features/Events/Models/EventMapStack.swift:EventMapStack.stacks(of:)`].
- A stack's id is its anchor's spot rounded to `mapStackDecimals` (4), with the anchor's id after it when an earlier
  stack rounds the same way [`lily/Features/Events/Models/EventMapStack.swift:EventMapStack.identity(of:among:)`].
- `index(ofShown:)` finds the member by id and falls back to the first
  [`lily/Features/Events/Models/EventMapStack.swift:EventMapStack.index(ofShown:)`].
- `MapPanelSelection` opens on the spot's first member and keeps the member by id through reloads; `show` clamps to
  the spot's ends [`lily/Features/Events/Models/MapPanelSelection.swift:MapPanelSelection.show(_:in:)`].
- With several pages, a page is the room inside the margins less the spacing and the peek; the first rests at the
  leading margin, the last at the trailing one, any other in the middle
  [`lily/Features/Events/Models/MapPanelPaging.swift:MapPanelPaging.restingOrigin(shown:)`].
- The row follows the finger towards a neighbour and leans by `mapPanelDragResistance` where there is none
  [`lily/Features/Events/Models/MapPanelPaging.swift:MapPanelPaging.offset(pull:shown:count:)`].
- A finished drag lands on the neighbour once the settled travel passes `mapPanelDragThreshold`, and never skips a
  page [`lily/Features/Events/Models/MapPanelPaging.swift:MapPanelPaging.target(from:count:pull:predicted:)`].
- `window` draws the shown page and `mapPanelPagesDrawnAround` (2) on each side
  [`lily/Features/Events/Models/MapPanelPaging.swift:MapPanelPaging.window(around:count:)`].
- `edgeWidth` is zero for one page and on a side without a neighbour
  [`lily/Features/Events/Models/MapPanelPaging.swift:MapPanelPaging.edgeWidth(leading:shown:count:)`].
- A tap counts for a pin's body before a title, a title before the margin around a pin; among equals the nearest
  pin wins; anywhere else is bare map [`lily/Features/Events/Models/MapTap.swift:MapTap.rank(of:on:)`].
- The map opens on the user at the filter's radius (the default radius when the filter has none), and answers `nil`
  while the position is unknown [`lily/Features/Events/Models/MapFraming.swift:MapFraming.initialRegion(userLocation:radiusMeters:)`].

## Side Effects

- None: no network, disk, notification, log, navigation or store.
- Copy is read through `localized(...)` and `AppBranding` at the call, so a language change shows on the next read
  [`lily/Features/Events/Models/EventType.swift:EventType.displayName`].
- `Price.text` and `EventDraft`'s default locale read `AppLocale.locale` at the call
  [`lily/Features/Events/Models/Price.swift:Price.text`].

## Verification

Unit tests (`lilyTests/Events/` unless a folder is named):

- The wire: `SportEventTests.swift`, `EventTypeTests.swift`, `EventTypeChipSubsetTests.swift`, `SkillLevelTests.swift`,
  `EventLocationTests.swift`, `CreateEventPayloadTests.swift`, `UpdateEventPayloadTests.swift`,
  `RemoteEventRepositoryTests.swift`, `OwnGamesPageTests.swift`.
- The draft and places: `EventDraftTests.swift`, `EventDraftEditingTests.swift`, `EventDraftPlaceTests.swift`,
  `EventDraftPriceTests.swift`, `EventDraftWindowTests.swift`, `EventDraftAgedStartTests.swift`, `PlaceDraftTests.swift`,
  `PickerSettlePolicyTests.swift`, `Groups/GroupDraftTests.swift`, `Tournaments/TournamentDraftTests.swift`.
- The rules: `EventPermissionsTests.swift`, `EventPanelActionTests.swift`, `EventDetailViewModelTests.swift`,
  `CreateIntentPolicyTests.swift`, `EventListScreenStateTests.swift`, `ExploreListTopTests.swift`,
  `UI/RegularWidthLayoutTests.swift`, `Statistics/InteractionTests.swift`.
- The filter: `EventFilterTests.swift`, `EventFilterExploreTests.swift`, `EventFilterLineTests.swift`,
  `EventFilterStoreTests.swift`, `EventListFilteringTests.swift`, `EventListNarrowingTests.swift`.
- The map: `EventMapStackTests.swift`, `MapPanelPagingTests.swift`, `MapTapTests.swift`, `MapFramingTests.swift`.

UI tests (`lilyUITests/`): `LilyStateTests.swift` (the player limit), the Explore and event suites listed in the
contract of `lily/Features/Events/Views`.
