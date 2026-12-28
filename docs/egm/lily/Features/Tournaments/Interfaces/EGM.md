# Tournaments: Interfaces

Source: `lily/Features/Tournaments/Interfaces/`

## Overview

The protocol boundary of the Tournaments feature. `TournamentRepository` is the contract every caller depends on for
tournament reads and writes (lists, detail, create and edit, entries, teams and their management — a member added by
name (2026-11-29; the captaincy hand-over of the same day was removed 2026-12-01) — the match lifecycle, start and
cancel); its concrete types live in [`../Implementations/EGM.md`](../Implementations/EGM.md) (`RemoteTournamentRepository`
over the API client, `MockTournamentRepository` for the simulator and UI tests). `TournamentDraftEditing` refines the
shared sheet contract `DraftSubmitting` (`lily/Core/UI/Interfaces/DraftSubmitting.swift`) with what the tournament
create and edit form needs from its view model, pinning the issue type to `TournamentDraft.Issue`
(`lily/Features/Tournaments/Models/TournamentDraft.swift`). `TournamentDetailCache` and `TournamentDetailPreloading`
(one file, 2026-11-29) are the seam behind a detail's first frame: the details the caller last saw, and what fetches
them ahead of the first open. No concrete types, state or I/O live here. All four protocols
are plain declarations under the app target's default `@MainActor` isolation.

## Interface

- `[lily/Features/Tournaments/Interfaces/TournamentRepository.swift:TournamentRepository]`: `protocol TournamentRepository`,
  no inherited protocols or associated types; every requirement is `async throws` (seventeen since `correct` of 2026-12-26;
  `makeCaptain(id:entryID:userID:)` of 2026-11-29, the seventeenth, was removed 2026-12-01):

```swift
func tournaments(in scope: TournamentScope, near position: Coordinate?) async throws -> [Tournament]
func tournament(id: String) async throws -> TournamentDetail
func create(_ draft: TournamentDraft) async throws -> TournamentDetail
func update(id: String, _ draft: TournamentDraft) async throws -> TournamentDetail
func join(id: String, teamName: String?) async throws -> TournamentEntry
func joinTeam(id: String, entryID: String) async throws -> TournamentEntry
func addMember(id: String, entryID: String, name: String, clientMemberID: String) async throws -> TournamentEntry
func leave(id: String, entryID: String, userID: String) async throws -> TournamentEntry?
func removeEntry(id: String, entryID: String) async throws
func start(id: String) async throws -> TournamentDetail
func report(id: String, matchID: String, scoreA: Int, scoreB: Int) async throws -> TournamentDetail
func confirm(id: String, matchID: String, scoreA: Int, scoreB: Int) async throws -> TournamentDetail
func dispute(id: String, matchID: String) async throws -> TournamentDetail
func walkover(id: String, matchID: String, winnerEntryID: String) async throws -> TournamentDetail
func correct(id: String, matchID: String, _ correction: MatchCorrection) async throws -> TournamentDetail
func schedule(id: String, matchID: String, _ schedule: MatchSchedule) async throws -> TournamentMatch
func cancel(id: String) async throws -> TournamentDetail
```

- `[lily/Features/Tournaments/Interfaces/TournamentRepository.swift:TournamentRepository.schedule]`: the only write
  that answers a `TournamentMatch`; every other write answers a `TournamentDetail` or an entry.
- `[lily/Features/Tournaments/Interfaces/TournamentDraftEditing.swift:TournamentDraftEditing]`:
  `protocol TournamentDraftEditing: DraftSubmitting where Issue == TournamentDraft.Issue`. It inherits from
  `DraftSubmitting: AnyObject, Observable` (`associatedtype Issue: Equatable`, `issues`, `isSubmitting`, `canSubmit`,
  `isDone`, `prepare() async`, `submit() async`, and the default `issue(for:)` helper) and adds the form's
  requirements:

