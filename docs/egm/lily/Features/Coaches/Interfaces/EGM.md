# Coaches: Interfaces

Source: `lily/Features/Coaches/Interfaces/`

## Overview

The protocol boundary of the Coaches feature (2026-12-06). Three repositories split the routes by who may ask:
`CoachRepository` (anonymous reads), `MyCoachRepository` (the caller's own coach) and `BookingRepository` (bookings
and the review); their concrete types are in [`../Implementations/EGM.md`](../Implementations/EGM.md). Two store
protocols, `BookingsStore` and `CoachProfileStore`, are what a screen reads of the app-lifetime state
([`../State/EGM.md`](../State/EGM.md)), and `BookingWriting` is where a screen sends a booking write.
`CoachFilterStore` (2026-12-06, slice Y2) is where Find's filter outlives the process; `CoachListViewModel` reads
and writes it ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). `BookingNoticeOpening` (2026-12-07, slice Y5) is
where a notice about a booking leads, whichever way it arrived: an inbox card, a tapped notification or the request
card in a conversation ([`../Services/EGM.md`](../Services/EGM.md)). `CoachCache` and `CoachPreloading`
(2026-12-10, a file each) are the first frame of a coach's page: the coaches the app read this session by id,
observable so a page that is already open draws one stored later, and
the fetch-ahead of the coaches a list of bookings opens. No concrete
types, state or I/O live here. All ten are plain declarations under the app target's default `@MainActor`
isolation; the logic here is what every conformer shares, written once in an extension:
`CoachProfileStore.offersBecomingCoach(signedIn:)` (2026-12-07, slice Y6a) and `CoachCache.store(_:)` for a
list of coaches (2026-12-10).

## Interface

- `[lily/Features/Coaches/Interfaces/CoachRepository.swift:CoachRepository]`: four `async throws` reads.

```swift
func coaches(near position: Coordinate?, type: EventType?) async throws -> [Coach]
func coach(id: String) async throws -> Coach
func slots(coachID: String, offerID: String, from day: CalendarDay, days: Int) async throws -> CoachSlots
func reviews(coachID: String, cursor: String?) async throws -> Page<CoachReview>
```

- `[lily/Features/Coaches/Interfaces/MyCoachRepository.swift:MyCoachRepository]`: five `async throws` requirements.

```swift
func coach() async throws -> Coach?
func save(_ draft: CoachDraft) async throws -> Coach
func schedule(from day: CalendarDay, days: Int) async throws -> CoachSchedule
func setHours(_ hours: [HoursInterval], on day: CalendarDay) async throws
func resetHours(on day: CalendarDay) async throws
```

- `[lily/Features/Coaches/Interfaces/BookingRepository.swift:BookingRepository]`: seven `async throws` requirements.

```swift
func request(_ request: BookingRequest) async throws -> Booking
func bookings(as role: BookingRole) async throws -> [Booking]
func booking(id: String) async throws -> Booking
func approve(id: String) async throws -> Booking
func decline(id: String) async throws -> Booking
func cancel(id: String) async throws -> Booking
func review(bookingID: String, _ draft: ReviewDraft) async throws -> CoachReview
```

- `[lily/Features/Coaches/Interfaces/BookingsStore.swift:BookingsStore]`: `protocol BookingsStore: AnyObject, Observable`.

```swift
var bookings: [Booking] { get }
var listState: ListState { get }
var isLoading: Bool { get }
var loadFailed: Bool { get }
var hasLoaded: Bool { get }
func booking(id: String) -> Booking?
func bookingToReview(coachID: String) -> Booking?
func loadIfStale() async
func reload() async
func apply(_ booking: Booking)
```

- `[lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore]`:
  `protocol CoachProfileStore: AnyObject, Observable`. Since 2026-12-07 (slice Y6a) it also requires a create
  (`create(_:)` then), and an extension in the same file gives every conformer `offersBecomingCoach(signedIn:)`
  [`lily/Features/Coaches/Interfaces/CoachProfileStore.swift:create`,
  `lily/Features/Coaches/Interfaces/CoachProfileStore.swift:offersBecomingCoach(signedIn:)`]. Since 2026-12-08
  (slice Y7) it requires `markStale()`, the create is `create(_:after:)`, taking what the caller does between
  the answer that they are no coach and the save, and it and `save(_:)` answer a `CoachSaveOutcome`
  (`lily/Features/Coaches/Models/CoachSaveOutcome.swift:CoachSaveOutcome`; both answered `Coach?` before)
  [`lily/Features/Coaches/Interfaces/CoachProfileStore.swift:markStale`].

