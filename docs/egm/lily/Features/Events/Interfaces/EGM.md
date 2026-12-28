# Events Interfaces

Source: `lily/Features/Events/Interfaces/`

## Overview

The three protocols that bound the Events feature. `EventRepository` is the data boundary the view models call for
listing, reading, joining, leaving, creating and updating events; `EventFilterStore` is the persistence boundary for
Explore's filter; `EventDraftEditing` is the view-model contract the shared create/edit form (`EventDraftForm`) is
generic over. Nothing concrete lives here: the conformers are in [Implementations](../Implementations/EGM.md) and
[ViewModels](../ViewModels/EGM.md). None of the three carries a `nonisolated` marker, so each inherits the app
target's default `@MainActor` isolation.

## Interface

- `EventRepository` (`lily/Features/Events/Interfaces/EventRepository.swift`): every requirement is `async throws`.
  - `events(in scope: EventScope, near position: Coordinate?) -> [SportEvent]`: the position is documented as sent
    rounded to about a kilometre and only for `.upcoming`; `nil` keeps the backend's default order. `.past`
    (2026-11-25) answers the caller's started games, the latest first, and sends no position.
  - `event(id: String) -> SportEvent`: documented to throw `AppError.eventNotFound` when the event is gone.
  - `participants(eventId: String) -> [EventParticipant]`: host first, then by join time; for signed-in callers.
  - `join(eventId: String) -> SportEvent` and `leave(eventId: String) -> SportEvent`: answer the event as the server
    now sees it.
  - `create(_ draft: EventDraft) -> SportEvent`: the caller becomes host and first participant; documented idempotent
    on `EventDraft.clientId`.
  - `update(id: String, _ draft: EventDraft) -> SportEvent`: replaces every editable field of the caller's own event.
- `EventFilterStore` (`lily/Features/Events/Interfaces/EventFilterStore.swift`): synchronous, non-throwing
  `load() -> EventFilter?`, `save(_ filter: EventFilter)`, `clear()`.
- `EventDraftEditing` (`lily/Features/Events/Interfaces/EventDraftEditing.swift`):
  `protocol EventDraftEditing: DraftSubmitting where Issue == EventDraft.Issue`. Requirements:
  `draft: EventDraft { get set }`, `earliestStart: Date`, `capacityRange: ClosedRange<Int>`,
  `lockedGroup: EventGroupRef?`, `showsGroupRow: Bool`, `eligibleGroups: [EventGroupRef]`,
  `explainsNoEligibleGroups: Bool`, `hasLoadedGroups: Bool` (whether the eligible-groups read has landed; it
  gates the "no eligible groups" footnote alone since 2026-12-10, the hosting-group page's placeholder is gone),
  `func placeSuggestions(for query: String) async -> [PlaceSuggestion]`. The
  extension in the same file defaults `eligibleGroups` to `[]`, `explainsNoEligibleGroups` to `false` and
  `hasLoadedGroups` to `true`, so an edit
  flow offers no group choice unless a conformer overrides them; `placeSuggestions(for:)` has no default. The create
  and edit view models forward it to `GeocodingService.suggestions(for:near:)`, biased to the draft's spot, else the
  user's position (create) or the game's stored spot (edit).
- `EventDraftEditing` requires `latestTime: Date { get }`, the latest start and the latest finish the pickers
  offer, and `earliestFinish: Date { get }`, the earliest finish the picker offers where the start lies before it
  (a game that began) [`lily/Features/Events/Interfaces/EventDraftEditing.swift:EventDraftEditing.latestTime`,
  `EventDraftEditing.earliestFinish`]; neither has a default.
- `EventRepository.removeParticipant(eventId:userId:) async throws -> SportEvent`: the host takes one
  person out of their own game and is answered the game as they now see it; a repeat for somebody this host
  already removed answers the game as it is, somebody simply not in is `AppError.eventRemoval(.alreadyOut)`,
  and a game that has begun takes no removal (`AppError.eventRemoval(.gameBegan)`).
  `join(eventId:)` throws `AppError.eventRemoval(.removedByHost)` for somebody the host took out, until the host
  invites them back [`lily/Features/Events/Interfaces/EventRepository.swift:EventRepository`].
- **2026-12-26.** `[lily/Features/Events/Interfaces/EventRepository.swift:EventRepository.page]`: `func page(of scope:
  EventScope, after cursor: String?) async throws -> Page<SportEvent>`, one page of the caller's own games (`joined`,
  `past`), the first without a cursor.
  `[lily/Features/Events/Interfaces/EventDraftEditing.swift:EventDraftEditing.fixedStart]`: `var fixedStart: Date? {
  get }`, the start of a game that began, shown and not offered; the protocol extension answers `nil`.

## Invariants

- `EventDraftEditing` refines `DraftSubmitting` (`lily/Core/UI/Interfaces/DraftSubmitting.swift`: `AnyObject`,
  `Observable`, `associatedtype Issue: Equatable`), so every conformer is an `@Observable` class whose issues are
  `EventDraft.Issue` (`EventDraftEditing.swift`).
- `EventFilterStore.load()` encodes both "nothing saved" and "stored value no longer decodes" as `nil`, never as an
  error; none of its three requirements throws or suspends (`EventFilterStore.swift`).
- Every `EventRepository` write (`join`, `leave`, `create`, `update`) returns the server-side `SportEvent`, never
  `Void`, so callers replace local state with the answer (`EventRepository.swift`).
- `EventRepository.events(in:near:)`: the position applies to `EventScope.upcoming` only; `.joined` and `.group` keep
  the backend's order (doc comment on the requirement; `RemoteEventRepository.listRequest` enforces it).
- `EventRepository.create` is documented idempotent on `EventDraft.clientId`: a repeat answers the same event.

## Side Effects

- None. The directory declares protocols only; the effects belong to the conformers in
  `lily/Features/Events/Implementations/`.

## Verification

- Run: `./scripts/ci.sh unit` from the repository root (the Events suites live under `lilyTests/Events`, e.g.
  `EventDraftEditingTests.swift`, `EventFilterStoreTests.swift`).
- **2026-12-26** (compiled, not run). `OwnGamesPageTests`; `EditBegunEventTests`.

### Corrections of 2026-12-26 (part 11, track t2)

- Interface: `EventDraftEditing` lost `showsGroupRow` and `explainsNoEligibleGroups` (requirement and default):
  the form draws its group row when `lockedGroup != nil`
  [`lily/Features/Events/Interfaces/EventDraftEditing.swift:EventDraftEditing`].
- Invariants, Side Effects: none changed.
- Verification: `lilyTests/Events/CreateEventGroupTests.swift`, `EditEventViewModelTests.swift` (written, not run).