```swift
var draft: TournamentDraft { get set }        // the only read-write requirement
var earliestStart: Date { get }               // the earliest start the date picker offers
func proposedDeadline() -> Date
var entriesRange: ClosedRange<Int> { get }    // the range the entries stepper offers
var isLocked: Bool { get }
var allowsStructureChanges: Bool { get }
var lockedGroup: EventGroupRef? { get }       // the group shown read-only when the form may not change it
var showsGroupRow: Bool { get }
var eligibleGroups: [EventGroupRef] { get }
var explainsNoEligibleGroups: Bool { get }
var hasLoadedGroups: Bool { get }             // the wizard's group page explains an empty list only once the read landed
func placeSuggestions(for query: String) async -> [PlaceSuggestion]
```

- `[lily/Features/Tournaments/Interfaces/TournamentDraftEditing.swift:extension TournamentDraftEditing]`: default
  implementations `eligibleGroups` returning `[]`, `explainsNoEligibleGroups` returning `false`, `hasLoadedGroups`
  returning `true` and `placeSuggestions(for:)` returning `[]` (slice 3, 2026-11-11), so only a create view model
  overrides them.
- `[lily/Features/Tournaments/Models/TournamentDraft.swift:TournamentDraft.Issue]`: the pinned issue type,
  `enum Issue: CaseIterable, Hashable, Sendable` with cases `nameTooShort`, `nameTooLong`, `locationNameMissing`,
  `locationNameTooLong`, `coordinateMissing`, `startsAtTooSoon`, `registrationClosesAfterStart`,
  `teamSizeOutOfRange`, `maxEntriesOutOfRange`, `maxEntriesBelowEntries`, `descriptionTooLong`.
- `[lily/Features/Tournaments/Interfaces/TournamentDetailCache.swift:TournamentDetailCache]` (2026-11-29):
  `protocol TournamentDetailCache: AnyObject`, three synchronous, non-throwing requirements; and, in the same file,
  `[lily/Features/Tournaments/Interfaces/TournamentDetailCache.swift:TournamentDetailPreloading]`:
  `protocol TournamentDetailPreloading: AnyObject` with one:

```swift
// TournamentDetailCache
func detail(id: String) -> TournamentDetail?
func store(_ detail: TournamentDetail)
func remove(id: String)

// TournamentDetailPreloading
func preload(_ tournaments: [Tournament])
```

- Conformers in this feature: `RemoteTournamentRepository` and `MockTournamentRepository`
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)); `CreateTournamentViewModel` and
  `EditTournamentViewModel` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)); the generic consumer is
  `TournamentDraftForm<Model: TournamentDraftEditing>` ([`../Views/EGM.md`](../Views/EGM.md)).
  `InMemoryTournamentDetailCache` and `NoOpTournamentDetailCache` conform to `TournamentDetailCache`,
  `TournamentDetailPreloader` and `NoOpTournamentDetailPreloader` to `TournamentDetailPreloading`
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)); `TournamentDetailViewModel` reads and writes the cache,
  `TournamentListViewModel` calls the preloader ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)), and the preloader
  fills the cache.
- **2026-12-23.** `TournamentDraftEditing` requires `latestStart: Date { get }` and
  `deadlineRange: ClosedRange<Date> { get }`
  [`lily/Features/Tournaments/Interfaces/TournamentDraftEditing.swift:TournamentDraftEditing.latestStart`,
  `TournamentDraftEditing.deadlineRange`]; neither has a default.
- **2026-12-26.** `TournamentRepository` has seventeen requirements: `confirm(id:matchID:scoreA:scoreB:)` (was
  `confirm(id:matchID:)`), `addMember(id:entryID:name:clientMemberID:)` (was without the id) and the new
  `[lily/Features/Tournaments/Interfaces/TournamentRepository.swift:TournamentRepository.correct]`: `func correct(id:
  String, matchID: String, _ correction: MatchCorrection) async throws -> TournamentDetail`.
  `[lily/Features/Tournaments/Interfaces/TournamentDetailCache.swift:TournamentDetailCache.removePrivate]`: `func
  removePrivate(hostedIn groupID: String) -> [String]`, the ids it dropped.

## Invariants

The protocols carry their rules as doc comments on the requirements; implementations and mocks are expected to
honour them.

- `[lily/Features/Tournaments/Interfaces/TournamentRepository.swift:TournamentRepository]`: failures arrive as
  `AppError`; every write answers what the backend now holds.