```swift
var coach: Coach? { get }
var isCoach: Bool { get }
var isLoading: Bool { get }
var loadFailed: Bool { get }
var hasLoaded: Bool { get }
func loadIfStale() async
func reload() async
func markStale()
func create(_ draft: CoachDraft, after prepare: () async -> Bool) async -> CoachSaveOutcome
func save(_ draft: CoachDraft) async -> CoachSaveOutcome
func setHours(_ hours: [HoursInterval], on day: CalendarDay) async -> Bool
func resetHours(on day: CalendarDay) async -> Bool

// extension CoachProfileStore
func offersBecomingCoach(signedIn: Bool) -> Bool
```

- `[lily/Features/Coaches/Interfaces/BookingWriting.swift:BookingWriting]`: five `async` requirements, none throwing.

```swift
func request(_ request: BookingRequest) async -> Booking?
func cancel(_ booking: Booking) async -> Booking?
func approve(_ booking: Booking) async -> Booking?
func decline(_ booking: Booking) async -> Booking?
func review(_ booking: Booking, _ draft: ReviewDraft) async -> Bool
```

- `[lily/Features/Coaches/Interfaces/CoachFilterStore.swift:CoachFilterStore]` (2026-12-06, slice Y2): three
  synchronous requirements, none throwing.

```swift
func load() -> CoachFilter?
func save(_ filter: CoachFilter)
func clear()
```

- `[lily/Features/Coaches/Interfaces/BookingNoticeOpening.swift:BookingNoticeOpening]` (2026-12-07, slice Y5): one
  `async` requirement, not throwing.

```swift
func open(for role: BookingRole, bookingID: String, from source: String) async
```

- `[lily/Features/Coaches/Interfaces/CoachCache.swift:CoachCache]` (2026-12-10): `protocol CoachCache: AnyObject,
  Observable` (as `BookingsStore` is; observation rides the conforming `@Observable` class),
  and an extension that stores a list
  [`lily/Features/Coaches/Interfaces/CoachCache.swift:CoachCache.store(_:)`].

```swift
func coach(id: String) -> Coach?
func store(_ coach: Coach)
func remove(id: String)
func store(_ coaches: [Coach])   // extension: each coach in turn
```

- `[lily/Features/Coaches/Interfaces/CoachPreloading.swift:CoachPreloading]` (2026-12-10): `protocol CoachPreloading:
  AnyObject`.

```swift
func preload(coachesOf bookings: [Booking])
```

- Conformers: `RemoteCoachRepository`, `RemoteMyCoachRepository`, `RemoteBookingRepository`, `MockCoachRepository`
  (all three repository protocols) and `BookingWriter` ([`../Implementations/EGM.md`](../Implementations/EGM.md));
  `MyBookingsStore` and `MyCoachStore` ([`../State/EGM.md`](../State/EGM.md)); `UserDefaultsCoachFilterStore` and
  `NoOpCoachFilterStore` for `CoachFilterStore`, `InMemoryCoachCache` and `NoOpCoachCache` for `CoachCache`,
  `CoachPreloader` and `NoOpCoachPreloader` for `CoachPreloading`
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)). The
  test doubles are in `lilyTests/Support/CoachDoubles.swift` (`FakeCoachRepository`, `FakeMyCoachRepository`,
  `FakeBookingRepository`) and, for the filter store (`SpyCoachFilterStore`) and the two store protocols
  (`SpyBookingsStore`, `SpyCoachProfileStore`),
  `lilyTests/Support/CoachScreenDoubles.swift`. `BookingNoticeOpener` conforms to `BookingNoticeOpening`
  ([`../Services/EGM.md`](../Services/EGM.md)); its double is `SpyBookingNoticeOpener` in
  `lilyTests/Support/CoachScreenDoubles.swift`. The protocol is held outside the feature too: by
  `InboxViewModel` (`lily/Features/Inbox/ViewModels/InboxViewModel.swift`), by `PushCoordinator.bookingNotices`
  (`lily/Core/Push/PushCoordinator.swift`, optional and set by the composition root) and, through
  `AppDependencies.bookingNotices`, by `ChatRowView` (`lily/Features/Chat/Views/ChatRowView.swift`).

## Invariants

