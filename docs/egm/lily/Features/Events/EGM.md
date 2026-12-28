# lily/Features/Events

Source: `lily/Features/Events/`

## Overview

The Events feature of iskra: finding sport events near the user, joining and leaving them, creating and editing
one's own. The directory holds no source files of its own; its six folders follow the project's layer split.
`Interfaces` declares the protocols (`EventRepository`, `EventFilterStore`, `EventDraftEditing`); `Models` the
`nonisolated` value types (`SportEvent`, `EventDraft`, `EventFilter`, the wire enums `EventType` and `SkillLevel`,
the decision enums); `Implementations` the remote and mock repositories and the filter stores; `Services` the
`EventOpener`; `ViewModels` the six `@Observable` owners of screen state; `Views` the SwiftUI screens and reusable
cards. Data flows Views → ViewModels → Interfaces → Implementations → Laurel (`/api/events...`), with `Models` shared
by every layer. Contracts live out of tree under `docs/egm/` because `lily/` may hold only Swift sources, catalogs and the privacy manifest.

Since 2026-12-22 an `EventParticipant` carries the person's photo (`avatar`), and the People card's stack and the
rows of "Who's in" draw it over the initials; the mock answers the caller's own photo off the mock world's bucket
and a drawn portrait for the others (`docs/notes/photos.md`; Models, Implementations and Views carry the entries).

Since 2026-12-26 the caller's own games (`joined`, `past`) are read a page at a time
(`EventRepository.page(of:after:)`, on demand, never in a loop at launch), and a game that began keeps its start:
the edit form shows it and offers no picker (Interfaces, Implementations, ViewModels and Views carry the entries).

## Subdirectories & Boundaries

- Interfaces: [./Interfaces/EGM.md](./Interfaces/EGM.md) - `EventRepository` (nine `async throws` calls since
  `page(of:after:)` of 2026-12-26, answering the server-side `SportEvent`), `EventFilterStore` (synchronous `load`/`save`/`clear`) and `EventDraftEditing`
  (the `DraftSubmitting` refinement the shared form is generic over). Protocols only, no side effects.
- Models: [./Models/EGM.md](./Models/EGM.md) - the wire-shaped `SportEvent` and payloads with hand-written tolerant
  decoding, `WireNamedKind` enums with `unknown(String)`, `EventDraft` validation against `AppConfig.Events` limits,
  the on-device `EventFilter` and its persisted form, and the pure decision types (`EventListScreenState`,
  `Participation`, `EventPanelAction` (what the map's panel offers, 2026-12-04), `CreateIntentPolicy`,
  `PickerSettlePolicy`, `MapFraming`, `EventScope`; for the map, 2026-12-04, `MapEntry` (a pin's game or
  tournament) and `MapTap` (which pin a tap is for); `MapSelectionEcho`, which told MapKit's late report of that
  tap apart, was deleted the same day; since 2026-12-18 `MapPanelSelection`, the member of a spot the map's
  panel shows, kept by its id from the moment the panel opens).
- Implementations: [./Implementations/EGM.md](./Implementations/EGM.md) - `RemoteEventRepository` (GET/POST/PUT/
  DELETE under `/api/events` and `/api/groups/{id}/events`, position only on Explore), `MockEventRepository` with
  Berlin fixtures and Laurel's refusal order, `UserDefaultsEventFilterStore` under `lily.events.filter`,
  `NoOpEventFilterStore`; since 2026-11-15 the event-invite seam (`RemoteEventInviteRepository` +
  `MockEventInviteRepository`) and the mock event rooms (`MockEventFixtures+Rooms`).
- Services: [./Services/EGM.md](./Services/EGM.md) - `EventOpener`, which fetches an event by id and pushes it
  through `AppNavigation.openFromNotification`, silent on cancellation, otherwise logging and reporting (since
  2026-12-18 only for the caller who tapped: an answer that comes after their session opens nothing and
  says nothing, `PlaceKeeping`); since
  2026-12-04 also `EventLocation.openInMaps()`, the one way a place is handed to Apple Maps.
- ViewModels: [./ViewModels/EGM.md](./ViewModels/EGM.md) - `EventListViewModel` (snapshot-first lists per
  `EventScope`, freshness and change-tracker reloads, position head start, `keep(_:for:)` under the right caller),
  `EventDetailViewModel` (join/leave through `LostRace.attemptTwice`, refetch on an unknown outcome; since 2026-11-15
  also the room seams — `openChat`, Mine kept in step — beside `EventLoaderViewModel`, an event behind an
  id-and-name push; since 2026-12-04 it also answers the map's panel, `panelAction` and `show(_:)`; since
  2026-12-19 it tells a `GameJoinNoting` of a landed join, in the app Premium's `PremiumMoments`),
  `CreateEventViewModel` (`CreateFlow` keyed on `clientId`) and `EditEventViewModel` (`WriteGate`).
- Views: [./Views/EGM.md](./Views/EGM.md) - the Explore screen and its states, the detail with its centered header,
  People card and pinned action bar (join/leave beside the chat and invite shortcuts, the chat or the invite as
  the primary where there is nothing to join; redesigned 2026-11-27, the primary rule 2026-11-30), the
  host's Edit in the toolbar's "…" menu (`EventMenu`, 2026-11-29; a toolbar text button before) and the
  pushed "Who's in" list (`EventPeopleView`), the generic `EventDraftForm` and sheets, the filter sheet, the events
  map with the panel its selected pin pulls up (`EventMapPanel`: the event's facts with the way to its page, Join
  or Leave, Directions and Invite; 2026-12-04, a card per event before; since later that day Explore's tournaments
  stand on the map too, under a trophy pin, their page of the panel being Tournaments' `TournamentMapPanelPage`,
  and the map answers every tap itself, MapKit's selecting tap standing down for it, so the selected pin is the one
  MapKit draws on top) and the location picker, and the
  cards and rows reused by Groups and Tournaments.
