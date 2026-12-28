# Events Services

Source: `lily/Features/Events/Services/`

## Overview

Two services. `EventOpener`: the shared path that turns an event id into the detail screen, used by the inbox reminder
card and by a tapped reminder notification. It fetches the event through the injected `EventRepository`
([Interfaces](../Interfaces/EGM.md)) and hands it to `AppNavigation.openFromNotification`; a failure other than
cancellation is logged at warning and forwarded to the shared `ErrorCenter`, the error popup's funnel. The
class carries no `nonisolated` marker and so runs on the main actor by the target's default. Beside the two
services, one extension (2026-12-04): `EventLocation.openInMaps()`, the one way a place is handed to Apple Maps.

## Interface

- `EventOpener` (`lily/Features/Events/Services/EventOpener.swift`): `final class`, not `Sendable`.
- `PlaceResolver` (`lily/Features/Events/Services/PlaceResolver.swift`): `struct` over `geocoder: any GeocodingService`
  and `logger`; `resolve(_ draft: EventDraft, near position: Coordinate? = nil) async throws -> EventDraft` settles the
  place before the send. Every forward lookup is biased to the draft's spot, else `position` (the user's, or an edited
  game's stored spot), so a venue name resolves nearby. A missing spot is geocoded from the trimmed name
  (`AppError.placeNotFound` when nothing answers; the geocoder's `AppError.network` when it could not be asked, logged
  at warning "reporting a network error" and rethrown, never "Couldn't find this place"; the draft kept for a
  correction either way); a missing name comes from the geocoder when it fits what the draft's detail line leaves of
  the backend's cap (`placeName(for:leaving: draft.locationDetailReserve)`, 2026-11-12; the draft keeps the detail
  within `AppConfig.Events.Creation.locationNameSpotReserve` of the cap) and falls back to
  `AppBranding.Events.Create.coordinateText` otherwise, so the composed payload never goes out blank or over the cap; a spot the user never
  picked (`!spotPickedOnMap`, the GPS proposal) is overridden by a typed name the geocoder knows, unless the name is
  the one already resolved (`suggestedName`), and a failed override (no match, or the geocoder could not be asked)
  keeps the proposal with a warning ("the proposed spot stands") rather than blocking a venue the geocoder has never
  heard of; a successful override logs at info whether it landed "within" or "beyond" the search region
  (`AppConfig.Events.placeSearchRegionMeters / 2` from the proposal), the one sign of a far-off namesake. A picked
  spot passes untouched. A cancellation passes through unlogged. Since round 5 (2026-11-12) the create and edit
  gates refuse an unchosen typed name (`placeNotChosen`), so the proposal-override branch is defence in depth: no
  submitting draft reaches it. Logs outcomes under `.location`, never the text.
  - `init(events: any EventRepository, navigation: AppNavigation, places: any PlaceKeeping, errorCenter:
    ErrorCenter, logger: any Logging)`: stores the five dependencies and does nothing else (`places` since
    2026-12-18: whether what was fetched is still the caller's to be taken to,
    `docs/egm/lily/Core/Navigation/Interfaces/EGM.md`).
  - `@discardableResult func open(eventID: String, from source: String) async -> Bool`: `true` once the event was
    fetched and pushed, `false` on any error, cancellation included, and (2026-12-18) for an answer that came
    after the caller's session. `source` appears only in the log lines.
- `extension EventLocation { func openInMaps() }`
  (`lily/Features/Events/Services/EventLocation+Maps.swift:EventLocation.openInMaps`, 2026-12-04): hands the place
  to Apple Maps under its own name, for directions and a look around. Called by the Directions button of the map's
  panel (`EventMapPanelPage`) and by the detail's `EventLocationMap`, which had a private copy until then
  ([Views](../Views/EGM.md)); since 2026-12-06 a coach's page draws the same map card for the place a coach works
  at (`Coach.place`), so its tap calls this too.

## Invariants

- Ordering (`EventOpener.open`): `events.event(id:)` is awaited first; `navigation.openFromNotification(event)` runs
  only after a successful fetch, and then the method returns `true`.