- `[lily/Features/Coaches/Interfaces/CoachRepository.swift:CoachRepository]`: failures arrive as `AppError`. The
  list is the listed coaches ranked around the position (or a signed-in caller's home area), at most
  `AppConfig.Coaches.listLimit`, each with `nextFreeAt`; `type` narrows on the server and every other filter is the
  device's. `coach(id:)` also answers a paused coach and throws `.coachNotFound` for one that is gone, deleted or
  suspended. `slots` takes a range of the coach's own dates (1 to 14 days) and throws `.coachNotFound` or
  `.offerNotFound`. `reviews` pages newest first by the last page's `nextCursor`.
- `[lily/Features/Coaches/Interfaces/MyCoachRepository.swift:MyCoachRepository.coach]`: `nil` means the caller is no
  coach (the backend's `404 COACH_NOT_FOUND` on `GET /api/me/coach`), an answer and never a failure.
- `[lily/Features/Coaches/Interfaces/MyCoachRepository.swift:MyCoachRepository.save]`: creates the caller's coach
  or replaces everything a coach may set; the rating and the counts stay. Since 2026-12-08 (slice Y7) the
  backend refuses the save of an account still under its default display name (`DISPLAY_NAME_REQUIRED`), which
  both conformers throw as `.displayNameRequired`
  (`lily/Core/Networking/APIFailureMapping.swift:BackendErrorCode.displayNameRequired`,
  [`../Implementations/EGM.md`](../Implementations/EGM.md)). The name a coach is listed under is the account's:
  the draft's `displayName` is not this route's and is never sent ([`../Models/EGM.md`](../Models/EGM.md)).
- `[lily/Features/Coaches/Interfaces/MyCoachRepository.swift:MyCoachRepository.setHours]`: one date's own hours
  (none closes the day), refused for a date in the past or beyond the booking horizon; existing bookings are never
  touched. `resetHours` returns a date to the general hours and accepts a date without an override.
- `[lily/Features/Coaches/Interfaces/BookingRepository.swift:BookingRepository]`: every write answers what the
  backend now holds, and a repeat of a write that landed answers it again. `request` is idempotent by
  `BookingRequest.clientBookingId` with the same details; other details under that id throw
  `.bookingAlreadyRequested`. Since 2026-12-07 (slice Y5) the request carries the offer's length and price as the
  caller saw them, and a new request whose terms are no longer the offer's throws `.offerChanged`; the requests of
  a day are capped (`.rateLimited(retryAfter:)`), and a request declined or withdrawn before an answer leaves
  `bookings(as:)` and `booking(id:)` after `AppConfig.Coaches.requestRetention`
  ([`../Implementations/EGM.md`](../Implementations/EGM.md) has the mock's order of checks). `bookings(as:)`
  answers one side from `AppConfig.Coaches.bookingsLookback` before now
  onwards, by start; the coach's side carries `sessionsTogether` and throws `.coachNotFound` for someone who is no
  coach. `booking(id:)` is for the two parties alone.
- `[lily/Features/Coaches/Interfaces/BookingsStore.swift:BookingsStore]`: `bookings` are the caller's as the person
  who booked, by start; `bookingToReview(coachID:)` is the first with that coach and `canReview`, what "Write a
  review" on the coach's page opens (there is no `firstToReview` any more: the review prompt picks its own
  session, [`../State/EGM.md`](../State/EGM.md)); `apply`
  replaces in place or inserts where
  the start belongs, leaves out a booking the caller did not make, and tells sibling screens.
- `[lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore]`: `coach` is `nil` for someone who
  is no coach, a guest, or before any answer or snapshot; `hasLoaded` says the backend answered for the signed-in
  caller, coach or not, and until then `coach` is the last run's snapshot. The four writes report their own
  failures; since 2026-12-08 (slice Y7) `create` and `save` then answer `.nameRequired` or `.notStored` (`nil`
  before), `setHours` and `resetHours` `false`. A create that sent nothing because the caller is a coach
  already is no failure: it answers `.existing` and reports nothing.
- `[lily/Features/Coaches/Interfaces/CoachProfileStore.swift:loadIfStale]` (2026-12-08, slice Y7): loads once
  per `AppConfig.Lists.staleAfter`, or sooner when the caller changed or the caller's coach changed where the
  store did not get the answer (`markStale()`). An answer of "no coach" is held as long as any other. Somebody's
  booking, cancel or review says nothing about the caller's own coach and costs no read (until slice Y7 the
  conformer reloaded on every change to anything of coaches). A guest has no coach: the store is cleared
  without a request. `reload()` asks whatever the store holds.
- `[lily/Features/Coaches/Interfaces/CoachProfileStore.swift:markStale]` (2026-12-08, slice Y7): the caller's
  coach changed where this store did not get the answer (the account was renamed, and the coach is listed
  under its name), so the next `loadIfStale` asks. Nothing is read now, since a save that follows a rename
  brings the answer itself, and it does nothing for someone who is no coach. Synchronous; it reports nothing.
- `[lily/Features/Coaches/Interfaces/CoachProfileStore.swift:create]` (2026-12-07, slice Y6a): the become-a-coach
  flow's write. It creates the caller's coach only once the backend has answered that the caller has none: a
  draft made before the device heard of the caller's coach must never take a stored profile's place, nor give
  its offers new ids. Since 2026-12-08 (slice Y7) it takes `prepare`, which runs between that answer and the
  save and at no other time: the flow writes the account's name there, which must not happen for someone who
  is a coach already; `prepare` answering `false`, having reported why, ends the create. It answers `.stored`
  with the stored coach. Since slice Y7 (`nil` stood for each before) it answers `.existing` with the coach
  the caller turned out to have (`coach` then holds it, nothing was sent and nothing is reported), and
  `.notStored` in three cases, each reported: whether the caller is a coach could not be read, `prepare`
  refused, or the save failed. Since slice Y7 a further answer, `.nameRequired`, says the backend wants the
  account to have a display name of its own first; it is reported too. `save(_:)` is the editors' write: it
  replaces everything a coach may set with a draft made from the stored coach, and answers `.stored`,
  `.nameRequired` or, after any other failure, `.notStored`, both failures reported. What the screens do with
  `.nameRequired` and `.existing` is theirs ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- `[lily/Features/Coaches/Interfaces/CoachProfileStore.swift:offersBecomingCoach(signedIn:)]` (2026-12-07, slice
  Y6a): whether the way into coaching is offered. True for a guest (`signedIn` false), who signs in first; for a
  signed-in caller only when `hasLoaded`, not `loadFailed` and not `isCoach`: the backend has answered that the
  caller is no coach. Not while that read is out or has failed, since the caller may be a coach this device has
  not heard of. It is an extension, not a requirement, so a conformer cannot answer otherwise.
- `[lily/Features/Coaches/Interfaces/BookingWriting.swift:BookingWriting]`: each write repeats one `TRY_AGAIN`,
  reads a lost answer back before reporting, logs the key event with ids only, updates the caller's bookings and
  the change counter, and reports a failure to the shared popup; the caller keeps its own busy flag. Nothing but
  a `TRY_AGAIN` is sent twice: a refusal, the day's cap of requests included, is reported once. `request`,
  `cancel`, `approve` and `decline` answer `nil` after a failure and `review` `false`; which refusals mark what
  stale, and which read the booking back, is the conformer's
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)).
- `[lily/Features/Coaches/Interfaces/BookingNoticeOpening.swift:BookingNoticeOpening.open]` (2026-12-07, slice
  Y5): `role` is the side the notice was addressed to, and it alone picks the pane: a coach's notice lands on the
  Coaching pane, a booker's on My sessions. `source` names what asked, for the log, and `bookingID` is logged,
  never looked up. The call does not throw and reports nothing to the popup; it returns once the shell has landed.
  Since 2026-12-07 (slice Y6a) a build without the Coaches tab opens nothing: every way to a booking notice ends
  in this call, so the conformer returns before it moves or asks anything
  ([`../Services/EGM.md`](../Services/EGM.md)).
