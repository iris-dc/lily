# Events: feed, filter, join, create, edit, prices and statistics

> The feed and its filter, join and leave, creating and editing a game, player limits, event types, prices and currency, relevance and position staleness, statistics. Moved out of `README.md` and `CLAUDE.md` on 2026-10-17 and kept as written. The reference part describes the feature as the README did; the dated notes record decisions, lessons and the evidence behind them, newest last, so an older sentence can be superseded by a later one or by a marker such as "(removed 2026-10-14)". Read this file before touching the area; the rules that apply everywhere are in `AGENTS.md`.

## Reference (from the README)

- Event detail with join and leave for signed-in users: the button follows the caller's relation to the event (Join, Leave, "Event is full", "You host this game" (renamed "You host this event" 2026-10-18); nothing for guests; a game that allows extra players or sets no limit is never full), the count and capacity bar update from the server's answer, and the list behind it reflects the change on the way back. The host also gets Edit in the toolbar (since 2026-09-30): the game's form, prefilled, titled "Edit game" with Save, where every field but the group can change (the group a game is hosted in stays, shown read-only); the spots cannot drop below the people already in (and a game past 200 players still opens, the stepper clamped at the maximum), the start only has to lie a minute ahead (`AppConfig.Events.Editing.startMargin`, 60 s for the request's round trip; no 15-minute margin, so a host can fix the place of a game about to start), Save is enabled once something differs, and the saved game replaces the detail and the list behind it at once.
- Creating a game from Explore: the floating "+" over the list and the map is a menu, New game or New group; New game opens a form sheet with a title, the event type, when, a place name or the spot on a map, either is enough (the spot starts from your position; typing a place offers real places to pick (autocomplete, suggestions under the field), and a typed name alone is geocoded into the spot on Create, so a "Gdansk" game lands near Gdansk, and a bare pin is named after its spot), the number of players, and the optional description, "looking for", level and price per person (the price is read strictly as one number in the user's locale, no grouping; text that is no number holds Create with "Enter the price as a number" rather than making the game free). The draft is checked on the device against the same limits the backend enforces (text lengths counted in UTF-16 units, as the backend counts them, so an emoji counts two), so the Create button is enabled exactly when the backend would accept it; the new game appears in the Explore list when the active filter matches it, and always on Home, which lists hosted games alongside joined ones, and its detail says "You host this game". When the answer to a create is lost, the app asks the backend whether the game exists before showing a failure, so a game that did land is never reported as missing. A guest picking either item of the "+" menu gets the sign-in sheet instead. (superseded 2026-11-11: the "+" menu's New event, New group and New tournament items open the creation wizard seeded with the kind — no kind page — then one page per idea; the fields, the device-side checks and the lost-answer rule are unchanged. See the slice-3 and third-round entries in the dated notes.) (superseded 2026-11-12, round 5: a typed name alone is no longer enough — the place must be a tapped suggestion or a spot set on the map, with an optional detail line; see the round-5 note at the end.)
- Currency (2026-10-09): prices are typed in the user's currency, the device region's (złoty in Poland, euro in Spain, dollars in the US) or one fixed in a Currency row on Profile; every game keeps and shows the currency it was created in, and the filter's price cap is judged in the user's, leaving games priced in another currency out while it is set (the filter's price cap was removed 2026-11-26). See [Currency](#currency).

### Currency

Every price is stored with its currency (`Price {amount, currencyCode}`, an ISO 4217 code the backend keeps per event), and a card or detail always shows a game in the currency it was created in, formatted for the user's locale; nothing is ever converted. What the user's own currency decides is the **input** side: the currency a price typed into the create form is in, the currency a price added to a free game on the edit form is in (a priced game keeps its own), and the currency the Explore filter's price cap is typed and judged in (the price cap was removed 2026-11-26). It is resolved by `CurrencyStore` (`Core/Currency`) in this order: the Currency row on Profile when the user fixed one (a menu with "System (<the region's code>)" and the currencies of `AppConfig.Currency.offered`, each with its name in the app's language: EUR, USD, GBP, PLN, CHF, CZK, HUF, RON, SEK, NOK, DKK, UAH, CAD, BRL), else the currency of the device's region (`Locale.currency`: PLN in Poland, EUR in Spain, USD in the US; the region stays the device's when the app's language is fixed, so a Pole using the app in English still gets złoty), else `AppConfig.Currency.defaultCode` (EUR, also the mock fixtures' currency). The choice is kept in `UserDefaults` (`lily.currency.preference`, `CurrencyPreference` as `system` or the code through `UserDefaultsChoiceStore<CurrencyPreference>`, shared with the language choice; a code the menu no longer offers reads as system) and forgotten by `-reset-session` like the language. **The price cap is judged in the user's currency as it is now** (`EventFilter.matches(_:from:currencyCode:)`): a free game always passes, a game priced in that currency passes at or under the cap, and a game priced in another currency stays out while a cap is set, since an amount cannot be compared across currencies; without a cap every game shows. A change on Profile applies at once: the form's and the panel's symbol (`Price.symbol(for:)`) and the visible games follow it without a reload. `LilyProfileTests/testPickingACurrencyOnProfileChangesThePriceFieldsSymbol` walks it on the simulator.

