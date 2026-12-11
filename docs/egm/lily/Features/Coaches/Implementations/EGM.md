# Coaches: Implementations

Source: `lily/Features/Coaches/Implementations/`

## Overview

The concrete types behind the Coaches boundaries (2026-12-06). Three remote repositories speak to Laurel through
`APIClient.send(_:failingWith:)` and send once: `RemoteCoachRepository` (anonymous reads), `RemoteMyCoachRepository`
(the caller's own coach) and `RemoteBookingRepository` (bookings and the review). `MockCoachRepository` is one
in-memory world behind all three boundaries, split across `+MyCoach` and `+Bookings`, seeded by `MockCoachFixtures`
(`+Bookings`, `+Reviews`) relative to now and judged by the models' own rules, so a mock run refuses and orders what
Laurel does. `BookingWriter` (`BookingWriting`) is the one place the write patterns live for bookings: `CreateFlow`
for the request, `WriteGate` and `LostAnswer` for an answer, a cancel and a review. Since slice Y2 (2026-12-06)
the directory also holds the two `CoachFilterStore`s: `UserDefaultsCoachFilterStore`, which keeps Find's filter
between launches, and `NoOpCoachFilterStore` for previews and tests. Protocols:
[`../Interfaces/EGM.md`](../Interfaces/EGM.md); values and rules: [`../Models/EGM.md`](../Models/EGM.md). The
composition root picks remote or mock (`lily/App/AppDependencies+Coaches.swift:CoachRepositories`) and builds the
filter store (`lily/App/AppDependencies+Coaches.swift:AppDependencies.makeCoachFilterStore`).

Slice Y5 (2026-12-07, reviews and notifications) added the rules the backend's review brought: a request carries
the offer's terms as the person saw them and is refused as `.offerChanged` when the coach changed them since, the
mock caps the requests of a day and retires a declined or withdrawn request a week later, and the mock world
answers two questions of the other mocks (`requests(with:)` for a conversation's request cards, `holdsReview(_:
ofCoach:)` for a report of a review). In a mock run the one `MockCoachRepository` is therefore also handed to the
mock inbox, chat and moderation repositories (`lily/App/AppDependencies+Repositories.swift`).

The review-fix pass (2026-12-07, slice Y6a) changed `BookingWriter` and two rules of the mock, and added no
type. A refused request is logged at warning and a fault at error (`CreateFlow`'s `isExpected`); the review's
log line no longer carries the stars; a request refused because the offer or the coach is gone
(`OFFER_NOT_FOUND`, `COACH_NOT_FOUND`) marks everything of coaches stale; a review refused because the coach is
gone reads the booking back; the day's cap is among the refusals a screen expects. In the mock a cancel stamps
no `answeredAt` and a session with a coach whose account is gone cannot be reviewed, both as Laurel does. The
contract samples the tests decode (`lilyTests/Support/CoachFixtures.swift`) are Laurel's own JSON since the same
pass; they were the plan's.

Slice Y7 (2026-12-08, a coach is listed under a real name) taught the mock the backend's rule and added no
type. `MockCoachRepository` is handed the profiles (`profiles:`, the mock `ProfileRepository` in a mock run):
its `save` refuses an account still under the default display name as `.displayNameRequired` and stores the
coach under the profile's name. The composition root starts that mock account under
`MockCoachOptions.callerName`, the backend's default for anyone but the caller `-mock-coach` makes a coach
(`lily/App/AppDependencies+Coaches.swift:MockCoachOptions.callerName`,
`lily/App/AppDependencies+Repositories.swift`). No remote type changed: the backend's `DISPLAY_NAME_REQUIRED`
on `PUT /api/me/coach` arrives as `.displayNameRequired` through the shared mapping.

The first frame of a coach's page (2026-12-10) added two types and their no-op twins, as the tournaments'
detail has them ([Tournaments Implementations](../../Tournaments/Implementations/EGM.md)):
`InMemoryCoachCache`, the coaches the app read this session by id, and `CoachPreloader`, which fetches ahead
the coaches the cards of My sessions open. Both are built once by the composition root and told when the
session ends (`lily/App/AppDependencies+Coaches.swift:CoachDependencies.sessionObservers`). The cache is
`@Observable`, so a page that is already open draws a coach the moment one is stored; each no-op twin has its
own file, as `NoOpCoachFilterStore` has.

## Interface

- `[lily/Features/Coaches/Implementations/RemoteCoachRepository.swift:RemoteCoachRepository]`,
  `[lily/Features/Coaches/Implementations/RemoteMyCoachRepository.swift:RemoteMyCoachRepository]`,
  `[lily/Features/Coaches/Implementations/RemoteBookingRepository.swift:RemoteBookingRepository]`: each
  `init(client: any APIClient)` and its protocol's members.
- `[lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository]`: `final class` conforming
  to `CoachRepository`, `MyCoachRepository` (`+MyCoach`) and `BookingRepository` (`+Bookings`).
  `init(identity: any IdentityProvider, logger: any Logging, profiles: (any ProfileRepository)? = nil,
  callerIsCoach: Bool = false, now: @escaping () -> Date = { .now })` (`profiles:` since 2026-12-08, slice Y7,
  kept as `let profiles`; it was `init(identity:logger:callerIsCoach:now:)`). Internal for its own extension
  files: `storedCoaches`,
  `storedBookings`, `storedReviews`, `storedOverrides`, `requireCaller()`, `key(for:)`, `stored(_:)`,
  `calendar(of:)`, `read(_:asOwner:)`, `read(_:as:)`, `ownCoach()`. Since 2026-12-07 (slice Y5): `withdrawnAt:
  [String: Date]` (when a request was declined or withdrawn, by booking id), and two synchronous reads for the
  other mocks, `requests(with userID: String) -> [Booking]` and `holdsReview(_ reviewID: String, ofCoach coachID:
  String) throws -> Bool`.
- `[lily/Features/Coaches/Implementations/MockCoachFixtures.swift:MockCoachFixtures]`: `nonisolated enum`.
  `callerMarker`, the six coach ids (`martaID`, `jonasID`, `aylinID`, `tomaszID`, `lenaID`, `danielID`), `coachIDs`,
  `timeZone`, `zone`, `currencyCode`, the offer ids a test or a screen names (`martaPrivateLessonID`,
  `martaExtendedSessionID`, `martaJuniorLessonID`, `aylinRunningFormID`, `callerLessonID`), `martaAbout`,
  `templates`, `callerTemplate`, `coaches(now:callerIsCoach:)`, `next(_:at:after:)`, `daysAgo(_:at:from:)`,
  `personID(_:)`, `displayName(ofUser:)`, `people`; in `+Bookings`: `callerPendingBookingID`,
  `callerUpcomingBookingID`, `callerFinishedBookingID`, `piotrRequestID`, `saraRequestID`, `miaSessionID`,
  `callerPendingNote`, `piotrRequestNote`, `bookings(coaches:now:callerIsCoach:)`; in `+Reviews`: `reviewers`,
  `reviews(now:)`.
- `[lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter]`: `final class BookingWriter:
  BookingWriting`. `init(repository:store:changes:identity:errorCenter:logger:tryAgainDelay:)`.
  `AppError.isBookingRefusal` and `AppError.saysTheBookingMoved` are declared beside it.
- `[lily/Features/Coaches/Implementations/UserDefaultsCoachFilterStore.swift:UserDefaultsCoachFilterStore]`
  (2026-12-06, slice Y2): `final class UserDefaultsCoachFilterStore: CoachFilterStore`. `init(defaults:
  UserDefaults = .standard, logger: any Logging)`; `load()`, `save(_:)`, `clear()`.
- `[lily/Features/Coaches/Implementations/NoOpCoachFilterStore.swift:NoOpCoachFilterStore]` (2026-12-06): `final
  class NoOpCoachFilterStore: CoachFilterStore` with no stored state; the default `filterStore` of
  `CoachListViewModel.init` and of `FilterStores` (`lily/App/AppDependencies+Events.swift`).
- `[lily/Features/Coaches/Implementations/InMemoryCoachCache.swift:InMemoryCoachCache]` (2026-12-10): `@Observable
  final class InMemoryCoachCache: CoachCache, SessionObserver`. `init(logger: any Logging, limit: Int =
  AppConfig.Coaches.pageCacheLimit)`; `coach(id:)`, `store(_:)`, `remove(id:)`, `sessionDidEnd()`.
- `[lily/Features/Coaches/Implementations/NoOpCoachCache.swift:NoOpCoachCache]` (2026-12-10): `final class
  NoOpCoachCache: CoachCache` with no stored state, the default `cache` of `CoachPageViewModel.init` and
  `CoachListViewModel.init`.
- `[lily/Features/Coaches/Implementations/CoachPreloader.swift:CoachPreloader]` (2026-12-10): `final class
  CoachPreloader: CoachPreloading, SessionObserver`. `init(repository: any CoachRepository, cache: any CoachCache,
  identity: any IdentityProvider, changes: ChangeTracker, logger: any Logging)`; `preload(coachesOf:)`,
  `sessionDidEnd()`.
- `[lily/Features/Coaches/Implementations/NoOpCoachPreloader.swift:NoOpCoachPreloader]` (2026-12-10): `final class
  NoOpCoachPreloader: CoachPreloading`, the default `preloader` of `MySessionsViewModel.init`.

## Invariants

- `[lily/Features/Coaches/Implementations/RemoteMyCoachRepository.swift:RemoteMyCoachRepository.coach]`: `404
  COACH_NOT_FOUND` answers `nil`; every other failure throws. `save` refuses a draft without a spot on the map with
  `.coachUpdateFailed` before any request. Since 2026-12-08 (slice Y7) the backend answers the save of an
  account still under its default display name `409 DISPLAY_NAME_REQUIRED`, which the shared mapping reads as
  `.displayNameRequired` over the route's fallback
  (`lily/Core/Networking/APIFailureMapping.swift:BackendErrorCode.displayNameRequired`); the repository does not
  judge the name itself and sends none (`SaveCoachPayload` has no key for it).
- `[lily/Features/Coaches/Implementations/RemoteBookingRepository.swift:RemoteBookingRepository]`: `FORBIDDEN`,
  which the shared mapping reads as `.insufficientRole`, is rethrown as `.notYourBooking` on every booking route.
  `BOOKING_ID_REUSED` arrives as `.bookingAlreadyRequested` and `BOOKING_ID_TAKEN` as the request's fallback
  (`lily/Core/Networking/APIFailureMapping.swift`), never as `.createIdReused`: a booking has no update route.
- `[lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository]`: one instance serves the
  three boundaries, so a request holds its half hours on the coach's slots, an approval moves `sessionCount` and a
  review moves the rating. The caller is `MockCoachFixtures.callerMarker` in every stored row and whoever
  `identity` names on the way out; a coach id equal to the signed-in user's resolves to the marker (`key(for:)`).
  The four `CoachRepository` reads are anonymous; everything else throws `.sessionExpired` for a guest first. The
  word filter and blocks are not mirrored.
- `[lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.coaches(near:type:)]`: the
  listed coaches only, nearest first around a position and newest coach first without one, at most
  `AppConfig.Coaches.listLimit`, narrowed by sport. Each is read with `nextFreeAt` for its shortest offer and
  without `weeklyHours`; the owner's read (`MyCoachRepository.coach`, `save`) carries the hours.
- `[lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.slots]`: days outside
  `1...14` throw the route's fallback; an unknown coach `.coachNotFound`, an unknown offer `.offerNotFound`; a
  paused coach's starts are all taken. Starts and their freedom come from `SlotCalendar` over the coach's weekly
  hours, overrides and the half hours its bookings hold at that moment.
- `[lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.reviews]`: newest first,
  `AppConfig.Coaches.reviewsPageSize` a page; the cursor is the id of the last review of the page before.
- `[lily/Features/Coaches/Implementations/MockCoachRepository+MyCoach.swift:MockCoachRepository.save]`: a draft with
  issues throws `.coachUpdateFailed` (the route's own, `CoachDraft.issues`; the draft's `nameIssues` are not
  asked); a first save creates the coach under the caller; a later one replaces what a
  coach may set and keeps the rating, count and creation. Since 2026-12-08 (slice Y7) the name is judged next,
  after the guest and the draft and before anything is stored (the private `callerName()`): with `profiles`
  the caller's profile is read (`ProfileRepository.profile()`, whose failure is the save's), a name that is
  exactly `AppConfig.DisplayName.backendDefault` throws `.displayNameRequired`, as the backend's
  `DISPLAY_NAME_REQUIRED` does, and nothing is stored; any other name is the one the coach is stored and
  listed under from that save on (`Coach.saving(_:at:named:)`, [`../Models/EGM.md`](../Models/EGM.md)), so a
  save after a rename moves the coach's name and a rename alone does not. Without `profiles` (a world built
  for a test of something else) no name is asked for and the stored name stays, a new coach's being
  `AppBranding.Groups.Create.mockOwnerName`; until slice Y7 that was every save. The draft's `displayName` is
  never read here. In a mock run the account starts under `MockCoachOptions.callerName`: the default for
  someone who is no coach, whose first save is therefore refused until the flow has renamed the account, and
  `mockOwnerName`, the fixture coach's own name, under `-mock-coach`, so the mock coach's edits save.
  `setHours` throws `.availabilityUpdateFailed` for
  more than `maxOverrideIntervals` intervals, an invalid one, a date before today or beyond the horizon (both in the
  coach's zone), and never touches a booking. `schedule` answers each date's effective hours with `overridden`, and
  the bookings that hold time and start in the range, as the coach reads them.
- `[lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.request]`: judged
  in this order: a stored id (another person's is the request's fallback, the caller's own with the same details is
  the stored booking again, with other details `.bookingAlreadyRequested`); a note over the limit
  (`.bookingRequestFailed`); the coach, a paused one included (`.coachNotFound`); the offer (`.offerNotFound`);
  the offer as the caller saw it (2026-12-07, slice Y5: `.offerChanged` unless `BookingRequest.agrees(with:)`, so
  other minutes, another price, or a price where the offer has none; a name is no term); oneself
  (`.cannotBookSelf`); a start that is not one of the date's or is not free (`.slotUnavailable`); the caller's
  waiting requests (`.bookingLimit` at `AppConfig.Coaches.maxPendingPerBooker`); the requests they made within a
  day (2026-12-07: `.rateLimited(retryAfter:)`, below). A replay is therefore never refused by a cap or by the
  time its own request holds, and "the same details" of a replay are `BookingRequest.describes(_:)`, the terms
  of the first send included.
- `[lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.waitForTheDaysCap]`
  (2026-12-07, slice Y5): the day's cap counts every booking the caller made in the last 24 hours by `createdAt`,
  whatever became of it (a cancelled or declined one counts). At `AppConfig.Coaches.maxRequestsPerDay` (20) the
  request throws `.rateLimited(retryAfter:)`, the error the backend's `429` with its `Retry-After` arrives as,
  with the seconds until the oldest of those twenty is a day old; the
  popup reads such a wait as "later" (`AppConfig.API.longRetryAfter`). The fixtures start the day with one made:
  the caller's request with Marta.
- `[lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.isRetired]`
  (2026-12-07, slice Y5): `decline`, and a `cancel` of a request that was not approved, stamp `withdrawnAt` with
  the mock's `now`; a repeat does not move the stamp. From `AppConfig.Coaches.requestRetention` (seven days) after
  it the booking is left out of `bookings(as:)` on both sides and its own routes answer `.bookingNotFound`
  (`booking(id:)`, `approve`, `decline`, `cancel`, `review`). A confirmed session that was cancelled is never
  stamped and stays. The row itself is kept, so a replay of its request still answers it and it still counts in
  `requests(with:)`.
- `[lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.approve]`: the
  coach alone (`.notYourBooking` for the booker, `.bookingNotFound` for anyone else); a repeat answers the stored
  booking; a booking answered otherwise or cancelled is `.bookingNotPending`; one whose start passed is
  `.bookingStarted`. `decline` is the same with the other answer. `cancel` is either side's: a repeat answers the
  cancelled booking, a declined or expired one is `.bookingNotActive`, a started one `.bookingStarted`; cancelling
  an approved session takes one off the coach's count. An approval and a decline stamp `answeredAt` with the
  mock's `now`; since 2026-12-07 (slice Y6a) a cancel stamps nothing, as on the backend
  (`Booking.cancelling(by:)`, [`../Models/EGM.md`](../Models/EGM.md)): a withdrawn request has no `answeredAt`
  and a cancelled session keeps its approval's.
- `[lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.requests(with:)]`
  (2026-12-07, slice Y5): every stored booking between the caller and one other person, on either side (the
  caller booked that coach, or that person booked the caller's coach), oldest first by `createdAt`, the id
  settling a tie; rows as stored (the marker, not the signed-in id; no expiry judged). It is what
  `MockChatRepository.addRequestRows(to:)` builds a conversation's request cards from
  ([`../../Chat/Implementations/EGM.md`](../../Chat/Implementations/EGM.md)).
- `[lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.holdsReview(_:ofCoach:)]`
  (2026-12-07, slice Y5): whether that coach's stored reviews hold the id; a coach who is not there throws
  `.coachNotFound`. `MockModerationRepository` answers a report of a review that is not held with
  `.reviewNotFound` ([`../../Groups/Implementations/EGM.md`](../../Groups/Implementations/EGM.md)).
- `[lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.review]`: the
  booker alone (`.notYourBooking` for the coach); a repeat answers the stored review; an invalid draft is the
  route's fallback (`.reviewFailed`); a session that is not approved, not over, already reviewed or past the
  window is `.reviewNotAllowed`, and so, since 2026-12-07 (slice Y6a), is one whose snapshot says the coach's
  account is gone (the mock judges by `Booking.read(by:now:sessionsTogether:)`'s `canReview`, which follows
  `coachDeleted`; no fixture carries one, and the mock removes no coach). A review is stored under
  `<bookingId>-review`, newest first, marks the booking reviewed and adds its stars to the coach's rating.
- `[lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.read(_:as:)]`:
  expiry and `canReview` are judged on every read at the mock's `now`, `canReview` never for a booking whose
  coach's account is gone (slice Y6a); the coach's side carries `sessionsTogether`,
  the earlier approved and finished sessions with that booker.
- `[lily/Features/Coaches/Implementations/MockCoachFixtures.swift:MockCoachFixtures]`: the plan's section 5 world,
  around Berlin, hours local to `Europe/Berlin`, relative to the `now` the repository was made at: six coaches
  (`mock-coach-marta`, `-jonas`, `-aylin`, `-tomasz`, `-lena`, `-daniel`) whose ratings are their star counts and
  whose review lists have exactly that many reviews; the caller's three bookings (a request with Marta next Tuesday
  18:00, a confirmed session with Aylin next Saturday 09:00, a session with Marta yesterday 18:00 that can be
  reviewed); three other people's bookings in Marta's coming week; and, with `callerIsCoach`, the caller's own
  coach with two requests waiting (Piotr, with two earlier sessions; Sara, new) and a confirmed session (Mia).
  Offer and booking ids are lower-case UUIDs. `next(_:at:after:)` is a date after today's, so every coming fixture
  start is further ahead than the lead time whenever the run begins.
- `[lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.request]`: a guest writes nothing. The
  request goes through `CreateFlow` under `clientBookingId`: one `TRY_AGAIN` repeat; after `.network` or
  `.bookingRequestFailed` the booking is looked up by that id and counts when the caller booked it. A booking that
  landed reaches `BookingsStore.apply`. A refusal is reported once; what it leaves stale is settled in
  `noteRefusal` (`lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.noteRefusal`):
  `.slotUnavailable` bumps the change counter (the grid behind is stale), so does `.offerChanged` since
  2026-12-07 (slice Y5: the coach and the grid behind an edited offer; nothing was booked and nothing is looked
  up), so do `.offerNotFound` and `.coachNotFound` since slice Y6a the same day (an offer that was removed, a
  coach who paused or left: the coach's page, the schedule and Find behind are stale), and
  `.bookingAlreadyRequested` reloads the caller's bookings (the earlier request stands). Any other refusal marks
  nothing stale. For a caller
  who signed out meanwhile the answer is dropped and nothing is marked stale.
- `[lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.request]` (2026-12-07, slice Y6a),
  how a refused request is logged and how often it is sent: the flow's `isExpected` is `isBookingRefusal`, so
  `CreateFlow` logs its "Create failed for booking <clientBookingId>: <error>" line at warning for a refusal the
  screen expects and at error for a fault (`.unknown`, `.network`, the route's fallback); until then every
  failed request was logged at error. The day's cap, a `429` that arrives as `.rateLimited(retryAfter:)`, is
  such a refusal: it is no `TRY_AGAIN`, so the request is sent once; it does not leave the outcome unknown, so
  nothing is looked up; it is reported to the popup once and marks nothing stale.
- `[lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.cancel]`, `approve`, `decline`: through
  `WriteGate` with `LostAnswer<Booking>`; a guest writes nothing. After a failure that leaves the outcome
  unknown (`.network`, `.bookingActionFailed`, and `.reviewFailed`, which only the review's route answers) the
  booking is read back, and the write counts as landed when the fresh booking shows the intent (cancelled by
  this side, approved, declined). After a refusal that says the booking moved (`saysTheBookingMoved`) the
  booking is read back too, so the screen agrees with the backend before the popup, but the refusal stands
  whatever the fresh booking shows. The freshest booking the backend answered is kept either way: into the
  caller's bookings when they booked it, else the change counter alone; a failure that earned no read-back keeps
  nothing. The answer is the booking when the write landed, `nil` otherwise.
- `[lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.review]`: the same gate and the same
  read-back; a guest posts nothing. A lost answer (`.network`, `.bookingActionFailed`, `.reviewFailed`) is
  settled by the fresh booking's `reviewed`. A refusal of `saysTheBookingMoved` reads the booking back, keeps it
  as it now stands and is reported: `.reviewNotAllowed`, and since 2026-12-07 (slice Y6a) `.coachNotFound`, a
  review refused because the coach is gone. The booking read back then carries `coachDeleted` and no
  `canReview`, so the row and the prompt stop offering it. A review that posted without a read-back keeps
  `booking.markingReviewed()`. `true` only when the review stands.
- `[lily/Features/Coaches/Implementations/BookingWriter.swift:AppError.isBookingRefusal]`: the refusals a screen
  expects: `.bookingNotFound`, `.notYourBooking`, `.slotUnavailable`, `.bookingLimit`,
  `.bookingAlreadyRequested`, `.cannotBookSelf`, since 2026-12-07 `.offerChanged` (slice Y5) and
  `.offerNotFound`, `.coachNotFound` and `.rateLimited` with any wait (slice Y6a), and everything of
  `saysTheBookingMoved`. They are logged at warning, by the gate ("<Verb> booking <id> failed: <error>") and,
  since slice Y6a, by the request's `CreateFlow`; anything else is a fault at error.
- `[lily/Features/Coaches/Implementations/BookingWriter.swift:AppError.saysTheBookingMoved]`: the refusals that
  mean the screen held an older state of the booking than the backend, worth reading it back:
  `.bookingNotPending`, `.bookingStarted`, `.bookingNotActive`, `.reviewNotAllowed` and, since 2026-12-07 (slice
  Y6a), `.coachNotFound`. `.offerChanged` and `.offerNotFound` are refusals and not among them: nothing was
  booked, so there is no booking to read back. `.coachNotFound` is among them for every write of the gate; on a
  request it changes nothing, since `CreateFlow` looks a booking up only after `.network` or
  `.bookingRequestFailed`.
- `[lily/Features/Coaches/Implementations/UserDefaultsCoachFilterStore.swift:UserDefaultsCoachFilterStore.load]`
  (2026-12-06): the filter lives under the one key `AppConfig.Storage.Keys.coachFilter` (`lily.coaches.filter`)
  as `PersistedCoachFilter` JSON. No stored value answers `nil`; a stored value that does not decode answers `nil`
  too, so the defaults apply, and is left in place until the next `save` overwrites it. What comes back is
  `PersistedCoachFilter.filter`, so what this build cannot offer is already left out
  ([`../Models/EGM.md`](../Models/EGM.md)). `save` writes the whole filter on every call; a failed encode stores
  nothing. `clear` removes the key. The filter is the device's, not the account's: nothing here observes the
  session.
- `[lily/Features/Coaches/Implementations/NoOpCoachFilterStore.swift:NoOpCoachFilterStore.load]` (2026-12-06):
  always `nil`; `save` and `clear` do nothing.
- `[lily/Features/Coaches/Implementations/InMemoryCoachCache.swift:InMemoryCoachCache.store]` (2026-12-10): in
  memory only, one coach per id, the last stored. Bounded by `limit` (`AppConfig.Coaches.pageCacheLimit`, 120:
  room for two of Find's answers and the coaches of the caller's bookings): a store over the limit evicts the
  least recently stored id; a read does not refresh an id's place. `remove(id:)` forgets one coach (a page
  found them gone). `sessionDidEnd()` empties it, so the next caller's pages start from their own reads. A
  guest's reads are kept too: a coach is anyone's to read. The coaches it holds are its one observed property
  (the order of the ids is not observed): whoever read `coach(id:)` inside an observation is told of every
  store, removal and sweep, whichever id it was for. `NoOpCoachCache` answers `nil`, keeps nothing and so has
  nothing to observe [`lily/Features/Coaches/Implementations/NoOpCoachCache.swift:NoOpCoachCache`].
- `[lily/Features/Coaches/Implementations/CoachPreloader.swift:CoachPreloader.preload(coachesOf:)]` (2026-12-10):
  returns at once. A guest asks for nothing. Of the bookings, in the order given, it takes the coaches that
  need a read (`needsCoach(of:)`: the coach's account is not gone, no read of the id is out, none failed this
  session and the cache holds no coach for it) and starts one read each while fewer than
  `AppConfig.Coaches.pagePreloadLimit` (6) coaches are out (`hasRoom`): the bound is on what is out together,
  whichever calls started it, not on one call. Only what is out (`tasks`) and what failed (`failed`) is
  remembered: the cache remembers a success, so a coach it let go since (pushed out by newer ones, removed) is
  fetched ahead again, and a failure is never retried in its session; a coach that found no room is taken by a
  later call. An answer is stored only when the task was not cancelled, the caller is still the one who asked,
  the count of changes to coaches (`changes.version`) is the one the read was sent at (for a coach's first
  read, the one the list was offered at), and the cache still holds no coach for the id. A change recorded
  meanwhile may be newer than the answer: a page that has just found the coach gone removes them from the
  cache and records one, and the late answer must not put them back. Such an answer is dropped and the coach
  is asked for once more, in the same task (the id stays out and keeps its place under the bound), at the
  count of changes read then: a list offered while the first read was out started nothing for the id, and may
  not be offered again. One more read for each task, never a loop: an answer a second change overtook as well
  is dropped, and the id, neither out nor failed, is left to a later call. Nothing is asked again for a caller
  who left or after the session's end, since only an answer that is still the asker's counts as overtaken. A
  page that read the coach meanwhile asked later, and its copy stays. A failure is noted only for the caller
  who asked, while their session lasts. `sessionDidEnd()` cancels the reads still out and forgets the
  failures; a read the session's end cancelled leaves the task table alone, since the next session may be
  asking for the same id
  [`lily/Features/Coaches/Implementations/CoachPreloader.swift:CoachPreloader.fetch`,
  `lily/Features/Coaches/Implementations/CoachPreloader.swift:CoachPreloader.ask`,
  `lily/Features/Coaches/Implementations/CoachPreloader.swift:CoachPreloader.hasRoom`,
  `lily/Features/Coaches/Implementations/CoachPreloader.swift:CoachPreloader.sessionDidEnd`].

## Side Effects

- Remote routes (`AppConfig.API.Paths` in `lily/Config/AppConfig+Coaches.swift`):

| Method | Request | Body | Answer | Fallback `AppError` |
| --- | --- | --- | --- | --- |
| `RemoteCoachRepository.coaches(near:type:)` | GET `/api/coaches[?lat&lon][&type]` | none | `Page<Coach>` | `.coachesUnavailable` |
| `RemoteCoachRepository.coach(id:)` | GET `/api/coaches/{id}` | none | `Coach` | `.coachesUnavailable` |
| `RemoteCoachRepository.slots(...)` | GET `/api/coaches/{id}/slots?offerId&from&days` | none | `CoachSlots` | `.coachesUnavailable` |
| `RemoteCoachRepository.reviews(...)` | GET `/api/coaches/{id}/reviews[?cursor]` | none | `Page<CoachReview>` | `.coachesUnavailable` |
| `RemoteMyCoachRepository.coach()` | GET `/api/me/coach` | none | `Coach` (404 `COACH_NOT_FOUND` is `nil`) | `.coachesUnavailable` |
| `RemoteMyCoachRepository.save(_:)` | PUT `/api/me/coach` | `SaveCoachPayload` | `Coach` | `.coachUpdateFailed` |
| `RemoteMyCoachRepository.schedule(...)` | GET `/api/me/coach/schedule?from&days` | none | `CoachSchedule` | `.scheduleUnavailable` |
| `RemoteMyCoachRepository.setHours(_:on:)` | PUT `/api/me/coach/overrides/{date}` | `HoursOverridePayload` | `NoContent` | `.availabilityUpdateFailed` |
| `RemoteMyCoachRepository.resetHours(on:)` | DELETE `/api/me/coach/overrides/{date}` | none | `NoContent` | `.availabilityUpdateFailed` |
| `RemoteBookingRepository.request(_:)` | POST `/api/coaches/{id}/bookings` | `BookingRequestPayload` | `Booking` | `.bookingRequestFailed` |
| `RemoteBookingRepository.bookings(as:)` | GET `/api/me/bookings?role=booker\|coach` | none | `Page<Booking>` | `.bookingsUnavailable` |
| `RemoteBookingRepository.booking(id:)` | GET `/api/bookings/{id}` | none | `Booking` | `.bookingsUnavailable` |
| `RemoteBookingRepository.approve(id:)` | POST `/api/bookings/{id}/approve` | none | `Booking` | `.bookingActionFailed` |
| `RemoteBookingRepository.decline(id:)` | POST `/api/bookings/{id}/decline` | none | `Booking` | `.bookingActionFailed` |
| `RemoteBookingRepository.cancel(id:)` | POST `/api/bookings/{id}/cancel` | none | `Booking` | `.bookingActionFailed` |
| `RemoteBookingRepository.review(bookingID:_:)` | POST `/api/bookings/{id}/review` | `ReviewPayload` | `CoachReview` | `.reviewFailed` |

- Backend codes and their `AppError` (`lily/Core/Networking/APIFailureMapping.swift:BackendErrorCode`):
  `COACH_NOT_FOUND` `.coachNotFound`, `OFFER_NOT_FOUND` `.offerNotFound`, `CANNOT_BOOK_SELF` `.cannotBookSelf`,
  `SLOT_UNAVAILABLE` `.slotUnavailable`, `BOOKING_LIMIT` `.bookingLimit`, `BOOKING_ID_REUSED`
  `.bookingAlreadyRequested`, `BOOKING_ID_TAKEN` the route's fallback, `BOOKING_NOT_FOUND` `.bookingNotFound`,
  `BOOKING_NOT_PENDING` `.bookingNotPending`, `BOOKING_STARTED` `.bookingStarted`, `BOOKING_NOT_ACTIVE`
  `.bookingNotActive`, `REVIEW_NOT_ALLOWED` `.reviewNotAllowed` and, since 2026-12-07 (slice Y5), `OFFER_CHANGED`
  `.offerChanged` (the request's body now carries the offer's `minutes` and, when it has one, `price`:
  `lily/Features/Coaches/Models/CoachPayloads.swift:BookingRequestPayload`) and, since 2026-12-08 (slice Y7),
  `DISPLAY_NAME_REQUIRED` `.displayNameRequired` on the save of the caller's coach. The day's cap has no code of its
  own: it is `.rateLimited(retryAfter:)`, the shared mapping of a `429`, and `AppConfig.API.longRetryAfter` is
  what makes its popup read "later".
- `MockCoachRepository` keeps its world in memory for the process and logs under `.coaches`: reads at debug (`Mock
  coaches served`, `Mock coach <id> served`, `Mock slots of coach <id> served for N days from <date>`, `Mock reviews
  of coach <id> served: N from M`, `Mock own coach served`, `Mock schedule served for N days from <date>`, `Mock
  bookings served for the <role>`), writes at info (`Mock booking <id> requested of coach <id>`, `Mock booking <id>
  request replayed`, `Mock booking <id> approved`, `... declined`, `... cancelled by the <role>`, `Mock review
  posted for booking <id> of coach <id>`, `Mock coach of user <id> saved (N offers)`, `Mock hours of <date> set (N
  intervals)`, `Mock hours of <date> reset`). Since 2026-12-08 (slice Y7) a save reads the caller's profile
  through the injected `ProfileRepository` when one was given, which in a mock run creates the mock profile on
  its first read, and a save refused for want of a name logs at debug `Mock coach save refused: the account
  has no display name`; the name itself is never logged.
- `BookingWriter` calls `BookingRepository`, `BookingsStore.apply` and `reload`, `ChangeTracker.recordChange`,
  `ErrorCenter.report`, and logs under `.coaches`, ids only. At info: `Booking created <id> (requested of coach
  <id>, offer <id>)` (the `CreateFlow` line), `Booking <id> approved`, `Booking <id> declined`, `Booking <id>
  cancelled by the booker|coach`, `Review posted for booking <id> of coach <id>` (since 2026-12-07, slice Y6a,
  without the stars: a rating is not for the log). The failure lines are the shared types', at warning for an
  `isBookingRefusal` and at error for a fault: `Create failed for booking <clientBookingId>: <error>`
  (`CreateFlow`), and from `WriteGate` `Cancelling booking <id> failed: <error>`, `Approving booking <id> failed:
  <error>`, `Declining booking <id> failed: <error>`, `Reviewing booking <id> failed: <error>`. `CreateFlow`,
  `LostRace` and `LostAnswer` add their own lines for a landed lookup (`Create landed for booking <id> despite
  <error>`), a repeat (`... lost a race; retrying once`) and a read-back (`... outcome unknown (<error>); reading
  back`, `Reading back after <error> on ...`, `... landed despite <error>; nothing to report`). An answer for a
  caller who signed out meanwhile is dropped by `isStillCaller` under the names `Booking request answer`,
  `<Verb> booking <id> answer` and `Review answer`. A note, a name, a review text or a rating is never logged.
- `UserDefaultsCoachFilterStore` (2026-12-06) reads, writes and removes one `UserDefaults` key and logs under
  `.cache`: debug "No stored coach filter; using the defaults" and "Coach filter stored; active: <flag>", info
  "Coach filter restored; active: <flag>" and "Stored coach filter cleared", warning "Stored coach filter could
  not be read; using the defaults: <error>" and "Coach filter could not be stored: <error>". The criteria
  themselves are never logged. `NoOpCoachFilterStore` has no side effect.
- `InMemoryCoachCache` (2026-12-10) holds memory alone and logs under `.cache` at debug: "Coach <id> left the
  coach cache (over <limit> kept)" and "Coach cache cleared with the session (<n> coaches)". `CoachPreloader`
  (2026-12-10) calls `repository.coach(id:)`, one unstructured `Task` per coach held in its table and holding
  it weakly (one read, or two when a change to coaches overtook the first answer), and reports nothing to the
  popup. Logs: `.cache` debug "Coach <id> fetched ahead for their page", "Coach <id> fetched ahead before a
  change to coaches; dropped and asked for again", "Coach <id> fetched ahead before a change to coaches again;
  left to the next list" and "Coach <id> fetched ahead was read by a page meanwhile; dropped"; `.coaches`
  "Coach <id> could not be fetched ahead: <error>", at warning for a coach who is gone (`.coachNotFound`, a
  refusal an old booking's card expects) and at error for any other failure; a cancellation, and a failure for
  a caller who left, are silent. The no-op twins have no side effect.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root): `RemoteCoachRepositoryTests` (every route, body, refusal
  and fallback over `FakeAPIClient`), `MockCoachFixtureTests` (the plan's world and its ids),
  `MockCoachRepositoryTests`, `MockBookingRulesTests` and `MockReviewRulesTests` (the rules of the plan's section
  2.3 on a held clock, `lilyTests/Support/MockCoachWorld.swift`), `BookingWriterTests` (the write patterns and the
  log lines over `lilyTests/Support/CoachDoubles.swift`), `CoachesConfigTests` (routes, knobs, copy, which
  refusals are expected), since slice Y5 (2026-12-07) `MockRequestCapsTests`
  (`anOfferChangedSinceItWasShownIsRefused`, `theDaysCapCountsCancelledRequestsToo`,
  `aDeclinedOrWithdrawnRequestLeavesAfterAWeek`, `theWorldAnswersTheOtherMocks`) and `OfferChangedTests`
  (`theBodyIsTheOneTheBackendAccepts`, `theWriterReportsTheRefusalAndMarksTheCoachStale`), with
  `CoachesConfigTests.anOfferThatChangedAndAReviewThatWentHaveTheirOwnCopy` for the code's mapping and the two
  knobs, and, since slice Y2 (2026-12-06), `CoachFilterStoreTests` in
  `lilyTests/Coaches/CoachFilterTests.swift` (a stored filter comes back whole with its "restored" line, `clear`
  forgets it, a filter kept by another build, every key missing, an unreadable value read as none with a warning,
  the no-op store).
- The review fixes (2026-12-07, slice Y6a), under the same command: `BookingRefusalTests`
  (`aRequestOverTheDaysCapIsToldOnceAndNeverRepeated`: one send, one popup, no lookup;
  `aRefusalTheScreenExpectsIsLoggedAsAWarning` over seven refusals, one "Create failed for booking" line at
  warning and none at error; `aFaultIsStillLoggedAsAnError`;
  `aReviewRefusedBecauseTheCoachIsGoneTakesTheBookingAsItNowStands`: the booking is looked up, kept with its
  deleted coach and no `canReview`, and no "Reviewing booking" line is at error;
  `theMocksBookingsFollowTheBackendOnACancelAndOnACoachWhoIsGone`),
  `CoachGoneTests.aRequestRefusedBecauseTheOfferOrTheCoachIsGoneMarksTheCoachStale` (the change counter moves by
  one for `.offerNotFound` and for `.coachNotFound`), `BookingWriterTests.aReviewMarksTheBookingAndIsLogged` (one
  "Review posted for booking" line, no line mentioning "stars") and
  `BookingWriterTests.aRefusalAStaleScreenEarnedShowsTheFreshBooking` (one "Cancelling booking b1 failed" line at
  warning, none at error). The request's order of checks in the mock: `MockBookingRulesTests`
  (`aRequestIsRefusedForWhoOrWhatItNames`, `aStartThatCannotBeHadIsUnavailable`,
  `aRepeatAnswersTheStoredBookingAndAReuseIsRefused`, `theEleventhWaitingRequestIsRefusedAndARepeatIsNot`) and
  `MockRequestCapsTests`. `CoachesConfigTests.bookingRefusalsAreExpectedAndFaultsAreNot` names the four refusals
  that say the booking moved and five that do not; no test asks `saysTheBookingMoved` of `.coachNotFound`
  directly (the review test above exercises it), nor `isBookingRefusal` of `.rateLimited` other than through the
  warning line.
- The mock's name rule (2026-12-08, slice Y7), under the same command: `MockCoachNameTests` in
  `lilyTests/Coaches/CoachNameTests.swift`. `theMockRefusesACoachForAnAccountUnderTheDefaultName` builds the
  world over a `MockProfileRepository` (`.displayNameRequired` and no coach stored under the default name;
  after a rename the coach is saved and listed under the new name).
  `theMockCallerWhoIsACoachHasAName` (under `-mock-coach` the profile starts under the fixture coach's name
  and an edit saves without a popup), `theFlowNamesTheAccountAndListsTheCoachUnderIt` and
  `aNameTheBackendNoLongerHoldsIsAskedForAgain` run it through the composition root. The worlds of
  `MockCoachRepositoryTests`, `MockBookingRulesTests` and the other mock suites are built without profiles
  (`lilyTests/Support/MockCoachWorld.swift`), so their saves ask for no name
  (`MockCoachRepositoryTests.savingMakesTheCallerACoach`, `aSaveKeepsTheCountsAndPausingHidesTheCoach`). The
  code's mapping: `CoachesConfigTests.aSaveRefusedForWantOfANameHasItsOwnCodeAndCopy` (Laurel's `409` body,
  `ContractSamples.displayNameRequiredRefusal` in `lilyTests/Support/CoachNoticeSamples.swift`, read over the
  fallback `.coachUpdateFailed`) and `BackendErrorCodeTests` in `lilyTests/Errors/BackendErrorCodeTests.swift`;
  no test sends the refusal through `RemoteMyCoachRepository` over `FakeAPIClient`. No test saves twice around
  a rename to pin that the second save moves the stored name. As rendered, against the mock world
  (`./scripts/ci.sh ui`): `LilyCoachingTests.testBecomingACoachLandsOnCoaching` ends on Find listing the new
  coach under the name typed in the flow.
- The cache and the fetch-ahead (2026-12-10), under `./scripts/ci.sh unit`:
  `CoachCacheTests.theCacheKeepsTheNewestWithinItsLimitAndSweepsWithTheSession`
  (`lilyTests/Coaches/CoachCacheTests.swift`: the eviction with its one debug line, `remove`, the sweep with
  its line) and `CoachPreloaderTests` (`lilyTests/Coaches/CoachPreloaderTests.swift`, over
  `FakeCoachRepository.fetchedIDs`): `eachCoachTheCacheLacksIsFetchedOnce` (three bookings of two coaches, one
  cached, offered three times: one read and one "fetched ahead" line),
  `aCoachWhoCouldNotBeFetchedIsLoggedAndNotAskedForAgain` (a `.network` failure: one line at error and none
  at warning, no second read in the session, a second one after `sessionDidEnd()`),
  `aCoachWhoIsGoneIsLoggedAsARefusal` (`.coachNotFound`: one line at warning and none at error, no second
  read), `aCoachTheCacheLetGoIsFetchedAheadAgain` (removed from the cache, offered again: a second read),
  `aGuestAndADeletedCoachAskForNothing`, `oneListAsksForABoundedFew` (six of eight with the first call, the
  rest with a call made once those answered, none twice), `anAnswerThatAPageReadOvertookIsDropped`,
  `theSessionsEndDropsWhatIsOutAndTheNextCallerAsksAnew` and `anAnswerForAnotherCallerIsDropped`. What is
  out together, and the answer a change overtook, with every read parked on
  `FakeCoachRepository.coachHold` until the test lets it answer: `CoachPreloaderInFlightTests`
  (`lilyTests/Coaches/CoachPreloaderInFlightTests.swift`): `noMoreThanABoundedFewAreOutAtATime` (eight
  coaches offered twice while six reads are held: six reads; the other two after the release),
  `anAnswerAChangeToCoachesOvertookIsDroppedAndAskedForAgain` (a change recorded and the list offered again
  while the read is held: the first answer is not in the cache while the second read is held, one debug line
  mentioning `before a change` and `asked for again`, the second answer is the one stored, two reads in
  all), `aSecondChangeLeavesTheCoachToTheNextList` (a change during each read: two reads and no third, nothing
  stored, one line mentioning `left to the next list`, and the next call reads again) and
  `anAnswerDroppedForACallerWhoLeftIsNotAskedForAgain` (a change, then the caller a guest: one read; a change,
  then `sessionDidEnd()` with the read still held: no read after it and nothing stored). That the
  cache tells an observer of a store: `CoachCacheTests.aCoachStoredWhileThePageReadsShowsBeforeItsOwnAnswer`
  (through a page's `coach`, [`../ViewModels/EGM.md`](../ViewModels/EGM.md)). No test drives the page's
  "gone" and a late fetch-ahead together; the drop is pinned by the recorded change alone, and that the
  second read of a coach who is gone ends in the warning is not walked.