- `[lily/Features/Tournaments/Interfaces/TournamentRepository.swift:TournamentRepository.tournaments]`: scope
  semantics: `.upcoming` is public tournaments in registration, ranked around the position (`lat`/`lon`, or a
  signed-in caller's home area) with distance among the signals, by start without one (since 2026-10-07, corrected
  2026-11-02); `.mine` is every tournament whose room the caller is in; `.group` is a group's tournaments in all
  statuses but cancelled.
- `[lily/Features/Tournaments/Interfaces/TournamentRepository.swift:TournamentRepository.tournament]`: throws
  `AppError.tournamentNotFound` both when the tournament is gone and for a private tournament the caller may not see.
- `[lily/Features/Tournaments/Interfaces/TournamentRepository.swift:TournamentRepository.create]`: idempotent by
  `TournamentDraft.clientId`: repeating a create with the same id answers the same tournament; the caller becomes the
  organiser.
- `[lily/Features/Tournaments/Interfaces/TournamentRepository.swift:TournamentRepository.update]`: after the start
  only name, description and place change.
- `[lily/Features/Tournaments/Interfaces/TournamentRepository.swift:TournamentRepository.join]`: `teamName` is ignored
  when the caller enters alone; otherwise the caller becomes captain of a team with that name.
- `[lily/Features/Tournaments/Interfaces/TournamentRepository.swift:TournamentRepository.addMember]` (2026-11-29):
  the captain or the organiser adds a player by name alone — no account behind them, the team's count grows and no
  room moves; the backend judges the name by the team-name limits.
- `TournamentRepository.makeCaptain` (2026-11-29; removed 2026-12-01): the captain or the organiser handed the
  captaincy to a member of the entry, never to a hand-added player. The protocol has no hand-over now: the team's
  creator is its captain, and the captaincy moves only when the captain leaves or is removed (the backend's
  succession, mirrored by `[lily/Features/Tournaments/Models/TournamentEntry.swift:TournamentEntry.removing]`).
- `[lily/Features/Tournaments/Interfaces/TournamentRepository.swift:TournamentRepository.leave]`: returns `nil` when
  the entry emptied and is gone; the caller may be the player, their captain or the organiser.
- `[lily/Features/Tournaments/Interfaces/TournamentRepository.swift:TournamentRepository.removeEntry]`:
  organiser-only, and only while registration is open.
- `[lily/Features/Tournaments/Interfaces/TournamentRepository.swift:TournamentRepository.start]`: organiser-only; a
  replay on an already started tournament answers its current detail rather than failing.
- `[lily/Features/Tournaments/Interfaces/TournamentDetailCache.swift:TournamentDetailCache]` (2026-11-29): a hint,
  never the truth — a screen that opens on a cached detail draws everything at once (the caller's team does not
  arrive a moment later and push the page down) and still loads. The protocol sets no bound, no order and no
  lifetime; those are the conformer's.
- `[lily/Features/Tournaments/Interfaces/TournamentDetailCache.swift:TournamentDetailPreloading.preload]`
  (2026-11-29): returns at once — the requests run on their own, into `TournamentDetailCache`; a failure is nobody's
  popup, since nothing was asked for. Which of the offered tournaments are fetched is the conformer's rule.
- `[lily/Features/Tournaments/Interfaces/TournamentDraftEditing.swift:TournamentDraftEditing]`: the
  `where Issue == TournamentDraft.Issue` clause fixes the inherited associated type, so every conformer's `issues`
  is `[TournamentDraft.Issue]`; the protocol is class-bound and observable only through `DraftSubmitting`.
- `[lily/Features/Tournaments/Interfaces/TournamentDraftEditing.swift:TournamentDraftEditing.proposedDeadline]`: the
  proposed deadline lands a day before the start and never before the view model's now.
- `[lily/Features/Tournaments/Interfaces/TournamentDraftEditing.swift:TournamentDraftEditing.entriesRange]`: an
  edit's range floor is the number of entries already in.
- `[lily/Features/Tournaments/Interfaces/TournamentDraftEditing.swift:TournamentDraftEditing.isLocked]`: after the
  start the schedule, the draws and the entries are fixed; only the name, description and place change.