- `[lily/Features/Coaches/Interfaces/CoachFilterStore.swift:CoachFilterStore.load]` (2026-12-06): `nil` when no
  filter was saved, and when the stored one no longer reads; never a failure. `save` keeps the last criteria the
  user set so they come back on the next launch; `clear` forgets them.
- `[lily/Features/Coaches/Interfaces/CoachCache.swift:CoachCache]` (2026-12-10): a hint for a page's first
  frame, never the truth: whoever starts from it still reads the coach. `coach(id:)` is `nil` for a coach
  nobody read this session; `store` replaces what is held for the coach's id; `remove(id:)` is for a coach
  found gone. A conformer that keeps coaches is `@Observable` through them: a reader that was answered `nil`
  inside an observation is told when a coach is stored. Held by `CoachListViewModel` (every answer it keeps,
  and the snapshot it starts from) and `CoachPageViewModel` (reads it whenever its `coach` is read and it has
  neither its own read nor the opener's copy, stores what it read)
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)), and by `CoachPreloader`.
- `[lily/Features/Coaches/Interfaces/CoachPreloading.swift:CoachPreloading]` (2026-12-10): `preload(coachesOf:)`
  returns at once and never throws or reports: the reads run on their own and a failure is nobody's popup,
  since nothing was asked for. `bookings` come in the order their cards stand, and the first ones' coaches are
  asked for first. Held by `MySessionsViewModel`.

