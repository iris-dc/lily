# Statistics Models

Source: `lily/Core/Statistics/Models/`

## Overview

The wire shape of a reported interaction and of the batch it travels in. By construction an `Interaction` carries ids,
types and flags only: never a coordinate, an amount, a date range, a query or free text. Every type is `nonisolated`
and `Sendable`; none performs I/O.

## Interface

- `nonisolated enum InteractionKind: String, Codable, Sendable`: `event_viewed`, `filter_applied`,
  `presentation_changed`, `group_viewed`, `group_search_performed`, `chat_opened`, `tournament_viewed`,
  `coach_viewed` (case `coachViewed`, 2026-12-06, slice Y2 of the coaches plan)
  [`lily/Core/Statistics/Models/Interaction.swift:InteractionKind`].
- `nonisolated struct Interaction: Encodable, Equatable, Sendable`: `kind`, `occurredAt: Date`, and the optionals
  `eventId`, `eventType: EventType?`, `hostUserId`, `filter: FilterSummary?`, `presentation: String?`, `groupId`,
  `groupVisibility: GroupVisibility?`, `hasQuery: Bool?`, `resultCount: Int?`, `tournamentId`,
  `tournamentFormat: TournamentFormat?`, `coachId` (2026-12-06); factories `viewed(_ event: SportEvent, at:)`,
  `filterApplied(_ filter: EventFilter, at:)`, `presentationChanged(_ presentation: EventsPresentation, at:)`,
  `groupViewed(_ group: SportGroup, at:)`, `groupSearchPerformed(hasQuery:resultCount:at:)`,
  `chatOpened(groupID:at:)`, `tournamentViewed(_ tournament: Tournament, at:)`, `coachViewed(coachID: String,
  at:)` (2026-12-06)
  [`lily/Core/Statistics/Models/Interaction.swift:Interaction`].
- `nonisolated struct FilterSummary: Encodable, Equatable, Sendable`: `types: [String]`, `maxDistanceMeters: Double?`,
  `minAttendees: Int?`, `timesOfDay: [String]` (the cases' order; both 2026-11-26, when `hasMaxPrice` left with the
  price criterion), `skillLevel: SkillLevel?`, `hasDateWindow: Bool`, `openSpotsOnly: Bool`;
  `init(_ filter: EventFilter)` [`lily/Core/Statistics/Models/FilterSummary.swift:FilterSummary`].
- `nonisolated struct InteractionBatch: Encodable, Equatable, Sendable { let interactions: [Interaction] }` (the body
  of `POST /api/interactions` per its doc comment) and
  `nonisolated struct InteractionReceipt: Decodable, Equatable, Sendable { let accepted: Int }`
  [`lily/Core/Statistics/Models/InteractionBatch.swift:InteractionBatch`, `InteractionReceipt`].

## Invariants

- `FilterSummary.types` is the filter's event types as `wireName`s, sorted, cut to
  `AppConfig.Statistics.maxFilterTypes`, so equal selections encode equally and the list never exceeds what Laurel
  accepts; `hasMaxPrice` is `maxPrice != nil` and `hasDateWindow` is `dateWindow != nil`, never the values
  [`FilterSummary.swift:FilterSummary.init(_:)`].
- Each factory fills only the fields of its kind: `viewed` sets `eventId`, `eventType`, `hostUserId`; `groupViewed`
  sets `eventType`, `groupId`, `groupVisibility`; `groupSearchPerformed` sets `hasQuery` and `resultCount`, never the
  query; `tournamentViewed` sets `eventType`, `tournamentId`, `tournamentFormat`; `coachViewed` (2026-12-06) sets
  `coachId` alone, never the coach's name, place or a price, so it encodes to exactly `kind`, `occurredAt` and
  `coachId`. Its one caller is `CoachPageViewModel`'s private `recordViewedOnce()`
  (`lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:recordViewedOnce`), run when a load read the coach:
  once per page instance, and never for a page that turned out gone or for a coach on their own page (2026-12-07;
  the public `recordViewed()` of the day before is gone)
  [`Interaction.swift:Interaction.viewed(_:at:)`, `Interaction.swift:Interaction.groupSearchPerformed(hasQuery:resultCount:at:)`,
  `Interaction.swift:Interaction.coachViewed(coachID:at:)`].
- Wire names are snake_case to match the backend's `InteractionKind` [`Interaction.swift:InteractionKind`].

## Side Effects

- None (pure values).

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/Statistics`;
  `InteractionTests.coachViewedCarriesTheCoachIdOnly` pins the three keys of `coach_viewed`; when it is recorded,
  `CoachPageViewModelTests.openingThePageIsRecordedOnce` and `aPageThatIsGoneAndTheCallersOwnPageAreNotRecorded`,
  `lilyTests/Coaches`)