- **Location:** `LocationService` returns one fix or `nil`; the app never blocks on it. `CoreLocationService` reads a `LocationUpdateSource` (`CoreLocationUpdateSource` wraps `CLLocationUpdate.liveUpdates`, which prompts for when-in-use permission; the usage text is an `INFOPLIST_KEY_` build setting) and races the first fix against `AppConfig.Location.fixTimeout` in a task group, so cancelling its caller closes the stream. The seam lets the timeout, denied and first-fix paths be unit tested with a scripted fake. `CachedLocationService` wraps it in production: concurrent callers share one upstream request (which deliberately outlives any single caller's cancellation, bounded by `fixTimeout`, so the fix it obtains is cached for the next screen), a fix is reused for `fixTTL` (300 s) and a missing fix for `failedFixTTL` (30 s), so sibling tabs never open two CoreLocation streams. The events screens ask for the position on every appearance (`loadUserLocation()`; a hit within the TTL costs nothing, a later ask follows the user) and again when the app returns to the foreground (`refreshUserLocation()`, which asks the cache to `forgetMissingFix()` first, because that is the one moment permission may have changed in Settings), so the distance filter becomes available without a relaunch and distances, the default radius and the position sent for relevance follow the user instead of staying where the app was first opened; a miss after a fix keeps the view model's last known position rather than blanking the distances (the cache itself remembers the miss for `failedFixTTL`), and the position is logged at info only when it became known or changed. `Coordinate` stays Foundation-only; the CoreLocation bridge lives in `Coordinate+CoreLocation.swift`. Distance is computed on-device with a haversine, no network; `EventLocation.distance(from:)` is the one distance rule events, groups and tournaments delegate to, and `Measurement.roadText(locale:)` formats it in the app's locale, read per call. A caller cancelling its fix is a debug line, not the "Location unavailable" warning.
- **Events list caching:** `EventListViewModel.loadIfStale()` (used by `.task`) reuses events loaded within `AppConfig.Lists.staleAfter` (60 s, the one rule of every cached list since 2026-10-13) when a tab reappears; pull-to-refresh calls `load()` and always reloads; a cancelled load is logged, not reported; a failed load shows a refreshable "Couldn't load events" state instead of the empty state, and `loadIfStale()` does not retry it for `AppConfig.Lists.retryAfterFailure` (10 s), so switching tabs while the backend is down does not hammer it; a change made elsewhere or a change of caller ends that wait early, because it proves the backend is up and the answer different. A join or leave on the detail screen comes back through `replace(_:)`, which updates the list in place (and drops the event from a joined-only list when the user left), and bumps the shared `ChangeTracker` (`AppDependencies.eventChanges`); every other list compares the version it loaded against it and reloads on its next appearance, so Home shows a join made from Explore without waiting out the 60 s. A list also remembers the user it loaded for and reloads after a sign-in or sign-out, because `isJoined` is the server's answer for that caller. Explore sends the user's position with the request when it is known (`EventRepository.events(in:near:)`, so the backend can order by distance); content loaded for another position than the one known now counts as stale (without one while one is known, or for a place the user has since left; positions are compared as `Coordinate.coarse`, the same rounding (`AppConfig.Events.positionPrecision`) the repository sends, so GPS drift never counts), and a position that arrives or moves while the request is out earns one reload from `load()` itself, so the backend's order for where the user is replaces the answer without waiting for the next appearance (Home never sends a position and never reloads for one). Every one of these decisions is logged under `.cache`: the reason for a reload (never loaded, changed elsewhere, caller changed, position became known, position changed, retry after failure, older than TTL), a skipped reload (fresh, or waiting to retry) and the invalidation of sibling lists in `replace(_:)`. A failed load reports the mapped error ("You're offline", "Events unavailable"), never a blanket one. The rules themselves (TTL, version, caller, cooldown and, since 2026-10-13, the coarse position: `recordSuccess(position:)`, `stalenessReason(position:)`) live in `ContentFreshness` (`Core/Changes`), a value `EventListViewModel` and `TournamentListViewModel` hold directly and `MyGroupsStore` and `InboxStore` through `StoreLoader`; neither list keeps a position of its own, `load()` reloads once when a successful load left the content stale for any reason (never after a failed or cancelled one), a call while one is in flight is dropped, and the tournament list's `replace` mirrors the events list's (in place while the row still belongs to the scope, removed when not, inserted by start when the list lacks it). `EventListViewModel.listState` / `TournamentListViewModel.listState` (`ListState`) is what a group's segments draw through `ListSegment`; Explore's own ladder is `EventListScreenState`. This view-model-level check is interim until the cached `EventRepository` ships.
- **Filter panel and capacity bar.** `EventFilter` holds every criterion: `types` (a set of `EventType`, which now includes `other`), `maxDistanceMeters` (defaults to `AppConfig.Events.defaultFilterRadiusMeters`, 10 km, so the default filter already limits distance and still counts as inactive; `nil` is "anywhere"), `maxPrice` (free-form cap, `nil` any, zero free only; removed 2026-11-26 with "Free only" and `matches(_:from:currencyCode:)`), `skillLevel`, `dateWindow` (`DateWindow`: whole days, inclusive; switching dates on proposes today plus `defaultFilterDateSpanDays`) and `openSpotsOnly`; `isActive` is simply "differs from the default". `EventListViewModel.filter` is `private(set)` and changed only through `updateFilter { }`, which logs each change; `visibleEvents` is what list and map render, judged against `userLocation` for distance, and while the position is unknown the distance criterion is skipped rather than hiding every game (the panel shows a note instead of the distance choice). The type chips are `EventType.known`, the same list the create forms offer (until 2026-09-30 the panel listed only the types present in the loaded page, which hid a type whenever no such game was loaded); a game whose type this build does not know draws as "Other" but matches no type selection, a level it does not know counts as none (`SkillLevel.ifKnown`), and a stored filter naming a type or level this build does not know (one kept by a newer build) restores without it; `isEverythingFilteredOut` swaps in a "Show all events" empty state whose action is `showEverything()` (`EventFilter.everything`, no criterion at all), because the default radius alone can hide every game and a reset would keep it. A list without a filter button (Home) starts from `.everything` for the same reason (`AppDependencies.makeEventListViewModel`). `EventFilterButton` drops `EventFilterPanel` down as a popover, kept a popover on iPhone too via `presentationCompactAdaptation(.popover)`, so it reads as a dropdown: type chips in a `FlowLayout`, a segmented distance choice, a decimal `TextField` for the price cap with the user's currency symbol (`Price.symbol(for: viewModel.priceCurrencyCode)`, which follows the Profile choice) beside a "Free only" chip that sets the cap to zero, a level picker, a dates toggle with two compact `DatePicker`s, and the open-spots toggle; Reset and Done sit in the header. Only Explore is `filterable`. Amounts are compared without conversion in the user's currency (`EventFilter.matches(_:from:currencyCode:)`; a game priced in another currency is left out while a cap is set, see [Currency](#currency)), and filtering is on device over the loaded page until the backend takes the criteria as query parameters. `CapacityBar` (`EntriesBar(event:)` since 2026-11-02; `CapacityBar` removed) fills with the occupied share (red, amber when nearly full, muted grey when full) over a faint track, and the label under it counts the same way ("6 of 10 joined"); a game that allows extra players (`SportEvent.playerLimit == .minimum`) fills red up to the number it needs and stays red and open past it ("6 joined · 4 needed"), and a game without a limit (`capacity == nil`, `.unlimited`) draws no track at all, just "N joined"; `isFull` and `isNearlyFull` are always false for both, so "Open spots only" keeps them and Join stays on. The fixtures carry fixed participant counts so the feed shows an open, a nearly full, a full game, one short of and one past the players it needs (Hills ride, Bouldering intro) and one without a limit (Easy 8k loop).
- **Optional event details.** `SportEvent.description`, `lookingFor` (the host's own words for who is still needed), `skillLevel` (`SkillLevel`: beginner, intermediate, advanced, the offered `known` list; `nil` means any level, and such games match every level choice in the filter; a level a newer backend sends decodes as `unknown(name)`, goes back out as it came, and reads as none on the detail and in the filter) and `price` (`Price`: amount plus ISO currency code; `nil` means free, and so does a zero amount) are all optional with `nil` defaults in the explicit initialiser, so existing call sites keep compiling and payloads written before a field existed keep decoding (tested). `SportEvent.priceText` is the one price formatter ("Free" or the localised amount); the detail screen adds price and level rows to the facts card only when set, shows the description under the title and "Looking for" in its own card, and paid games get a small glass price chip on `EventCard` and the price in the `EventPreviewCard` caption; free games stay uncluttered. Whole amounts drop their minor units ("€5"), other amounts keep the currency's usual form ("€7.50"), formatted in the user's locale (`Price.text(in:)` takes a locale for tests). Stacked fact rows use `.labelStyle(.iconColumn)` so glyphs of different widths share one text edge. Fixtures cover every detail present and absent.
- **Join and leave:** `EventDetailViewModel` owns the event on screen, runs one change at a time (`isBusy`), replaces the event with the server's answer and hands it to the list; failures go to `ErrorCenter`. A `TRY_AGAIN` is repeated once after `AppConfig.API.tryAgainDelay`; a refusal that means the event moved on (`eventFull`, `alreadyJoined`, `notAParticipant`, `hostCannotLeave`, a second `tryAgain`; logged at warning, since a full game is a product state and not a fault) refetches it through `EventRepository.event(id:)` so the detail and the lists show the server's state before the popup explains why. So does a failure that leaves the outcome unknown, a 500 (`participationFailed`) or a transport error (`network`): Laurel commits the join before it reads the event back, so the write may have landed although the answer was lost; when the refetched event already shows what the user asked for (in after a Join, out after a Leave) the popup is skipped and an info line says the write landed, otherwise it shows; the refetch tolerates its own failure (since 2026-11-01 through the shared `WriteGate` and `LostAnswer`, see the dated entry). A join or leave that fills the last spot logs "Capacity reached for event <id>". `Participation` decides the control from the event and the caller: hidden for guests, `hosting` when `hostUserId` is the caller, `leave` when `isJoined`, `full` when no spots remain, otherwise `join`. The detail reads the caller through the same `IdentityProvider` the API client uses.
- **Creating a game.** `CreateEventViewModel` owns an `EventDraft` (`Features/Events/Models`): the form's fields plus `issues(now:)`, which names everything still wrong, in form order, against `AppConfig.Events.Creation` (text lengths in UTF-16 units, as the backend counts them), so the Create button is enabled exactly when the backend would accept the body and each section's footer can show its first issue. The Players section is a segmented choice (`create-player-limit`, `PlayerLimit`: "Any number", "Up to", "At least") over a stepper that hides for "Any number" and reads "N players needed" for "At least"; the draft keeps the stepper's value either way and sends `capacity` only when a limit is set, with `allowsExtraParticipants` for "At least", so the backend takes joins past that number or any number at all. A new draft proposes the next full hour at least a day ahead (`defaultStartOffset`, `Calendar.nextFullHour(after:)`: a date on the hour is kept); `prepare()` takes the spot from the `LocationService` when none is set yet, and `LocationPickerView` moves it; without a spot the picker opens on the user's position (MapKit's default view when that is unknown) and ignores the map's first settle, so leaving it without a drag keeps the spot unset; opened on a spot already set (an edit, a group's or a tournament's place, a match's venue) it keeps that spot until the pin has moved at least `AppConfig.Location.pickerMinimumMoveMeters` (1 m; `PickerSettlePolicy`, one rule for every form through `PlacePickerRow`), because the map's own arrival settles nudge the pin by centimetres and used to turn Save on; `PlaceFields` (the name field plus that row) is the place section of the event, group, tournament and match-schedule forms, and `PlaceDraft` the shared place validation behind `EventDraft.place` and `TournamentDraft.place`. `CreateEventPayload` is the wire body, built only from a draft with a coordinate, with blank details and a free price left out; `EventDraft.eventPrice` (in the draft's `currencyCode`, the user's when the form opened) and `EventDraft.makeEvent(hostUserId:hostName:coordinate:)` are the one place a draft becomes a `Price` or a stored `SportEvent` (the payload, the mock and the test fake use them), and `Price.parseAmount(_:locale:)` reads what is typed into a price field, here and in the filter panel, strictly (the whole trimmed text must be one number in the locale's form, grouping never, so "5,50" on a US device is not 550), with `Price.inputText(_:locale:)` as its seeding counterpart; the form's field is bound to the draft's own `priceText` (`price` is derived in the draft's locale), so unreadable text holds Create with "Enter the price as a number" instead of making the game free, while the panel keeps its own text and applies a readable cap, clears it on empty text and leaves unreadable text alone. The draft's `clientId` is chosen once and sent with every attempt, so a retry after a lost answer cannot make a second game (the backend answers the one it has). `submit()` runs one create at a time and stays quiet on cancellation; after a failure that leaves the outcome unknown (`.network`, `.eventCreationFailed`: the backend commits before it answers) it fetches `EventRepository.event(id: draft.clientId)` first and treats the create as landed when that event exists with the caller as host (logged `Create landed for event <id> despite <error>`, no popup; the counterpart of the join/leave refetch in `EventDetailViewModel`), while every other failure, and a lookup that finds another host's game or fails (a warning), reaches the `ErrorCenter`; a lookup that finds nothing is the check's answer, a debug line, and the popup shows the create's failure (`CreateFlow` in `Core/Networking` is this path for the event, group and tournament forms) (the sheet mounts its own popup, like the sign-in sheet); on success the sheet dismisses and `EventListViewModel.add(_:)` inserts the game into the list behind it, first on Explore (whose order is the backend's relevance for the caller, so there is no slot to compute) and by start time on Home (a joined-only list only takes a game the caller is in, and the host always is; never twice for one id), bumps the shared `ChangeTracker` (`AppDependencies.eventChanges`) so Home reloads on its next appearance, and logs the invalidation under `.cache`. The floating "+" (`CreateMenuButton`: a `Menu` with New game and New group under `menuStyle(.button)` so `lilyFloatingActionButton()` styles it; a guest gets the sign-in sheet from either item) is a `ZStack` sibling of the Explore content inside the safe area, above the floating tab bar, and the map's selected card sits at the bottom leading edge with `DesignTokens.Layout.floatingButtonFootprint` kept free on its right, beside the "+" (2026-11-05; before that it was lifted above the button), so the two never overlap; a guest gets the sign-in sheet from it. `MockEventRepository.create` mirrors the backend in memory: the draft's client id is the event id, the `IdentityProvider`'s user the host (named "You"), and a repeated client id answers the existing game. (superseded 2026-11-11: `CreateMenuButton` became `CreateButton`, whose New event, New group and New tournament items open the creation wizard seeded with the kind — no kind page, and Release keeps the one-tap event wizard — and the form's sections became the wizard's event pages; see the slice-3 and third-round entries.)
- **Editing a game.** `EditEventViewModel` (`makeEditEventViewModel(for:onChange:)`) starts from `EventDraft(editing:)`, the event as a draft (`clientId` is the event's id), and judges it by `EventDraft.Rules.editing(participantCount:)`: a start at least `AppConfig.Events.Editing.startMargin` (60 s, the request's round trip and clock skew; the backend requires only the future, and no 15-minute lead time applies) ahead and a capacity floor at the people already in (`.capacityBelowParticipants`; the form's stepper starts there, so the issue is a safety net) unless the draft allows extra players or sets no limit, when `Rules.capacityRange(for:)` is the backend's whole range and the needed number may sit below the count (nothing is judged without a limit), as the backend's condition allows; the range's floor is clamped at the backend's maximum, so a game with more than 200 players still opens for editing with the stepper at 200, while the unclamped count still judges `.capacityBelowParticipants`. `hasChanges` is `draft != EventDraft(editing: original)` (since 2026-11-02 `draft != originalDraft`, built once in `init`), `canSubmit` needs it, and `submit()` sends `EventRepository.update(id:_:)` through `LostRace.attemptTwice` (Laurel pins the start its pre-read saw, so a second edit landing meanwhile is a `TRY_AGAIN` and the same request then goes through) (`PUT /api/events/{id}` with `UpdateEventPayload`), hands the answer to `EventDetailViewModel.accept`, which replaces the event and calls the same `onChange` a join does, so `EventListViewModel.replace` updates the list behind (and re-sorts a list in start order when the start moved). Both sheets are `EventDraftSheet<Model: EventDraftEditing>`, a thin wrapper over the shared `DraftSheet<Model: DraftSubmitting, Form>` (`Core/UI/Components`: `NavigationStack` + `ContentScreen`, Cancel, `DraftSubmitButton`, `lilyFormSheet()`, its own popup, `prepare()` on appear, dismiss on `isDone`; the group and tournament sheets are the same wrapper), around the generic `EventDraftForm` (the protocol names what the form reads: the draft, its issues, the earliest start, the capacity range, the group row; `DraftSubmitting.issue(for:)` over `Collection.first(of:)` is the one first-present-issue rule, `CaptionedControl` the caption-over-a-control view of every form and the filter panel, `SkillLevelPicker` the one level picker); `CreateEventSheet` and `EditEventSheet` are thin wrappers, and the edit reuses the create identifiers, so a UI test drives both with `create-title` and `create-submit`. `SportEvent.updating(with:)` is how the mock and the test fake turn a draft back into the stored event. Edit shows for `EventDetailViewModel.canEdit`, the `.hosting` participation, identifier `event-edit`. (superseded 2026-11-11 for the create half: `CreateEventSheet` is deleted and creating walks the wizard; `EventDraftSheet` stays as the edit sheet's shell.)
- **Games in groups.** `EventScope.group(id:)` is the third list scope: `RemoteEventRepository` reads it from `GET /api/groups/{id}/events` (no `scope` query, never a position; the backend answers the group's upcoming games in start order), `MockEventRepository` filters its fixtures by `group?.id`, and `makeEventListViewModel(scope: .group(id))` starts from `EventFilter.everything` like Home, so a group's game 30 km away is never hidden. `EventListViewModel.add` inserts a created game by start time into the group's list only when `event.group?.id` matches. `SportEvent.group: EventGroupRef?` is decoded from the backend's `group` (absent for an ungrouped game) and survives `updatingParticipation`; `EventDraft.group` is the ref too, so `makeEvent` and the mocks can show the badge without a lookup, while `CreateEventPayload.groupId` sends only the id (omitted when `nil`). `CreateEventViewModel` takes `MyGroupsStore` and an optional `lockedGroup`: `prepare()` reads `eligibleForEvents` (no request; the store is loaded on sign-in), `showsGroupRow` hides the row only for a user in no group at all (a member whose groups let only admins host sees a read-only "No group" with the reason in the footer, `explainsNoEligibleGroups`), and a locked group is stamped on the draft and shown read-only. `GroupDetailView` owns an `EventListViewModel(scope: .group)` for its Events segment (`GroupEventsSegment`), reloads it with `.task(id: eventChanges.version)` and pull-to-refresh, and hands `events.add` to the create sheet as `onCreated`. On cards the badge is `GroupBadge`; `EventCard`'s first row is a `ViewThatFits`: chips and the relative time on one line while they fit whole (the badge capped at `DesignTokens.Layout.groupBadgeMaxWidth`), otherwise the chips wrap in a `FlowLayout` (badge uncapped; `FlowLayout` now proposes the line's width to a subview wider than the line, so a long name truncates inside the card) with the time under them. `EventPreviewCard` gives the group a caption line of its own and becomes a column at accessibility type sizes.
- **Usage statistics and privacy.** `InteractionRecorder` (`record(_:)`, `flush()`) is the seam the event screens report to; `RemoteInteractionRecorder` is the only type that posts, `NoOpInteractionRecorder` is wired wherever the repositories are mocked, so no preview, UI test or `-mock-events` run ever sends a statistic. Recording is fire-and-forget on the main actor: a guest's interaction is dropped at `record`, another user's at `flush`; sending happens at the batch size, on one timer (`Task` over an injected `sleep`, cancelled by any flush; the timer lets go of its slot before it flushes, so its own flush never cancels the post) after the first entry, when the root view sees the scene go to the background, or before a sign-out while the Bearer still goes out (`sessionWillEnd()`, capped by `Deadline.within` at `signOutFlushTimeout`; what is still buffered once the session ended is dropped). What is sent is what the backend cannot see for itself (the detail opened, the filter changed, the presentation switched) and is reduced to ids, types and flags before it leaves the view model (`Interaction`, `FilterSummary`): no coordinate, no amount, no date range, no text. The hooks are `EventDetailViewModel.recordViewed()` (once per instance, from the detail's `.task`), `EventListViewModel.filterPanelOpened()` / `filterPanelClosed()` (from `EventFilterButton`, one interaction per panel session and only when the filter changed) and `presentationChanged(to:)` (from `EventListView`); those and the other filter helpers live in `EventListViewModel+Filter.swift`, a split forced by SwiftLint's `type_body_length`, while every stored property stays in the main file. A failed post is a warning under the `.statistics` log category and is not retried.
- **Event types:** `EventType` (football, basketball, tennis, padel, running, volleyball, cycling, climbing, yoga,
  swimming, table tennis, badminton, martial arts, fitness, skiing, hiking, travel, esports, board games, other; the
  ten from swimming to board games since 2026-10-04) drives the amber `EventTypeChip` badge (a maroon-tinted chip with
  a filled sport mark since 2026-11-06, see design-and-ui.md, 2026-11-06), the map pins and the filter chips; "Other"
  is for activities the list does not name yet. Multi-word types travel in the backend's snake_case (`table_tennis`,
  `martial_arts`, `board_games`), each case's `wireName` says so (`EventType` is a `WireNamedKind` since 2026-10-11,
  without raw values): a type a newer backend sends decodes as `unknown(name)`, draws as "Other", is offered in no
  chip or picker, matches no filter selection and goes back out as it came, so the app need not ship before Laurel
  adds a type. Adding one is a case here with its `wireName`, its place in `EventType.known` (Other stays last), its
  SF Symbol and localized name, the name's six translations in the catalog, and the constant in Laurel's `EventType`.

## Dated notes

- **Fixtures are geographic:** mock events are scattered around `AppConfig.Location.mockCenter` (Berlin). Set the simulator location there to see realistic distances.
- **Join/leave rules live in `Participation`,** decided from the event and the caller's id: guests see nothing; the host (`hostUserId == caller`) sees "You host this game"; a participant (`isJoined`) sees Leave; a full event Join-disabled ("Event is full"); otherwise Join. The server's answer replaces the event on the detail and reaches the list through `EventListViewModel.replace(_:)`, which also bumps `AppDependencies.eventChanges` (a `ChangeTracker`) so sibling lists reload on their next appearance. A failure after which the event is worth another look (`AppError.needsRefresh`, private to `EventDetailViewModel`: the 409s in `isParticipationConflict`, which are logged at warning as expected product states, plus `.participationFailed` and `.network`, because Laurel commits a join before it reads the event back, so a 500 or a lost connection may hide a write that landed) refetches it through `EventRepository.event(id:)` and pushes the fresh event through the same `onChange` before the popup, and skips the popup when the fresh event already shows the asked-for change (the write landed; refusals are never skipped); `TRY_AGAIN` is repeated once after `AppConfig.API.tryAgainDelay` first (tests inject `.zero`). A join or leave that fills the event logs `Capacity reached for event <id>`. Join/leave failures without a code of their own (including `VALIDATION_FAILED`) become `.participationFailed`, reads `.eventsUnavailable`, creates `.eventCreationFailed`, and `EventListViewModel.load()` reports the mapped error. Lists also count as stale when `IdentityProvider.currentUserID` differs from the one they loaded for, because `isJoined` is per caller; `loadIfStale()` logs the reason under `.cache` and, after a failed load, waits `AppConfig.Lists.retryAfterFailure` (10 s; `AppConfig.Events.retryAfterFailure` until 2026-10-14) before it asks again unless an event changed elsewhere or the caller changed meanwhile, while pull-to-refresh (`load()`) never waits. After sign-in, `SessionController` fires a one-shot `ProfileRepository.syncDisplayName` (logged, never shown) so the backend can stamp host names onto events (removed 2026-10-31: the sign-in writes no name; the host's name is the profile the user chooses on Profile, "Player" until then, see auth-and-backend.md's dated note).
- **Creating a game (2026-09-12).** The floating "+" on Explore (`CreateMenuButton` since 2026-09-28: a `Menu` with New game and New group, `.menuStyle(.button)` so `lilyFloatingActionButton()` in `ButtonModifiers.swift` styles it, identifier `events-create`; the UI tests open it with `tapCreateMenuItem(_:)`, and `tapCreateButton()` picks New game; with the groups flag off it is a plain one-tap button; a founded group opens its detail on Home through `navigation.open(group:)`) is a `ZStack(alignment: .bottomTrailing)` sibling of the list/map content, padded by `DesignTokens.Spacing.lg` and kept inside the safe area, never `.ignoresSafeArea` on the container (the tab bar floats; see the layering note); `EventsMapView` takes `bottomInset: DesignTokens.Layout.floatingButtonFootprint` so the selected card clears the button. A guest gets `SignInSheet`, a user `CreateEventSheet`, which mounts its own `.errorPopup` and dismisses when `createdEvent` is set. The draft is validated on device (`EventDraft.issues(now:)`) against `AppConfig.Events.Creation`, which mirrors Laurel's `CreateEventRequest` constraints so a passing draft never earns a 400 (text lengths are compared as `utf16.count`, `String.wireLength` in `Core/Validation`, because Bean Validation's `@Size` counts Java's `String.length()`, UTF-16 units: an emoji is two, and `String.count` let an emoji-laden title through to a 400); the 15-minute lead time is the app's own margin (Laurel requires only the future). `EventDraft.price(currencyCode:)` and `EventDraft.makeEvent(hostUserId:hostName:coordinate:)` are the one place a draft becomes a `Price` or a stored `SportEvent` (payload, `MockEventRepository.create` and `FakeEventRepository.create` all call them); `Price.parseAmount(_:locale:)` reads and `Price.inputText(_:locale:)` shows typed amounts (strict since 2026-10-14: the whole trimmed text, one number, no grouping) for the filter's cap and the draft's price, so no view holds parsing logic. `EventDraft.clientId` is a UUID chosen once per draft and sent as `clientEventId` on every attempt: Laurel uses it as the event id (lower-cased, so never compare `event.id` with `clientId` case-sensitively) and answers a replay with the same event; `MockEventRepository` does the same in memory with the `IdentityProvider`'s user as host and "You" as host name. `CreateEventViewModel.submit()` drops a second call while one is in flight, stays quiet on cancellation, and logs `Event created <id> (<n> spots)` at info or `Create failed: <error>` at error; after a `.network` or `.eventCreationFailed` (`AppError.leavesCreateOutcomeUnknown`, private to the view model (inlined 2026-11-02 as the `leavesOutcomeUnknown` closure, like the group and tournament forms): the create counterpart of the join/leave `needsRefresh` set, without the 409s, because Laurel commits before it answers) it fetches `EventRepository.event(id: draft.clientId)` and, when that event exists with `hostUserId == identity.currentUserID` (the view model takes the `IdentityProvider` like `EventDetailViewModel`), treats the create as landed (`createdEvent`, `onCreated`, `Create landed for event <id> despite <error>` at info, no popup); a lookup that finds nothing (a debug line since 2026-10-14), another host's game or fails (`Could not check whether the create landed` at warning) keeps the popup. `prepare()` fills a missing coordinate from the `LocationService` and logs under `.location`; when it could not, `LocationPickerView` opens at `.userLocation(fallback: .automatic)` rather than the Berlin `mockCenter` (kept only for its `#Preview`) and skips writing the coordinate on the map's first `.onEnd` settle (`hasSettledOnce`), so Back without a drag leaves `.coordinateMissing` in place instead of storing a fixture coordinate as the spot (the no-spot half of `PickerSettlePolicy` since 2026-10-11). The created event reaches the list behind the sheet through `EventListViewModel.add(_:)`: insert in `startsAt` order, `.joined` lists only when `participates`, `.upcoming` only when `isListed` (never a private group's game), never twice for one id, then the same `eventChanges` bump as `replace(_:)`, logged under `.cache`. Tests: `EventDraftTests`, `CreateEventPayloadTests`, `CreateEventViewModelTests`, `EventListAddTests`, `MockEventRepositoryCreateTests`, the create cases in `RemoteEventRepositoryTests`; `EventDraft.fixture(...)` in `TestFixtures.swift` is the valid draft. UI: `testGuestPlusOpensSignIn`, `testGuestPlusGroupItemOpensSignIn` and `testCreatingAGameShowsItOnHome`, which types into `create-title` and `create-location-name` (the spot comes from `-mock-location`, so there is no map step) and needs the simulator's software keyboard, so `ci.sh` runs `defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool false` before the ui stage (a Simulator.app preference on the host, idempotent; never CoreSimulatorService). Rendering lessons from building the sheet (2026-09-12), all seen in the simulator: a `Form` restyles `Label`s for its icon column, which gave `ChoiceChip` titles zero width and wrapped them one character per line, so `ChoiceChip` sets `.labelStyle(.titleAndIcon)` itself; a `.borderless` button in an iOS 26 toolbar collapses to an icon-sized circle ("Ca…"), so the sheet's Cancel is a plain toolbar button under `.cancellationAction`; a prominent capsule with `.controlSize(.small)` plus `.sharedBackgroundVisibility(.hidden)` rendered its disabled state as black text on nothing, so `lilyProminentButton` takes `controlSize: nil` to inherit the toolbar's 44pt and keeps the toolbar glass; a `Map` draws under a `safeAreaInset` like a scroll view, so the picker's hint and Done are siblings under the map, and the picked coordinate comes from `MapReader`'s `proxy.convert` of the frame centre so it is exactly under the pin. Laurel answers `409 EVENT_ID_TAKEN` when another user owns the id and `409 EVENT_ID_REUSED` when the same id is retried with a different body; the app knows neither code, so both become `.eventCreationFailed`, and the refetch by client id that follows every unknown outcome then finds the game that did land (superseded 2026-11-01 for `EVENT_ID_REUSED`: see the create entry below; and 2026-11-02 for `EVENT_ID_TAKEN`: `BackendErrorCode.eventIdTaken`, the same `.eventCreationFailed` copy and refetch, logged at warning like `GROUP_ID_TAKEN`, see `auth-and-backend.md`).
- **Usage statistics and relevance order (2026-09-23).** `Core/Statistics/`: `Interaction` (`InteractionKind` with snake_case raw values `event_viewed`, `filter_applied`, `presentation_changed`; factories `viewed(_:at:)`, `filterApplied(_:at:)`, `presentationChanged(_:at:)`), `FilterSummary` (the shape of an `EventFilter`: sorted type names, radius, `hasMaxPrice`, `skillLevel`, `hasDateWindow`, `openSpotsOnly`; never amounts, dates or text), `InteractionBatch` and `InteractionReceipt` (`{accepted}`), the `InteractionRecorder` seam (`record(_:)`, `flush() async`), `RemoteInteractionRecorder` (per-user main-actor buffer; guests dropped at `record` with a debug line, another user's entries at `flush`; posts to `AppConfig.API.Paths.interactions` at `AppConfig.Statistics.batchSize`, or `flushDelay` after the first entry through one timer `Task` over an injected `sleep` (holding the recorder weakly, so a sleeping timer never keeps one alive), or on `flush()`; capped at `maxBuffered`, oldest dropped; a failed post is a warning under `.statistics`, never `ErrorCenter`, never retried) and `NoOpInteractionRecorder`, which `Repositories.mock` wires so `-mock-events`, previews and UI tests never post. Hooks: `EventDetailViewModel.recordViewed()` from `EventDetailView`'s `.task` (guarded once per instance), `EventListViewModel.filterPanelOpened()` / `filterPanelClosed()` from `EventFilterButton`'s `.onChange(of: isPresented)` (records only when the filter differs from the one the panel opened on; `showEverything()` records itself), `presentationChanged(to:)` from `EventListView`'s `.onChange(of: presentation)`, and `AppRootView` flushes when `scenePhase` becomes `.background`. `EventsPresentation` (with `wireValue`) lives in `Features/Events/Models`. `EventListViewModel+Filter.swift` holds the filter, presentation and statistics methods because SwiftLint's `type_body_length` (200) was at the edge; every stored property stays in the main file, and `recorder`, `logger`, `now` and `filterWhenPanelOpened` are internal (not `private`) so the extension in the sibling file can reach them (`logger` private since 2026-11-02; no extension reads it). Explore sends the position: `EventRepository.events(in:near:)`; `RemoteEventRepository` adds `lat`/`lon` for `.upcoming` only, rounded as `Coordinate.coarse` (`rounded(toDecimals: AppConfig.Events.positionPrecision)`, in `Core/Location/Models`) and printed with `String(format: "%.2f")` (fixed decimals, `.` separator; never `"\(double)"`); `MockEventRepository` ignores it and `LandingViewModel` passes `nil` (removed 2026-11-03: the landing makes no request; its miniatures draw `IntroFixtures`). `upcoming` is therefore no longer chronological: `add(_:)` puts a created game first on Explore (unless its group is private) and by start on My Events, and `EventListViewModel` treats content loaded for another position than the one known now as stale (`loadedPosition` (in `ContentFreshness` since 2026-10-14) is the position the last load carried as `Coordinate.coarse`, the same rounding `RemoteEventRepository` sends, so drift never counts; `loadUserLocation()` asks the location service on every appearance and `refreshUserLocation()` on every return to the foreground (`CachedLocationService` dedupes within its TTL and remembers a miss for `failedFixTTL`); a miss after a fix keeps the view model's last known `userLocation` rather than blanking it, and both call `loadIfStale()` when `positionReason` is set; the position is logged under `.location` at info only when it became known or changed, at debug otherwise; reasons `position became known` and `position changed` under `.cache`), while a position arriving or moving mid-load makes `load()` reload once itself (`performLoad(near:)` answers whether it succeeded, so a failure or a cancellation never triggers that reload). Test doubles: `SpyInteractionRecorder` and `HeldSleep` in `lilyTests/Support/StatisticsDoubles.swift`, `FakeEventRepository.requestedPositions`, and `makeEventListViewModel(recorder:)`. Tests: `RemoteInteractionRecorderTests`, `InteractionTests`, the position cases in `RemoteEventRepositoryTests`, `EventListStalenessTests` and `EventListAddTests`, the recording cases in `EventListFilteringTests` and `EventDetailViewModelTests`, `postsTheInteractionBatchAndDecodesTheReceipt` in `URLSessionAPIClientTests`, the rounding and `coarse` cases in `CoordinateTests`, the recorder selection in `AppDependenciesTests`.
- **Event types (2026-09-30).** `EventType` is the one list for the create forms and both filter panels: `EventTypeChips` defaults to `allCases`, and nothing narrows it (`EventType.known` since 2026-10-11; `allCases` is gone). Until then the Explore panel offered only the types present in the loaded page (`EventListViewModel.availableTypes`), which hid Tennis whenever no tennis game was loaded and was reported as a bug. Adding a type is one case in Lily's `EventType` (with its SF Symbol and a `localized(...)` display name), the name's six translations in `Localizable.xcstrings`, and one constant in Laurel's `EventType`, nothing else; `yoga` (`figure.yoga`) was added that day on both sides, and the "Sunrise yoga" fixtures use it. On 2026-10-04 the user asked for more kinds of activity ("joga, some travel, cybersport"; yoga already existed) and ten came in on both sides: swimming, table tennis, badminton, martial arts, fitness, skiing, hiking, travel, esports, board games. Laurel lower-cases its constant names, so a multi-word type needs an explicit raw value in Swift (`case tableTennis = "table_tennis"`, `martialArts`, `boardGames`) (raw values removed 2026-10-11: `wireName`); `EventTypeTests` pins those and checks every `symbolName` with `UIImage(systemName:)`, so a misspelt SF Symbol fails a unit test instead of drawing nothing.
- **Editing a game (2026-09-30).** The host sees Edit (`event-edit`, a plain toolbar button; `EventDetailViewModel.canEdit` = `.hosting`) on the detail, which now takes `dependencies` like `GroupDetailView` and mounts `EditEventSheet`; its answer (sent through `LostRace.attemptTwice`: Laurel pins the start its pre-read saw, so an edit landing meanwhile is a `TRY_AGAIN` and the repeat goes through; `tryAgainDelay` injected, `.zero` in tests) goes through `EventDetailViewModel.accept` -> the same `onChange` as a join, so `EventListViewModel.replace` updates the list behind (re-inserting by start on `.joined`/`.group`, in place on `.upcoming`). Create and edit share `EventDraftSheet<Model: EventDraftEditing>` and a generic `EventDraftForm` (the protocol carries `earliestStart`, `capacityRange` and the group row's inputs; `CreateEventSheet`/`EditEventSheet` are wrappers, the identifiers stay `create-*`; the form seeds `priceText` from the draft in its `init`, because a `@State` starting empty would show an edited game as free). `EventDraft(editing:)` + `SportEvent.updating(with:)` round-trip (tested), and `EventDraft.Rules` (`.creation`, `.editing(participantCount:)`) parameterise `issues(now:rules:)`: an edit has no 15-minute lead time, only `AppConfig.Events.Editing.startMargin` (60 s since 2026-10-14; `minimumLeadTime` = 0 stays for `TournamentDraft.Rules.editing`; Laurel requires only the future) and floors the capacity at the people already in (`.capacityBelowParticipants`, after `.capacityOutOfRange`; the stepper's range is `rules.capacityRange`). The group is not editable (Laurel keeps `pk`/`groupName`/`groupVisibility` fixed); the edit form shows it read-only. Wire: `PUT /api/events/{id}` with `UpdateEventPayload` (the create body minus `clientEventId`/`groupId`; reuses `CreateEventPayload.Location`), fallback `.eventUpdateFailed`, codes `NOT_HOST` -> `.notHost`, `CAPACITY_TOO_LOW` -> `.capacityTooLow`; copy in `ErrorMessageMapper+Events.swift` (`hostMessage(for:)`, where `.eventCreationFailed` moved too because `eventMessage` was at the complexity limit; `AppBranding.Events.Create.message(for:)` split into `textMessage`/`valueMessage` for the same reason). `MockEventRepository.update` refuses like Laurel (fixtures have no host, so only a game created in the run is editable in `-mock-events`). Tests: `EventDraftEditingTests`, `UpdateEventPayloadTests`, `EditEventViewModelTests`, `EventDetailEditTests`, `MockEventRepositoryUpdateTests`, the update cases in `RemoteEventRepositoryTests` and `EventListChangeTests`; UI: `LilyEventEditTests` (a host renames their created game through Edit and finds the title on the detail and Home; a participant sees no Edit; `replaceText(in:with:)` taps the trailing end of the field and deletes `value.count` characters, since the edit menu's Select All is not reliably there). Not done: no chat system row or inbox item for an edit (participants see the change on their next load), no `event_updated` statistic, no delete/cancel of an event in the app, although Laurel already serves the host's `DELETE /api/events/{id}` (audited; the apps meet a 404 afterwards), so a Delete item is a client-only follow-up.
- **Player limit: soft and optional capacity (2026-10-02).** `SportEvent.capacity` is `Int?` and `allowsExtraParticipants` a `Bool` (hand-written `CodingKeys` + `init(from:)`: `decodeIfPresent` for both, the flag `?? false`, like `SportGroup.kind`; the `init` parameter for the flag defaults to `false`); `PlayerLimit` (`Features/Events/Models`: `.unlimited` / `.maximum` / `.minimum`, built from the pair) is the one place the two wire fields become three states and what every rule switches on: `isFull` and `isNearlyFull` hold for `.maximum` only, `hasPlayersNeeded` (`count >= capacity`) is the `.minimum` state, `Participation` therefore never answers `.full` for the other two, `EventFilter.openSpotsOnly` keeps them, `CapacityBar` (removed 2026-11-02; `EntriesBar(event:)`) stays accent at full width past the number and draws **no track** without a limit, and the copy is `availabilityText` "3 more needed" / "6 joined" and `capacityText` "6 joined · 4 needed", or "5 joined" alone without a limit (`AppBranding+Capacity.swift`, a `nonisolated extension AppBranding.Events` because `AppBranding` hit the 200-line type-body limit; `Create.capacity(_:needed:)` gives the stepper "10 players needed", `Create.name(for:)`/`hint(for:)` the picker's segments and footer). `spotsDescription` ("no limit" / "10 spots" / "10 spots, extras allowed") and `countDescription` ("7/10" or "7") are the log shapes, so no log line interpolates the optional. `EventDraft` keeps `capacity: Int` (the stepper's value, kept while unlimited so switching back finds it; an unlimited game opens for editing at `proposedCapacity(for:)`, the default or the people in when more, so "Up to" starts at its floor) plus `playerLimit` (default `.maximum`); `capacityIfLimited` and `allowsExtraParticipants` are what both payloads, `makeEvent` and `updating(with:)` read (`capacity` omitted without a limit; the flag always sent), `Rules.capacityRange(for:)` floors the stepper at the people in for `.maximum` only, and `capacityIssue` judges nothing without a limit and skips `.capacityBelowParticipants` for `.minimum`, mirroring Laurel's edit condition; `MockEventRepository.update` does the same. The form's Players section is a segmented `Picker` (`create-player-limit`; a segmented picker's segments are plain `app.buttons["At least"]` in XCUITest) over the stepper, hidden for "Any number", with a footer hint for "Any number" and "At least". Lesson kept from the first cut, which used a `Toggle`: **a SwiftUI `Toggle` in a `Form` is one accessibility element spanning the row, so `tap()` lands on its label and flips nothing**; tap its trailing end (`coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5))`) if one ever returns. Fixtures: Hills ride (3 of the 15 it needs) and Bouldering intro (6 past its 4) allow extras, both unjoined in the mock (indices 6 and 7; the stride-4 pre-joins are 0, 4, 8) so the detail shows Join past the number; Easy 8k loop (index 4, pre-joined) has no limit; Laurel's seeder matches all three. `ContractSamples.event` carries `"allowsExtraParticipants":false` as Laurel's response always does, `minimalEvent` omits it, `unlimitedEvent` omits `capacity`. Tests: `aGameThatAllowsExtrasIsNeverFull`, `aGameWithoutALimitIsNeverFullAndCountsAlone`, `aMissingCapacityIsNoLimit`, `allowsExtraParticipantsRoundTripsWhenPresent`, `EventDetailCapacityTests` (its own file: the detail suite hit the type-body limit), `feedSizedFixturesShowEveryKindOfOpenGame`, `aGameWithoutALimitRoundTripsThroughAProposedCapacity`, `needingFewerThanAreInIsFineWhileExtrasAreAllowed`, `liftingTheLimitDropsTheCapacity`, `joinAdmitsPastTheNumberNeededWhenExtrasAreAllowed`, `joinAdmitsAnyoneToAGameWithoutALimit`, the limit cases in the payload, draft-editing and filter tests; UI: `LilyEventEditTests/testCreatingAGameThatNeedsAtLeastSoManyCountsTowardsTheNumber` and `testCreatingAGameForAnyNumberShowsTheCountAlone`. Screenshots (2026-10-02): the picker in all three states, the Explore cards and the Bouldering (Join past the number) and Easy 8k loop (count alone, no bar) details all rendered as intended with no fix needed.
- **Relevance, Lily slice (2026-10-07; plan `~/.claude/projects/<project>/groups-plan/relevance-plan.md`, the contract with Laurel and rose).** Groups carry an optional `location: EventLocation?` (`SportGroup`, decoded with `decodeIfPresent`; `ContractSamples.locatedGroup` carries it after `kind`), `GroupDraft` gained `locationName`/`coordinate`, `location` (the trimmed name at the spot, `nil` when either is missing) and the issues `locationNameMissing` (**public groups only**; a private group is reached by invite), `locationNameTooLong` (`AppConfig.Groups.locationNameMaxLength` = the events' 120) and `coordinateMissing` (a named place without its spot, any visibility), so an old public group without a place asks for one the first time it is edited (`EditGroupViewModelTests`); both group payloads send `location` as `CreateEventPayload.Location` (which took an `init(_ location: EventLocation)`) and omit it without a place, a PUT without one clearing the group's. `GroupDraftEditing.prepare()` runs from `GroupDraftSheet`'s `.task`: `CreateGroupViewModel.prepare()` proposes the device's position like the event form (the view model took the `LocationService`), `EditGroupViewModel`'s is a no-op. `PlacePickerRow` (`Features/Events/Views`) is the one "Set the spot on the map" row of the event, tournament and group forms and of `MatchScheduleView` (whose `Schedule.pickOnMap` alias is gone), and `PlaceLine` (`Core/UI/Components`) the one place-plus-distance line of the event, tournament and group cards and the group header (`font:` caption on the group ones). **Discover sends the position**: `GroupRepository.groups(in:cursor:near:)`; `RemoteGroupRepository` appends `Coordinate.queryItems` (coarse) for `.discover` **without a query** only (a name search is global, Mine is the caller's), after `limit` and before `cursor`; `GroupListViewModel` took the `LocationService`, holds `userLocation`, `searchedPosition` (the coarse position the pages on screen were searched for, **set by an answer only**) and `discoverPosition` (what a browse would send now), `isDiscoverStale` counts a mismatch between the two, `loadUserLocation()` re-searches when the pages were answered for another position (`hasSearched` and nothing in flight), a search in flight notices the position itself when it answers and asks once more (`search()` over `performSearch(near:generation:) -> Bool`, the events list's pattern: a failure or a cancellation never re-asks, so a backend that is down is not asked in a loop, and a search cancelled by a tab switch leaves the position truthful; the review of 2026-10-07 found the first cut writing it when a search *started*, so a tab left mid-search believed its old page was for the new position and never searched again), `loadMore` sends `searchedPosition` so the cursor is read against the same order, and `distanceText(for:)` feeds the tiles and cards; `ExploreTab`, `DiscoverGroupsView` and the carousel preview call `loadUserLocation()` in a `.task` of their own. `TournamentListViewModel` gained the events list's position staleness the same day (`loadedPosition` (in `ContentFreshness` since 2026-10-14), `positionReason`, `performLoad(near:) -> Bool`: a `.upcoming` list loaded without the position is loaded again once it arrives, once per coarse position, a load in flight reloads once itself, `.mine` and `.group` never mind it), because the carousel's first request of a cold appearance goes out before the fix and the backend now ranks by it; the group detail's header reads `events.userLocation` from the segment's `EventListViewModel` rather than asking again. `SportGroup.distance(from:)` and `placeCaption(distance:)` ("Görlitzer Park · 1,7 km") are the model's; `GroupTile` grew a third line for it (`groupTileHeight` 84; `tournamentTileHeight` is its own 64 now). Mocks: every `MockGroupFixtures` template has a real Berlin `Place` (`MockGroupFixtures+Template.swift`, split out for the type-body limit), **the same names and coordinates as Laurel's `LocalGroupSeeder`** (Görlitzer Park 52.4967/13.4374, Tempelhofer Feld 52.4731/13.4039, Padel Club Prenzlauer Berg, Mauerpark Courts, Beach Mitte, Boulderwelt Ostkreuz), so a local backend and the mock agree; nearest first around `mockCenter` is Spree Volley, Berlin Basketball, Kreuzberg Kickers, Tempelhof Runners, which puts Basketball in the carousel's first column (its UI test no longer swipes) and keeps Kickers in the peeking second one; the event and tournament fixtures scatter through `Coordinate.aroundMockCenter(lat:lon:)` (`Core/Location/Models/Coordinate+MockOffset.swift`, extracted from both); `MockGroupRepository` orders a browse by distance when given a position (a group without a place last), `MockTournamentRepository.tournaments(.upcoming, near:)` likewise. `Interaction.groupViewed` sends the group's `eventType` (its type feeds the caller's preferences on the backend). **Explore's filter persists**: `EventFilterStore` (`Features/Events/Interfaces`) with `UserDefaultsEventFilterStore` (`PersistedEventFilter` as JSON under `AppConfig.Storage.Keys.eventFilter`: types sorted, radius, price cap, level, open spots, **never the date window**; an unreadable value is a warning under `.cache` and the defaults; hit, miss, save and clear are logged there too, with `isActive` alone and never a criterion) and `NoOpEventFilterStore`; `EventListViewModel(filterStore:)` saves in `updateFilter`, the one write path, so every chip, panel change, clear and "show everything" is kept; `AppDependencies.eventFilterStore` is built by `makeEventFilterStore(arguments:defaults:logger:)` (`+Events.swift`; `-reset-session` clears it like the language choice) and `makeEventListViewModel` restores it for `.upcoming` only (`makeMock` keeps a no-op). Tests: `EventFilterStoreTests`, `AppDependenciesRelevanceTests`, the position cases in `GroupListDiscoverStalenessTests` (arrival after and during a search, a cancelled and a failed search, Mine never searching), `RemoteGroupRepositoryTests` and `MockGroupRepositoryTests`, `upcomingComesNearestFirstAroundAPosition`, `upcomingReloadsOnceWhenThePositionArrivesOrMoves`, the place cases in `GroupDraftTests`, `GroupPayloadTests`, `GroupModelsTests`, `SportGroupCaptionTests`, `CreateGroupViewModelTests` and `EditGroupViewModelTests`, `everyFilterChangeIsStoredForTheNextLaunch`, `groupViewedCarriesTheTypeWhenTheGroupHasOne`; `GroupHarness.location` is a `FakeLocationService`, `InMemoryEventFilterStore` in `TestDoubles.swift`. UI: `LilyDiscoverTests` (the carousel tile and the first Discover card name "Beach Mitte" with a distance, and the create-group test moved here from `LilyGroupsTests`, which now types a place and finds it on the detail; Create stays disabled on a public group without one). Screenshots (2026-10-07, `/tmp/relevance/L1-shots/`, re-captured by the review in `/tmp/relevance/L1-shots-review/` after the fixtures took Laurel's places: the first set still showed Basketball at "Volkspark Friedrichshain" and Runners second): the carousel at 84 pt (Volley 1,8 km and Basketball 2,4 km in the first column, Kickers and Runners peeking in the second), the Discover cards nearest first, the detail's place line, the form's "Where" section with the missing-place hint, the public footer and the private footer, and a created group's detail all rendered as intended with no fix needed.
- **Currency (2026-10-09).** Until then every typed price was EUR (`AppConfig.Events.marketCurrencyCode`, gone). `Core/Currency/`: `CurrencyPreference` (`.system` / `.fixed(code)`, stored as `system` or the code under `AppConfig.Storage.Keys.currencyPreference`; a stored code outside `AppConfig.Currency.offered` reads as `.system`, so a shrunk list never leaves the picker blank), `CurrencyPreferenceStore` + `UserDefaultsCurrencyPreferenceStore` (removed 2026-10-14: `UserDefaultsChoiceStore<CurrencyPreference>`), and `CurrencyStore` (`@Observable`; `currencyCode` = the fixed code, else `systemChoice()` = `AppLocale.locale.currency?.identifier` (the device's region, whatever the app language), else `AppConfig.Currency.defaultCode` EUR; `select(_:)`; logs under the new `LogCategory.currency`), built by `AppDependencies.makeCurrencyStore(arguments:defaults:logger:)` in `App/AppDependencies+Currency.swift` (`-reset-session` clears it) and held as `AppDependencies.currency`. **It drives input only**: `EventDraft.currencyCode` (a `let`; `init(startsAt:currencyCode:clientId:)` for a new game takes the user's, `init(editing:currencyCode:)` keeps `event.price?.currencyCode` and takes the user's for a free game), `EventDraft.price(currencyCode:)` became the computed `eventPrice` (a `Price` in the draft's code, `nil` for a free game), which both payloads, `makeEvent` and `SportEvent.updating(with:)` read, `CreateEventViewModel`/`EditEventViewModel` take `currencyCode: String` (the value at sheet creation; `hasChanges` compares against a draft built with the same code, kept as `originalDraft` since 2026-11-02), `EventListViewModel` takes `currencyCode: () -> String` (read on every `visibleEvents` pass, so a Profile change re-filters at once; `priceCurrencyCode` in `+Filter.swift` is the panel's symbol) and `EventFilter.matches(_:from:currencyCode:)` judges the cap in it: free passes, same currency at or under the cap passes, **another currency is hidden while a cap is set** (no conversion; `PersistedEventFilter` is unchanged, the cap is a bare number in whatever the user's currency is now). Display never changes: `Price.text` formats the event's own code. `Price.name(for:locale:)` (`localizedString(forCurrencyCode:)`) names the menu items as `AppBranding.Settings.currencyChoice(code:name:)` "PLN · Polish Zloty"; `systemCurrency(_:)` is "System (%@)"; `CurrencyRow` (`Features/Profile/Views`, identifier `profile-currency`) sits under the language row; it is a `Menu` holding the `Picker` (items with checkmarks) under a label of its own, the code alone or "System (EUR)" with `lineLimit(1)` + `minimumScaleFactor(Layout. (superseded 2026-10-26: the card opens a popover of choices, `profile-and-feedback.md`)menuLabelMinimumScale)`, with `.menuStyle(.button).buttonStyle(.plain)` so the text stays white and only the hand-drawn `Symbols.menuChevron` is accent, like the language row's. Two rendering lessons from the 2026-10-09 screenshots: a `Picker(.menu)` button repeats the chosen item's whole text, so "PLN · Polish Zloty" wrapped the row to two lines (and "Systemowa (EUR)" in Polish); and the default `Menu` button style tints the whole label accent red. XCUITest: a `Picker(.menu)` button's label is "<title>, <selection>" ("Currency, System (EUR)"), a `Menu`'s is its label text; both are `app.buttons[identifier]`, the items `app.buttons` by label. A `Form` row below the fold is not in the accessibility tree until scrolled to (`scrollUntilHittable` on `app.descendants(matching: .any)[id]`), which the first UI run failed on. The price symbols beside the form's and the panel's fields lost their `accessibilityHidden` and carry `create-price-currency` / `filter-price-currency`, so a UI test can read them (the en_US simulator shows "PLN" for złoty, a Polish device "zł"). Tests: `lilyTests/Currency/*`, `AppDependenciesCurrencyTests`, the currency cases in `EventFilterTests`, `EventListFilteringTests`, `EventDraftTests`, `EventDraftEditingTests`, `CreateEventPayloadTests`, `CreateEventViewModelTests`, `EditEventViewModelTests`, `EventDetailsTests`; `EventDraft.testCurrencyCode` and the test-only `EventDraft(startsAt:clientId:)` / `EventDraft(editing:)` inits in `lilyTests/Support/EventDraftTestInits.swift` fix EUR for every test that is not about money, and `makeEventListViewModel(currencyCode:)` / `CreateEventHarness(currencyCode:)` / `EventDraft.fixture(currencyCode:)` take another. UI: `LilyProfileTests/testPickingACurrencyOnProfileChangesThePriceFieldsSymbol`.
- **Games are events everywhere (2026-10-18, on the user's request; the title field's example is gone too).** The 2026-09-30 rename had left 36 strings saying game: the create and edit sheets ("New event", "Create event", "Edit event", the section "Event", "Give the event a title"), Home ("Your events", its empty and failed states), the group's Events segment, the invite sheet, the inbox ("Event reminder", "Open event"), the guest prompts, the join and host refusals in `ErrorMessageMapper`, the chat's fallback title ("an event"), and the location permission string in `InfoPlist.xcstrings`. The create form's title placeholder reads "Event name" instead of the example "Sunset 5-a-side" (`AppBranding.Events.Create.titlePlaceholder`), which stays the name of the mock fixture. "Board games" is a sport type and stays. Tournament copy keeps match, matches are matches. Code identifiers (`gamesSection`, `createGame`, `openGame`) were left alone. Tests pin the new literals (`LilyEventEditTests`, `LilyGroupsTests`, `LilySmokeTests`, `LilyUITestCase.tapCreateMenuItem("New event")`, `ErrorHandlingTests`, `GroupsConfigTests`, `InboxItemCodingTests`, the system-row tests, `LocalizedCatalogTests`).
- **Explore's first request waits briefly for the position (2026-10-31).** `EventListViewModel.loadIfStaleNearTheUser()` gives the fix a head start of `AppConfig.Location.firstFixWait` before the first load, and `awaitsAnswerForPosition` keeps the filtered-out state off the screen until the answer for the position is in. The why, the evidence and the sibling changes in the tournament and Discover lists are in `shell-and-navigation.md` (2026-10-31).

- **Creating a game repeats a lost race and updates a reused id (2026-11-01, deep-review findings L029 and L030).** `CreateFlow` sends the create through `LostRace` (one `TRY_AGAIN` repeat after `AppConfig.API.tryAgainDelay` under the same `clientId`, a replay on Laurel; before, a create answered `409 TRY_AGAIN` reached the popup unrepeated, against the rule in `AGENTS.md`). A `409 EVENT_ID_REUSED` means the first tap landed with the earlier details while its answer was lost (the 15 s timeout fired after the commit, the lookup failed too, the user edited and tapped again): the draft goes out as `PUT /api/events/{clientId}` (`EventRepository.update(id:_:)`) and the answer closes the sheet, so the latest details win and no second game is made (before, the code fell to `.eventCreationFailed` and the lookup accepted the stale body silently). `MockEventRepository` refuses a repeat with other details like Laurel (`REQUEST_ATTRIBUTES` are the draft's fields, so draft equality is the comparison) and an update makes the new draft the one a replay must match. The PUT carries no `groupId` (`UpdateEventPayload`, like Laurel's `UpdateEventRequest`), so the group cannot change through it: a game whose first tap landed in one group stays there when the repeat named another; `CreateEventViewModel.accept` logs `Event <id> stays in group <a>; the draft named <b>` at warning and the list shows the backend's group. Tests: `CreateFlowTests`, `CreateEventOutcomeTests` (the outcome cases split out of `CreateEventViewModelTests` for the file limit: `aTryAgainOnTheCreateIsRepeatedOnce`, `aReusedIdUpdatesTheGameWithTheLatestDetails`, `aReusedIdKeepsTheGameInItsFirstGroupAndWarns`, `anUpdateRefusedAfterAReusedIdReachesThePopup`), `MockEventRepositoryCreateTests.aRepeatedCreateWithOtherDetailsIsIdReused`.
- **The detail's join and leave run through the shared lost-answer rule (2026-11-01, a reviewer's note on the L-outcomes integration).** `EventDetailViewModel.update` is `WriteGate.run(_:settling:_:)` (`what` = "<action> for event <id>") with a `LostAnswer<SportEvent>` whose unknown outcomes are `.participationFailed` and `.network` and whose second look is every `isParticipationConflict` refusal; the hand-rolled `refreshAfterFailure`, `landed(despite:)`, `logFailure` and `needsRefresh` are gone. Same behaviour, with two changes: the log lines are the shared ones ("Join for event e1 failed: eventFull" at warning for a refusal, "Join for event e1 outcome unknown (network); reading back", "Could not read back after Join for event e1: network", "Join for event e1 landed despite network; nothing to report"; the "Refreshed event" line is gone), and a join the read-back shows landed offers the reminders as a direct answer does, as the tournament detail already did. The roster reloads after every fresh event, as before. Tests: `EventDetailViewModelTests` (fragments updated), `EventDetailPushOptInTests.aJoinWhoseOutcomeIsUnknownButLandedOffersRemindersOnce`.
- **Follow-up from the pre-commit review (2026-11-01, recorded, not fixed).** `EventDetailViewModel.update`'s read-back `apply` writes the event with no `isStillCaller` guard after the refetch (pre-existing; `BusyButton` runs actions in an unstructured task, so a sign-out mid-read-back can land the previous caller's event on screen). `CreateEventViewModel`'s `leavesCreateOutcomeUnknown` comment now names `eventReadBack`, the detail's current read-back, in place of the removed `needsRefresh`.
- **The map card's distance and Explore's text buttons (2026-11-01, deep-review findings L572, L546).** `EventPreviewCard`'s `detail` reads `.secondary` like every other distance (`PlaceLine`): 2.09:1 before on the selected card's glass over the dark map (backdrop about `#22333C`), 5.94:1 after (`#A5AEB3` on `#1F313E`) (`EventPreviewCard` removed 2026-12-04; the pull-up panel that took its place draws the distance in `.secondary` too, as `MapPanelFact`'s detail). Explore's "See all" (3.08:1 groups, 2.99:1 tournaments before; 17.45:1 and 16.93:1 after) and the filter panel's Reset go through `lilyTextButton`, the event detail's Edit through `lilyToolbarTextButton`. The rule and the sampler are in `design-and-ui.md` the same day. Follow-up, not in this group (seen on the create sheet's capture during the review): the form's menu-style Group picker draws its value ("No group") in the accent at caption size on the surface through `EventDraftForm`'s `.tint(Color.lilyAccent)`, the same class as L546; a picker value in a form sheet should read ink (`.tint(Color.lilyInk)` on the picker, or the redundant per-sheet accent tint dropped once the AccentColor colorset is confirmed to cover the controls that need it).
- **The reminder offer runs outside the guard (2026-11-01, deep-review finding L069).** `EventDetailViewModel.update` cleared `isBusy` by hand before `pushOptIn.offerReminders()` and then again through its `defer` when the offer returned, so a Leave tapped during the permission prompt or the token wait had its own `isBusy` cleared under it and a second tap could send a second leave. `update` now answers `Bool` (`@discardableResult`, true when the change landed directly or by the read-back) and its `defer` is the flag's only owner; `join()` offers reminders after a landed update returned, as `TournamentDetailViewModel+Entries` does, and `leave()` discards the Bool. The offer still runs with the control free (`aSuccessfulJoinOffersRemindersOnceAfterTheControlIsReleased` holds), and a Leave started during the offer owns `isBusy` to its own end, so a second tap during it is dropped and no second leave reaches the backend. `SpyPushOptIn` gained a `RequestHold` (`HoldsRequests`) so a test can stand inside the offer. Test `EventDetailPushOptInTests.aLeaveStartedDuringTheReminderOfferKeepsItsGuardUntilItLands`.
- **Follow-up from the a11y reviewer (2026-11-02, outside wave 2, recorded, not fixed).** `EventDraftForm`'s group picker value in the accent at caption size, as recorded in the follow-up of the 2026-11-01 entry above (L572, L546); the small-accent-text rule has not reached form pickers yet. (Done 2026-11-02 in wave 3: `lilyMenuPicker()` at the four menu pickers, the create form's Group and Level rows among them, measured in `design-and-ui.md`.)
- **Wave 4 of the 2026-10-31 deep review, simplify (2026-11-02; findings L199 to L210, L233, L234, L236).** Dead code, duplication and narrating comments cut with nothing changed on the wire, on screen or in the logs; the existing suites pin each. `EventDraft.isValid(now:rules:)` and `TournamentDraft.isValid` removed: `issues(now:rules:)` is the one rule and the view models' `canSubmit` already read it (`EventDraftTests`, `EventDraftPriceTests`, `TournamentDraftTests` keep their `issues` assertions). `EventDraft.isAcceptable(price:)` no longer tests `>= 0`: its only caller passes `price`, the getter over `Price.parseAmount`, which refuses a minus as unreadable text (`aPriceTheParserCannotReadHoldsTheSubmit` with "-1"). `EventFilter`'s doc states only the current on-device rule (the backend-query roadmap stays in line 17 above) and the `distance` key lost its "for now" comment. `EventListScreenState.resolve` is built over `ListState` (the no-content cases mapped one to one, the filter and position layer over `.content`; the truth table is identical for all 32 inputs, `EventListScreenStateTests` and `ListStateTests` pin it) and `EventListViewModel.screenState` (in `+Freshness.swift`) is the one Explore composition, read by `EventListView+Content.listContent` and by `EventListSnapshotTests` / `EventListPositionFirstTests`, whose two private copies of the composition went (dropping the `awaitsAnswerForPosition` argument now fails `EventListPositionFirstTests` instead of passing silently). `EditEventViewModel` keeps `originalDraft` built once in `init` and `hasChanges` is `draft != originalDraft` (a Region change while the sheet is up no longer reads an untouched draft as changed, since the comparison draft used to take the live `AppLocale.locale`; unreachable in a test without widening the init, recorded here only). `EventListViewModel.logger` is private (no extension reads it). `AppError.leavesCreateOutcomeUnknown` inlined as `CreateFlow`'s `leavesOutcomeUnknown` closure, like the group and tournament forms. `calendar:` dropped from `CreateEventViewModel.init` and `CreateTournamentViewModel.init` (every caller passed `.current`; `defaultStart` reads `Calendar.current`, the zone rule stays pinned by `CalendarNextFullHourTests`, the offsets by `aNewDraftStartsOnTheNextFullHourAtLeastADayAhead` and `aNewDraftStartsOnTheHourAWeekAheadWithoutADeadline`). `PriceAmountField` (`Features/Events/Views`) is the one decimal-pad price field of the filter panel's cap and the form's price: a trailing field at `priceFieldWidth` with the currency symbol beside it under both identifiers, the focus binding optional (the panel's capsule tap focuses it, the form leaves focus to the field); the symbol's `.fixedSize()` is now on both. Checked on the simulator (iskra-w4-groups, `-mock-auth -mock-events -freeze-aurora -app-language en`): the create form scrolled to its Price row and Explore's filter panel, at the simulator's currency (EUR) and after picking PLN on Profile, captured from the base tree (`258dedb`) and from this change with the same throwaway UI test: the four pairs differ in 0 pixels below the status bar (1,296 and 2,656 differing pixels in the clock only), the field's and the symbol's accessibility frames are the same to the sub-pixel, and a tap on the panel's capsule beside the field still raises the decimal pad (the only pixels differing in that fifth pair are the keyboard's own "," key, caught mid-appearance in the base shot); evidence under the owner's `reviews/2026-11-02-wave4/L-groups/` (`base/`, `fix/`, `review-crop/`, `pngdiff.swift` in `tools/`). `EventListView+Content`'s header names the type-body limit (the type, not the file). `LandingViewModel.init` lost `now:` (nothing passed it; the samples are dated from launch) and `LandingView`'s page-bar comment went (`DesignTokens+Landing` keeps the why). `MainTabView.tabLabel(for:symbol:)` reads `AppTab.title` (see `shell-and-navigation.md`).
- **Simplify pass (2026-11-02, wave 4 of the 2026-10-31 review: L212, L244, L249).** `EventPreviewCard`'s caption joins through `AppBranding.Groups.caption` (the card removed 2026-12-04; the map panel's subtitle joins the group and the host through the same `Groups.caption`); `CreateEventPayload.Location.init(_:)` serves every body that sends a stored place, the match schedule included; the events list's and Home's failed-load states are `EmptyStateView.loadFailed`.
- **The filter became a full-screen form sheet (2026-11-05, on the user's "make filter in the Explore page full screen -
  the same with the event creation section").** `EventFilterPanel.swift` (a `DropdownPanel` popover) became
  `EventFilterSheet.swift`: the same criteria, bindings and price-text rules in a `Form` (sections type / distance /
  price / the rest), `NavigationStack` + `ContentScreen` + `lilyFormSheet()` like the create sheets, Done in
  `confirmationAction`, Reset a leading `lilyToolbarTextButton` while active; `EventFilterButton` keeps the identifier,
  the filled glyph and the VoiceOver value and reports one `filterPanelOpened`/`Closed` pair per sheet session (a swipe
  down counts, as a tap outside the popover did). `FilterDropdownButton`/`DropdownPanel` stay for Discover's type
  filters. The three filter UI tests (`LilySmokeTests` two, `LilyProfileTests` currency) pass unchanged: the sheet's
  buttons answer the same queries. Design note in `design-and-ui.md` the same day.
- **The place needs one half, the detail shows its map, and the map card sits beside the "+" (2026-11-05, on the
  user's "place name should be optional as well as spot on the map, so that only one field is necessary; if user typed
  Gdansk we should show it to the users from Gdansk", "I should be able to see the map too when opening an event",
  "place the clickable event section on the left from the plus button" and "its opacity never goes back").**
  `PlaceDraft` gained `Requirement`: the event form judges `.nameOrSpot` (one `placeMissing` issue when both halves are
  empty; the Where footer says "Name the place or set the spot on the map", and "A place name or a spot on the map is
  enough." while nothing is wrong), the tournament form keeps `.nameAndSpot`. The missing half is filled on submit by
  `PlaceResolver` (`Features/Events/Services`) over the new `GeocodingService` (`Core/Location`:
  `CoreLocationGeocoder` through MapKit's `MKGeocodingRequest`/`MKReverseGeocodingRequest`, the `CLGeocoder` routes
  being deprecated on iOS 26; `MockGeocodingService` deterministic around the fixtures): a typed name becomes the spot
  (`AppError.placeNotFound`, "Couldn't find this place", when nothing answers; the draft stays), a bare pin is named
  after the spot with the coordinates as the never-blank fallback; both create and edit resolve, the payloads still
  require a coordinate, and Laurel is untouched (the geocoded coordinate drives its geo areas, so the Gdansk game
  shows to people around Gdansk). The event detail draws `EventLocationMap` after the facts card (the pinned spot at
  picker scale, not interactive). `EventsMapView`'s selected card moved to the bottom leading edge with
  `trailingInset` clearing the floating "+" (it sat above the button), and its `.plain` NavigationLink style, which
  kept the pressed dim after the pop, became `MapCardButtonStyle` (dim exactly while pressed,
  `DesignTokens.Opacity.pressedCard`). (Superseded 2026-12-04: the card is a pull-up panel, across the map's width
  on a phone, where the "+" leaves while it is up (superseded 2026-12-05: it rides above the panel), and
  `trailingInset` is gone; see the entry of that date.) Tests:
  `PlaceDraftTests.underNameOrSpotEitherHalfIsEnough`,
  `PlaceResolverTests`, `CreateEventViewModelTests` (geocoded submit, `placeNotFound`, the reverse-named spot and its
  fallback), the updated issue lists; UI: `LilyEventEditTests.testANonHostSeesNoEditButton` asserts the detail's map,
  the create and filter flows pass unchanged. Screenshots 11 to 14 under `reviews/2026-11-05-about-and-history/`
  (the card beside the "+", the undimmed card after Back, the detail map, the Where hint). (Both sentences superseded 2026-11-12, round 5: the footer and the hint now read the pick-a-suggestion rule.)
- **Stacked pins, the detail map opens Apple Maps, and the typed place wins over the proposal (2026-11-06, on the
  user's "when I create two events in the exact same location I'm not able to select the one I need", "I can't open and
  expand the map while being in the event menu — maybe it should redirect to the map app?" and "still when user writes
  a location it's not reflected in the real event location; we should prefill locations in the world and autocomplete
  them").** (1) `EventMapStack` groups `visibleEvents` by coordinate rounded to `AppConfig.Events.mapStackDecimals`
  (4, about 11 m; one typed name geocoded twice lands identically) (superseded 2026-11-06, see below: by distance
  from a stack's first spot): one pin per spot, labelled with the shared place
  and wearing the count on an accent badge once there are several, and the selected stack shows a card per member,
  each opening its own detail (before, the pin behind could never be selected) (superseded 2026-12-04: one panel
  showing one event at a time, with a pager between the events of the spot; later that day the stack took
  tournaments too, its members `entries: [MapEntry]`). (2) The detail's map card is a Button
  handing the spot to Apple Maps (`MKMapItem(location:address:)` named after the place) with an "Open in Maps" chip,
  since the inline map stays non-interactive on purpose. (3) The create form's Where section offers the geocoder's
  places while the name is typed (`GeocodingService.suggestions(for:)`: MKLocalSearch live (superseded 2026-11-12: MapKit's completer, see below), the demo cities in the
  mock; debounced 300 ms, two code points up, only while the field is focused), and picking one fills the name and the spot at once; the draft knows whether its spot was picked on the map
  (`spotPickedOnMap`, set by the map row's binding; an edit starts picked so a reworded name never moves a game under
  its players) and which name produced it (`suggestedName`), and `PlaceResolver` now also overrides a never-picked
  proposal with a typed name the geocoder knows, keeping the proposal when it does not (a backyard game stays at the
  GPS spot), so "Warsaw" lands in Warsaw even though `prepare()` proposed the user's position. Tests:
  `EventMapStackTests`, `PlaceResolverTests` (the override, the suggested-name skip, the kept proposal),
  `CreateEventViewModelTests.aTypedNameMovesTheProposedSpotButNeverAPickedOne`; UI: the scratch run created two games
  through the "Gdansk" suggestion, found one pin labelled Gdansk with a 2-badge and both cards behind it (screenshots
  15 to 17 under `reviews/2026-11-05-about-and-history/`). The map smoke flows and `LilyEventEditTests` pass
  unchanged. A lesson from the rows: a generated asset colour (`Color.lilyAccent`, `.lilyInk`) stored inside this
  ForEach's row label crashed the app as the rows appeared (EXC_BAD_ACCESS copying the row under
  `ForEachState.item(at:offset:)`; two `.ips` reports, 2026-11-06 13:38 and 13:41, and once as an
  `AccessibilityAttachment` recursion), while the same label without them passed every run. The rows therefore use
  semantic styles only: the title takes `Color.primary` (the hierarchical `.primary` only re-derives from the button's
  accent tint and still drew red), the glyph keeps the accent from the tint, the subtitle `.secondary`
  (`EventDraftForm+Place.swift`).
- **Map corrections (2026-11-06, on the user's five reports: the card's press dim "never goes back", the card's gap to
  the "+" wider than to the edge, deselecting without animation, a stack taller than the screen, a delay before the
  card appears).** `MapCardButtonStyle` adds `pressedCardScale` and animates `easeOut(Duration.fast)` on `isPressed`
  both ways, so the release reads. `floatingButtonFootprint` drops 80 to 74: the glass circle measured 52 pt, 22 pt in
  from the edge, so the card now ends the same `lg` short of the circle as it stays from the left edge. The deselect
  cut was z-order, not the transaction: a log probe showed the map's deselect arriving with `.snappy` attached and
  nothing disabling it, yet 30 fps frames showed the cards gone in one frame, because a view leaving a ZStack can drop
  behind its sibling and the cards slid out hidden under the opaque map. `.zIndex(1)` on the cards fixed it, so the
  selection stays a plain binding under one implicit `.snappy(Duration.fast)` gated on `\.motion` (the cards cut and
  the press keeps only its dim under Reduce Motion). The "delay" was MapKit's, which delivered a pin tap's selection
  0.5 to 0.6 s after the touch while ruling out a double-tap zoom, so the pin's own `onTapGesture` now selects at once
  (about 50 ms after touch-up in the probe; an empty-map deselect is still MapKit's, about 0.7 s). The card list is a
  `ScrollView` capped at `mapCardListMaxHeight` via `onGeometryChange` (a `fixedSize` ignored the cap and overflowed
  under the "+"), scrolled back to the top on every selection change, since a pin tapped straight after another kept
  the same scroll view and its offset; the `mapSelectedCard` identifier stays on the inner stack, where it stamps the
  links. The review workflow caught the retuned footprint shrinking the event list's bottom clearance (its second
  consumer) from 80 to 74, so the list keeps its own `floatingButtonClearance` (80), each token true for its one use.
  Evidence: a scratch UI run (deleted before the gate) measured the frames, created six games on one spot, saw five
  capped and the sixth after a scroll (shots 18-23 under `reviews/2026-11-06-map-fixes/`: 21 the list's last card
  clear of the "+", 22 and 23 a scrolled Gdansk list, then Warsaw opening at its first card), and `simctl` recordings
  cut to 8 and 30 fps frames were judged for the press, the deselect and the tap-to-card latency. (2026-12-04: the
  card list, its cap `mapCardListMaxHeight` and `floatingButtonFootprint` went with the pull-up panel, and
  `mapSelectedCard` names the panel's container, no longer a button; the `.zIndex(1)`, the one
  `.snappy(Duration.fast)` on the selection and the pin's own tap stand, and the press style, Core's
  `PressFeedbackButtonStyle`, is on the panel's link to the event's page.) (2026-12-04, later: the pin's own
  `onTapGesture` is gone too; the map's one tap recognizer selects the pin, as fast. See "Tournaments stand on the
  Explore map" below.)
- **The map card and the many-events list (2026-11-06, on the user's "the event button from the map menu is very
  boring", "make it more clear that it's a scrollable list when there are many events").** (Superseded 2026-12-04:
  `EventPreviewCard`, `EventMapCardList`, `MapCardListEdges` with its tests, their tokens and the strings "%lld
  events here" and "+%lld more" are deleted; the selected pin pulls up a panel, see the entry of that date.
  `CapacityMeter` stays, drawn by `EntriesBar` and the panel.) `EventPreviewCard` is two
  rows: the sport's filled mark (44 pt), the title over the group's name or else the place (so every card is the same
  two lines), the distance and, when not free, the price trailing in ink; then the abbreviated relative start ("in 3
  hr.") in a faint ink capsule with the clock in the accent, and the spots beside a short `CapacityMeter` (the track
  `EntriesBar` draws, extracted so both share it) when the game has a capacity. The selected stack's cards moved out
  of `EventsMapView` into `EventMapCardList`, with the scroll state, the per-stack reset to the top and
  `MapCardButtonStyle` (Core's `PressFeedbackButtonStyle` since 2026-12-02, shared with the interests picker's
  bubble). A single event is its card alone on its own glass; a stack of more than one is one glass panel
  (`Radius.card`) holding a header row (the accent pin glyph, the place in ink semibold, "Gdansk", and at the trailing
  edge the count in `.secondary`, "7 events here", plural in seven languages, `AppBranding.Events.eventsHere`), over
  the cards, each drawn `EventPreviewCard(surface: .inset)`, an ink wash (`Opacity.mapPanelCardWash`, 0.07) instead of
  its own glass, so glass never sits on glass. While cards are hidden above, the top `mapCardListFade` dissolves the
  cut card to clear into the panel, and while cards wait below, the bottom does and a "+N more" pill scrolls to the
  end. Both edges come from the scroll geometry through `MapCardListEdges(offset:contentHeight:containerHeight:)` (a
  point of `mapCardEdgeSlack` absorbs rounding), not from which cards are visible, so they hold at accessibility type
  sizes, where one card can be taller than the list; the fades and the pill animate under one `.animation(_, value:
  edges)` (snappy, nil under Reduce Motion). The pill counts the cards after the last one at least half in view
  (`MapCardListEdges.cardsBelow(in:visible:)`, `mapCardVisibleShare` 0.5) (superseded 2026-11-06, see below: any
  part in view, 0.01), shows only in the panel and only while
  whole cards are left (never "+1 more" for a lone tall card or the last card's cut bottom; the final check caught
  that) and is a `lilyProminentButton(sizing: .fitted, controlSize: .regular)`, white on the accent prominent glass
  with a full-size target. A review workflow found three faults in the first cut and they were fixed this way: the
  fades made the cut card see-through, so map pins and labels showed through it and between a separate glass header
  chip and the cards (now one panel, the fade into it); the top fade popped in one frame (now animated with the bottom
  one on `edges`); and at accessibility sizes, where one card filled the list, visibility-driven edges showed no fade
  or pill (now geometry-driven). The pill was a plain-styled caption chip with a small hit area, and a card counted as
  seen at 90 % in view. `MapCardListEdgesTests` pins the edges and the count (a list that fits, at the top, midway, at
  the end with rounding slack, one card taller than the list, the count after the last card in view, the count before
  any report, none left for the last card or a lone one). `mapCardListMaxHeight` rose from 352 to 400: the two-row
  card is taller, and three and a half cards leave a cut card under the fade that itself says the list goes on, in
  about the room five one-row cards took. Evidence: a scratch UI flow (deleted before the gate) opened Explore, a
  detail, a single map card and a seven-event stack, scrolled it to the end and opened its last card; shots 24 to 29
  under `reviews/2026-11-06-map-fixes/` (27 the single card, 28 the stack's top with the header and the pill, 29
  scrolled).
- **Staging review fixes to the map list (2026-11-06).** The pre-merge review fixed the map's stacking, the card
  list's reset and its pill count. (1) `EventMapStack.stacks(of:)` clusters by distance from a stack's first spot
  (`AppConfig.Events.mapStackRadiusMeters`, 11 m) instead of a rounded grid key: two spots about a metre apart either
  side of a fourth-decimal boundary (52.520149 and 52.520151) had become two pins drawn over each other; the id stays
  the first spot's rounded key, suffixed with the first event's id when two stacks share it. Tests:
  `EventMapStackTests.spotsEitherSideOfARoundingBoundaryStack`, `distanceIsMeasuredFromTheStacksFirstSpot`,
  `stacksSharingARoundedKeyKeepDistinctIDs`. (2) The scroll-to-top on a new selection moved onto a `ZStack` over both
  branches of `EventMapCardList.body`: a pin tap that switched between a lone card and the panel rebuilt the scroll
  view without firing the old `onChange`, while the `@State` scroll position kept the previous panel's end. (3) The
  pill counts a card as in view when any part shows (`mapCardVisibleShare` 0.01, was 0.5): at accessibility sizes a
  card taller than the list was never half visible, the report came back empty mid-scroll and the pill fell back to
  counting from the top. Test: `MapCardListEdgesTests.aCardTallerThanTheListCountsWhileAnyOfItShows`. (4) The 1 pt
  floor before measurement is `Layout.mapCardListUnmeasuredHeight`. Not yet checked on a simulator. (2026-12-04:
  points 2 to 4 went with the card list; point 1, the stacking, stands.)
- **Place lookups are biased, and the geocoder tells "no match" from "could not ask" (2026-11-06, pre-merge review).**
  The pre-merge review fixed the place lookups' bias, their network errors, colliding suggestion ids and late
  suggestion answers. The forward geocode and the suggestions search take a region
  (`AppConfig.Events.placeSearchRegionMeters`, 100 km on a side) around the draft's spot, else the user's position
  (create) or the game's stored spot (edit), so a venue name like "Sportpark" resolves near the host while "Warsaw"
  still lands in Warsaw; the override of a never-picked spot stays and logs whether it moved "within" or "beyond" the
  search region. The geocoder now tells "no match" (`nil`) from "could not be asked" (an `MKError` other than
  `placemarkNotFound`, `CLError.network`, a `URLError`: logged at warning with domain and code, thrown as
  `AppError.network`): a missing spot then shows the network popup instead of "Couldn't find this place", and a failed
  override keeps the proposal. `PlaceSuggestion.id` includes the coordinate (two branches of one chain collided), and
  the geocoder drops duplicate ids. The suggestion gating and the pick's mutations moved onto `EventDraft`
  (`placeSuggestionQuery`, `apply(_:)`, `pickSpot(_:)`), and the form re-checks focus and the query after the search
  answers (`MKLocalSearch` ignores cancellation). The edit's `hasChanges` ignores the place bookkeeping
  (`hasSameContent(as:)`). Tests: `PlaceResolverTests` (bias, network, cancellation, within/beyond),
  `CreateEventPlaceTests`, `EditEventPlaceTests`, `EventDraftPlaceTests`, `PlaceSuggestionTests`.
- **The detail map follows an edit and is one accessible button (2026-11-06, pre-merge review).** The pre-merge review
  fixed the detail map's camera after an edit and its VoiceOver element. `Map(initialPosition:)` is read once per view
  identity, so `EventLocationMap` keys the map by its coordinate (`.id`) to follow an edit that moves the spot (the
  detail stays on screen through `EventDetailViewModel.accept`); the card is one accessible button (the
  `.accessibilityElement(children: .contain)` wrapper removed, `.isButton` added).
- **The create form's section contents are standalone views (2026-11-10, creation-wizard slice 1 and its review).**
  `EventDraftForm`'s section contents extracted so the coming wizard pages recompose the same parts: `PlaceNameField`
  (+ `PlaceSuggestionRows`, one file) owns the debounced suggestion machinery while the composing view keeps the
  `suggestions` array and the focus, `PlaceFields` composes the plain name row, `EventPlayersFields` and
  `EventDetailsFields` carry the players and details rows, and `HostingGroupRow` is the one group row of the event and
  tournament forms (the slice review merged the tournament form's verbatim copy into it). Zero visual change; headers
  and first-issue footers stay in the form. Two residues of moving the machinery onto the row, both from the review:
  a `Form` culls off-viewport rows, so the form keeps a belt — `.onChange(of: focusedField)` on the `Form` itself
  clears the suggestions when the field is left even while the name row is unmounted (idempotent with the row-level
  clear) — and a still-focused name row scrolled off-viewport and back restarts `.task(id: name)` with an unchanged
  name, one duplicate `MKLocalSearch` per remount, accepted as a bounded cost.
- **Event creation walks the wizard; groups and tournaments keep their sheets (2026-11-10, creation-wizard slice 2
  bridge).** The "+" menu stays, but its event item and the ⌘N intent now present the creation wizard
  (`ExploreSheet.wizard(CreationSeed(kind: .event))`): `ExploreSheet` dropped its raw value for the payload case and
  is `Identifiable` by an explicit id, and `CreateIntentPolicy` keeps sole ownership of the guest substitution and the
  consume-without-presenting invariant. Explore makes the model once per presentation
  (`AppDependencies.makeCreationWizardModel(seed:onCreatedEvent: viewModel.add)`) and owns it above both presenters —
  a full-screen cover on a compact width, a `lilyFormSheet()` sheet on a regular one, split by two item bindings over
  the one `presentedSheet` — so a mid-flow width-class change (Stage Manager) re-hosts the flow; the model is cleared
  only after a real dismissal (`presentedSheet` nil in `onDismiss`), never on a re-host. The group and tournament menu
  items keep `CreateGroupSheet`/`CreateTournamentSheet`, and `GroupDetailView` keeps `CreateEventSheet`, until
  slice 3. Tests: `CreateIntentPolicyTests` re-pinned to the wizard case; the UI suites migrate with the slice's test
  item, after this bridge.
- **Slice-2 review fixes (2026-11-10).** Four defects from the pre-merge review of the wizard bridge, fixed the same
  day. (1) The Place step's pick-on-map row pushed a foreign value (`WizardMapDestination`) while the wizard's stack
  binds the typed `[CreationStep]` path — a typed-path stack disables a link carrying any other value, so the tap was
  silently consumed (an XCUI probe saw the hittable row tapped and no picker). The picker is now the path element
  `CreationStep.eventMap` (never in `steps(for:)`; the shell's `navigationDestination` renders it), so the push works
  and a re-host rebuilt from the path keeps the picker. (2) Back hides while a submit is in flight
  (`navigationBarBackButtonHidden(steps.first == step || isSubmitting)`) — the plan's third lock beside the disabled
  Cancel and the refused dismissal; popping mid-submit could silently drop edits into an already-written create.
  (3) `advance(from:)` runs only from the entry on top of the path: a double-tapped Next pushed the same step twice,
  and a tap gone stale across a pop could skip a step (`CreationWizardModelTests.advanceRunsOnlyFromTheStepOnTop`).
  (4) The abandoned log moved off the wizard's `onDisappear` — a width-class re-host fired it mid-flow, logging a
  false abandonment and latching the once-only guard — into Explore's real-dismissal seam (`clearWizardAfterDismiss`,
  `presentedSheet` nil). UI coverage: the smoke walk pins the map push and back-preserves-state, and the groups
  test's Explore half migrated to the wizard (`waitForWizardStep("Basics")`, clean-Cancel close). A fifth defect
  surfaced by the new back walk: popping back into a step whose field was left focused re-presented the keyboard
  mid-transition, and the scaffold's bottom bar never picked up that keyboard's inset, leaving Next under the
  keyboard (AX frames at failure: the bar at y 777 under the keyboard at y 583–816); every wizard page now drops its
  focus when the wizard's path changes (`.onChange(of: wizard.path)` — an `onDisappear` write was tried first and is
  ignored, the view already leaving the hierarchy; the place page gained a `FocusState` passed into the shared
  `PlaceNameField`), so a pop-return lands keyboard-down.
- **The "+" loses its menu and every create walks the wizard (2026-11-11, creation-wizard slice 3).** `CreateMenuButton`
  became `CreateButton` (`lily/Features/Events/Views/CreateButton.swift`): a plain button under the unchanged
  `events-create` identifier whose single action opens the wizard with an empty seed — the kind page asks what to
  make, its cards auto-advancing. `ExploreSheet` collapsed to `wizard(CreationSeed)` + `signIn` (the `createGroup`
  and `createTournament` cases and `CreateEventSheet`/`CreateGroupSheet` are deleted; `CreateTournamentSheet` left
  `TournamentDraftSheet.swift`); `ExploreSheet(_ intent:)` maps every `CreateIntent` onto a seeded wizard, so
  `CreateIntentPolicy` needed no code change (its tests re-pinned to the wizard seeds; the guest substitution and
  consume-without-presenting pins are untouched). Explore's `present(_:)` hands the wizard all three created-callbacks:
  the game into the list (`viewModel.add`), a group opens via `navigation.open(group:)`, a tournament records
  `tournamentChanges` and opens. The edit sheets and forms stay.
- **Review sweep after slice 3 (2026-11-11).** The refused-Next debug line's issue ids are kind-prefixed
  (`CreationIssue.logName`, "group.nameTooShort"), a wizard `prepare()` cut short by its task's cancellation re-arms
  so the next appearance runs the kinds' idempotent prepares again (pinned in `CreationWizardModelTests`), and the
  three per-kind map pages collapsed into one generic page over `PlacePickingDraft`
  (`CreationWizardView.mapPage(for:draft:)`).
- **Third design round on the creation wizard (2026-11-11): the menu returns, every step gets a caption, the type
  list grows behind a searchable grid, and events gain an optional finish time.** The "+" is a menu again
  (`CreateButton`): one item per kind `CreationWizardPolicy.kindsOffered` leaves, each opening the wizard seeded, so
  the first page is always the kind's Name step; the in-wizard kind page, its `create-kind-*` cards and the
  "What are you creating?" key are gone, `Opening.showsKindPage` with them (an empty or unoffered seed normalizes to
  the event), and the one-way-kind rule is trivial — the kind's first step is the stack root. `EventType` grew 14
  known cases (squash, golf, surfing, skateboarding, dance, boxing, rowing, sailing, chess, darts, bowling,
  pickleball, handball, hockey — single-word wire names; Laurel's enum grows the same list in the sibling change),
  which outgrew Laurel's `FilterSummaryDto.MAX_TYPES` (32): the stats summary now truncates a select-everything
  filter to the cap (telemetry only, the device-side filter loses nothing; pinned in `InteractionTests`;
  superseded 2026-11-11, same day: Laurel raised `MAX_TYPES` to 48, the pin moved with it, the full known list of 34
  goes out whole again, and the truncation stays as the guard for unknown names), and "golf"
  stopped being a valid unknown-type fixture (the tolerance tests use "cricket"). Events carry a new wire field
  `endsAt` — an optional ISO-8601 instant on `SportEvent`, `CreateEventPayload` and `UpdateEventPayload`, omitted
  when absent, never `null`, tolerated when missing in responses (the plan's "no backend change" non-goal is
  superseded, dated, by the owner's round: Laurel stores and returns it). On device: `EventDraft.endsAt` (default
  nil), the issue `.endsBeforeStart` owned by the When step, the shared `EventFinishTimeControl` (add affordance,
  then a picker floored at the start with a clear button) on the wizard's When page and the edit form alike, and
  the facts card's secondary "Until …" line. Gate: ci.sh lint, build (zero /lily/ warnings) and unit green. (The
  UI suites migrated off the kind-page walks the same day, 2026-11-11 — the menu-seeded walk in
  `LilyUITestCase+Wizard.swift` rode this round, superseding the follow-up sentence.)

- **Currency picker at the price field, optional markers, and endsAt in the mock world (2026-11-11, the third
  design round's items 7 and 8).** The event's price field now carries an inline currency menu: `PriceAmountField`
  gained `currencySelection: Binding<String>?` — given, the symbol becomes a compact `Menu` (a `Picker` over
  `AppConfig.Currency.offered`, options named by `AppBranding.Settings.currencyChoice`, the label the symbol with a
  small `chevron.up.chevron.down` mark) under the unchanged `create-price-currency` identifier; without it the
  symbol stays the read-only fact, which is what the filter's cap passes. The wizard's Details page and the edit
  form pass `$draft.currencyCode`: `EventDraft.currencyCode` became a `var`, still seeded with the user's settings
  currency (the game's own on an edit), and the event keeps its own currency on the wire exactly as before. Pinned:
  the seeded default in `CreateEventViewModelTests.aNewDraftIsPricedInTheUsersCurrency` (pre-existing) and the
  override in `EventDraftPriceTests.theInlineCurrencyPickOverridesTheSeededDefault`. Every optional field is now
  visibly marked: one catalog key ("Optional", all seven languages) behind `AppBranding.Forms.optional`, drawn by
  the shared `OptionalMarker` (caption font, secondary ink, never accent) — the event Details fields and price
  label, the finish-time add row (the shared control, so the edit form inherits it), the group description (wizard
  page and edit form row) and the private group's place (rendered exactly while the visibility choice makes the
  place optional), and the tournament description (the beside-the-label and inside-the-card placements superseded
  2026-11-13, the seventh round: the marker sits below the control everywhere, see `design-and-ui.md`). Not marked
  on purpose: the player limit, draws, deadline and
  visibility controls (always-chosen choices, not leavable fields), the level picker (its "Any level" value already
  says it), the event edit form's details section (its header already reads "Details (optional)") and the group
  edit form's where section (its footer already reads "Optional for a private group.") (both edit-form exceptions
  superseded 2026-11-13, the seventh round: the leavable fields there wear the marker below the control too, the
  header and footer copy unchanged). Two mock fixtures (the
  Hills ride, Sunrise yoga) now carry a finish time, so `endsAt` and the facts card's "Until ..." line are seen in
  the mock world; neither fixture is pinned by a UI test.

- **A created game opens on its own detail (2026-11-11, the owner's fourth round).** `AppNavigation.open(event:)`
  (through `openInHome`, like `open(group:)` and `open(tournament:)`) is the landing both wizard entry points call
  from `onCreatedEvent`, after the existing add-to-list (`viewModel.add` on Explore, `events.add` in a group), so
  the feed and the group segment behave as before behind the pushed detail. (A third entry joined 2026-11-14 —
  Home's per-segment create button — and lands the same way: `HomeView.presentCreate` runs `events.add` then
  `navigation.open(event:)`.) Pinned by
  `AppNavigationTests.anEventOpensItsDetailOnHome`; walked by
  `LilySmokeTests.testCreatingAGameOpensItsDetailAndShowsItOnHome`,
  `LilyGroupsTests.testGroupEventCreatedFromGroupShowsBadgeOnExplore` and the `LilyEventEditTests` walks
  (`assertCreateLandedOnDetail`); still `groups-plan/creation-wizard-shots/round4/created-redirect.png`.
- **Merge review, accepted cosmetic debt (2026-11-12).** The three similar optional description field builders in
  the wizard pages (`EventDetailsPage`, `GroupDescriptionPage`, `TournamentDetailsPage`) stay as they are — the
  smallest-change call before the merge.
- **The place type-ahead moves to MapKit's completer (2026-11-12, round-5 item 15: typing "Gdansk" offered "Jeddah",
  "Gda"/"Gdan" offered "Ghana").** Diagnosis by a throwaway network probe on the simulator (the real
  `CoreLocationGeocoder`, bias 54.35, 18.65): `MKLocalSearch.naturalLanguageQuery` is a full-text search, not a
  type-ahead — on a fragment it answers one worldwide fuzzy "did you mean" match and the region hint does not temper
  it ("Gda" answered Jeddah and "Gdan" Ghana even with the 100 km Gdansk region set; only the complete "Gdansk"
  landed right). `suggestions(for:near:)` now asks `MKLocalSearchCompleter` (addresses and points of interest, the
  region around the draft's spot else the user's position, as before), resolves completions to full
  places through a completion-scoped `MKLocalSearch` until `placeSuggestionCount` distinct ones answer (a duplicate
  pulls the next completion instead of thinning the rows; a cancelled ask stops resolving), and orders the answer
  nearest the bias first (`[PlaceSuggestion].nearestFirst(to:)`); a private `PlaceCompletionSession` bridges the delegate to async
  with an `AppConfig.Events.placeSuggestionTimeout` (8 s) deadline, so a callback that never comes cannot hold the
  field's task. The debounce, focus and stale-drop rules in `PlaceNameField`, the `GeocodingService` interface and
  the mock's deterministic suggestions are unchanged. After the fix the same probe answers "Gda", "Gdan" and
  "Gdansk" with Gdańsk, Old City of Gdańsk / Gdańsk Główny and Pruszcz Gdański, and "Parkowa" with the Parkowa
  streets in Jankowo Gdańskie, Sopot and Gdynia (unbiased it still prefix-matches real Polish places, no Jeddah).
  Tests: `PlaceSuggestionTests.nearestFirstOrdersByDistanceToTheBias`; the probe file was deleted after the runs.
- **A place must be chosen (2026-11-12, round-5 item 14).** Free text alone can no longer create anything: a place
  is provided only by a tapped suggestion (the pick stores the name and the coordinate, so the map row reads "Spot
  set" and every map reflects the address) or a spot set on the map — the GPS proposal under an untouched field no
  longer passes either. `PlacePickingDraft.placeChosen` carries the rule for all three kinds; the new issue
  `placeNotChosen` belongs to the Place steps (exhaustive switches and pinned partitions updated) with the copy
  "Pick a suggested place or set the spot on the map" (seven languages, no semicolons); `whereHint` is reworded to
  the same rule and the map row reads "Or set the spot on the map" until something is chosen
  (`WizardPlaceMapRow`, `PlacePickerRow(placeChosen:)`). Editing the name after a pick drops the choice (the name no
  longer equals `suggestedName`); a map pick survives retyping (the stored spot is the user's, as before).
  Grandfathering: the editing inits start `spotPickedOnMap`, so stored events, groups and tournaments stay valid
  as-is; a stored name that may carry an old detail suffix stays the address whole (no split — commas in real
  addresses make it unreliable) and the detail line starts empty, so an untouched edit round-trips byte for byte.
  New optional detail line under the address (apartment, floor, entrance; `PlaceDetailField` with `OptionalMarker`,
  ids `create-location-detail` / `create-group-location-detail` / `tournament-location-detail`, in the wizard pages
  and the edit forms): it appends to the stored `locationName` as ", detail" (`composedLocationName`; the wire is
  unchanged, still `location {name, coordinate}`, Laurel untouched), never stands alone and never decides validity.
  The composed name is judged against the 120 cap, and a map-only draft keeps the detail within
  `locationNameSpotReserve` (24) of it, so `PlaceResolver`'s reverse name (now `placeName(for:leaving:)`) plus the
  detail always fits the cap. The resolver's proposal-override branch is gated off for submits (an unchosen name
  cannot pass `canSubmit`) and stays as defence in depth. UI walks now type and tap `create-place-suggestion-0`
  (`enterPlaceAndPickSuggestion` in `LilyUITestCase+Wizard`); the Discover group walk pins that free text alone
  leaves Next disabled with the new hint. Tests: `EventDraftPlaceTests` (the chosen rules, the detail line, the cap,
  the grandfathered edit), `GroupDraftTests.aTypedPlaceMustBeChosen`,
  `TournamentDraftTests.aTypedPlaceMustBeChosenAndTheDetailJoinsTheName`, the three `CreationSteps*` partition
  suites, `PlaceResolverTests.theReverseNameLeavesRoomForTheDetailLine`.
- **Edit-form grandfathering accepted as-is (2026-11-12, round-5 fix pass).** In the edit forms a retyped free-text
  name is still accepted anchored at the stored spot: the editing inits start `spotPickedOnMap`, so the
  chosen-address rule binds creates only. And the stored composed name shows whole with an empty detail field on
  edit (no split on commas). Both accepted as the grandfathering's price.
- **The edit form's type picker goes compact (2026-11-15, the owner's correction round).** 34 types as one flat chip
  flow made the edit sheet's Event section a wall. The form's type control is now `EventTypeCompactPicker`
  (`Core/UI/Components`): the shared search field (`TypeSearchField`, the wizard's look and copy keys), the top
  `collapsedTypeChipCount` (3) of `EventType.known` plus the current choice when it is not among them (the selection
  is never hidden), and a trailing "See all" chip — Discover's catalog key read through `Groups.seeAll` itself (the `Create.typeShowAll`
  duplicate wrapper removed in the round's review pass), the same reveal-the-list role, so
  no new translations — that expands the full flow for the sheet's life, with no collapse control. A non-empty
  search shows every match whatever the expansion, with the wizard's one-line no-match copy. The match rule was
  extracted into `String.matchesSearch` (`Core/Localization/String+SearchMatching.swift`) and `WizardTypePicker`
  adopts it too, so there is one fold (case- and diacritic-insensitive, `AppLocale.locale`). The wizard's grid, the
  Explore filter, the group form and Discover's panel keep their full flat offer on purpose (`EventTypeChips` grew
  optional `types` and expander parameters, every default unchanged); an unknown selected type stays unoffered, as
  everywhere a type is listed. Pinned by `EventTypeChipSubsetTests` (one pure function: top three, the appended
  selection, the search) and walked by `LilyEventEditTests.testEditTypePickerSearchesTheFullListAndExpands`;
  screenshots (collapsed, mid-search, expanded) in
  `~/.claude/projects/<project>/groups-plan/corrections-2026-11-15/item1/`.
- 2026-11-15 — **Event chat rooms and invites, the app side of Laurel's 81ff7ce.** Every event owns a room: a group
  of kind `event` under the event's id, and `SportEvent.channelEpoch` (default 1 when the key is absent) mirrors the
  room's channel, bumped by a leave so a rejoiner reads a fresh thread. The detail gains the in-body `EventActionRow`
  (the tournament row's copy keys verbatim) behind `EventPermissions`: involved = hosting or joined, Open chat behind
  the chat flag, Invite only before `startsAt`. `openChat()` fetches the room by the event's id, places it in Mine
  when the answer carries the membership (the by-user index may lag a fresh join) and pushes the chat in place
  (`openedRoom` through the shared `chatDestination`), so Back returns to the detail; a landed join reloads Mine and
  places the fetchable room (pre-backfill events without one log a debug line and keep quiet), a landed leave reloads
  and drops it (`EventDetailRoomTests`). Invites reuse the `InvitePeopleSheet` seam over `RemoteEventInviteRepository`
  (`POST /api/events/{id}/invites`, candidates from `/invitees`), remapping the shared refusal codes to event copy and
  the new `EVENT_STARTED` to `.eventStarted` ("This event has already started"); `MockEventInviteRepository` mirrors
  Laurel's refusals, clock included. Walked by the three `LilyEventEditTests+Rooms` tests; stills under
  `~/.claude/projects/<project>/groups-plan/corrections-2026-11-15/item2-event-chats/`.
- 2026-11-17 — **A missing event room no longer pops group copy.** Against a backend from before the event rooms
  (pre-deploy/pre-backfill production), `GET /api/groups/{eventId}` answers 404, so the detail's "Open chat" popped
  "Group not found. This group is no longer available." — group copy on an event screen, read by the owner as events
  having group chats. `EventDetailViewModel.openChat()` now rethrows exactly the room fetch's `.groupNotFound` as the
  new `AppError.eventChatUnavailable` — "Chat unavailable" (the chat title key reused) over "The chat isn't available
  for this event." (`ErrorMessageMapper+Events`; no "yet" — the group 404 also covers a private room the caller is
  not in, and the copy must not promise arrival) — while every other failure keeps its own copy (offline stays
  "You're offline"). The tournament detail leaked the same way and got the same remap to `.tournamentChatUnavailable`;
  the fetch-remap-place-in-Mine block the two details shared is one `RoomChatOpener` (`Features/Chat/Services`),
  both view models calling it. The join's quiet room sync and `EventLoaderView`'s event-404 state were
  already event-worded and are untouched. Pinned by `EventDetailRoomTests` (the remap and the pass-through),
  `TournamentDetailLoadTests` (the same two: `openChatRemapsAMissingRoomToTheTournamentsChatCopy`,
  `openChatPassesOtherFailuresThroughUnchanged`) and the mapper pins in
  `ErrorHandlingTests`; the popup verified rendered on a simulator with the mock group route answering the event
  room's 404 for the run (still under
  `~/.claude/projects/<project>/groups-plan/event-chat-copy-2026-11-17/`).
- 2026-11-23 — The merge review's event-side fixes, all pinned. (1) A detail reached from its own room's chat
  offered "Open chat" back into it (chat -> info -> detail -> chat #2, unbounded): `EventDestination` gained
  `context: GroupDetailContext` (default `.standalone`), the chat's info button passes `.fromChat`,
  `EventLoaderView` hands it to the detail, and `EventPermissions` zeroes `canOpenChat` for `.fromChat` — the
  groups' `GroupDetailContext` recipe (`EventPermissionsTests.aDetailReachedFromItsChatOffersNoChat`; the
  info-button walk asserts the absent button). (2) The join's room sync raced a quick Leave (and the leave's
  reload a re-Join): both re-check `event.participates` after their awaits before touching Mine
  (`EventDetailRoomTests.aLeaveDuringTheJoinsRoomSyncKeepsTheRoomOutOfMine`,
  `aJoinThatLandedDuringTheLeavesReloadKeepsTheRoom`, ordered with the fakes' `RequestHold`s). (3) `RoomChatOpener`
  replaced Mine's held copy wholesale and bumped the change tracker for a mere open (Discover re-searched): it now
  adds only when Mine lacks the room (`openChatLeavesAHeldRoomUntouchedAndRecordsNoChange`). (4) The pre-backfill
  "no room" refusal logged at error: `openChat` runs through its own gate whose expected refusal is
  `.eventChatUnavailable`, logged at warning (`openChatRemapsAMissingRoomToTheEventsChatCopy` pins the level).
  (5) `EventLoaderView` titles its loading and gone states with the destination's name (the loaded detail keeps
  its own look). (6) `MockEventInviteRepository` now refuses in Laurel's order — invitee existence, already
  joined, then the start — and its candidates answer for a started event (`aStartedEventRefusesInvites`).

- **`EventScope.past` (2026-11-25).** The caller's games that have started, the latest first, for Profile's Activity screen alone (`profile-and-feedback.md` the same day): wire `scope=past` with never a position, snapshot name
  `events-past` (no list view model takes the scope, so nothing writes one), and `.past` inert in
  `EventListViewModel.add` and `listsByStart` (a game just created or joined is never history). The mock serves
  `MockEventFixtures.pastGames(now:)` plus any held started game, so the feed, the rooms and the other scopes stay
  untouched.

- **The filter reworked (2026-11-26, on the user's "add number of attendees, time of a day, make distance a slide bar
  5-150 km, remove price").** `EventFilter` lost `maxPrice` (and with it the sheet's price section, `applyTypedCap`,
  the `filter-free-only`/`filter-max-price`/`filter-price-currency` identifiers, the Max price/Any (price)/Free
  only/Any catalog keys and `EventListViewModel`'s `currencyCode` closure — `matches(_:from:)` now) and gained
  `minAttendees: Int?` (chips over `AppConfig.Events.filterAttendeeChoices` 2/5/10/20, one floor at a time, judged on
  `participantCount`) and `timesOfDay: Set<TimeOfDay>` (multi-select morning/afternoon/evening chips; buckets split at
  `afternoonStartHour` 12 and `eveningStartHour` 18 in the user's calendar, `TimeOfDay.of(_:calendar:)`). Distance
  became a `Slider` over `filterRadiusRangeKilometers` 5...150 in 5 km steps (the app's first slider; value labelled
  via `roadText()`, accent tint from the sheet): there is no "Any" any more, a kept `nil` radius draws at the far end
  until moved, and `.everything` still lifts it for the lists without a filter button. Persistence keeps the new
  criteria (times as raw strings, unknown dropped); `FilterSummary` sends `minAttendees`/`timesOfDay` instead of
  `hasMaxPrice`, and Laurel's `FilterSummaryDto` tolerates old builds (`hasMaxPrice` nullable) while validating the
  new fields — **deploy Laurel before this build goes live** or `filter_applied` batches 400. Tests reworked across
  `EventFilterTests` (attendee floor, time buckets and boundaries), `EventFilterStoreTests` (new persisted shape,
  unknown time dropped), `EventListFilteringTests`, `InteractionTests`; UI smoke tests narrow by `filter-attendees-20`
  where "Free only" used to, and the Profile currency test ends at the wizard's field. The new catalog keys owe a
  native read.

- **The filter's type wall folded (2026-11-26, later the same day, on the user's "do we hide most of the event types
  by default by analogy with event creation?").** The filter's type section is `EventTypeMultiCompactPicker` now:
  the creation picker's search + head-of-the-list + "See all" flow (`EventTypeChipSubset.visible`, generalized to a
  `Set` with a delegating single-select overload), multi-select, led by the "Any type" chip; selected known types
  join the collapsed head in the known order, so a choice never hides. New identifiers `filter-type-search` and
  `filter-type-expand`; no new copy (See all, the search placeholder and the no-match line are the creation ones).
  The two filter smoke tests pass unchanged: football and tennis both sit in the head of the list.

- **The filter's fold got a way back, and the expand stopped jumping (2026-11-26, the user's bug round).**
  `EventTypeChipSubset.Visible` gained `showsCollapser`: once expanded, the trailing chip turns into "Show less"
  (`AppBranding.Groups.showLess`, the same `filter-type-expand` / `draft-type-expand` identifiers) and folds the wall
  back; a search still offers neither control. Both toggles run through `withoutAnimation` (`Core/UI/Layout`): the
  user saw "See all" after a small scroll slide the default chips around while the new rows landed at once, so the
  swap is one frame now — the same fix as Activity's fold (not enough on the phone; superseded the same evening,
  see below). "Open spots only" carries a footnote
  (`Filter.openSpotsFootnote`, "Hides games that are already full"). `SportEvent.fixture` starts an hour ahead now,
  since `Participation` judges the start (a fixture at `.now` would read as begun). Tests:
  `EventTypeChipSubsetTests`, the edit-form picker walk folds back (`LilyEventEditTests`), and
  `testMapStaysWhenTheFilterHidesEveryGame` expands and folds the filter's wall. The two new keys owe a native read.

- **The type fold stopped resizing a Form row (2026-11-26, evening, from the owner's phone recording).** The phone
  still slid the four top chips in from mid-list for about half a second after See all, while the new chips popped in
  at once; the simulator showed a one-frame swap even with the same small scroll first, so it could not reproduce it.
  The cause is the `Form` row resizing: the cell's content is re-placed as the row grows, whatever the transaction
  says. An explicit `.smooth` animation was tried and made it worse on the simulator (the head chips travelled and
  the collapse blanked the wall), so each compact picker is now two rows: the first (search plus the head and the
  selection) keeps its height through a fold — See all stays in it hidden (`EventTypeChips.expanderHidden`, no
  identifier) and its composition is pinned to the selection at the unfold, so a pick in the wall moves nothing — and
  the rest of the list is a second row inserted under it (`EventTypeChipSubset.Visible.rest`), pulled up over the
  first row's `Spacing.md` bottom inset so the wall reads as one flow. The edit form's picker carries its own caption
  now, since a wrapping `CaptionedControl` would fuse the two rows back into one. Evidence: the simulator films of
  the old swap, of the explicit animation and of the two rows (`/tmp/ownervid`), one-frame expand and fold in the
  last; `EventTypeChipSubsetTests.expandedKeepsTheFirstRowAndListsTheRestUnderIt`, the edit-form walk and
  `testMapStaysWhenTheFilterHidesEveryGame` green. The phone has to confirm it: the simulator never showed the slide.

- **The seam hack clipped on the device (2026-11-27, owner report on the two-row fold).** The rest row was pulled up
  over the head row's bottom inset with negative padding; the simulator let the overdraw through, the device's cell
  clipped it — the rest's first chip line was cut away and the missing line read as a gap splitting the list in two.
  Replaced with flush insets: the head row's bottom and the rest row's top are zero while unfolded, nothing draws
  outside its own row, so there is nothing left for a cell to clip. Lesson for this file: a `Form` cell clips its
  content on the device but not reliably on the simulator — never draw row content outside the row.

- **The two-row fold replaced by one identity-folding row (2026-11-27, owner's iPhone 15 Pro Max report: the two rows
  drew as two separate components, See all blinked and lagged the fold, and it should not look like a type chip).**
  Each compact picker is one `Form` row again, one flow (`Visible.types + rest`, the head pinned at the unfold so a
  pick in the rest moves no chip), and the fold changes the row's identity (`.id(expanded)` inside `withoutAnimation`):
  the `Form` replaces the cell at its new height in one non-animated update instead of self-size-animating it — one
  cell cannot seam, clip against a neighbour, or update in two passes. The toggle is `TypeFoldToggle` now: secondary
  text beside an accent chevron (down for See all, up for Show less, `DesignTokens.Symbols.chevronDown/Up`), a
  chip-sized hit area but no capsule. Evidence: simulator film `/tmp/ownervid/onerow.mov` — the expand and the fold
  are each a single frame (93.94 s and 99.59 s, scene scan) — stills of all four states, the edit-form walk, both
  filter smoke tests and the unit gate green. The phone check is still the decisive one.

- **The "+" menu's dismissal stopped flashing red (2026-11-27, owner report).** Tapping outside the open create menu
  turned the whole three-item platter accent-red at full size before it shrank back into the circle; opening was
  smooth. Cause: `.menuStyle(.button)` on the `Menu` under `lilyFloatingActionButton()`'s `.glassProminent` +
  accent tint — at dismissal the platter adopts the button's prominent tint first, then morphs. Fix: the automatic
  menu style (the one-line override removed); the menu now crossfades out in place while the red circle fades back.
  The simulator reproduced this one faithfully: the baseline film shows the red wash (`/tmp/ownervid/menu-dismiss.png`
  strip), the fixed film none (`v1-dismiss.png`), open unchanged. The attach menu and the match sheet keep
  `.menuStyle(.button)`: their buttons are glass-tinted, so the wash is invisible there.
- 2026-11-27 — Event detail redesigned (the dated entry in `design-and-ui.md`): the header caption owns the date and "Until …", so `EventFactsCard` lost its time row and gained the "Hosted in" line; the People card's Hosting/Going rows push `EventPeopleView` (participants split by `isHost`; `showsParticipants` unchanged, so guests get rows without names or links, and the Going count is the event's own `participantCount`, right before the roster answers); About merges the description and "Looking for"; join/leave/hosting moved into the pinned bar; the detail now sets `navigationTitle`, so the name rides the bar when scrolled. The intro's detail miniature draws the same header.
- 2026-11-28 — The People card is one row (`design-and-ui.md`, same date): "Hosted by <host>" over "%lld going" (the count excludes the host), the host's circle leading the stack; Join and Leave act without the spinner.
- 2026-11-28 — A filter kept by a build from before the 2026-11-26 rework failed to decode (`timesOfDay` was a new
  required key) and silently reset to defaults; `PersistedEventFilter` now defaults the missing key in a hand-written
  `init(from:)`, so the kept types, radius, level and open-spots choice survive the update. Found twice by review.
- 2026-11-28, later — The detail's capacity is the sliding `CapacityPanel` (the thin bar read as plain text) and the hosting group is its own `HostedInCard` under the facts (`design-and-ui.md`, same date); the avatar stack lost its dark rim and one-tap buttons no longer dim while a request runs.

- **The map's card hides at once and changes pins as a whole (2026-12-04, owner report: "a small delay between I
  press on any part of the map and the event info hides", "switching between events on the map is not very
  smooth").** Measured on the simulator with timestamps logged from the app: MapKit cleared (and set)
  `Map(selection:)` 0.53 to 0.6 s after the finger lifted, because it first rules out a double-tap zoom. A SwiftUI
  `onTapGesture` on the `Map` waited the same, so it was no fix. A UIKit `UITapGestureRecognizer` attached through
  `UIGestureRecognizerRepresentable` and recognising beside the map's own fires as the finger lifts (same
  millisecond as a `DragGesture(minimumDistance: 0)`'s end in a probe that logged both), so the map now hears its
  own taps with `MapTapGesture` and clears the selection itself. A first version read the tap off a
  `DragGesture(minimumDistance: 0)`; the review turned it down: it judged only the end displacement, and a real
  two-finger pinch, whose fingers land apart in time, might have read as a tap. The recognizer is a tap by UIKit's
  rules instead. (Corrected 2026-12-04, later: UIKit's rules were too loose for a map. Its tap recognizer forgave
  a finger a 36 pt drag and reported a tap on bare map, which dropped the panel under a short pan, though not a
  50 pt one; the recognizer is now the app's own `MapTapRecognizer`, which fails once the finger has travelled
  more than `mapTapSlop`, 10 pt (the token renamed `tapSlop` 2026-12-04, round 4). See "Tournaments stand on the
  Explore map" below.)
  Not every tap may clear at once. MapKit selects a pin from more than the pin: probes that tapped grids of points
  around pins, with the app's own handling off (`reviews/2026-12-04-corrections/map/probe-mapkit-hit-zone.txt`),
  found it selecting 38 pt either side of the 40 pt pin's centre but not 42, 58 pt above its anchor but not 60,
  and on the title it writes under the pin: a one-line title (19 characters) down to 30 pt under the anchor but
  not 34, and 50 pt either side of the centre but not 60; a 41-character title wraps to two lines, down to 36 but
  not 44, and 60 pt either side but not 80. (Points probed past the screen's edge beside "Hills ride" are no
  evidence; XCUITest clamps them.) Neither the margin nor the title is in the view tree, so
  `MapTap.isClearOfPins` holds their room as three tokens (`mapPinTapMargin` 20 around the pin at its selected
  size, `mapPinTitleWidth` 170, `mapPinTitleHeight` 44), and a tap inside is left to MapKit, half a second late
  as before: clearing there at once made the card hide and come back when MapKit then selected the
  pin (seen in a scratch test), and selecting there ourselves would be wrong wherever the room is a guess (review).
  (Superseded 2026-12-04, later: the map answers every tap itself through `MapTap.pin(at:pins:)`, a tap on a pin,
  on its title or in its margin included; `isClearOfPins` and the pin's own tap are gone and nothing is left to
  MapKit. The zones still follow the measurements above: the margin stays 20, and the title's room, one 170 by 44
  rectangle for every pin here, is reckoned from each title's length (`mapPinTitleWidth` is gone). See
  "Tournaments stand on the Explore map" below.)
  A touch on a map control is refused by the recognizer's delegate (`MapTapGesture.isOnAControl`: a `UIControl`,
  or one of MapKit's controls by name, since their headers declare plain views); without that the location button
  hid the card, which MapKit never did. Trade-offs, accepted: the first tap of a double-tap zoom hides the card;
  and on a dense map the reserved rooms of neighbouring pins merge (a title's room is reserved even where MapKit
  hides the title), so a tap between close pins still waits for MapKit. The mock's nine pins at the opening zoom
  are such a cluster; real data spreads wider. To judge on the phone with the Gdańsk data. (Superseded 2026-12-04,
  later: no tap waits for MapKit any more; where the zones of close pins overlap, a pin's body takes the tap
  before a title and a title before a margin, the nearest pin among equals, at once. The first tap of a
  double-tap zoom on or near a pin now selects it.)
  The switch: 60 fps frames of a pin-to-pin change showed one card's words dissolving into the other's while the
  card changed height. The cards of a stack now carry `.id(stack.id)`, so another pin's replace them as a whole:
  the new ones rise in, the old fade where they stand in 0.1 s (`Duration.mapCardLeave`), which is also how a
  tap on the map hides them. `EventMapCardList` lost its scroll reset on a new stack; the fresh identity does it.
  (Later the same day the cards became one pull-up panel, which keeps the `.id(stack.id)`, the rise and the 0.1 s
  fade; the token is `Duration.mapPanelLeave` now. See the next entry.)
  The pins snapped between their two looks in one frame, since the map draws annotations outside the screen's
  animation; `EventMapPin` now animates its selection on an animation the map hands it (`nil` under Reduce Motion;
  handed rather than read from the environment inside the annotation, where it was not verified to arrive).
  Evidence: frames cut from simulator recordings (`reviews/2026-12-04-corrections/map/`), `MapTapTests`,
  `MapTapGestureTests` (the control filter), `LilySmokeTests.testATapOnTheMapHidesTheSelectedCard` (the card hides
  on a tap and on the first tap of a double tap, which MapKit alone never does, and stays through its own tap, a
  tap on the pin's title, a pan and a pinch, both of which must also move the map; with the clear disabled the
  test fails at the double tap) (the card's own tap left the test later the same day: a tap on the panel's words
  pulls it up, see the next entry) (2026-12-04, later: `MapTapTests` was rewritten for `pin(at:pins:)`, and the
  UI test walks "Hills ride" on a zoomed-in map instead of the one football pin the filter left; a tap on the title
  now selects the pin the title belongs to, at once, so the panel stays as before). The location button keeping the
  card was run once on the simulator and is not in
  the test: the button asks Core Location, which a test run does not own. A UI test cannot read the speed; the measurement above
  stands for it. Not checked on the phone (iOS 27; the simulator is 26.5), where a real pinch and rotation with a
  card up are the things to try.
- **The selected pin pulls up a panel (2026-12-04, later the same day; the owner's choice among four rendered
  designs).** After the tap fix above, the owner was shown four rendered designs for the selected pin's card: a
  richer card, a carousel, a pull-up panel and a callout on the pin (screenshots in
  `reviews/2026-12-04-corrections/map-card-options/`). The owner chose the pull-up panel, with Join or Leave,
  Directions and Invite on it, and asked for tournaments on the map too. Tournaments are not in this change; they
  follow as a second step. (Done 2026-12-04, later: the next entry.)
  The panel. `PullUpPanel` (`Core/UI/Components`) is a glass panel (`lilyGlass`, corners `mapPanelRadius` 28) on
  the map's bottom edge with two heights: a grabber, the `summary` and the `actions` at rest, the `details` between
  them while `isExpanded`. The grabber, a button labelled "Show details" or "Hide details" for those who cannot
  drag, toggles it. The panel itself takes no tap: what a tap on the words does is the content's to say, through
  `pullUpPanelTap(isExpanded:)`, so a control that is disabled never passes its tap on to the panel (2026-12-04,
  round 4: `pullUpPanelTap(isExpanded:isEnabled:)`, and the panel takes `hasDetails`; one with nothing to pull up
  has one height, a grabber that is a mark only and no tap; see "The selected pin stays on top" below). A drag is
  read by `PullUpPanelDrag` (`Core/UI/Layout`, pure): past `mapPanelDragThreshold` (40 pt; the gesture starts after
  `mapPanelDragSlop`, 12) a drag up pulls a resting panel up, a drag down folds a pulled-up one and sends a
  resting one away (`onDismiss`); short of it nothing changes. A flick counts for where it was headed, not only
  where it got (`settledTravel(travel:predicted:)`, the predicted end when that is the further of the two).
  Meanwhile a resting panel goes down with the finger and every other drag only leans on it
  (`mapPanelDragResistance`, 0.2 of the travel); a panel sent away stays where the finger left it and fades there.
  The moves are `.snappy(Duration.normal)`, cuts under Reduce Motion (`\.motion`). `ViewThatFits(in: .vertical)`
  falls back to a variant whose words (the summary and the details) scroll above the actions when the map is too
  short for the panel, which the largest type sizes need; a panel that fits takes the drag anywhere on it, one
  whose words scroll leaves the drag over them to the scrolling and takes it on the grabber alone (on the
  grabber and the actions row since 2026-12-10). The tokens
  are in `DesignTokens+MapPanel.swift`, the parts in `MapPanelParts.swift`: `MapPanelHeader` (the sport mark, the
  title over one line on who is behind it, the close button), `MapPanelFactRow` and `MapPanelFact` (an accent
  glyph, the fact in ink and a quieter detail trailing; at accessibility sizes the detail goes under the words and
  both wrap), `MapPanelChip` (ink on a faint ink wash, since glass on the panel's glass reads muddy) and
  `MapPanelPager`. (2026-12-04, later: also `MapPanelFillRow` and `MapPanelPageLink`, the spots row and the row to
  the event's page, and in `MapPanelActions.swift` `MapPanelStartFact`, `MapPanelDescription`, `MapPanelNotice`
  and `MapPanelSideActions`, all taken out of `EventMapPanelPage` as they were drawn, for the tournament's page to
  share.) (2026-12-04, round 4: `MapPanelPageLink` lost the host's avatar and line and stands in the panel's foot,
  `MapPanelFoot` in `MapPanelActions.swift`; below.)
  The event in it. `EventMapPanel` shows one event of the selected `EventMapStack` at a time. A spot with several
  gets a pager above the heading (the place, "2 of 3", previous and next), not a list; each event's page carries
  `.id(event.id)`, so one event's join never shows on its neighbour, while the pulled-up state is the panel's and
  survives a step. The panel keeps the event on the page by its id (`shownID`), so a reload that reorders the
  spot's events does not change the page under the reader; it shows the first event until a step is taken, and
  again when the one shown has left the spot. A tap on the heading and the facts, or on the details, pulls the
  panel up or folds it; the pager, the actions and the link to the event's page keep their own taps.
  (2026-12-04, later: the stack's members are `entries: [MapEntry]`, games and tournaments, where it held `events`;
  `shownID` is a `MapEntry.ID` and every page is keyed by it; the panel is `EventMapPanel(stack:events:host:
  onDismiss:)`, its list parameter renamed from `listing`; and the page's `Chrome` is the shared `MapPanelChrome`.)
  `EventMapPanelPage` draws the heading (the title over "Hosted by …", or over the group and the
  host), the start in the app's one date-time style with the relative start trailing, the place with the distance,
  and the spots with a short `CapacityMeter` beside the price and the level as chips (on a row of their own where
  one line cannot hold both); pulled up, a rule, the description (up to 4 lines), "Looking for" (up to 2) and a row
  that pushes the event's page (`NavigationLink(value:)`, "Event page", in `PressFeedbackButtonStyle`) (superseded
  2026-12-04, round 4: the row left the details for the panel's foot, where it stands at rest too; below). The
  actions are the main control, Directions (`EventLocation.openInMaps()`, now in
  `Features/Events/Services/EventLocation+Maps.swift` and shared with `EventLocationMap`, which lost its private
  copy) and, while `permissions.canInvite`, Invite.
  The rules are the detail's. The page owns an `EventDetailViewModel` made through
  `dependencies.makeEventDetailViewModel(for:onChange: listing.replace)`, so a join or a leave from the panel is
  the detail's write (the same refusals, read-back, room sync and reminder offer) and reaches the list behind
  through `replace`. The other way, `.onChange(of: event)` hands the list's newer copy (a join made on the event's
  own page, a reload) to `EventDetailViewModel.show(_:)`, which takes it without calling `onChange`: the list is
  not told about its own copy, and another event's copy is ignored. What the main control offers is
  `EventPanelAction` (`EventDetailViewModel.panelAction`): the detail's `Participation`, plus `.signIn` for a guest
  on an upcoming game with room, and `.none` where there is nothing to offer (a started game for anyone but its
  host, a guest on a full game).
  The screen around it. `EventsMapView` takes `(viewModel:isPanelUp:host:)`; `trailingInset` is gone. The panel is
  full width on a phone (`mapPanelMargin`, 8, from the sides) and at most `mapPanelMaxWidth` (420) at the bottom
  leading corner on a regular width. The `.id(stack.id)`, the rise and the 0.1 s fade are the cards' (the token
  renamed `Duration.mapPanelLeave`), so another pin's panel starts at rest on its first event. The map reports
  `isPanelUp` through `onChange(of: selectedStack != nil, initial: true)`, clears it on disappear and says it
  again on appear, because a page pushed over the map makes it disappear with its selection kept.
  `EventsMapHost` carries what the panel needs from the screen: the dependencies and `present: (ExploreSheet) ->
  Void` (2026-12-04, later: and `tournaments`, Explore's list of them). `EventListView` keeps `isMapPanelUp` and
  takes the "+" out of the tree, on an opacity transition, while
  the map is the whole content, its panel is up and the width is compact (`hidesCreateButton`): on a phone the
  panel stands where the "+" floats. (Superseded 2026-12-04, round 4: the "+" stays in the tree and fades by its
  opacity, taking no touch meanwhile; the condition is unchanged. Below.) (Superseded 2026-12-05, round 5: the
  map reports `panelReach`, how far up its panel reaches, where it reported `isPanelUp`; `EventListView` keeps
  `mapPanelReach` in place of `isMapPanelUp`, `hidesCreateButton` is gone, and the "+" rides above the panel
  instead of leaving. The last entry of this file.) On a regular width the panel is a
  column at the leading edge and the two
  never meet, so the "+" stays; on a wide window it is over the content column, not the map pane.
  `presentFromMap(_:)` guards the screen's one sheet slot (nothing while a sheet is up, and never the wizard,
  whose model only the "+" makes), logs "Guest asked to join from the map; showing sign-in" at info under `.auth`
  and presents; `ExploreSheet` gained `.inviteToEvent(id)`, for which `sheetContent(for:)` draws
  `InvitePeopleSheet` over `makeEventInvitePeopleViewModel(for:)` (2026-12-04, later: and
  `.inviteToTournament(id)`, the same sheet over `makeTournamentInvitePeopleViewModel(for:)`).
  Deleted: `EventMapCardList`, `EventPreviewCard`, `MapCardListEdges` and `MapCardListEdgesTests`; the tokens
  `mapCardMarkSize`, `mapCardMeterWidth`, `mapCardTitleLines`, `mapCardListFade`, `mapCardVisibleShare`,
  `mapCardListUnmeasuredHeight`, `mapCardEdgeSlack`, `mapMorePillEntryScale`, `mapSelectedCardWidth`,
  `mapCardListMaxHeight`, `floatingButtonFootprint`, `accessibilityPreviewLines`, `Opacity.mapCardCapsuleFill`,
  `Opacity.mapPanelCardWash` and `Symbols.moreBelow`; the copy `Events.eventsHere(_:)` and `Events.moreBelow(_:)`
  with the catalog keys "%lld events here" and "+%lld more". New strings, in seven languages: "Event page", "Show
  details", "Hide details", "%lld of %lld" and the role keys "Next (here)" and "Previous (here)" (English "Next"
  and "Previous"). New identifiers: `map-panel-grabber`, `map-panel-close`, `map-panel-page`, `map-panel-primary`,
  `map-panel-directions`, `map-panel-invite`; `map-selected-card` now names the panel's container, which a UI test
  finds among `app.otherElements`, no longer a button.
  Tests: `EventPanelActionTests` (a signed-in caller gets the detail's offers, a guest the join that leads to
  sign-in, a guest on a full game and anyone but the host on a started one nothing; through the view model, `show`
  takes the list's copy without telling the list and ignores another event's), `PullUpPanelDragTests` (up, down,
  short of the threshold, a flick, how far the panel follows), and
  `CreateIntentPolicyTests.anIntentOverAnOpenSheetIsConsumedWithoutPresenting` now counts the invite sheet among
  the open sheets. UI, in `LilySmokeTests+Map`:
  `testATapOnTheMapHidesTheSelectedCard` (the same walk over the panel, without the card's own tap),
  `testTheMapPanelPullsUpAndSendsAGuestToSignIn` (the "+" leaves and comes back, the grabber shows "Looking for"
  and the page link, the link opens the event and Back returns to the pulled-up panel with the "+" still away,
  Join leads to sign-in, the close button sends the panel away), `testTheMapPanelFollowsADrag` (a drag up by the
  heading pulls the panel up, a drag down folds it, a tap on its words pulls it up again, the grabber folds it,
  and a drag down from rest sends it away) and `testTheMapPanelJoinsLeavesAndInvites` (signed in: Join turns into
  Leave and "3 spots left" into "2 spots left", Invite appears once joined and opens the invite sheet, Leave
  turns back into Join); `LilySmokeTests.testMapSelectedCardStaysAboveTheTabBar` measures the panel against the
  tab bar. The tests in `LilySmokeTests+Map` ask for a pin as `app.otherElements[title]` (`mapPin`), because the
  panel's heading carries the same words as text. No test pins the new log line. (2026-12-04, later: the first
  three of these walk "Hills ride" on a zoomed-in map, since a tournament's pin now stands half over "Sunset
  5-a-side"; the pulled-up panel is known by that game's description, "60 km with two proper climbs", not by
  "Looking for", which it does not state, and the tap on the panel's words lands on its place, "Old Mill Car
  Park".) (2026-12-04, round 4: the page link is on the panel at rest, so only the description tells it pulled
  up; the "+" is asked whether a touch reaches it, not whether it exists; and two new tests walk a panel with
  nothing to pull up and the map's "Legal" link. Below.) (2026-12-05, round 5: the "+" is asked to stand above
  the panel and close over it, at rest, pulled up and back from the event's page, to be back in its resting frame
  once the panel is closed, and to ride above the panel of the pin selected again. The last entry of this file.)
  Evidence: screenshots from the iPhone 17 Pro and iPad Pro 13-inch simulators (iOS 26.5) under
  `reviews/2026-12-04-corrections/map-panel/`: `phone-guest-rest-open-user-rest-joined.png`,
  `pager-and-ax-before-scroll.png` (the pager on a spot with two events, captured with the mock feed temporarily at
  12 events, since the mock's nine share no spot; and the AX XXXL overflow before the scrolling variant),
  `ax-xxxl-rest-open.png`, `s-ipad-rest.png`, `s-ipad-open.png`.
  Decisions made in the implementation, which the owner has not seen yet: a tap on the panel's words pulls it up
  rather than opening the event (the event's page is one row inside the pulled-up panel; since round 4 of the same
  day, on the owner's ask, a capsule in the panel's foot at rest too); a guest is offered Join,
  which leads to sign-in (the detail shows a guest no control); a full game shows the disabled "Event is full" to
  a signed-in caller who is not in, and no main control to a guest; the host sees "You host this event" in place
  of the main control; several events on one spot are a pager, not a list; on a phone the "+" leaves while the
  panel is up (superseded 2026-12-05, round 5: the owner, shown three options, chose the "+" riding above the
  panel); the date is the app's one date-time style, with the year.
  Open: not checked on the phone (iOS 27; the simulator is 26.5); no film of the drag was taken; the new strings
  owe a native read in ru, es, fr, uk, pl and pt; tournaments on the map are the next step (done 2026-12-04,
  later: the next entry); the leave from the
  panel asks for no confirmation, like the detail's.
  Review of the panel (2026-12-04, same day) and what it changed: the "+" came back over the panel after a page
  pushed from it was popped (`isPanelUp` is written again in `onAppear`; the UI test asserts it) (2026-12-05:
  `panelReach` is told on change only and not taken back when the map disappears, so the "+" stays above the
  panel through the push and the pop; the test asserts it there); the
  pager follows
  the shown event's id, not a position, so a reload that reorders a spot cannot change the page under the user;
  the panel's drag is measured on the screen (`coordinateSpace: .global`), since in the panel's own space a finger
  carrying the panel down has not travelled and the drag never dismissed (`testTheMapPanelFollowsADrag` failed on
  it first); a deleted host is named by `Tombstone.displayName`, as on the detail. Left open, known: with "Open
  spots only" on, taking the last spot drops the event from the map, and its panel with it, as the answer lands;
  a list load already out when a join lands can put the pre-join copy back on the panel until the next reload
  (`show`); a join from the panel also loads the roster the panel never shows (one GET, the detail's own
  `update`). The final tree's look: `reviews/2026-12-04-corrections/map-panel/final-rest-open.png`.
- **Tournaments stand on the Explore map, and the map answers every tap itself (2026-12-04, later; the owner asked
  for tournaments on the map when choosing the panel).** Two parts; the second was forced by the first.
  Tournaments on the map. `MapEntry` (`Features/Events/Models`) is what a pin stands for: `.event(SportEvent)` or
  `.tournament(Tournament)`, with an `id` unique across both kinds ("event:<id>", "tournament:<id>": a game and a
  tournament are different rows and may share an id), the `location`, the `title` (a tournament's name) and the
  pin's `symbolName`: the sport for a game, the trophy (`Symbols.tournament`) for a tournament, so the two are
  told apart on the map. `EventMapStack` holds `entries: [MapEntry]` (`events` before) and `stacks(of:)` takes
  entries, by the same 11 m rule: a game and a tournament at one venue share a pin labelled with the place, and a
  pin wears the glyph of its first member. The map's entries are the events the filter leaves (`visibleEvents`),
  then `host.tournaments?.visibleTournaments`. `EventsMapHost.tournaments` is Explore's own list
  (`dependencies.lists.exploreTournaments`: the public tournaments in registration, what the carousel shows), set
  in `EventListView.mapHost` and `nil` while `AppConfig.FeatureFlags.tournaments` is off. The map asks the
  backend for nothing new: the shell and the Explore tab load that list as before. The events filter does not
  narrow tournaments; its criteria are the games' own. `EventMapPin` takes the glyph, not the type
  (`EventMapPin(symbolName:isSelected:count:selectionAnimation:)`), and `EventLocationMap` hands it
  `event.type.symbolName`.
  The panel. `EventMapPanel(stack:events:host:onDismiss:)` pages over the entries (`shownID` is a `MapEntry.ID`,
  and each page is keyed `.id(entry.id)`) and draws a game as before and a tournament as `TournamentMapPanelPage`
  (`Features/Tournaments/Views`), over the same `PullUpPanel`. What a page takes from the panel is
  `MapPanelChrome` (the host, `onDismiss`, the pager; `EventMapPanelPage.Chrome` before), and what both pages draw
  alike moved to `Core/UI/Components`: `MapPanelFillRow` (the meter, the words, and chips beside them or under
  them) and `MapPanelPageLink` (the row to the page) in `MapPanelParts.swift`; `MapPanelStartFact` (the start
  with how soon), `MapPanelDescription` (the rule and the description under it), `MapPanelNotice` (a line in
  place of the main control) and `MapPanelSideActions` (Directions, and Invite for a caller who may) in the new
  `MapPanelActions.swift`. The tournament's page at rest: the sport's mark, the name over "Organised by …" (or
  over the group and the organiser), the start with how soon, the place with how far, and the entries ("0 of 8
  players", "4 of 8 teams") behind a `CapacityMeter`, with the format and, for teams, "Teams of 5" as chips, on a
  row of their own under the trophy glyph where one line cannot hold both. Pulled up: a rule, the description (up
  to 4 lines), "Registration closes" with its date when one is set, and the row "Tournament page" that pushes the
  tournament's `TournamentDestination` (superseded 2026-12-04, round 4: the row stands in the panel's foot, at
  rest too; below). The actions: the main control, Directions and, while
  `permissions.canInvite` (the organiser or an entrant while registration is open), Invite, which asks the host
  for `ExploreSheet.inviteToTournament(id)`; `sheetContent(for:)` draws `InvitePeopleSheet` over
  `makeTournamentInvitePeopleViewModel(for:)`.
  The rules are the detail's, folded for a panel with no sheets of its own. The page owns a
  `TournamentDetailViewModel` made through `makeTournamentDetailViewModel(for: tournament.destination, onChange:
  listing.replace)`; it starts from the list's copy, or from the session's cached detail when that is as new, and
  fetches nothing until a write. What the main control offers is `TournamentPanelAction`
  (`TournamentDetailViewModel.panelAction`), `TournamentParticipation` case by case: `.join`, an individual's
  one-tap "Join tournament" (the detail's `join()`); `.team`, "Join with your team" as a link to the tournament's
  page, where the team's name is asked for; `.entered`, the line "You're in", for the detail's `leave` and
  `entered` alike, since a leave is confirmed on the page and stays there; `.full`, the disabled "Tournament is
  full"; `.closed`, the line "Registration closed"; `.signIn`, for a guest on a tournament that takes entries and
  has room, the same "Join tournament" leading to sign-in (through `presentFromMap`, so the same log line as a
  game's); `.none` for a guest otherwise. A join from the panel is the detail's write, so its answer reaches the
  list through `replace`. The other way, `.onChange(of: tournament)` hands the list's newer copy to
  `TournamentDetailViewModel.show(_:)`, new and the twin of the event's: it takes the copy without calling
  `onChange`, keeps the entries, matches and standings loaded under it, and ignores another tournament's copy.
  And so that an entry made on the tournament's own page reaches the panel, `EventListView` passes
  `onTournamentChange: dependencies.lists.exploreTournaments.replace` to `groupDestinations`: a detail pushed on
  Explore's stack hands its change straight to Explore's list, where the default only records a change for the
  lists to reload on, and the panel is right on the way back.
  A new tap model. With tournaments on the map the mock has pins that crowd: "Kickers Cup" stands half over
  "Sunset 5-a-side" even zoomed in, and at the opening zoom it is next to "Doubles, all levels". Two UI tests
  failed the same way: a tap on one pin showed its panel, and about half a second later the panel switched to the
  neighbour's. The pin's own `onTapGesture` had picked the pin under the finger at once, and MapKit's delayed
  report of the same tap (a deselection, then a selection) named another pin. The comment the tap fix left on
  that gesture, that MapKit's later write is of the same id and so a no-op, does not hold for crowded pins.
  Now the map answers every tap itself: `MapTapGesture` → `EventsMapView.answerTap(at:in:)` →
  `MapTap.pin(at:pins:)`, which names the stack of the pin the tap is for, or `nil` for bare map; the selection
  becomes that stack, or is cleared. `answerTap` hands it one `MapTap.Pin(id:anchor:titleLength:)` per stack: the
  stack's id, the point the pin stands on (its bottom centre, from `MapProxy.convert`) and the number of
  characters in its title. A pin takes a tap in three zones, ranked: its body (the square at the selected size,
  46 pt, about the pin's centre), then the title under it, then the margin `mapPinTapMargin` (20 pt) around the
  body. The title is not in the view tree, so its room is reckoned from its length: `mapPinTitleCharacterWidth`
  (6 pt) a character plus `mapPinTitlePadding` (16), no wider than `mapPinTitleMaxWidth` (170, where MapKit wraps
  a title), centred on the anchor, and `mapPinTitleHeight` (34) down from it, or `mapPinTitleTwoLineHeight` (44)
  for a title longer than `mapPinTitleWrapLength` (24 characters). Where the zones of several pins overlap the
  lower rank wins, a body before a neighbour's title and a title before a neighbour's margin, and of equals the
  pin whose centre is nearest, whatever the order they come in. The numbers follow the measurements of MapKit's
  own selection zone (`reviews/2026-12-04-corrections/map/probe-mapkit-hit-zone.txt`, in the tap fix above), so
  what selected a pin for MapKit still selects it, a visible title included; `mapPinTitleWidth` is
  gone. The pins' own `onTapGesture` and `MapTap.isClearOfPins` are gone and nothing is left to MapKit, so a tap
  on a title or in a margin selects at once, and the wait between close pins, an open point of the tap fix
  above, is gone. One exception: while the map cannot place any of its pins (`MapProxy.convert` answers for none
  though there are stacks), `answerTap` does nothing and the tap is MapKit's. (Superseded 2026-12-04, round 4:
  `answerTap` still does nothing then, but MapKit's selecting tap stands down for the app's recognizer, so that
  tap is answered by nobody.)
  (The rest of this paragraph, the echo guard, was removed 2026-12-04, round 4: `mapKitSelection`,
  `MapSelectionEcho` and `mapSelectionEchoSeconds` are gone, `Map(selection:)` takes `$selectedStackID` again and
  MapKit's selecting tap no longer runs after the app's. See "The selected pin stays on top" below.)
  `Map(selection:)` takes a binding, `mapKitSelection`, in place of the state: its setter drops what MapKit
  reports within `AppConfig.Events.mapSelectionEchoSeconds` (1 s) of a tap the map answered (`MapSelectionEcho`,
  in `Features/Events/Models`, held in `@State`: `tapAnswered(at:)`, `isEcho(at:)`), so a selection MapKit makes
  with no tap before it (VoiceOver activating an annotation) stands. Everything
  reported inside the window is the echo, not the first report alone, since MapKit reports a deselection and then
  a selection for one tap. The setter also ignores every deselection MapKit reports, whenever it comes (`guard
  let reported`): MapKit reports one as well when it is brought back in line with the map's own pick, and that
  would take the panel down. Nothing is lost by it, since the map clears the selection itself, on a tap on bare
  map, by the panel's close button or its drag down, and when the selected pin is gone (`onChange(of:
  stacks.map(\.id))`); MapKit is heard only when it selects a pin unasked. The guard was added while chasing a
  dropped panel and kept; the drop itself had another cause, the recognizer.
  The tap recognizer is the app's own. The UI test of this change pans the map by 36 pt with a panel up, and the
  panel dropped: the `UITapGestureRecognizer` of the tap fix had forgiven that travel and reported a tap on bare
  map. A 50 pt pan in `testATapOnTheMapHidesTheSelectedCard` was never forgiven, so UIKit's tolerance lies
  between the two, and a short drag of the map is not a tap. `MapTapGesture` now makes a `MapTapRecognizer` (a
  `UIGestureRecognizer` subclass in the same file): one finger, failed as soon as that finger has travelled more
  than `DesignTokens.Layout.mapTapSlop` (10 pt) from where it landed or a second finger joins, and recognised in
  `touchesEnded`, so still as the finger lifts. The control filter and the simultaneous recognition are the
  coordinator's, unchanged. (2026-12-04, round 4: the token is `DesignTokens.Layout.tapSlop`, shared with the text
  buttons' `TouchDownRecognizer`; the coordinator also makes MapKit's selecting tap wait for this recognizer to
  fail and leaves a touch on the map's "Legal" link to MapKit; and a cancelled touch fails the recognizer.)
  The model before the review of this change was narrower: a 14 pt margin, one fixed title room of 130 by 34 for
  every pin and the nearest centre alone, a touch target of the app's own choosing. The review put the zones back
  on the measurements, so that a visible title stays tappable, and added the ranks.
  Trade-offs, accepted: a tap in the margin beside a pin, or under it where a title could be, selects that pin
  rather than dismissing the panel, as it did for MapKit (the title's room is reserved whether or not MapKit
  shows the title); the room is reckoned by the character, not read from the drawn title, so its ends are
  approximate; a VoiceOver activation within a second of a touch tap is dropped (no longer, 2026-12-04, round 4:
  the window is gone); and the first tap of a
  double-tap zoom on or near a pin selects it (on bare map it still hides the panel).
  Tests: `MapTapTests`, rewritten for `pin(at:pins:)` (`onAPinOrAroundIt`; `onATitle`, as far as the title is
  long; `aLongTitle`, wider up to where MapKit wraps and then two lines tall; `bareMap`; `crowdedPins`, the
  nearest centre whatever the order; `bodyThenTitleThenMargin`, a pin standing on another's title keeps the tap
  on its body, and a title's end inside a neighbour's margin stays the title's); `MapSelectionEchoTests` (what
  MapKit reports within the window is the tap's echo, the deselection and the selection alike; a report with no
  tap before it, or one after the window, is MapKit's own; the latest tap is the one a report answers) (deleted
  2026-12-04, round 4, with the type);
  `EventMapStackTests` (new: a game and a tournament at one venue share a pin under the place and stay two
  entries though their rows share an id; a tournament alone is a pin under its name and the trophy);
  `TournamentPanelActionTests` (an individual joins and a team is sent to the page; an entrant is told so with
  registration open or closed; a full tournament and a closed one say so; a guest gets the join that leads to
  sign-in where they could enter, and nothing where nobody could; and `throughTheViewModel`: `panelAction`
  through the view model, and `show` taking the list's copy without telling the list, ignoring another
  tournament's and keeping what is loaded); `CreateIntentPolicyTests.anIntentOverAnOpenSheetIsConsumedWithoutPresenting`
  counts the tournament's invite sheet among the open sheets. `MapTapGestureTests` (the control filter) is
  unchanged; no unit test drives `MapTapRecognizer`, whose slop is held by the UI test's pan. UI, in
  `LilySmokeTests+Map`:
  `testTheMapPanelEntersATournament` (signed in, the map zoomed in: "Moabit Badminton Open" offers "Join
  tournament" at "0 of 8 players"; joined, the panel shows "1 of 8 players", "You're in" and Invite, which opens
  the invite sheet; "Kickers Cup", tapped on its side away from the game's pin it stands half over, offers "Join
  with your team"; no "Leave", the game's control, appears in the two seconds after; a 36 pt pan of the map then
  leaves the panel up and the cup's; and the control opens the tournament's page), and
  `testTheMapPanelJoinsLeavesAndInvites`, which had failed on the takeover and passes again; it keeps the tennis
  filter and "Doubles, all levels" at the opening zoom, where the tournaments' pins, which the filter leaves,
  stand beside it. The three other tests of the file zoom the map in (`zoomMapIn`, a pinch) and walk "Hills
  ride", which stands clear of every other pin.
  Evidence: screenshots from the iPhone 17 Pro simulator (iOS 26.5) under
  `reviews/2026-12-04-corrections/map-panel/`: `tournaments-map-default-zoom.png` (the opening zoom, the mock's
  pins in one cluster with a trophy among them), `tournament-badminton-open.png` (the Badminton Open's panel
  pulled up, before the join) and `tournaments-badminton-joined-kickers-sevens.png` (four frames: the Badminton
  Open at rest, then pulled up once joined; "Kickers Cup" selected under the red trophy pin with "Join with your
  team"; "Tempelhof Sevens" with "You're in").
  Open, known: after a dropped echo MapKit's own idea of the selection can differ from the app's. The app draws
  its own pick, a deselection MapKit reports later is ignored by the setter's guard, and a later update of the
  map has not been seen to disturb the pick (the UI test pans the map after the tap and the panel stays the
  cup's), but that is not ruled out on a phone. (Closed 2026-12-04, round 4: it did differ, on the simulator too,
  and MapKit's idea is what decides which of two overlapping pins is drawn on top; the echo guard is removed and
  MapKit's selecting tap stands down instead. See the next entry.) The evidence is the simulator's
  (iOS 26.5; the phone runs iOS 27), so the zones around a pin, the 10 pt slop of a tap and the second-long echo
  window (removed 2026-12-04, round 4), with VoiceOver too, are the things to try there. "Tournament page" owes a
  native read in ru, es, fr, uk, pl and pt.
- **The selected pin stays on top, the "+" fades in place, the way to the page stands at rest and Join morphs into
  Leave (2026-12-04, round 4 of the owner's corrections; four reports about the Explore map).** (The "+" fading
  in place superseded 2026-12-05, round 5: it rides above the panel; the next entry.) Each with its
  cause and its fix, as they stand after two reviews of the round. The evidence for all four is under
  `~/.claude/projects/<project>/reviews/2026-12-04-corrections/round4/`, from the simulator (iOS 26.5).
  The selected pin under its neighbour. The owner: with two overlapping pins, the unselected one was drawn over
  the selected one. Reproduced on the simulator. MapKit still ran its own single tap about 0.55 s after the
  app's, and when the annotation under that tap is already selected MapKit moves its selection on to the
  overlapping neighbour. The app dropped that report (`MapSelectionEcho`), so the panel stayed right, but
  MapKit's own selection, which decides which pin is drawn on top, was the neighbour: the open point the entry
  above ends on. The fix takes MapKit's selecting tap away instead of ignoring its answer.
  `MapTapGesture.Coordinator.gestureRecognizer(_:shouldBeRequiredToFailBy:)` answers
  `MapTapGesture.isMapSelectionTap(_:)`, so MapKit's selecting tap waits for the app's `MapTapRecognizer` to fail
  and a tap the app recognises is never answered by MapKit as well. With nothing left to drop, `MapSelectionEcho`,
  `MapSelectionEchoTests` and `AppConfig.Events.mapSelectionEchoSeconds` are deleted, and
  `Map(position:selection:)` takes the plain `$selectedStackID` binding again: MapKit learns the selection
  through it and draws the selected pin over its neighbours, and a selection it makes unasked (a pin activated
  through VoiceOver) still arrives, now with no second-long window in which it was lost. The setter's guard
  against MapKit's deselections went with the binding, so whatever MapKit reports reaches the state; a log stream
  showed it reporting no selection after a tap. While the map cannot place its pins `answerTap` still returns,
  and that tap is now answered by nobody.
  Which taps stand down. The first version of the rule made every one-tap, one-touch `UITapGestureRecognizer`
  inside the map wait, and the review found what that broke. MapKit's `_MKMapContentView` carries three such
  recognizers (probed on a real `MKMapView`, iOS 26.5): two whose delegate is the `MKMapView`, the selecting
  taps, and one whose delegate is `_MKOneHandedZoomGestureRecognizer`, which arms the one-handed zoom (a tap,
  then a drag). Making all three wait killed that zoom. `isMapSelectionTap` now answers true only for a single
  tap inside an `MKMapView` (`enclosingMap(of:)`) whose delegate is not itself a gesture recognizer. The negative
  form is on purpose: if a later iOS changes the selecting taps' delegate they still stand down, and the failure
  it risks instead is the milder one. The rule no longer reads the view the app's recognizer is on, since SwiftUI
  may not attach a representable's recognizer to a view. `MapTapRecognizer.touchesCancelled` now sets `.failed`,
  not `.cancelled`: failing is the only legal way out of `.possible` besides recognising.
  The "Legal" link. The same review found a second regression. MapKit answers a tap on its attribution label
  inside the selecting tap's handler, by where the tap fell; the label and the logo take no touches. With the
  selecting tap standing down the link was dead (`legal-link-regression-before-fix.log`: the new UI test failing
  on the unfixed tree). `Coordinator.gestureRecognizer(_:shouldReceive:)` now refuses a touch that lies on the
  map's furniture, with `DesignTokens.Layout.mapFurnitureMargin` (10 pt) around it
  (`MapTapGesture.isOnMapFurniture(at:in:)`): a direct subview of the enclosing `MKMapView` that takes no touches
  of its own, is visible and has a frame, which is the "Legal" link and the logo. The stack of the map's controls
  takes touches, so it is not furniture and the margin does not ring it: the controls stay the controls' own
  (`isOnAControl`), and a tap just beside one is the app's. The app's recognizer never receives a touch on the
  furniture, so MapKit alone answers there, half a second late as it always did.
  The "+" that blinked. The owner, from the phone (iOS 27): after a tap on bare map the "+" came back blinking,
  up in opacity, down, and up again. Not reproduced on the simulator, where the luminance of the "+" was
  monotonic both ways. The likely cause: the button was taken out of the tree and put back, and a
  glass button put back comes in with the system's own materialising over the app's fade. `EventListView` now
  keeps `CreateButton` in the tree and fades it: `opacity(hidesCreateButton ? 0 : 1)`,
  `allowsHitTesting(!hidesCreateButton)` and `.animation(.easeInOut(duration: DesignTokens.Duration.fast), value:
  hidesCreateButton)` on the button itself; the `.transition(.opacity)` and the `.zIndex(1)` left with the
  removal. `.accessibilityHidden(true)` does not take a SwiftUI `Menu` out of the accessibility tree, so the
  button is not hidden from it (creating is as valid with a panel up as without), and a UI test asks whether a
  touch reaches the "+", not whether it exists (`waitUntilNotHittable` and `staysNotHittable` in
  `lilyUITests/LilySmokeTests+Map.swift`). (Superseded 2026-12-05, round 5. The owner saw the blink again on this
  tree, and the phone's recording, cut frame by frame, showed the fade itself steady: the likely cause named here
  was not the cause. What blinks is the corner, where the panel's red Join and round Directions button leave and a
  round red "+" arrives a frame later. The "+" now rides above the panel and is never faded while it fits;
  `hidesCreateButton`, the opacity, `allowsHitTesting` and the animation on the button are gone from
  `EventListView`, and so are the two test helpers. The next entry.)
  The way to the page, at rest. The owner asked for a button that opens the full event page while an event is
  selected. `MapPanelPageLink(value:title:)` is now the page's name ("Event page", "Tournament page") in semibold
  caption ink on a faint ink wash capsule (`Opacity.mapPanelWash`) with the accent chevron, under the identifier
  `map-panel-page` as before. It stands in the panel's foot, at rest and pulled up alike, above the row of
  actions: `MapPanelFoot(page:pageTitle:action:location:onInvite:primary:)` in
  `Core/UI/Components/MapPanelActions.swift`, which both pages hand to `PullUpPanel` as its actions. The row
  inside the pulled-up details, with the host's avatar and "Hosted by …" (a tournament's "Organised by …"), is
  gone: the header already names the host.
  With the link out of the details some panels have nothing to pull up, so `PullUpPanel` gained `hasDetails`:
  false for an event with neither a description nor "Looking for", and for a tournament with neither a
  description nor a registration close. Such a panel has one height. Its grabber is a mark only, not a button and
  hidden from accessibility; a tap on its words does nothing (`pullUpPanelTap(isExpanded:isEnabled:)`, off on such
  a page's summary); a drag up does nothing, and writes nothing through the `isExpanded` a neighbour shares; and
  one drag down sends it away. The panel judges by `isExpanded && hasDetails`, not by `isExpanded` alone: that
  state is `EventMapPanel`'s, shared by the pages of one spot, and a neighbour on the same spot may have left it
  set.
  Join into Leave. The owner asked for a smoother switch between Join and Leave. Each page of the panel wears
  `detailMorph(on:)`, the detail screens' one spring, keyed on what a join moves: `MapPanelMorphKey<Subject,
  Action>` in `MapPanelActions.swift`, the event or the tournament, the panel action as drawn and whether the
  caller may invite. Under it the main control is replaced as a whole (`.id(action)` and `.transition(.blurReplace)` in
  `MapPanelFoot`), the invite circle scales in (`detailBarIconTransition()` in `MapPanelSideActions`) and the
  count's digits roll (`.contentTransition(.numericText())` on the words of `MapPanelFillRow`). A plain cross-fade
  was tried first and for two frames read "LeaveJoin" side by side, since the new capsule is narrower than the
  old; hence the blur. A guest signing in swaps and animates nothing: the guest's Join and the member's are one
  control (`case .join, .signIn:` in `EventMapPanelPage.primary` and `TournamentMapPanelPage.primary`, an
  `AsyncButton` that presents sign-in for a guest and joins otherwise), and the foot's identity and the morph's
  key are both the action as drawn, `EventPanelAction.drawn` and `TournamentPanelAction.drawn`, in which
  `.signIn` is `.join`. Nothing moves under Reduce Motion (`detailMorph` hands `nil` there).
  Tests. Unit: `MapTapGestureTests` over a real `MKMapView` laid out without a window, `selectionTaps` (what
  stands down is a single tap whose delegate is the map; the one-handed zoom's tap and every other gesture do
  not), `tapsElsewhere` (a single tap that is not a map's is nobody to wait for) and `furniture` (the "Legal"
  link and the logo are left to MapKit; the map beside them and the corner the controls stand in are not);
  `EventPanelActionTests.drawn` and `TournamentPanelActionTests.drawn`.
  UI, in `LilySmokeTests+Map`: `testTheMapPanelPullsUpAndSendsAGuestToSignIn` (the link is on the panel at rest;
  no touch reaches the "+" while the panel is up, nor for two seconds after Back from the event's page,
  `staysNotHittable`, and one does again after the close button; `isOnScreenAndHittable` in place of raw
  `isHittable`) (superseded 2026-12-05, round 5: the "+" stands wholly above the panel at each of those moments,
  `assertRidesAbove`, and is back in its resting frame after the close button; `waitUntilNotHittable` and
  `staysNotHittable` are deleted); `testTheMapPanelFollowsADrag` (the description, "60 km with two proper climbs",
  is what tells
  the panel pulled up, where the link did); the new `testAMapPanelWithNothingToPullUpStaysAtRest` ("Bouldering
  intro", left on the map by the climbing filter: the link is there, no grabber button exists, a drag up and a
  tap on "Crux Climbing" change nothing, and one drag down sends the panel away); the new
  `testTheMapsLegalLinkStillOpens` (a tap on "Legal" sends the app to the background for the page);
  `testATapOnTheMapHidesTheSelectedCard` pans up instead of down, because the panel, one row taller, covered the
  pin, and compares the pin's frame after the double tap, so a double tap still zooms the map;
  `testTheMapPanelEntersATournament` taps "Kickers Cup", half over a game's pin, a second time once it is
  selected, the case in which MapKit handed the selection to the neighbour, and the panel stays the cup's; and
  `keepOnMap(type:)` opens the filter's "See all" when the type's chip is folded behind it.
  Evidence (`round4/`): `crowded-pins-selected-on-top.png`; `legal-link-regression-before-fix.log`;
  `panel-rest.png`, `panel-up.png`, `panel-bare.png`; `join-morph-frames.png`, `leave-morph-frames.png`,
  `joined.png`.
  Open: the selected pin can lie under the panel, which is one row taller now, and the camera does not move to
  clear it. The invisible "+" stays reachable by VoiceOver and Voice Control while the panel is up (a `Menu`
  cannot be hidden from the tree); what an activation does there was not tried. (Superseded 2026-12-05, round 5:
  the "+" is on screen and within reach above the panel; the point survives only where there is no room above the
  panel. The next entry.) The one-handed zoom itself was
  not verified by hand or on the phone (XCUITest cannot synthesize it); only `MapTapGestureTests.selectionTaps`
  pins that its tap is left alone. The "+" owes a look on the phone, where it blinked and the simulator did not
  (2026-12-05: the owner looked, it still blinked, and the phone's recording says why; the next entry);
  the rest is the simulator's evidence too. Supersedes the echo guard and its open point in the entry above.
- **The "+" rides above the map's panel (2026-12-05, round 5 of the owner's corrections; the owner again, from the
  phone: the "+" still blinks when the panel goes).** After round 4's fade in place (commit 1eaa433) the owner
  reported the blink again and sent a screen recording from the phone (iOS 27, 30 fps). The evidence is under
  `~/.claude/projects/<project>/reviews/2026-12-05-corrections/`.
  What the recording shows. Cut frame by frame, the "+"'s own fade is steady: a 16 pt patch inside the circle
  rises in redness, never stepping back, at every one of the recording's eight returns
  (`phone-plus-patch-redness-luma-per-frame.txt`, the patch's redness and luma frame by frame; the frames are
  `phone-plus-return-frames-30fps.png` and `phone-plus-return-corner-frames.png`). What reads as a blink is the
  corner. The panel's red Join capsule and its round glass Directions button stand there and fade out in two
  frames (the panel leaves in 0.1 s, `Duration.mapPanelLeave`); the corner is empty for about one frame; then a
  round red "+" fades in over five or six frames (by the patch's numbers, from the first change to full).
  Both earlier suspects, iOS 27's glass reacting to its alpha and the glass reading its backdrop again, are not
  what the recording shows. So no way of leaving that corner and coming back to it cures the blink, however
  smooth the fade. The owner was shown three options (the panel above the "+"; the "+" riding above the panel;
  the "+" coming back later, with a pop) and chose the second.
  The map says how far up its panel reaches, not whether one is up. `EventsMapView` takes
  `(viewModel:panelReach:host:)`, `panelReach` in place of `isPanelUp`: the panel's height with the air under it
  (its `Spacing.sm` bottom padding), measured by `onGeometryChange` on the panel, and zero with no panel. The
  height (`panelHeight`) is kept from one pin's panel to the next, so the reach never drops between them, and
  forgotten when the selection clears (`onChange(of: selectedStack == nil)`): a panel dismissed while pulled up
  would otherwise be told as the next one's reach. A first panel's reach is therefore told once that panel has
  been laid out. The reach is told on change only (`onChange(of: reach, initial: true)`) and never taken back
  when the map disappears: a page pushed over the map, or another tab, leaves the panel up, and the "+" is where
  it was on the way back.
  The screen. `EventListView` keeps the reach as `mapPanelReach`, measures the height of the area the "+" floats
  in (`floatingAreaHeight`, `onGeometryChange` on the `ZStack` of `withCreateButton`) and puts
  `ridesAbovePanel(reach:in:)` on the `CreateButton`, before its trailing padding, the one padding the screen
  still gives the button: the modifier rests it above the bottom edge itself. The reach it hands over is the
  map's on a compact width with the map as the whole content, and zero otherwise (`panelReachUnderCreateButton`,
  the condition `hidesCreateButton` had). When the map leaves the screen (`showsMapAlone` turns false) the screen
  sets `mapPanelReach` to zero: the map that told it is gone with its panel, and the next one starts with none.
  That `onChange(of: showsMapAlone)` is on the screen's `body`, beside the one for `presentation`, and not on
  the "+": a change of layout takes the "+" and its modifiers away in the same turn.
  The map pane of the side-by-side layout is handed `.constant(0)`, since nothing floats over it. On a regular
  width nothing changes: the panel is a column at the leading edge and the two never meet. The opacity,
  `allowsHitTesting` and the animation round 4 put on the button are gone from the screen, with `isMapPanelUp`
  and `hidesCreateButton`.
  The lift, in the new `lily/Core/UI/Layout/FloatingButtonLift.swift`: two pure functions and the modifier that
  applies them. `FloatingButtonLift.lift(panelReach:buttonHeight:containerHeight:)` is where the button stands:
  zero with no panel; else `panelReach + floatingButtonPanelGap - floatingButtonBottomPadding`, which puts the
  foot of the button's layout box `DesignTokens.Layout.floatingButtonPanelGap` (12 pt) above the panel's top
  edge, about 9 pt of air as drawn, since the scaled circle overhangs its box by about 3 pt; and `nil` where the
  lifted button's top would come within `floatingButtonTopClearance` (64 pt) of the top of the area, the room
  kept for the map's location button (a pulled-up panel on a short screen).
  `FloatingButtonLift.move(from:to:isAway:)` is how it gets there, as a `FloatingButtonLift.Move`: `.rise`, up
  with the panel at once; `.fall(after:)`, down with no wait beside a panel that folds and
  `Duration.mapPanelLeave` after one that has gone (no reach left), since that one fades where it stood and a
  button coming down at once would cross it; `.giveWay`, out of sight, where there is no room; and
  `.comeBack(after:)`, to its place unseen and into sight once the panel is out of the way, `mapPanelLeave`
  after one that has gone and `Duration.normal`, the time a fold takes, after one that folds.
  The private modifier `RidesAbovePanel` rests the button `floatingButtonBottomPadding` above the bottom edge of
  its container (the padding and the arithmetic that reads it stand in one file), measures it, offsets it by the
  lift and applies the move. A rise runs on `.snappy(Duration.fast)`: the pace the panel rises on at a selection
  and faster than it grows when pulled up, so the button keeps ahead of the panel's edge once the panel's height
  is known. A fall runs on `.snappy(Duration.normal)`, the panel's own pace when it folds, after its wait. Giving
  way and coming back are fades (ease in-out, `Duration.fast`). The button takes no touch from the moment it
  gives way until its fade back has finished (`takesTouches`, set again in the animation's completion), so
  nothing unseen takes a touch. Under Reduce Motion the lift cuts, the fades still run, since nothing moves, and
  the wait before coming back is dropped, since the panel cuts too. The button is moved or faded and never
  taken out of the tree, so its return is the modifier's to time; while it fits it is never hidden, so it is on
  screen with a panel up and a tap reaches it.
  New tokens, in `lily/Config/DesignTokens+MapPanel.swift`: `Layout.floatingButtonPanelGap` 12 and
  `Layout.floatingButtonTopClearance` 64.
  Two reviews of the round (same day) and what they changed. The first: a panel dismissed while pulled up left
  its height behind, and the next selection sent the "+" too high and then down again on the delayed fall, so
  `panelHeight` is now forgotten with the selection. The map also wrote the reach again in `onAppear` and zero
  in `onDisappear`, as `isPanelUp` had been written; with that pair, coming back from a pushed page or another
  tab replayed the rise, so both writes are gone. The screen's zero when the map leaves and the pane's
  `.constant(0)` came with that. The fall waited `mapPanelLeave` behind a folding panel too; it now waits only
  after a panel that has gone. The bottom padding moved from `EventListView` into the modifier. `lift` lost a
  `max(…, 0)` that nothing could reach, the gap being larger than the resting padding, and the unit case written
  for it went with it. The second: the timing rules, which the modifier carried inline, became
  `FloatingButtonLift.move` and are unit-tested. The faded button took touches again as its fade back began,
  while still unseen; `takesTouches` holds them off until the fade has finished. The screen's zero stood on the
  `ZStack` of `withCreateButton`, where a change of layout (an iPad window going from compact straight to wide)
  took the modifier away in the same turn and the zero was never written; it moved to `body`.
  Tests. Unit, `FloatingButtonLiftTests` (`lilyTests/UI/FloatingButtonLiftTests.swift`, `@MainActor`), five
  cases. For `lift`: `noPanel` (no panel, no lift, whatever the room), `overAPanel` (the foot stands the gap
  above the panel's top edge) and `noRoom` (the tallest panel that just fits, and `nil` for a point more). For
  `move`: `riseAndFall` (up at once, for a panel coming up and for one pulled up; down with no wait beside a
  panel that folds; down `mapPanelLeave` after one that has gone) and `givingWayAndComingBack` (no room is
  `.giveWay`, from in sight or already away; back after `Duration.normal` beside a panel still up, after
  `mapPanelLeave` when it has gone). UI,
  `testTheMapPanelPullsUpAndSendsAGuestToSignIn` in `lilyUITests/LilySmokeTests+Map.swift`: the "+" rides above
  the panel (`assertRidesAbove`: hittable and still, its bottom edge at or above the panel's top and less than
  40 pt over it, so a "+" left too high fails) at rest, pulled up and back from the event's page; after the
  close button its frame equals the one it rested in before the pin was selected; and the pin selected again,
  after the panel was closed pulled up, has the "+" riding above the new panel as it stands, at rest.
  `waitUntilNotHittable` and `staysNotHittable` are deleted. The modifier itself has no unit test: nothing
  drives the animations it runs for a move, `takesTouches`, the return from another tab or Reduce Motion.
  Evidence, from the simulator: `sim-plus-rides-above-panel.png` (four frames: no panel, the "+" above the
  corner of "Hills ride"'s panel at rest, above it pulled up, and back at rest with the panel closed); the moves
  cut into frames, `sim-plus-rise-frames.png`, `sim-plus-fall-frames.png` and
  `sim-plus-follows-pull-up-frames.png` (the "+" keeping above the panel as it is pulled up);
  `sim-plus-stays-on-return-from-tab-frames.png` (back from the Home tab, the "+" already above the panel as
  the map comes in, with no second rise); and the last two frames of
  `sim-russian-xl-sign-in_sign-up_plus-after-reselect_plus-after-tab.png` (the "+" over the panel after the pin
  was selected again, and after the return from the tab).
  Open: not checked on the phone (iOS 27), where the blink was seen. The lifted "+" can stand over a pin near
  the panel's top right corner. The selected pin can still lie under the panel, since the camera does not move.
  Where there is no room above the panel the faded "+" is as round 4's was (transparent, taking no touch, still
  in the accessibility tree, since a `Menu` cannot be hidden from it), so that round's open point about
  VoiceOver and Voice Control survives for that case alone. Supersedes, in the entry above: the "+" fading in
  place, its likely cause, and the two UI-test helpers.
- **The filter is Explore's, and the screen says when it is on (2026-12-10, the owner's reports 1, 4 and 5: "the
  filter should be saved … show it somehow that the filter is on", "I filtered by football but still see the Ping
  pong tournament on the map", "there is no way to filter by groups").**
  *Saved.* The filter was already kept in `UserDefaults` (`UserDefaultsEventFilterStore`,
  `PersistedEventFilter`), every criterion but the days. The owner's reset ("back to defaults after reopening")
  was not reproduced: `LilySmokeTests.testTheFilterSurvivesARelaunch` sets football, terminates, launches without
  `-reset-session` and finds football still on; the review traced every writer of `filter` (`init`,
  `updateFilter`) and every remover of the key (`-reset-session`, Debug only) and found no path on a Release or
  Staging build. What could read as a reset: the tournaments and groups ignoring the filter, the one-glyph cue,
  and the days, which were never stored. The days are stored now (`datesStart`, `datesEnd`, both optional so an
  older stored filter still reads) and come back while their last day has not passed
  (`PersistedEventFilter.filter(now:)`; `EventFilterStoreTests`). If the phone still resets, the `.cache` lines
  "Event filter restored / No stored event filter / could not be read" say which.
  *Shown.* The toolbar button turns accent and counts the criteria away from the default
  (`FilterButtonLabel`, `EventFilter.activeCount`; Discover's dropdown buttons take the accent without a count),
  and one line names them with Reset: above the list's header (`FilterLineBar` in `refreshableScroll`) and
  floating over the map's top leading corner, clear of the location button (`EventsMapView.filterLine`, under the
  panel; not on the wide layout's map pane, where the list beside says it). (Superseded 2026-12-13: the line is
  a small glass section, `ActiveFilterSection`, in the same two places; `FilterLineBar` is deleted and the map's
  property is `activeFilter`. See that date.) The words are `EventFilterLine`: one
  part per criterion in the sheet's order, the first two sports by name and the rest as "+N", "Anywhere" for no
  radius, "10+ going", the parts of the day, the level, the days as an interval, "Open spots only". Reset from
  the line reports itself (`resetFilter`), being no panel session. Coaches' Find got the same button and line
  (`CoachFilter.activeCount`, `CoachFilterLine`: "Tennis · 20 km · up to €80 · 4.5+ rating · Mon, Wed").
  The list's part is now placed by where it starts in the scroll content (`stateTop`, measured in the stack's own
  space; since 2026-12-13 `listTop`, an `ExploreListTop` that also knows what it was measured under), not by a
  measured header height: the line and the header are plain children of the one stack, so what
  draws nothing leaves no gap, and the old measure, which took each carousel's height separately, is gone.
  *Explore's, not the games' alone.* The sports and the radius narrow the tournaments (the carousel and the map's
  pins) and the Groups carousel too (`EventFilter+Explore.swift`: `matches(_: Tournament, from:)`,
  `matches(_: SportGroup, from:)`; `EventListViewModel.narrowed`; `ExploreTab.shownGroups`,
  `shownTournaments`; `EventsMapView.stacks`). A group of any sport matches every choice and one without a place
  is never out of reach; the rest of the criteria are a game's own and hide neither. This supersedes "the events
  filter does not narrow tournament pins" (2026-12-04). The default 10 km therefore applies to the carousels as
  well: a carousel the filter empties goes, with its "See all" (the owner's call, open). A single group left by a
  filter takes one carousel row, not two.
  Tests: `EventFilterExploreTests`, `EventFilterLineTests`, `EventListNarrowingTests`, `CoachFilterLineTests`;
  UI `LilySmokeTests+Filter.swift` (`testTheFilterSurvivesARelaunch`, `testTheFilterLineSaysWhatIsOnAndResets`,
  `testTheFilterNarrowsGroupsAndTournamentsToo`). New keys, owing a native read: "Anywhere", "%lld+ going",
  "Filtered by", "up to %@", "%@+ rating". After the second review (later the same day): the separators and
  the "+N" suffix come from `AppBranding` (`Events.listSeparator`, `Events.Filter.andMore`), and each criterion
  alone is tested as counted once and named once
  (`EventFilterLineTests.eachCriterionAloneIsCountedOnceAndNamedOnce`,
  `CoachFilterLineTests.eachCriterionAloneIsCountedOnceAndNamedOnce`). Left open: the line cuts rather than
  fades when Reset removes it from the list (it fades on the map).
- **A pin that stands for several things opens pages side by side (2026-12-10, the owner's report 2: "it's not
  intuitive at all that several events were selected; maybe make them scrollable horizontally").** The panel's
  pages stand in one row (`MapPanelPagesRow` over `MapPanelPagesLayout`), each a little narrower than the room
  (`mapPanelPagePeek` 24, `mapPanelPageSpacing` 8) so the next one's edge shows: the first rests at the leading
  margin, the last at the trailing one, any other in the middle (`MapPanelPaging`). A sideways drag pages by one
  (`target`: the finger or its flick past `mapPanelDragThreshold`; it leans where there is no neighbour), the
  heading's steps stay ("1 of 3"), and a tap on the neighbour's edge steps to it (strips of the row itself,
  `edgeWidth`). Only the shown page takes touches and speaks to VoiceOver; the pages around it are drawn two deep
  (`mapPanelPagesDrawnAround`) so one that comes or goes does so out of sight, and the row is as tall as the
  tallest page in sight. One drag is read by one gesture: the row's sideways drag and each page's own
  up-and-down drag (`PullUpPanel`) ask one `DragAxisLock` which way the drag set off, the first to ask deciding
  for both, and the row, which sees every drag on it, forgets the answer when the drag is over. A panel with one
  page gets no lock and reads every drag, as before. The pages come to the row built, so a drag re-runs the row
  alone. On a wide map the row is cut at the column's sides (`ColumnSides`), never at its top or bottom.
  `-mock-shared-venue` puts two more games on "Sunrise yoga"'s spot (`MockEventFixtures+SharedVenue.swift`).
  Tests: `MapPanelPagingTests`, `DragAxisTests`, `EventMapStackTests.theShownMemberIsKeptByItsIdAndFallsBackToTheFirst`,
  UI `LilySmokeTests.testAStackedPinPagesThroughItsEvents`. Lesson: XCUITest on the 26.5 simulator lists SwiftUI
  elements under `accessibilityHidden(true)` (the pager's hidden glyph is in the dump too), so a UI test cannot
  assert "hidden from VoiceOver" by existence; the test tells the shown page by where its words stand.
- **A drag that sets off on a button moves the panel and presses nothing (2026-12-10, found by the pages' own
  test).** A sideways swipe that started and ended on the wide "Event page" capsule paged and then opened the
  event: the row's drag is simultaneous, so nothing took the touch from the button. `PullUpPanel` now attaches
  its own drag as the high-priority gesture of its column (`highPriorityGesture(drag, isEnabled: !scrolls)`, and
  of the actions row alone where the words scroll (superseded 2026-12-10, later the same day)): the drag is recognised before the panel's controls whichever
  way it goes, which cancels the press, and the lock still decides whether the panel moves or the row pages. A
  tap is unchanged (the drag needs `mapPanelDragSlop` of travel). It holds for a panel with one page too: a drag
  down that starts on Join now carries the panel instead of being swallowed by the button. Tried first and
  dropped: the sideways drag as a UIKit pan (`UIGestureRecognizerRepresentable`, beginning only sideways, as
  the viewer's `ViewerDismissPan` begins only up or down). A probe on the recogniser's delegate showed SwiftUI's
  gestures are one `UIKitResponderGestureRecognizer` on the hosting view and that the pan began but its action
  never arrived: under SwiftUI's arbitration a representable attached with `.gesture` yields to a child's
  SwiftUI gesture (the panel's drag), and there is no high-priority form of it. Tests:
  `LilySmokeTests.testAStackedPinPagesThroughItsEvents` (a 90 pt swipe on the capsule pages and pushes nothing; a
  drag down from the capsule sends the panel away), `LilyIPadTests.testAStackedPinsPanelLeavesTheMapBesideItsColumnAlone`
  (landscape: a tap on the map where the cut neighbour would lie lets the selection go). Not checked on a
  phone; the scrolling variant (the largest type sizes) is covered by reading only. After the second review
  (later the same day): where the words scroll, the grabber's drag is the high-priority one as well
  (`highPriorityGesture(drag, isEnabled: scrolls)` on the grabber, where it was simultaneous, and on the
  actions row), so there too a drag that sets off on the grabber or on an action moves the panel and presses
  nothing. The row forgets the shared `DragAxisLock` at the start of every drag as well as at its end
  (`if !drag.isLive { axisLock.forget() }` in `updating`): a drag that began and ended within one frame is
  never seen to end by `onChange(of: drag.isLive)`, so the axis it left would have judged the next drag. The
  tap strips now run from the row's side to the shown page, the neighbour's showing edge plus the gap before
  it (`MapPanelPaging.edgeWidth`: `margin + peek + spacing` at a side, `margin + (peek + spacing) / 2` in the
  middle; `MapPanelPagingTests.theEdgeStripsReachFromTheRowsSideToTheShownPage`, renamed with the rule): a
  near miss between two pages reached the map and cleared the selection. Left open: where the words scroll
  (the largest type sizes), a sideways swipe that sets off on a small button inside the scrolled words (the
  close button, the heading's steps) can still press it.
- **The map of the place stands under the facts (2026-12-10, the owner's report 6).** The event's page had its
  map last, under People and About; the tournament's page had none. Both now draw `EventLocationMap` inside the
  Details section, right under the facts card (`EventDetailView`, `TournamentDetailView.detailsSection`,
  identifier `tournament-detail-map`); UI `LilySmokeTests.testTheMapStandsUnderTheFactsOnADetailPage`.
- **No spinner on the event screens (2026-12-10, the owner's report 7; the rule is in `design-and-ui.md`).**
  Explore's list fades from one state to the next (`arrivalFade(on: screenState)`), the first load over nothing
  being an invisible `LoadingSpace`. `EventLoaderView` is `LoaderScreen` (the name on the bar at once, the detail
  fading in under a waiting screen that fades away); `EventPeopleView` draws the host from the event on the first
  frame and fades the Going section in.
- **The filter that is on is a section with a way in, and the type picker is bubbles (2026-12-13, the owner's
  points 11 and 12 after the coaches round on a phone; the look and the owner's words are in `design-and-ui.md`,
  same date).** Nothing is committed by this entry. Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`
  *The section.* The owner: "I don't quite like the design of the filter and Reset button on the Explore page.
  This line that shows saved filters. How about making it as a small section with stylish button?". Where
  `FilterLineBar` stood, Explore draws `ActiveFilterSection` (`Core/UI/Components`): first in the list's stack
  (`refreshableScroll`), no wider than the readable width and at the screen margin the titles start at, and
  floating in the map's top leading corner (`EventsMapView.activeFilter`, `floats: true`, no wider than the map
  panel, clear of the location button, under a panel that reaches the top; still not on the wide layout's map
  pane, `showsActiveFilter: false`, which was `showsFilterLine`). The words are unchanged (`EventFilterLine`,
  `EventListViewModel.filterLine`); the section wraps them to two lines and, at the accessibility sizes, stands
  them whole over Reset.
  *A second way into the form.* The section's words are a button that opens the filter's form. The flag that
  presents the sheet moved from `EventFilterButton`'s own state to the screen (`EventListView.isFilterPresented`,
  bound into the button, which still owns the `.sheet`), `EventListView.openFilter()` sets it, and the map gets
  the same closure through `EventsMapHost.openFilter`. The button books a sheet session where the flag changes
  (`filterPanelOpened` / `filterPanelClosed` in its `onChange`), so a session is one interaction whoever opened
  it. The toolbar item is always in Explore's bar, so the flag cannot outlive its presenter (Find's can; its
  rule is `FindFilterForm`, `coaches.md`).
  *Reset with nothing on.* `resetFilter()` now returns before clearing or recording when no filter is on: the
  section stays on screen for its fade and takes a second tap, which booked `filter_applied` twice (since
  2026-12-14 the section also drops that tap itself and resets only after its own fade; see that date)
  (`EventListNarrowingTests.resetWithNoFilterOnReportsNothing`).
  *The list's part moves with the section.* The section fades in and out (`.transition(.opacity)`) while the
  header and the list make room for it or close over it on the arrival curve; under Reduce Motion (`\.motion`)
  it cuts. Over the map nothing moves for it, so it fades in place under either preference (`FadingPresence`).
  The wait or an empty state is centred in what the screen leaves under the section and the header, from a
  measure of where the list's part starts; that measure arrives one update after the move it measures, so a
  state that keeps its place snapped by half the section's height while the header slid. `ExploreListTop`
  (`Features/Events/Models`) is that measure with what stood on screen when it was taken (`Standing`: the
  screen's state and whether the section showed); `movedForFilterSection(to:)` is true when the state is the
  same and only the section came or went, and that one measure takes the section's animation, every other one
  cuts, as the first does (`ExploreListTopTests`: `theSectionLeavingUnderAStateThatStaysMovesWithIt`,
  `aMeasureUnderTheSameSectionCuts`, `aMeasureUnderAnotherStateCuts`, `theFirstMeasureCuts`). Whether the
  centred state now moves with the header is a film's to show.
  *The words wrap cleanly.* `AppBranding.Events.Filter.wrapping(_:)` joins each dot to the criterion before it
  with a no-break space, for display only (`EventFilterLineTests.theDotBetweenTwoCriteriaStaysWithTheOneBeforeIt`).
  The heading is the key "Filtered by" (`sectionHeading`, was `lineLabel`, VoiceOver's lead-in before);
  VoiceOver reads the heading and the criteria as one button with the hint "Opens the filters".
  *The type picker in the filter and edit forms.* The owner: "in the filtering menu there is still on design
  of the Event types we need to make it the same with the event type design wich we have while selecting what
  user likes during the registration". The filter form's types (`EventTypeMultiCompactPicker`) and the event
  edit form's type (`EventTypeCompactPicker`) are thin callers of `FoldedTypePicker` now: the same head of
  three plus whatever is chosen, the same search and the same pin of the head while the list is unfolded, drawn
  as bubbles at a form's size instead of a flow of chips, with "See all" / "Show less" beside the search field
  instead of at the end of the flow (it keeps its place and goes quiet while a search already shows every
  match, so the field never changes width under the caret). The identifiers are unchanged (`filter-type-*`,
  `filter-type-any`, `draft-type-*` and the search and expand ones). `EventTypeChipSubset.visible` takes the
  offered list (`among:`, every known type by default) and lost its single-choice overload; a narrower offer
  folds its own list (`EventTypeChipSubsetTests.aNarrowerOfferFoldsItsOwnList`). At the accessibility sizes the
  picker draws the chips it drew before, with a gap between lines. On the map a pin is sized as a sport's mark
  and takes the sport fill when selected (`EventMapPin`, `sportSelection`), where it was accent glass.
  *Walks.* `LilySmokeTests.testTheFilterSectionOpensTheFilterAndItsResetTakesANearMiss` (the words open the
  form; a tap just above and just before Reset's capsule resets and leaves the form closed),
  `testTheFilterSectionStandsItsWordsOverResetAtTheLargestTextSize`, `testTheFilterLineSaysWhatIsOnAndResets`
  (re-pinned on the section's identifiers `active-filter`, `active-filter-open`, `active-filter-reset`),
  `LilyEventEditTests.testEditTypePickerSearchesTheFullListAndExpands`.
  *Left.* No walk taps the section's words over the map (`EventsMapHost.openFilter` is run by no test; one
  does since 2026-12-14). The
  event's edit form and both filter forms are taller by the bubbles' rows than the chips were; the owner sees
  them before they are called done.
- **The filter's section and the type picker after the judges looked (2026-12-14; judge 3's defects and the
  decisions F1 to F9 of `VISUAL-FIX-BRIEF.md`; the look is in `design-and-ui.md`, same date).** Nothing is
  committed by this entry. Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`
  *Reset leaves first.* `ActiveFilterSection`'s Reset no longer calls `resetFilter()` at the tap: the section
  fades out where it stands (0.15 s, under either motion preference) and calls it when the fade has ended, so
  the header and the list close over an empty place and nothing passes over the section's words (the film
  showed the list reach them). A second tap during the fade is dropped by the section itself (`isLeaving`;
  since 2026-12-15 the rule is `ActiveFilterLeave`, and the filter's form coming up calls the reset off, see
  that date);
  the view model's guard against a reset with nothing on stays. Criteria named anew while the section is on its
  way out bring it back. Reset is drawn as the cards' quiet capsule (`lilyCardButton(.quiet)`) and its room is
  a hidden layer behind the button, so VoiceOver finds Reset where the capsule is drawn.
  *Over the map* the section starts at the screen's margin (`Layout.screenMargin`, 16 pt; `mapPanelMargin`
  before), like the controls around it.
  *The filter form.* The sheet wears `presentedFromToolbar()` (`EventFilterButton`): a sheet raised from a
  toolbar button inherits the bar's larger image scale, which drew the bubbles' glyphs and the search's
  magnifier 27 % larger than on the interests page. The form's bubbles are four across on a phone. A chosen
  sport stays in sight while a search is typed: `EventTypeChipSubset.visible` appends what is chosen after the
  matches, and when no name matches it shows the choice alone with `matchesNothing` set, under the picker's
  line that says so and without the "any" entry (since 2026-12-15 the "any" entry stays where the query finds
  it by its title, and an unfolded list's search reads the choice as it stands; see that date) (`EventTypeChipSubsetTests.aSearchKeepsWhatIsChosenInSightAfterTheMatches`,
  `aSearchNoNameContainsShowsTheChoiceAloneAndSaysSo`). At the accessibility sizes the chips are one height
  whatever glyph each carries and "Any type" carries the asterisk
  (`LilySmokeTests.testTheSportChipsAreOneHeightAtTheLargestTextSize`, `lilyUITests/LilySmokeTests+TypeChips.swift`).
  *Walks.* `LilySmokeTests.testTheFilterLineSaysWhatIsOnAndResets` now also asserts that the section over the
  map starts 16 pt from the screen's edge and taps its words there, which opens the form
  (`EventsMapHost.openFilter`, run by no test before), then resets from the map.
  *Left.* The carousel cards at the largest type size (judge 3, defect 9) are older than the round and were
  left.
- **The filter's section and the type search after the last wave (2026-12-15; `LAST-FIX-BRIEF.md` L1 to L4
  after the second-look review `review2-lily-cards-filters.md`; the look is in `design-and-ui.md`, same
  date).** Nothing is committed by this entry. Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`
  *Reset's window is closed.* For the 0.15 s of the section's fade a tap on it fell through to the map or the
  list, and a filter form opened in that moment was reset under the person. The faded section now keeps its
  place's taps, and `EventListView` tells its sections whether the filter's form is up (`\.filterFormIsUp`,
  from `isFilterPresented`, on the list's section and on the map): the form coming up calls the reset off, the
  section is back and `resetFilter()` is not called. The rule is `ActiveFilterLeave`
  (`ActiveFilterLeaveTests`: `aTapStartsTheLeaveAndItsEndLiftsTheFilter`,
  `aSecondTapMeanwhileAsksForNothingMore`, `aResetCalledOffBringsTheSectionBackAndLiftsNothing`,
  `thereIsNothingToCallOffWhileTheSectionStands`). No walk taps Reset and opens the form within the fade.
  *A section that arrives comes in last.* "Show all events" on a filtered-out screen puts a filter on, and the
  section then arrived while the old header was still fading: its words showed through "Filtered by" and
  "Reset". The list's section is made with `arrivesLast: listTop.stoodWithoutFilterSection`
  (`ExploreListTop`): where the screen was last measured without a section, the section fades in after the
  screen's own fade (`DesignTokens.Duration.arrival`); a screen built with its filter on, or measured with its
  section, draws it at once (`ExploreListTopTests.aSectionArrivesInTheOpenOnlyWhereTheScreenStoodWithoutOne`;
  film `shots/films3/filter-section-arrives` in the round's folder).
  *The type search.* In the edit form's list unfolded by "See all", a type chosen since the unfold now stays
  in sight while a search is typed, and what it replaced does not (`EventTypeChipSubset.selected(matching:
  chosen:pinned:)`; with no query the head still stands as the list unfolded, so a pick moves no bubble). The
  wizard's Type step searches by the same rule (`EventTypeChipSubset.whole`): its matches, then the chosen
  type, and "No types match your search" over the choice where nothing answers
  (`EventTypeChipSubsetTests.aSearchInAnUnfoldedListReadsTheChoiceAsItStands`,
  `aListDrawnWholeIsSearchedByTheSameRule`, `theAnyEntryStandsWhileAnythingAnswersTheQuery`; UI
  `LilyEventEditTests.testEditTypePickerSearchesTheFullListAndExpands`, which now picks in the unfolded list
  and searches it, and `testTheWizardsTypeSearchKeepsTheChosenTypeInSight`, both with their helper in
  `lilyUITests/LilyEventEditTests+TypeSearch.swift`).
  *Still left.* The carousel cards at the largest type size, as above; the wave's open points are listed once
  in `coaches.md`, same date.
- **The map panel keeps its game, a reminder's game opens only for whoever tapped, and a failed read after a
  sign-out is told to nobody (2026-12-18, the fix wave before `staging` was merged into `main`).** Nothing is
  committed by this entry. Verification: the merge gate of 2026-12-18.
  *The map's panel.* A pin's panel showed "the first entry of the spot until a step is taken": the id of the
  shown page was unset until then. With a filter on, a pin stood for the one game that matched; lifting the
  filter from the map's own section put the spot's other games before it, and the open panel changed hands
  under the person reading it, to another game with that game's Join, under the same selected pin.
  `MapPanelSelection` (`Features/Events/Models`) takes the id of the spot's first member as the panel opens
  and `EventMapPanel` seeds it in its own `init`, so the page is held by id from its first frame; a step or
  a drag moves it, clamped to the spot's ends, and a member that left the spot gives way to the first.
  `EventMapStackTests.thePageAPanelOpenedOnDoesNotChangeHandsWhenOthersComeBeforeIt`; UI
  `LilySmokeTests.testThePanelKeepsItsGameWhenTheFilterIsLifted` (`lilyUITests/LilySmokeTests+MapPagesFilter.swift`,
  `-mock-shared-venue`: the football game stays the page, now "3 of 3", with its own controls).
  *A reminder's game.* `EventOpener` fetches the game behind an inbox reminder or a tapped notification and
  then lands on it. A caller who signed out inside the fetch left the page on a tab for whoever came next,
  and a game that was gone raised its popup for them. The opener now takes the place before the fetch and
  asks `PlaceKeeping.isStillCaller` before the landing and before the warning and the popup
  (`shell-and-navigation.md`, same date). `AwaitedAnswerCallerTests.aGameFetchedForAReminderOpensOnlyForTheCallerWhoTapped`,
  `aGameThatIsGoneIsNotReportedToTheNextCaller`.
  *The chat behind a game.* `EventDetailViewModel` is handed its `RoomChatOpener` by the root, with the same
  check: a room fetched after the caller's session is not placed in Mine, which is by then the next
  person's, and nothing is pushed (`aRoomAnsweredAfterTheCallersSessionIsNotKept`).
  *A failed read.* `EventListViewModel.performLoad` dropped a signed-in caller's answer that landed after
  they signed out; it now drops a failure that lands then as well (no failure recorded, no popup, one debug
  line under `.cache`). The list outlives the session and Home's reads are no longer cancelled with the
  screen, so such a failure reported "no connection" on the landing and left the list failed for the next
  caller. A guest's failure is reported as before. `HomeLoadsTests.aReadThatFailsAfterItsCallerSignedOutIsToldToNobody`.
  *A walk that passed for the wrong reason.* `LilySmokeTests.testTheFilterNarrowsGroupsAndTournamentsToo`
  took a tournament's tile for filtered out when it only stood beyond the carousel's edge (the row is lazy);
  it now looks for the tile along the whole carousel before the filter and after it.
- **A cap on the upcoming events one account hosts: `EVENT_LIMIT` (2026-12-23, with Laurel's step L3 of the
  2026-12-22 review's first fixes; findings XD-01 and JB-02 are Laurel's).** Laurel refuses a create with `409
  EVENT_LIMIT` ("You already host 30 upcoming events") once the account hosts `events.max-hosted-upcoming`
  events that start after now, and an edit that moves an event that had started ahead of now at that count; an
  event that has started or is gone no longer counts, and a replay of a create (the same client id) is never
  held to the cap (`laurel/docs/notes/api-and-contract.md`, 2026-12-23). Until this entry the app showed its
  fallback for an unknown 409, "Couldn't create your event. Check the details and try again in a moment.",
  which sends a host back to a form with nothing wrong in it.
  **The app.** `BackendErrorCode.eventLimit` ("EVENT_LIMIT", the enum's 98th case) becomes `AppError.eventLimit`,
  whose copy is its own (`ErrorMessageMapper.hostMessage`): "Too many upcoming events" over "You can host at
  most 30 upcoming events. A place frees up once one has started or is cancelled." (reworded the same day, the
  second entry below: "…once one of them has started."), the number read from
  `AppConfig.Events.maxHostedUpcoming` (30, the backend's cap mirrored), in seven languages with the plural
  forms the number takes (`localization.md`, same date). On a create the refusal goes the way every typed refusal
  goes through `CreateFlow`: it is not among the failures that leave the outcome unknown, so nothing is looked up
  under the client id; the popup shows it; `createdEvent` stays `nil`, so the wizard stays open on its last step
  with the draft as typed and the same client id for another go. `CreateEventViewModel` names it to the flow as
  expected (`isExpected: { $0 == .eventLimit }`), so the line `Create failed for event <id>: eventLimit` is a
  warning, where every other kept failure of a create stays an error. On an edit the refusal reaches the popup
  through `EditEventViewModel`'s `WriteGate` like `capacityTooLow`, the form kept; the app offers no way to move
  a started event today, so only a stale form could earn it.
  **The mock mirrors the rule** (`MockEventRepository`): the events the caller hosts that start after the mock's
  `now` are counted (`hostedUpcomingCount`); a create that is not a replay is refused at
  `AppConfig.Events.maxHostedUpcoming`, and so is an update that moves an event from at or before `now` to after
  it; other hosts' events never count. No fixture hosts thirty, so no walk meets the refusal.
  **Tests.** `lilyTests/Events/MockEventRepositoryCapTests` (four: the thirty-first is refused and nothing is
  stored, a replay at the cap answers the stored event, an event moved into the past gives its place back, an
  edit that moves a started event ahead of now is refused at the cap and an edit of an upcoming one is not;
  two of the four made a game "started" by an edit the backend refuses, rewritten 2026-12-24, the last entry
  below);
  `CreateEventOutcomeTests.theEventLimitReachesThePopupAndKeepsTheDraft` (the popup, no lookup, one warning line
  and no error line, the draft and its id kept, the submit live again);
  `ErrorHandlingTests.theEventLimitNamesTheCapAndWhatFreesAPlace`; `BackendErrorCodeTests` (the table's row, the
  count 98, Laurel's list at 105); `LocalizedCatalogTests.theEventLimitAgreesWithItsCount` (Russian and Polish at
  30); `AppErrorCases` lists the case. **Not done:** no UI walk (the mock world would need thirty hosted events),
  and the popup's copy says "or is cancelled" though a host has no way to cancel an event in the app yet (an
  operator's removal and an account's deletion are what cancel one today): the owner's to reword if that reads
  wrong (reworded 2026-12-23, the next entry: the sentence names the start alone). `ErrorMessageMapper.message(for:)` is at its 40 lines: the next case in the events' arm needs the
  switch split.
- **A game's start and finish are held to the backend's window, and the `EVENT_LIMIT` sentence says only what the
  app offers (2026-12-23, with Laurel's finding JB-01 and its review's point L1 #8).** Laurel now refuses any
  instant a client sends for a game, a tournament or a match that lies more than a day before now or more than
  731 days after it (`time-window.past: P1D`, `time-window.future: P731D`, the rule `InstantWindow`,
  `400 VALIDATION_FAILED` "`<field>` is too far in the past or the future"). The app's pickers had no upper end,
  so a game three years ahead was typed, sent and answered with "Couldn't create your event. Check the details
  and try again in a moment.", with no word about the date. **The limits.** `AppConfig.TimeWindow`
  (`lily/Config/AppConfig+TimeWindow.swift`): `backendPast` (a day) and `backendFuture` (731 days) are Laurel's
  two values, which the mocks answer by; `future` (730 days, `futureYears` 2 times 365) and `past` (23 hours) are
  what the forms offer and accept, a day and an hour inside the backend's, so a clock that is somewhat off never
  earns the 400. The rule is one type, `InstantWindow` (`lily/Core/Validation/InstantWindow.swift`:
  `earliest(now:)`, `latest(now:)`, `admits(_:now:)` with both ends in, `admits(_:keeping:now:)` for an instant
  sent back as it is stored, compared at the second; `.forms` and `.backend`). The lower limit of a start is
  what it was: a quarter of an hour ahead for a create, a minute ahead for an edit.
  **Every picker of such an instant, before and now** (the tournament's three are in `tournaments.md`, same date):

  | Picker | Instant | Bounded before by | Bounded now by |
  |---|---|---|---|
  | `Features/Create/Views/Event/EventWhenPage.swift` (the wizard's When page) | the game's start | `viewModel.earliestStart...` (now + 15 minutes, no end) | `viewModel.earliestStart...viewModel.latestTime` (to now + 730 days) |
  | `Features/Events/Views/EventDraftForm.swift` (the host's edit) | the game's start | `viewModel.earliestStart...` (now + 60 seconds, no end) | `viewModel.earliestStart...viewModel.latestTime` (to now + 730 days) |
  | `Features/Events/Views/EventFinishTimeControl.swift` (shared by the two) | the game's finish | `viewModel.draft.startsAt...` (no end) | `viewModel.draft.finishRange(upTo: viewModel.latestTime)`: the start to now + 730 days |
  | `Features/Events/Views/EventFilterSheet.swift` (Explore's filter days) | none: the days filter the list on the device and are sent nowhere | nothing | untouched |

  **The validation.** `EventDraft.Issue.tooFarAhead` (after `endsBeforeStart` in the form's order): the start,
  or a set finish, later than `EventDraft.latestTime(now:)`; one issue for both, since a finish lies after its
  start. Its hint is `AppBranding.Forms.tooFarAhead(years:)`, "Pick a time within the next 2 years", shared with
  the tournament form; the edit form's Game footer names it and the wizard's When page owns it
  (`CreationSteps.eventStep(owning:)`). `EventDraftEditing` gained `latestTime`. `finishRange(upTo:)` answers the
  start alone when the start already lies past the window (a game stored before the rule): a range that ran
  backwards would trap in the picker. **No stored time of a game is kept out of the rule**, unlike a
  tournament's deadline: Laurel's edit asks a start in the future (`@Future`), so nothing an edit sends is an
  old instant, and the edit is judged like the create (`laurel/docs/notes/data-model-and-events.md`, same
  date). **The mock mirrors the rule** (`MockEventRepository.hasTimesInWindow`): a create or an update whose
  start or set finish lies outside `InstantWindow.backend` around the mock's `now` is refused before anything
  is read, with the route's fallback (`.eventCreationFailed`, `.eventUpdateFailed`), which is what the
  backend's bare `VALIDATION_FAILED` becomes in the app; nothing is stored. The mock still does not mirror
  `@Future` (it never did; it does since 2026-12-24, the last entry below). **Tests.** `lilyTests/Validation/InstantWindowTests` (Laurel's two values, the
  forms inside them, both ends in and a second past out, the kept instant, the comparison at the second);
  `lilyTests/Events/EventDraftWindowTests` (the start at the window's end and a second past it, a finish past
  it, an edit like a create, the order of the issues, the finish range, both view models' `latestTime`, the
  hint and its step); `EventDraftTests.eachIssueTriggersAlone` and `CreationStepsTests` list the new issue;
  `lilyTests/Events/MockEventRepositoryWindowTests` (six: the ends stored and a second past refused with
  nothing stored, the finish, a day back, what the form takes the mock stores, an edit, the order). **Not
  done.** The finish proposed by "Add an end time" is an hour after the start, so for a start within the
  window's last hour it lands past the window: the hint shows and the host moves one of the two (changed
  2026-12-24, the last entry below: the proposal stops at the picker's end). No UI walk
  reaches a date two years ahead (a walk would spin the picker through 730 days); the create and edit walks
  passed over the bounded pickers (`build-test-and-simulator.md`, same date).
  **The `EVENT_LIMIT` sentence.** The popup added earlier the same day said a place frees up "once one has
  started or is cancelled". What the app offers a host is Edit and nothing else: `EventRepository` has no
  delete and no cancel, no screen has such an action, and an edit cannot move a start into the past (the form
  and Laurel both ask the future). What Laurel counts (`events.max-hosted-upcoming`, `HostLimits`): the events
  the account hosts that start after now; one that has started no longer counts, and one that was removed
  does not either, which today means an operator's removal, the account's own deletion, or a
  `DELETE /api/events/{id}` no screen of the app sends. So the sentence names the one thing a host of the app
  will see: "You can host at most 30 upcoming events. A place frees up once one of them has started.", in
  seven languages with the plural forms as before (`localization.md`, same date).
  `ErrorHandlingTests.theEventLimitNamesTheCapAndWhatFreesAPlace` pins the English and that it names neither
  cancelling nor deleting; `LocalizedCatalogTests.theEventLimitPromisesNoPlaceForCancelling` holds each of the
  seven to that (the catalog's entry no longer carries "отмен", "cancel", "annul", "скасов", "odwoł") and
  `theEventLimitAgreesWithItsCount` to the number. When the app gains a way to delete or cancel a game, the
  sentence gains its second half back.
- **What the reviews of the two entries above found (2026-12-24: `fix/part1-lily-review-A.md`, `-review-D.md`
  and the screenshot judge's nit 5, under the review folder).**
  **The event mock was more lenient than Laurel.** It took a start up to a day back on a create and on an
  edit; Laurel's two requests carry `@Future` and answer 400, and `EventRefusals.requireSchedule` asks a set
  finish after the start at the stored second. `MockEventRepository.hasTimesInWindow` now asks all three (a
  start after now, a finish after the start at the second, both in the window) and answers the route's
  fallback otherwise. Two cap tests had made a game "started" by an edit that moved its start an hour back,
  which the backend refuses: the mock now takes a `clock` beside the instant its fixtures are laid out around
  (writes, the cap and the history divide read the clock; in the app it is the launch instant, as before), and
  the tests let the clock pass a game's start, the way a game starts on the backend. Not mirrored in the mock:
  the hourly cap on creates (below).
  **"Add an end time" from a start in the window's last hour** set a finish past the window, and the finish
  row then showed the picker's end, not the time the draft held (the judge's nit 5).
  `EventDraft.proposedFinish(upTo:)` is the usual hour after the start, never past the finish picker's end, and
  the control sets that: from a start half an hour before the window's end the finish lands on the end and is
  valid; from a start on the very last minute it equals the start, the row shows that, and the hint is the
  finish's own ("Set the finish time after the start"), whose way out is an earlier start.
  **Two expected refusals were logged as faults, and the 429 of an account's cap said nothing of it.**
  `EVENT_LIMIT` on an edit (Laurel's `HostLimits.forMove`) passed `EditEventViewModel`'s gate with no
  `isExpected`; a 429 from `events.max-created-per-hour` (and the tournaments' daily and the renames' hourly
  caps) was an error line under "Slow down a moment. Too many requests. Try again later.". Both gates now name
  `.eventLimit` and every `.rateLimited` expected (`AppError.isRateLimit`), so the line is a warning; the
  tournament create flow and the two rename paths (`ProfileFieldViewModel`, `CoachProfileEditor`) do the same
  for the 429. The copy of a 429 with a wait above a minute is its own now, with the wait as a person plans by
  it: "That's the limit for now" over "You've done this as often as you can for now. Try again in about 40
  minutes." (`auth-and-backend.md`, same date, for the rule and `RoundedWait`). The draft and its client id
  are kept as before, and the next tap is a new try.
  **Tests.** `MockEventRepositoryWindowTests` (7, on a fixed instant: a start at now, an hour back and a day
  back refused on a create, an hour back on an edit, a finish at the start, half a second after it and before
  it); `MockEventRepositoryCapTests` (5, over a clock that moves: exactly one place comes back when the first
  game starts, the started game cannot move ahead at the cap and can below it);
  `EventDraftWindowTests.anAddedFinishNeverLiesPastWhatItsPickerOffers`;
  `EditEventViewModelTests.theEventLimitOnAnEditReachesThePopupAsAWarning`, `aThrottledEditIsLoggedAsAWarning`;
  `CreateEventOutcomeTests.theHoursAllowanceReachesThePopupAsAWarningAndKeepsTheDraft`;
  `LocalizedCatalogTests.theEventLimitPromisesNoPlaceForCancelling` now fails for a language that has no
  sentence of its own (it read the English one and passed).
- **The game's Starts and Ends rows show the times the draft holds, and the far-date hint is read off the forms
  (2026-12-24, the evening; the judge's S1 and the gap in its evidence, `fix/y4-shots/JUDGE.md` under the review
  folder).** The start pickers of `EventDraftForm` and `EventWhenPage` and the finish picker of
  `EventFinishTimeControl` take their range widened to the time the row holds (`ClosedRange.holding(_:)`; the
  why is in `tournaments.md`, same date): a start or a finish outside the range was drawn as the range's nearer
  end while the draft, the hint and the request held the other. The rules did not move.
  The hint "Pick a time within the next 2 years" had been pictured in the tournament forms alone.
  `EventDateHintTests` reads it off both game forms in a window: the form's game section draws, between the
  Starts row and the next section, a caption whose ink is as wide as the sentence's own in the footer's font
  (and none for a start inside the limit); the wizard's when step stands taller by exactly the hint's line and
  the gap above it, with the sentence as `blockingMessage(on:)`; both Starts rows read the far start. Without
  `.tooFarAhead` in the footer's list, or with the page's hint taken out, each test fails
  (`fix/y4f3b-proofs/mutation-check.txt`).
- **A game that is no longer there for the caller, and the host taking somebody out (2026-12-25, part 2 of the
  2026-12-22 review's fixes, step Y3; Laurel's XC-02 and XD-13).**
  - **The backend's rules.** A private group's game follows the group: once the caller left the group, was
    removed or banned, the game, its roster, its invites and the leave answer `404 EVENT_NOT_FOUND`, and the
    game is in none of the caller's lists. The host may take a participant out (`DELETE
    /api/events/{eventId}/participants/{userId}`, the game as the host sees it for an answer); that person's
    later join, and the accept of an older invite, answer `403 BANNED` until the host invites them back.
  - **The detail follows the events tracker.** A game changes under an open detail without the detail's doing,
    and every such change already moved `eventChanges` (or does now: below). `EventDetailView` keys a task by
    the tracker's version (`EventDetailViewModel.followChanges()`): the version the detail opened at and the
    ones its own writes made ask for nothing (`acknowledgedVersion`), any other reads the game again
    (`readAgain(after:)`), and the roster with it when the game differs. A read the task cancelled settled
    nothing and is made again on return. Cost: one `GET` of the game for a detail that is up while another game
    changed; the lists pay the same change with a reload already.
  - **Gone.** `EVENT_NOT_FOUND` on any request of the detail (`noteGone(by:)`: the read above, the roster, the
    leave, the edit, the chat that could not be opened) sets `isGone`: the view dismisses, the game's room
    leaves Mine, the tracker moves so every list reads again without the row. The read made for a change from
    elsewhere closes the screen without a popup (nothing was asked); a request the user's own tap made shows
    the popup as before, with the words changed from "This event no longer exists. Pull to refresh the list."
    to "This event is no longer available." (the old body named a list the detail does not have, and the game
    may well exist). The roster page (`EventPeopleViewModel.isGone`) closes the same way.
  - **What moves the tracker for a departure.** `MyGroupsStore.onLeft` (new) is called with the group as Mine
    held it whenever a group leaves Mine: the caller's own leave, a removal or a ban told by
    `membership_changed`, a `404` on its detail. `AppDependencies.wireGamesToMemberships()` moves `eventChanges`
    when what left is a game's room or a private community, so the joined list drops the game and an open
    detail reads it again (`isJoined: false`, or the `404`). Nothing was added to the realtime controller.
  - **The removed person.** The join after the host's removal answers `.eventRemoval(.removedByHost)`
    (`RemoteEventRepository.join` restates the group's `BANNED` on this route; the inbox does the same for an
    event invite's accept): "You can't join this event. The host removed you from this event."
  - **The host's action.** On the pushed roster ("Who's in") a long press on a participant's row offers "Remove"
    (`participant-remove`), for the host alone and never on the host's own row
    (`EventPeopleViewModel.canRemove`), as a group's owner removes a member; a centered destructive alert asks
    "Remove Sam from the event?" with "They can join again only if you invite them." under it. The removal
    runs through `WriteGate`; a lost answer (a 500, no connection) and the refusal `NOT_A_PARTICIPANT` read the
    roster back before any popup (`LostAnswer`): "They're no longer in this event. They had already left." is
    said only over a list that agrees. A landed removal drops the row and moves the tracker (the detail's count
    and the lists follow).
  - **A guest does not invite.** In a private group's game only the group's members invite (the backend answers
    a guest `403 FORBIDDEN`): `EventPermissions` takes `isGuest` (`EventDetailViewModel.isGuest`: the game's
    group is private and is not among Mine's communities, judged once Mine has answered) and offers no Invite.
  - **Errors.** `AppError.eventRemoval(EventRemovalFailure)` (`removedByHost`, `alreadyOut`), one nested case
    for the two because `AppError.swift` and `ErrorMessageMapper.message(for:)` stand at their lint limits; its
    copy is `ErrorMessageMapper.eventRemovalMessage(for:)`.
  - **The mock.** `MockEventRepository+Roster.swift`: `removeParticipant` with the backend's refusals in its
    order (no session, a game that is not there, `NOT_HOST`, `HOST_CANNOT_LEAVE`, a repeat for somebody already
    removed answered with the game, `NOT_A_PARTICIPANT`), the removed kept out of a later join, the read rule
    (`isThere`: a private group's game is there for the group's members alone; the mock keeps no guests) and
    the departure pass (`withdrawFromGames(ofGroup:)`, called by the group mock's leave of a private community:
    an upcoming game the caller hosts there is cancelled with its room, one they joined loses them, a started
    one keeps its roster). The mock world has one actor, so nobody takes the caller out: `noteRemovedByHost`
    is the seam the tests use. It also had no game the caller hosts with other people in it: `-mock-hosted-game`
    adds one ("Thursday futsal", four players: `MockEventFixtures+HostedGame.swift`), as `-mock-shared-venue`
    adds its two. The mock groups keep no bans and the mock invites no second sender, so `CANNOT_INVITE` for a
    banned invitee and "Only the host can invite this person back" have nothing to stand on there.
  - **Tests.** `EventDetailPresenceTests` (12), `EventPeopleRemovalTests` (8), `MockEventRosterTests` (6),
    `GamesFollowMembershipsTests` (4, through the mock composition root), two cases in
    `RemoteEventRepositoryTests`; the walk `LilyPeopleTests.testTheHostRemovesAParticipantAfterConfirming`.
    **Not walked:** the removed person's side and a game going while its detail is up (one actor in the mock;
    unit tests through the composition root stand for them).

## 2026-12-25: Done on the wizard's map, and a decimal price under a language fixed in the app (review findings LC-05, LC-06)

- **Done chooses the spot the pin stands on while the place is not chosen (LC-05).** The picker's settle rule
  (`PickerSettlePolicy.isAChoice`) reads a settle within a metre of the draft's spot as the map's arrival, which
  is right for an edit form and left Done a mere way out when the pin stands on a spot the flow only proposed
  (the position from `prepare()`, a tapped suggestion whose name was changed since). `LocationPickerView` takes
  `confirmsOnDone`: Done then writes `PickerSettlePolicy.spotConfirmedByDone(underPin:proposal:)` through the
  binding, which is the last settle's spot, or the proposal itself before anything settled, and nothing for a
  draft with no spot at all (the map only arrived somewhere). `WizardMapPage` passes it as "not chosen yet by
  the flow's own rule": `placeChosen` for an event, a group and a tournament, `CoachAreaDraft.isChosen` for the
  coach flow, so a coach's tapped town with its name cleared stays an area and does not become a venue's spot
  by a Done. The edit forms and the coach's profile page keep Done as it was. The settle state is one value
  now (`settledSpot`, `nil` until the first settle) instead of a flag beside it.
- **What the simulator showed, which the review could not: the symptom is masked in the wizards.** A probe
  (one `NSLog` in `settle`, removed; its output is `fix/p6-y6a-proofs/map-settle-probe.txt` in the review
  folder) ran under the smoke walk and the edit walk on an iPhone 26.5 simulator. In the edit form the arrival
  settles 0.00 m and 0.00004 m from the stored spot, as the rule assumes. In the wizard the first settle comes
  while the map is 764 pt high, before the footer has its room, and the point under the pin is then
  **1,788.7 m** from the camera's centre and from the proposal; the rule reads that as a move and stores it; two
  settles later, at 614 pt, the pin is back within 0.05 mm of the proposal, 1,788.7 m from the stored spot, and
  that is stored too. So on this simulator opening the wizard's map chooses the proposed position by itself,
  whether the page is left by Done or by Back, and the row reads "Spot set" with or without this fix (the walk
  passed with `confirmsOnDone` forced off). **This is a defect of its own and is not fixed here**: the arrival
  is read as the user's choice, and for the moment between the two settles the draft holds a spot 1.8 km away.
  A sound fix needs a rule for what the user's own move is (the settle count was given up for the distance on
  purpose, `theMoveIsJudgedNotTheSettleCount`), and evidence from a phone, whose iOS is 27. Done's confirmation
  is what makes "here" work wherever the arrival is not read as a move, and stays right once it no longer is.
- **Tests.** `PickerSettlePolicyTests`: `doneOverAProposalConfirmsTheSpotThePinStandsOn`,
  `doneBeforeTheMapSettledConfirmsTheProposalItOpenedOn`, `doneOverADraftWithoutASpotConfirmsNothing`,
  `aProposalConfirmedByDoneIsTheUsersChoice` (the first, second and fourth red with the rule taken out). The
  smoke walk's `openWizardMapAndReturn` now reads "Not set" before the map and "Spot set" after Done; for the
  reason above it does not tell the fix from the arrival, and says so here rather than in its name.
- **A price with decimals under a language fixed in the app (LC-06, marked LIKELY).** Confirmed, for other
  locales than the finding's. Measured on this Mac's Foundation and pinned on the simulator's: a locale built as
  the app builds it (`AppLocale.Context.locale(for:current:)`) takes the **region's** number symbols when the
  pair is no locale of its own, so Polish in Ireland (`pl_IE`), Russian in the US and Ukrainian in Ireland
  read "7.50" and the finding's own scenario does not occur. Where the pair is a locale of its own the
  language's symbols win: French on an English Canadian phone needs a comma the pad does not have, English
  (or any other of the seven) on a French Canadian phone needs a point, Portuguese in Switzerland, Spanish in
  Brazil. The decimal pad's one separator key is the system's; the language fixed in the app lives in
  `AppLocale` alone, which the keyboard never hears of. `Price.parseAmount` now reads the other of "." and ","
  as the decimal mark where it can be nothing else: the text holds exactly one such mark that is not the
  locale's own and at most two characters follow it (a group is three digits). "1,500" in en_US and "1.500" in
  de_DE stay unreadable, as before; a seeded text still reads back unchanged. The same parser reads a coach's
  offer and pack prices. Not seen on a device whose region and app language differ this way; the pad's key
  was not looked at.
- **Tests.** `EventDetailsTests.aForeignSeparatorIsNeverAHundredfold` (three pins turned from "unreadable" to
  the amount, ten texts that stay unreadable added) and
  `thePadsSeparatorReadsAsTheDecimalMarkUnderALanguageFixedInTheApp` (both red without the fallback); the three
  suites that used "5,50" or "210,50" as their unreadable example in en_US use "5,500" and "2,105".

## 2026-12-25, later: the map picker's arrival chooses nothing (the finding step Y6a left)

- **Confirmed by a walk.** On the Place step of the event wizard the row read "Not set"; the map was opened over
  the proposed position, left alone and left by Back, and the row read "Spot set"
  (`LilyEventEditTests.testTheWizardsMapChoosesNoSpotByItself`, red before the fix: "the map's own arrival must
  choose nothing"). The probe of step Y6a explains it: the arrival settles four times, the first two while the
  map is 764 pt high, where the point under the pin converts 1,788.7 m from the camera's centre.
- **What the person's own move is: a camera position MapKit wrote.** A second probe (`fix/p6-y6b-proofs/
  map-arrival-probe.txt` in the review folder; one `NSLog` per settle and per write of the `position` binding,
  removed) showed that the `Map` writes the binding it is given exactly when the person acts: at the start of a
  drag (`positionedByUser`), and at a tap on its location button (`followsUserLocation`). Through the four
  settles of an arrival it writes nothing, and the page never writes it after `init`. So `LocationPickerView`
  keeps `movedByUser`, set by `onChange(of: position)`, and `PickerSettlePolicy.isAChoice(_:current:movedByUser:
  minimumMoveMeters:)` refuses every settle of a camera the person did not set, however far from the spot it
  lands; a settle they caused is judged by the distance as before (a metre). The settle count
  (`isFirstSettle`) is gone from the rule: the arrival settles four times in the wizard and twice in the edit
  form, and with no spot at all the second settle used to count.
- **Done.** `spotConfirmedByDone(underPin:proposal:)` is unchanged; the page now hands it `movedSpot`, where the
  pin stood after the person's last move, so Done over a map nobody touched confirms the proposal itself, not a
  point the arrival reported. Back confirms nothing.
- **What follows for a draft.** The spot of a wizard's draft is the proposal (not chosen), a spot the person
  moved the map to, or the proposal confirmed by Done. Opening the map and going back leaves "Not set" and Next
  off, where the arrival used to turn both. The edit forms and the coach's profile page are unchanged in what
  a person sees: their arrival was no move before either.
- **Not seen:** the location button's move on the simulator. The tap wrote the binding (the probe's last line),
  but the device has no position for MapKit to move to, so no settle followed; on a phone the settle that
  follows the button is taken as the person's, as a drag is. iOS 27 was not looked at.
- **Tests.** `PickerSettlePolicyTests`: `theMapsOwnArrivalIsNoChoiceHoweverFarItSettles`,
  `aPickerWithoutASpotTakesOnlyWhatThePersonMoved`, `aMoveBelowTheMapsPrecisionIsNoChoice`, and the older cases
  on the new signature. UI: the new walk above; `testOpeningTheMapOnAnEditedGameTurnsSaveOnOnlyAfterADrag` (a
  drag still counts, an arrival still does not) and the smoke walk's Done over the proposal.

## 2026-12-26: the caller's own games come a page at a time, a game that began keeps its start, the filter ends where a listing stops reading (step Y8: the app's half of Laurel's L10 and L9)

Nothing below has run on a simulator (the service was lost during the step); the tests compile, the runs are owed.

- **`scope=joined` and `scope=past` are paged.** `EventRepository.page(of:after:)` asks
  `GET /api/events?scope=…&limit=50[&cursor=…]` and reads `{items, nextCursor}`; `PageOrList` reads the bare list
  of a backend from before the paging as the one page. `events(in:near:)` stays for Explore and a group's games.
  Home's list (`EventListViewModel`, `+Paging`) reads the first page on a load and never loops at launch; the
  last card showing asks for the next (`EventCardList.onReachEnd`, `loadMore()`). A repeat is dropped by id, rows
  land by their start, a page that is empty and names a next one is followed within four requests
  (`AppConfig.Events.pageRequestsPerAsk`), a page asked for before a reload is dropped, a failed page keeps the
  list and its cursor. The snapshot is still what the list held. A game the caller just wrote stands over an
  answer for ten seconds (`ownWriteGrace`), since the backend's index may answer a moment late.
  The Profile's Activity opens on the first page of past games; "Show more" reads the next page only once every
  game held is shown (`ActivityViewModel.readMoreGamesIfShown()`).
  Known and left: four empty pages in a row with more named read as an empty Home until the next load.
- **A game that began keeps its start.** Laurel takes a start sent back as stored whatever the hour and answers
  `409 EVENT_STARTED` to any other start once `startsAt <= now`. `EditEventViewModel.fixedStart` is the stored
  start from that moment: the form shows it as a row with "The event has started, so its start can't change."
  and no picker, and what is saved carries it, also when a picker held another start as the game began. A start
  left where it is never earns `.startsAtTooSoon` (before the start either). On an edit the code is restated as
  `AppError.overtaken(.eventBegan)`; on an invite it still means the invites closed.
  This also makes a begun game editable at all: until now its own past start held Save off.
- **The mock** judges an edit as `EventRefusals.requireEditedSchedule` does (`MockEventRepository+Schedule.swift`):
  the finish after the start before anything is read, the host, then the times against the stored ones. The old
  "a started game moved ahead takes a place again" is unreachable and gone. `-mock-begun-game`
  (`MockHostedGame.begun`) makes the hosted game of `-mock-hosted-game` one that began an hour before the launch:
  the mock's clock is the launch's instant, so no game begins by itself.
- **The filter's far end** (150 km) is tied by `ReadRadiusTests` to `AppConfig.Events.backendReadRadiusKilometers`,
  Laurel's `ranking.read-radius-km`; the coaches' slider ends at 50 km, which means "any".
- **Not mirrored, with the reason:** a deleted game's cancellation notice (the app has no route that deletes a
  game, so the mock has no delete).
- **Tests (compiled, not run).** `OwnGamesPageTests`, `EventListPagingTests`, `ActivityPagingTests`,
  `EditBegunEventTests`, `MockEventRepositoryBegunGameTests`, `ReadRadiusTests`; the walk
  `LilyEventEditTests.testAGameThatBeganKeepsItsStartAndTakesANewTitle`. Home's paging is not walked: the mock
  world joins the caller to three games.

## 2026-12-26, later: the start's daily allowance, a place named from its spot alone, and the low bucket of LC (part 11, track t2)

- **Six moves of the start a day (the app's half of Laurel's part 9).** `PUT /api/events/{id}` answers `429` with
  a `Retry-After` to the day's end once a game's start moved six times in a day. `RemoteEventRepository.update`
  restates a 429 whose wait is longer than `AppConfig.API.longRetryAfter` as
  `AppError.startMovesSpent(retryAfter:)` (a moment's throttle stays `.rateLimited`); its copy says that only the
  start is held ("The start can't move again yet"), and `EditEventViewModel.submit` puts the draft's start back to
  the stored one, so the next Save carries the other changes: the backend always takes a start sent back as
  stored. `MockEventRepository` counts the moves (`AppConfig.Events.maxStartMovesPerDay`, judged after the
  schedule and before the capacity floor). A warning line; never repeated by itself.
- **`PlaceResolver` only names a spot (LC-03, LC-14).** `resolve(_:)` ran only behind `canSubmit`, where the place
  is chosen and has a spot, so its forward lookup never ran: `GeocodingService.coordinate(for:near:)`,
  `CoreLocationGeocoder`'s forward half, `PlaceMatchPolicy`, `AppError.placeNotFound` and its two strings are
  removed (this supersedes what the 2026-11-05 and 2026-11-06 entries say of them). What is left names a bare
  pin, no longer throws, and waits at most `AppConfig.Events.placeNameTimeout` (5 s) for the geocoder; the
  coordinates stand in after that.
- **A draft that aged (LC-02).** `issues` reads an observed counter that `submit()` moves when it finds the draft
  no longer passing, so the button and the hint are drawn again from the clock (one debug line).
- **A refused join or leave that the read-back contradicts (LC-04).** The popup stays (pinned by
  `aRefusalStaysReportedEvenWhenTheCallerIsIn`), and the room follows the read-back: in means the room is synced
  into Mine, out means Mine is reloaded and the room dropped.
- **Smaller.** The filter line's English reads "N+ joined" (LC-12; the six translations already said so); a
  repeated mock create is compared as the payload the wire carries (LC-17 (2)); a map stack's id and pin are its
  first member's by id, so a reordered feed neither renames nor moves it (LC-19; a member that joins the spot
  with a smaller id still can); `showsGroupRow`, `explainsNoEligibleGroups`, `belongsToGroups`,
  `EventFilter.includes(_:)` and `EventPermissions.none` are gone (LC-07; `isLoadingParticipants` is read and
  stays); the wizard's place step and hosting-group step are one view each, `WizardPlacePage` and
  `WizardHostingGroupPage`, moved and not redrawn (LC-08).
- **Left.** LC-11 (the mock's roster is not whole), LC-13 and LC-16 (a run or a design call), LC-15 and LC-20
  (the owner's questions), LC-17 (1), LC-18 (5).
- **Tests (written, not run).** `MockEventRepositoryStartMovesTests`, `EditEventStartMovesTests`,
  `RemoteEventRepositoryStartMovesTests`, `EventDraftAgedStartTests`, `PlaceResolverTests` (rewritten),
  `EventDetailRoomTests` (+3), `EventMapStackTests` (+2), `MockEventRepositoryCreateTests` (+1).

## 2026-12-26, the night: a game whose host is suspended, as each screen meets it (the owner's answer A1, the app's half)

Nothing below has run; the tests are written. Laurel's half (its branch at `9ec9cef`, `fix/answers-laurel.md` in
the review's folder): a game whose host is suspended is withheld from anyone not in it. It answers them `404
EVENT_NOT_FOUND` on `GET /api/events/{id}`, on `GET`, `POST` and `DELETE /api/events/{id}/participants`, on
`GET /api/events/{id}/invitees`, `POST /api/events/{id}/invites` and on `POST /api/inbox/{itemId}/accept` of an
invite into it; its room answers them `404 GROUP_NOT_FOUND`. A player in such a game still reads it, and gets
`409 INVITE_LIMIT` from the invitees and the invites. No new field and no new code, so the question for the app
was whether what each screen already says of those two codes is true of this case.

- **`EVENT_NOT_FOUND`, read through.** The lists never hold the game, so it is met by an id kept from before.
  The detail closes on it from any of its requests (`EventDetailViewModel.noteGone`: the load, the roster, a
  join, a leave) with the popup "Event not found / This event is no longer available."; the roster page closes
  the same way (`EventPeopleViewModel`); a link, a reminder or a push opens nothing and shows that popup
  (`EventOpener`), a pushed loader page says "This event is no longer available" in place
  (`EventLoaderViewModel.notFound`); a chat's card of the game reads the same words
  (`SystemRowContent.unavailableEventIDs`). An accepted invite into it is refused with the popup and the card
  keeps its buttons: the invite stands again when the game is back, so `endsTheInvite` does not count it
  (`InboxViewModelEventTests.anInviteIntoAGameThatIsNotThereForTheCallerIsRefusedAndStays`). All of it is true
  of a withheld game; only the comments that listed the reasons were short of one, and name it now.
- **`INVITE_LIMIT`, two things changed.** (1) The popup's second sentence said "This event has invited as many
  people as it can.", which is not true of a withheld game. The code cannot tell the two, so the sentence says
  both: "This event has invited as many people as it can, or isn't taking new people at the moment." (the key
  replaced in place, seven languages; the title "Can't invite more people" stands, as Laurel's note expects).
  (2) The refusal now also comes on the read of the candidates, where the sheet used to answer any failure with
  the popup and then "Couldn't load people / Check your connection and try again." with a Try again that could
  only be refused again. A game's own word on that read (`INVITE_LIMIT`, or `EVENT_NOT_FOUND` for somebody who
  is out of it by now) is no failed read: the sheet says it where the list would stand, with the invite glyph,
  the refusal's title and sentence, no retry and no popup (`CandidateListContent.closed`,
  `InvitePeopleViewModel.closure`; a warning in the log, "No invites into event <id>"), as the loader page says
  "no longer available" in place. On the send the same answer stays a popup over the list, the row open. Every
  other failure of the read is as before, and a group's and a tournament's sheets are unchanged.
- **The room.** Nobody who is not in the game reads its room from a screen: the chat entry is a participant's,
  and the accept reads the room only after it landed. `GROUP_NOT_FOUND` on an open chat is the chat's own
  "gone" (`ChatViewModel.isGone`), unchanged.
- **Not mirrored in the mock world**: no mock host is suspended, so neither answer is reachable in the app
  under `-mock-events`; the tests stage the two codes (`InvitePeopleViewModelTests`, three new cases, one with
  two arguments; `RemoteEventInviteRepositoryTests`, `EVENT_NOT_FOUND` on both routes;
  `CandidateListContentTests`, one; `ErrorHandlingTests`, the sentence).
- **New for the pictures owed at the end of the plan** (reachable only against a Laurel with a suspended host:
  admin CLI `suspend <sub>`, then as a player of one of their upcoming games open its detail and tap Invite):
  the invite sheet reading "Can't invite more people" and the sentence above in place of the list.
- **Left, as Laurel's note says:** a game that had already begun when its host was suspended is not withheld.

## 2026-12-26: the events contracts are rewritten in the present tense (review finding LDOC-13, the owner's answer A24)

The owner decided on the review's finding LDOC-13: a contract (`EGM.md`) over 50 KB does not fit in one read, so
each is rewritten from the code in the present tense (what stands today, no dates), its history moves to the
notes, and from now on a contract is rewritten, never appended to. The moved files are append-only histories kept
for their reasons and dates; their superseded entries are not marked reliably, so the code and the present contract
win over them.

- **`lily/Features/Events/Models`.** The contract at `docs/egm/lily/Features/Events/Models/EGM.md` was rewritten
  (57 KB to 31 KB); its history is at `docs/notes/egm-history/Features-Events-Models.md`.
- **`lily/Features/Events/Views`.** The contract was rewritten (115 KB to 75 KB) and is in parts, because the
  directory's 37 files do not fit one file under 50 KB: `docs/egm/lily/Features/Events/Views/EGM.md` is the head
  and the index, and beside it stand `EGM-Explore.md` (the Explore screen, the cards, the filter, the "+"),
  `EGM-Map.md` (the map, the app's own tap, the panel and its pages, the map card of a detail), `EGM-Detail.md`
  (the detail, its people list, the detail reached by id) and `EGM-Forms.md` (the edit form, the fields the
  wizard shares, the place fields and the map picker), each whole by itself. Its history is at
  `docs/notes/egm-history/Features-Events-Views.md`. The repository's citation checker reads `EGM.md` files
  only, so a part (`EGM-<Part>.md`) is checked by naming it to the checker's `check` function.

## 2026-12-27: the last fix wave before the merge (final review Y-GAMES-02 to -07, and the app's half of Laurel's L-EVENT-01 and L-TOURN-02)

- **A new finish of a game that began (Y-GAMES-03).** The edit of a begun game kept its start and held a new
  finish only to "after the start" and "not too far ahead". Laurel's `EventRefusals.requireEditedSchedule` takes
  a finish that is the stored one or lies in its window (a day back), so "Add end time" on a game that began
  thirty hours ago (start plus the usual hour) earned a bare 400 and the generic popover. Now: `EventDraft.Issue
  .endsTooFarBack` for a set finish earlier than `InstantWindow.forms.earliest(now:)` that is not
  `Rules.storedFinish` sent back (`EditEventViewModel` hands the stored finish to `Rules.editing`); the hint is
  the forms' "Pick a time no more than 23 hours back"; the finish picker begins at `earliestFinish`
  (`InstantWindow.forms.pickerEarliest`) where the start lies before it, and an added finish lands no earlier.
  A create is unchanged: its start lies ahead. The schedule rules moved to `EventDraft+Schedule.swift` (the
  main file stood at SwiftLint's file limit). Tests: `EditBegunEventTests` (+3), `EventDraftWindowTests` (+1).
- **Log levels (Y-GAMES-04).** A join refused because the host took the caller out
  (`.eventRemoval(.removedByHost)`) and a join or leave answered `EVENT_NOT_FOUND` (the screen closes) were
  logged at error by the detail's gate. Both are expected now (`AppError.isParticipationRefusal`, in
  `Models/AppError+Participation.swift` with `isParticipationConflict`, which stays the read-back's rule: the
  two leave nothing to read back). The roster page's gate expects `.eventNotFound` as well.
- **Home's count line (Y-GAMES-05).** The line counted the rows read so far ("50 events", then "100 events").
  `EventListViewModel.totalCount` is the number once the list is read to its end and `nil` while a cursor
  stands; `HomeOverview.slot` then draws no number. The line keeps its room (drawn clear, hidden from
  VoiceOver), so the cards do not move when the number goes or comes. No new copy: a "50+" would have needed a
  plural key in seven languages. Left: a first frame from a snapshot holds no cursor, so a list longer than the
  snapshot shows the snapshot's own number until the launch's load answers.
- **An ask that could not be made (Y-GAMES-02, plausible, proven by reading and fixed).** The next page is asked
  for from the last card's `onAppear`, which SwiftUI calls once for a row that stays on screen. `loadMore()`
  returned without a trace while a load was out or while a page asked for a list read again since was still
  out, and the view asked only while `hasMore`, which a snapshot's first frame never is. A reader at the end of
  the snapshot while the launch's load was out got no second page until they scrolled away and back. Now the
  view tells the list every time, and the list remembers one owed ask (`OwnGamesPaging.owesNextPage`) and makes
  it when that load or page settles (`loadMoreIfOwed`, called at the end of `load()` and after a page). A
  second ask while the list's own page is out is still dropped, so a page is asked for once. Not changed: an
  ask that brought no row but a cursor (more than four empty pages) or that failed waits for the row to show
  again, as before. Tests: `EventListPagingTests` (+3).
- **The grace for own writes (Y-GAMES-06, plausible, proven by reading and fixed).** A join made on a detail
  opened from Explore, Chats, a profile or the Coaches tab reached Home's list as a tracker bump only: the
  list reloaded with no write to hold over an index that lags (the lag is Laurel's own word, usually well
  under a second, so this was rare). The composition root now wraps the detail's and the create's callbacks
  (`AppDependencies.tellingHome`): the caller's own callback runs, then `lists.homeEvents.noteOwnWrite`. And a
  later page goes through `applyingOwnWrites` like the first, so a game left a moment ago does not come back
  with it. Not proven against a real backend (it needs the lag). Tests: `EventListOwnWritesTests` (new: the
  grace test moved there, +3), `AppDependenciesEventFactoryTests` (+2).
- **The mock lists a begun game where Laurel does (Y-GAMES-07).** `MockEventRepository` listed a game that
  began under `upcoming` and `joined`; Laurel's `EventListings` holds both to `startsAt >= now` and lists the
  rest under `past`. The mock does the same now, and the hosted game of `-mock-hosted-game` takes its place by
  its start instead of the list's end. `-mock-begun-game` is therefore on neither Home nor Explore: the walk
  `LilyEventEditTests.testAGameThatBeganKeepsItsStartAndTakesANewTitle` opens it from Profile, Activity, as a
  host in production does. (The walk had failed in the full run for another reason: it expected the start row
  to read "Starts", and the form's row is titled "When".) Seen and left: the mock's `.group` scope still lists
  a begun game of a group, where Laurel's `GroupEvents` does not; no fixture has one. And the edit sheet of a
  detail pushed on the Profile sheet's stack is a sheet over a sheet, against the one-layer rule; the walk now
  goes through it.
- **Nobody is taken out of a game that began (Laurel's L-EVENT-01).** Laurel answers the host's removal on a
  begun game with `409 EVENT_STARTED`, which the app read as the invites' "Invites can only be sent before the
  start." `RemoteEventRepository.removeParticipant` restates it as `.eventRemoval(.gameBegan)`: "This event
  has already started" / "Nobody can be removed from it any more." (a new key, seven languages, native read
  owed). `EventPeopleViewModel.canRemove` is false from the start on (a clock in its `init`), so the row
  offers no Remove; `remove` itself asks for the host and the person alone, so a row drawn before the start
  still sends and the refusal says why. The mock refuses in Laurel's order (after the repeat and the person
  who is not in). Tests: `RemoteEventRepositoryTests.theRosterRoutesRestateThreeCodes`,
  `MockEventRosterTests.nobodyIsTakenOutOfAGameThatBegan`, `EventPeopleRemovalTests` (+2).
- **Whom the host took out is among their candidates (Laurel's L-TOURN-02, the game's half).** Laurel offers the
  host the people in the game's `excludedUserIds`, `via: "event"` with the game's title, by name among the
  rest. The app had the value and its caption ("Played <title>") already. `MockEventInviteRepository` offers
  the same (`MockEventRepository.removedUserIDs`, `[InviteCandidate].withAssured`). Test:
  `MockEventInviteRepositoryTests.theHostIsOfferedWhomTheyTookOut`. The tournament's half is in
  `tournaments.md`, this date.

## 2026-12-27, the second round: a game that began stays off Home after its host's edit, and a detail inside a sheet pushes its forms (the last review's DY-01; the screens' sheet over a sheet)

- **A game that began was put back on Home (DY-01).** The morning's fix for Y-GAMES-06 tells Home's list of a
  write made on any screen (`AppDependencies.tellingHome`). The list then holds, for the grace, a game the
  caller is in that its answer lacks, on the reading that the backend's index lags. But the joined list lacks a
  game that began on purpose: Laurel's `EventListings.joined` and the mock list `startsAt >= now`. So the host
  who opened a begun game from Profile's Activity and saved an edit found it first on Home's games, in the
  snapshot too, until a read after the ten seconds. `applyingOwnWrites` now puts a joined game back only while
  its start is not past, and `listsByStart` for `.joined` takes the same condition, so a change to a begun game
  from Home itself takes it off the list (`EventListViewModel.startsAhead(_:)`, the one place the rule
  stands). The removal half of the grace is as it was. Tests:
  `EventListOwnWritesTests.aGameThatBeganIsNotPutBackOverAnAnswerThatLacksIt`, `aGameStartingNowIsStillPutBack`
  (the listing's `>=`), `EventListChangeTests.aGameThatBeganLeavesHomeWithItsChangeAndIsTakenByNoList`; the walk
  `LilyEventEditTests.testAGameThatBeganKeepsItsStartAndTakesANewTitle` now closes the profile's sheet after the
  save, opens Home and finds no "Thursday futsal" there.
- **A sheet over a sheet.** Edit on a game opened from Profile's Activity raised the edit form as a sheet on
  the profile's sheet (`final-review/shots/small/09-begun-edit-form.png` of the review folder: two sheet edges).
  The rule is one layer of sheets. The stack a page stands on now says whether it is a sheet's own
  (`StackPush.standsInSheet`, set by `pushesByValue(onto:inSheet:)`; the profile's stack is the one that sets
  it), and the detail's forms go through one modifier, `eventDetailForms(editing:inviting:of:dependencies:)`
  (`Features/Events/Views/EventDetailForms.swift`): anywhere else the two flags present the sheets they always
  did (`EditEventSheet`, `InvitePeopleSheet`); on a sheet's stack each flag is answered with a push by value
  and cleared at once, as an opened room is (`chatDestination`), and the form is a page: `EditEventPage` (the
  same `EventDraftForm` in a `DraftScreen`: Save in the bar, the back button the way out, hidden with the
  sheet's swipe locked while the write is out) and `InvitePeoplePage` (the invite list without Done). The form
  itself did not change. `EventEditDestination` carries the detail's own view model and is equal by identity:
  with two details on one stack SwiftUI uses the destination declared nearer the root, and the saved game must
  still go back to the detail that asked. `InvitePeopleSheet` (Groups) is now that page at the root of a stack
  of its own, with Done.
- **What else a page on the profile's stack still raises as a sheet** (found by reading every `.sheet(` and
  `.fullScreenCover(` of the screens `groupDestinations` registers; none changed, each is another screen's
  and not the same small change):
  - `UserProfileView` (a person opened from "Who's in"): the report sheet (`ReportSheet`, a half sheet with its
    own lock). Its member's mark already goes straight to the offer there (`\.memberMarkOpensOffer`).
  - `TournamentDetailView` (a finished tournament opened from Activity, or any reached through a group): its
    one `sheet(item:)` of six forms (edit, the team's name, invite, report, a match, add a player).
  - `GroupDetailView` (a group in common opened from a profile): the edit form, the invite list, and the
    creation wizard (a sheet, or a cover on the phone).
  - `ChatView` (the detail's "Open chat" pushes it on the sheet's stack): the picture viewer and the camera as
    covers, the poll's composer and voters, the report sheet, "Add to calendar".
  - `GroupChatInfoView`: add people, the invite link, rename, report.
  The mechanism is there for each (`stackPush.standsInSheet`); a form whose model needs nothing of its
  presenter moves as the invite list did, one that hands a result back as the edit form did.
- **Seen, by a scratch walk and small pictures (the walk deleted after).** The begun game's edit form inside
  the profile's sheet: one sheet edge, the bar's back button ("Thursday futsal") and Save, no Cancel. An
  upcoming game reached inside the same sheet (Activity, a past game, "Who's in", Jonas, the group the two
  share, its game "Sunset 5-a-side"): Invite pushes "Invite people" with the back button alone, no Done, and
  Back returns to the game. Outside a sheet both are the sheets they were (`LilyEventEditTests
  .testHostEditsTheirGameFromTheDetail`, `testActionRowOpensTheEventChatInPlaceAndTheInviteSheet`; the group's
  and the tournament's invite sheets, which share `InvitePeopleSheet`: `LilyGroupsTests
  .testInvitingAPersonFromTheGroupMarksThemInvited`, `LilyTournamentTests
  .testActionRowOpensTheChatInPlaceAndTheInviteSheet`). A lesson for the next walk through that sheet: the tab
  root under a sheet stays in the accessibility tree, so a row the root also shows (a group's tile on Explore,
  a game's card) matches twice; open the sheet from a root that has no such row, or the query is ambiguous.
  The passing lines are in `final-review/fix-lily-a.md` of the review folder, "Second round".

- **A place name that arrives after its deadline is not read (2026-12-27).** `PlaceResolver.placeName` answered
  the geocoder's name whenever one had landed by the time it looked, also after `Deadline.within` had thrown: the
  cancelled lookup may still answer a moment later, so the draft took a name or the coordinates by a race. On
  expiry it now returns the coordinates at once, as its log line says. Evidence: `PlaceResolverTests
  .aGeocoderThatDoesNotAnswerIsNotWaitedFor` passed in two whole unit runs and failed in the third of that day
  ("Mauerpark" where the coordinates were expected); after the change it passes in the whole run and three
  times alone.

## 2026-12-29: the mock settles a departure from a private group game by game, as Laurel's pass does

Laurel's `GroupWithdrawals` (`../laurel`, branch `admin-read`) takes whoever is out of a private group out of
the room of every game of it, begun long ago or not, the game's host included. The mock differed in three
places, all for a game that began: it kept a host's place in the room; it dropped a participant's place but
left the room's member count and epoch where they were; and it touched the room of a game the leaver held no
row in.

- **The rule in the mock** (`MockEventRepository.withdrawFromGames(ofGroup:)`, run by the group mock's leave of
  a private community). A game ahead that the caller hosts is cancelled with its room. A game ahead that they
  joined loses them: the count one lower, `isJoined` false, the epoch one on, the room's row gone. A game that
  began keeps its roster, which is history (`participantCount`, `isJoined` and the host stay), and the
  caller's row in its room goes, a host's too (`MockGroupRepository.leaveBegunEventRoom(for:)`): the room is
  one member fewer than the game has players and one epoch on, which the game mirrors. Nothing happens where
  they hold no row, so a second pass changes nothing. Nothing is touched for somebody the group holds as a
  member again, and what a pass took is not given back by a later admission: the roster names them, the room
  is not there for them.
- **How the room counts.** A mock room's count is its game's `participantCount` on every sync. A room the
  caller was taken out of while the roster kept them is remembered (`MockGroupRepository.roomsLeftOnRoster`)
  and counts one fewer until the roster stops naming them (a leave).
- **A leave's epoch.** Laurel moves the epoch with the room row that goes. The mock's `leave` moved it always;
  it now moves it when the caller holds a row in the room, so the leave of a begun game by somebody the pass
  took out of its room moves nothing.
- **What the mock does not hold.** The pass is the caller's. The mock has one actor and holds nobody else's
  place in a game (the other players are drawn names, not the group's members), so the caller removing or
  banning another member runs no pass over that person's games, ahead or begun; and no fixture invites the
  caller into a private group's game, so there is no pending invite for the pass to withdraw.
- **No UI walk depended on the old behaviour.** One walk leaves a private group
  (`LilyRosterTests/testLeavingAPrivateGroupSaysWhatGoesWithItAndClosesItsDetail`, Climbing Buddies, which has
  no game in the mock world); the one fixture game of a private group is in Sunday Padel Crew, which the
  caller owns and cannot leave.
- **Evidence.** `MockPrivateGroupGamesTests` (six cases, the begun game at an hour and at five weeks),
  `MockEventRosterTests` unchanged and green.