## Side Effects

- None. This directory declares protocols; all I/O belongs to the conformers.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/Coaches`;
  `CoachFilterStore`'s contract is pinned by `CoachFilterStoreTests` in `lilyTests/Coaches/CoachFilterTests.swift`,
  `BookingNoticeOpening`'s by `BookingNoticeOpenerTests` in `lilyTests/Coaches/BookingNoticeTests.swift` and, for
  a build without the tab, by `CoachesFlagTests.aNoticeOpensNothingAndAsksNothing`).
- `CoachProfileStore.create(_:after:)` (`create(_:)` until slice Y7) and `offersBecomingCoach(signedIn:)`
  (2026-12-07, slice Y6a), under the same command: `CoachWizardGuardTests` in
  `lilyTests/Coaches/CoachWizardGuardTests.swift`
  (`aFlowBegunBeforeTheOwnCoachAnsweredNeverReplacesTheStoredProfile`,
  `aFlowWhoseOwnCoachReadFailsSendsNothing`, `theFlowOfSomeoneWhoTurnsOutToBeACoachLeadsOnToTheirCoach`,
  `theWayIntoCoachingIsOfferedOnlyOnceTheBackendSaidNoCoach`, `someoneWhoIsNoCoachIsCreated`), over `MyCoachStore`.
  `BookingsStore.bookingToReview(coachID:)`: `MyBookingsStoreTests.itExposesTheFirstBookingToReview`.
- `CoachProfileStore`'s Y7 rules (2026-12-08), under the same command, over `MyCoachStore`: what `loadIfStale`
  reads on and `markStale()` in `MyCoachStoreFreshnessTests`
  (`lilyTests/Coaches/MyCoachStoreFreshnessTests.swift`: `aCoachIsLoadedOncePerTTLAndNotForAChangeToBookings`,
  `noCoachIsRememberedForTheFreshnessWindow`, `aChangeMadeElsewhereToTheCallersCoachIsReadAtTheNextOccasion`)
  and `CoachRequestCountTests` (`aBookersWritesNeverAskForTheCallersOwnCoachAgain`,
  `noCoachIsAskedForOncePerFreshnessWindow`); the outcomes in
  `MyCoachStoreFreshnessTests.aSaveRefusedForWantOfANameSaysSo` (`.nameRequired` from `save` and from `create`),
  `MyCoachStoreTests.aSaveRepeatsALostRaceAndReportsARefusal` (`.notStored`),
  `MyCoachStoreTests.savingCreatesTheCoachAndTellsTheSiblings` (`.stored`) and, for a create,
  `MyCoachStoreFreshnessTests.aCreateRunsItsPreparationOnlyForSomeoneWhoIsNoCoach` (`prepare` runs once the
  caller is known to be no coach and its `false` ends the create as `.notStored`; a coach gets `.existing`
  and no `prepare`) and
  `CoachWizardGuardTests.aFlowBegunBeforeTheOwnCoachAnsweredNeverReplacesTheStoredProfile` (`.existing` with
  the stored coach, nothing saved, the account not renamed). `MyCoachRepository.save`'s refusal:
  `CoachesConfigTests.aSaveRefusedForWantOfANameHasItsOwnCodeAndCopy`
  (Laurel's `DISPLAY_NAME_REQUIRED` body arrives as `.displayNameRequired` over the route's fallback) and
  `MockCoachNameTests.theMockRefusesACoachForAnAccountUnderTheDefaultName` in
  `lilyTests/Coaches/CoachNameTests.swift`. The store's double, `SpyCoachProfileStore`, counts `reload()` and
  `markStale()` and can answer a coach only once asked again (`reloaded`).
- `CoachCache` and `CoachPreloading` (2026-12-10), under the same command: `CoachCacheTests`
  (`lilyTests/Coaches/CoachCacheTests.swift`) and `CoachPreloaderTests`
  (`lilyTests/Coaches/CoachPreloaderTests.swift`), over `InMemoryCoachCache` and `CoachPreloader`; the latter's
  private `SpyPreloader` records what My sessions offers. `CoachPreloaderInFlightTests`
  (`lilyTests/Coaches/CoachPreloaderInFlightTests.swift`) holds the preloader's reads out until the test lets
  them answer: `noMoreThanABoundedFewAreOutAtATime`,
  `anAnswerAChangeToCoachesOvertookIsDroppedAndAskedForAgain`, `aSecondChangeLeavesTheCoachToTheNextList` and
  `anAnswerDroppedForACallerWhoLeftIsNotAskedForAgain`.