- `[lily/Features/Tournaments/Interfaces/TournamentDraftEditing.swift:TournamentDraftEditing.allowsStructureChanges]`:
  type, format, team size and visibility are fixed once the tournament exists; an edit never offers them.
- `[lily/Features/Tournaments/Interfaces/TournamentDraftEditing.swift:extension TournamentDraftEditing]`: only a
  create fills `eligibleGroups`; an edit offers no group choice because the tournament's group cannot change.
- **2026-12-26.** `confirm` names the score its sender saw; a report that says something else is refused as
  `.overtaken(.reportChanged)`. `correct` replaces a confirmed score or a walkover, the organiser's alone, while the
  tournament runs and for `AppConfig.Tournaments.correctionWindow` after its end; another winner only while the next
  match is untouched (`.overtaken(.laterMatchPlayed)` otherwise); the same result again answers the detail.
  `addMember` sent again under the same `clientMemberID` adds nobody twice.

## Side Effects

- None. This directory declares protocols and four pure default implementations (`eligibleGroups`,
  `explainsNoEligibleGroups`, `hasLoadedGroups`, `placeSuggestions(for:)`); all I/O belongs to the conformers.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/Tournaments`;
  the cache and preloader seam in `TournamentDetailCacheTests`, 2026-11-29, whose private `SpyPreloader` is a third
  `TournamentDetailPreloading` conformer).
- **2026-12-26** (compiled, not run). `RemoteTournamentCorrectionTests`, `MockTournamentCorrectionTests`,
  `TournamentDetailCorrectionTests`.

### Corrections of 2026-12-26 (part 11, track t2)

- Interface: none changed in shape. `TournamentDraftEditing.proposedDeadline()` answers a day before the start, or
  halfway to a start nearer than that [`lily/Features/Tournaments/Interfaces/TournamentDraftEditing.swift:TournamentDraftEditing`].
- Invariants, Side Effects: none changed.
- Verification: `lilyTests/Tournaments/CreateTournamentViewModelTests.swift` (written, not run).

### The room of a started tournament

- Interface: five of `TournamentRepository`'s twenty-two requirements are the room's, all `async throws`
  [`lily/Features/Tournaments/Interfaces/TournamentRepository.swift:TournamentRepository.leaveRoom`,
  `TournamentRepository.removeFromRoom`, `TournamentRepository.rejoinRoom`, `TournamentRepository.roomRemovals`,
  `TournamentRepository.allowBackIntoRoom`]:

```swift
func leaveRoom(id: String, userID: String) async throws
func removeFromRoom(id: String, userID: String) async throws
func rejoinRoom(id: String, userID: String) async throws
func roomRemovals(id: String) async throws -> [RoomRemoval]
func allowBackIntoRoom(id: String, userID: String) async throws
```

- Invariants: the four writes change the room of a tournament past registration and nothing of its bracket: the
  entry, the matches and `myEntryId` stand. `leaveRoom` and `rejoinRoom` name the caller's own id.
  `removeFromRoom` is the organiser's: it stands until they take it back, and it closes the way back of somebody
  who had left by themselves. `roomRemovals` answers the organiser's own removals that still stand, the latest
  first; one an operator made is not among them. `allowBackIntoRoom` takes one of them back and nothing else:
  nobody is put into the room and nobody is told, and the player comes back by `rejoinRoom`; for somebody who
  is in the room, or out by a departure of their own, it changes nothing. A repeat of any write changes nothing.
  The room's refusals arrive as `AppError.tournamentRoom(TournamentRoomFailure)`
  ([`../../../Core/Errors/EGM.md`](../../../Core/Errors/EGM.md)): `rejoinRoom` answers `.removedFromChat` to one
  whose removal stands, `allowBackIntoRoom` answers `.removalNotOrganizers` for a removal that is not the
  organiser's own and while registration is open. `.mine` keeps the tournament of a player who left its room.
- Side Effects: none.
- Verification (written, not run): `RemoteTournamentRoomTests`, `MockTournamentRoomTests`,
  `MockTournamentRoomRefusalsTests`, `MockTournamentRoomRemovalsTests`.