- The game and the popup are for the caller who tapped (`EventOpener.open`, 2026-12-18). The place is taken
  before the fetch (`places.stand()`); after it, `places.isStillCaller(at:orDrop:)` is asked before the push
  and, on a failure that is no cancellation, before the warning and the popup. A caller who signed out, or
  signed out and in again, during the fetch gets nothing: no page waiting on a tab for whoever signs in next,
  and no "game is gone" popup that is not theirs. Until then the push and the popup followed the fetch
  unchecked. Only the caller is asked, not the place: this is a landing, which takes the caller from wherever
  they are.
- Cancellation is silent (`EventOpener.open`): `guard !AppError.isCancellation(error) else { return false }` runs
  before any logging or reporting (`AppError.isCancellation` covers `Task.isCancelled`, `CancellationError` and
  `URLError.cancelled`, `lily/Core/Errors/AppError.swift`).
- `open` never throws: failures surface only through the `Bool`, the logger and the reporter.
- Main-actor isolation: `AppNavigation` and `ErrorCenter` are called directly, with no actor hops.
- `EventLocation.openInMaps()` builds one `MKMapItem(location: CLLocation(latitude:longitude:), address: nil)`
  from `coordinate`, names it `name` and calls `openInMaps()` on it with no launch options; it is synchronous,
  returns nothing and never throws (`lily/Features/Events/Services/EventLocation+Maps.swift:EventLocation.openInMaps`).

## Side Effects

- Repository read: `events.event(id: eventID)` (`EventOpener.open`); with `RemoteEventRepository` this is
  `GET /api/events/{id}`.
- Navigation write: `navigation.openFromNotification(event)` (`lily/Core/Navigation/AppNavigation.swift`), which
  pushes onto the Chats stack when `AppConfig.FeatureFlags.chat` is on, otherwise onto Home.
- Logging: `logger.warning(.events, "Event <id> behind <source> is unavailable: <error>")` on a non-cancellation
  failure for the caller who asked. A dropped answer is logged by the keeper, at debug under `.cache`, as
  `Event <id> behind <source> for a previous caller dropped` or `… for a session that ended dropped`
  (2026-12-18).
- Error reporting: `errorCenter.report(error)` wraps the error into `AppError` and shows the shared popup.
- Leaving the app: `MKMapItem.openInMaps()` asks the system to open Apple Maps on the place
  (`EventLocation.openInMaps`); nothing is logged.

## Verification

- The caller's check (2026-12-18): `AwaitedAnswerCallerTests.aGameFetchedForAReminderOpensOnlyForTheCallerWhoTapped`
  and `aGameThatIsGoneIsNotReportedToTheNextCaller` (`lilyTests/Navigation/AwaitedAnswerCallerTests.swift`);
  `EventOpenerTests` builds the opener over a `ShellPlaceKeeper`. The merge gate of 2026-12-18.
- Run: `./scripts/ci.sh unit` from the repository root (`lilyTests/Events/EventOpenerTests.swift`,
  `lilyTests/Events/PlaceResolverTests.swift`; the view models' use in `CreateEventViewModelTests`,
  `CreateEventPlaceTests` and `EditEventPlaceTests`).
- `EventLocation.openInMaps()` has no unit test: it only hands off to MapKit. Its two buttons on the events'
  screens are found by UI tests and never tapped, since a tap would leave the app (`map-panel-directions` in
  `LilySmokeTests.testTheMapPanelJoinsLeavesAndInvites`, `event-detail-map` in `LilyEventEditTests`); the map card
  of a coach's page (`coach-map`) is found by no UI test.

### Corrections of 2026-12-26 (part 11, track t2)

- Interface: `PlaceResolver.resolve(_ draft: EventDraft) async -> EventDraft`
  [`lily/Features/Events/Services/PlaceResolver.swift:PlaceResolver.resolve`]: no longer throwing and without
  `near:`; `var sleep: Sleep` is the seam its deadline waits on.
- Invariants: it only names a spot that has no name (`placeName(for:)`); a named place and a draft without a spot
  come back as they are. The geocoder is waited for at most `AppConfig.Events.placeNameTimeout`; past it the
  coordinates stand in for the name, and an answer that lands after the deadline is not read.
  `AppError.placeNotFound` and the forward lookup are gone, so what the text
  above says of them no longer holds.
- Side Effects: one reverse geocode at most; warning "Naming the draft's spot outlasted its deadline; the
  coordinates stand in", info "The draft's place was named after its spot" (`.events`).
- Verification: `lilyTests/Events/PlaceResolverTests.swift` (5, with `aGeocoderThatDoesNotAnswerIsNotWaitedFor`).
