The contract of `lily/Features/Coaches/Implementations` as it stood on 2026-12-26: an append-only history kept for its reasons and dates; superseded entries are NOT marked reliably.
The present contract is `docs/egm/lily/Features/Coaches/Implementations/EGM.md`.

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
(`lily/App/AppDependencies+Mock.swift:MockCoachOptions.callerName`,
`lily/App/AppDependencies+Repositories.swift`). No remote type changed: the backend's `DISPLAY_NAME_REQUIRED`
on `PUT /api/me/coach` arrives as `.displayNameRequired` through the shared mapping.

The first frame of a coach's page (2026-12-10) added two types and their no-op twins, as the tournaments'
detail has them ([Tournaments Implementations](../../Tournaments/Implementations/EGM.md)):
`InMemoryCoachCache`, the coaches the app read this session by id, and `CoachPreloader`, which fetches ahead
the coaches the cards of My sessions open (since 2026-12-11 a card opens the session's own page, and its coach's
page is one tap further, from that page's header). Both are built once by the composition root and told when the
session ends (`lily/App/AppDependencies+Coaches.swift:CoachDependencies.sessionObservers`). The cache is
`@Observable`, so a page that is already open draws a coach the moment one is stored; each no-op twin has its
own file, as `NoOpCoachFilterStore` has.

The ways into coaching (2026-12-11) added one type and no twin: `SnapshotCoachDoorHints`, the `CoachDoorHints`
that keeps whether a caller put Find's become-a-coach card away, with the session's snapshots
(`ListSnapshotStore`, [`../../../Core/Changes/EGM.md`](../../../Core/Changes/EGM.md)), where the app's other
per-caller device hints live. It holds nothing between calls, so the composition root makes one whenever a door
is made (`lily/App/AppDependencies+CoachDoors.swift:AppDependencies.coachDoorHints`, over
`AppDependencies.listSnapshots`), and a mock run, whose snapshot store keeps nothing, needs no no-op of its
own. The door that reads it is `CoachDoor` ([`../State/EGM.md`](../State/EGM.md)). No repository changed for
the session's own page: it reads the `booking(id:)` both repositories already answered.

The invitation and the meeting point (2026-12-11, Phase 2) added no type. An approval may carry the coach's
message: `RemoteBookingRepository.approve(id:message:)` sends it as the route's optional body, and
`BookingWriter.approve(_:message:)` runs it as it runs every answer, the message going out again with a lost
race's repeat. The caller's own coach has a route of its own for the text the coach usually sends with an
approval (`RemoteMyCoachRepository.saveInvitation(_:)`). The mock mirrors both by the backend's rules: it keeps
the message an approval landed with and answers it to the mock chat, a third question the world answers the
other mocks (`invitationMessage(for:)`, for the message that follows a confirmation in a mock conversation); it
keeps the usual text on the caller's coach and hands it to the owner alone; and a booking takes its coach's
meeting point at the request. The fixtures gained a meeting point for three coaches and for the caller's own,
a usual invitation for the caller's own coach, and the message Aylin approved the caller's session with.
`AppError.isBookingRefusal` gained `.contentRejected`, the word filter's refusal of a message.

A new time and the notes (2026-12-12, Phase 3) added four files, one class and two small values.
`BookingWriter+SessionChanges` holds the writer's six new writes (`propose`, `acceptProposal`, `declineProposal`,
`withdrawProposal`, `saveNotes`, `removeNotes`), each run through the gate and the read-back an answer and a
cancel go through, and each judged by the booking the backend answers, since an answer says how the booking
stands and not which write made it so. `CoachSideBookingWriter` is a `BookingWriting` over the writer that also
keeps what a write answered for the caller as the booking's coach, in a `CoachSideAnswers`
([`../Interfaces/EGM.md`](../Interfaces/EGM.md); the app's one is `CoachAnswerLedger`,
[`../State/EGM.md`](../State/EGM.md)); it is the writer the composition root hands every screen
(`lily/App/AppDependencies+Coaches.swift:CoachDependencies`). `RemoteBookingRepository` gained seven routes: the
proposal's four, the notes' two and the read of the starts a booking could move to. The mock mirrors them by
Laurel's rules and in its order in `MockCoachRepository+SessionChanges` (the six writes) and
`MockCoachRepository+MoveSlots` (the read), and remembers what the other mocks and a repeat are told by in two
values declared beside the writes, `EndedProposal` and `AcceptedProposal`. The world's calendar counts the half
hours a standing proposal holds, so everyone's slots and the coach's schedule read them as taken. The fixtures
gained three bookings and a name for a fourth: on the booker's side a confirmed session Marta proposed a new
time for and a finished one with her notes, on the coach's side a confirmed session Felix proposed a new time
for, and Piotr's lesson of two weeks ago, the finished session nothing is written about yet.
`AppError.saysTheBookingMoved` gained `.proposalExists`, `.proposalNotFound` and `.bookingNotEnded`.

Session packs (2026-12-12, Phase 4; the contract's 4.1 to 4.4 in `coaches-contact-plan.md`) added seven files:
a fourth boundary with its remote and mock sides, a second writer, the frame both writers now run a write in,
and a device ledger. `RemotePackRepository` (`PackRepository`, [`../Interfaces/EGM.md`](../Interfaces/EGM.md))
speaks the seven pack routes; its list reads a backend that does not serve `/api/me/packs` as "no packs", so an
app with packs stands against a Laurel without them as it stands for someone who holds none. `PackWriter`
(`PackWriting`) runs a pack's five writes as `BookingWriter` runs a booking's: the request through `CreateFlow`
under its `clientPackId`, the coach's answer, the withdrawal and the close through `AnsweredWrite`, the frame
lifted out of `BookingWriter.write` so that both writers share it. `SnapshotPackRequestLedger`
(`PackRequestKeeping`) keeps, per caller on the device, the id a pack request went out under until the request
is known to have landed, so the same ask made from a later sheet is a repeat the backend answers and not a
second request. `BookingWriter` takes the caller's packs (`PacksStore`, the app's one is `MyPacksStore`,
[`../State/EGM.md`](../State/EGM.md)): every booking a write answered moves the count of the pack it is a
session of, at once and without a read, and a request refused for its pack marks the lists stale.
(Superseded 2026-12-18, the fixes before the merge: only a booking the write itself is known to have made so moves the
count; any other leaves the pack to its next read. The paragraph of that date below.)
`MockCoachRepository` is now one world behind four boundaries: `+Packs` is its `PackRepository` in Laurel's
order of refusals, `+PackRules` what a row reads as (its count taken from the bookings on every read, the
finished pack closed by the read that meets it, the row that lapsed), the session a booking request takes from
a pack and what holds an offer. The fixtures (`MockCoachFixtures+Packs`) put packs on three offers and seed two
packs on the booker's side and two on the coach's, with four seeded bookings taken from them. The values and
their rules (`SessionPack`, `OfferPack`, `PackRequest`, `PackStatus`) are in [`../Models/EGM.md`](../Models/EGM.md).

Since 2026-12-13 (the corrections round; `docs/notes/coaches.md`, same date) no file was added here and four
changed. The mock world mirrors the backend's rule of a coach's place, decided with the owner ("Place should
be optional for coach": the area needed, the venue optional): one coach of the world, Jonas, has no venue and
a spot as coarse as the backend keeps one, the save takes a draft without a venue and stores its spot
rounded, and a meeting point is taken only together with a venue (`MockCoachFixtures`,
`MockCoachRepository+MyCoach`). The session's coach cache keeps, with a coach, what this device calls their
area (`InMemoryCoachCache`, `NoOpCoachCache`). The remote repositories did not change: a coach, a booking and
the save's body carry `locationName` or leave it out as the models read and write them
([`../Models/EGM.md`](../Models/EGM.md)). Two things the mock world was said not to mirror are now read off
it by the other mocks, on its own clock: the notices of a request that lapsed and of what the other person
took back (`MockCoachingNotices`, [`../../Inbox/Implementations/EGM.md`](../../Inbox/Implementations/EGM.md))
and the conversation's `expired` and `withdrawn` rows
([`../../Chat/Implementations/EGM.md`](../../Chat/Implementations/EGM.md)).

The fixes before the merge (2026-12-18, what the review of everything `main` lacked found; `docs/notes/coaches.md`,
same date) added one file, 29 in all, and changed three. `BookingWordGate` is the one `BookingWordGating`
([`../Interfaces/EGM.md`](../Interfaces/EGM.md)): over the app's stays it decides whether a screen's copy of a booking
is too old to write on, has it read first, answers how it stands for the caller's word, and says what a cancel's
question comes to once its booking moved. `AnsweredWrite` tells its `keep` whether what it keeps is the write's own
doing, and tells `lost` when a write ended with nothing to keep and nothing known of its outcome. `BookingWriter`
counts a pack's session only where its own write is known to have made the booking so: it notes the packs' list
answers as each write is sent (`sentMark(for:)`), remembers the bookings a write of its own may have changed with
nobody the wiser (`unsettled`), and leaves the pack to its next read wherever it cannot tell. A pack's count was one
off after a request answered again or a cancel answered as the other side had left it. `PackWriter` took the frame's
new `keep` and nothing else, and the mock world did not change.

Photos (2026-12-22; `docs/notes/photos.md`) added two files, 31 in all, and changed three. `RemoteMyCoachRepository`
has the four routes of the caller's coach's photos. The mock world keeps them by the backend's rules
(`MockCoachRepository+Photos.swift`), holds the mock world's one bucket (`photos`, a `MockPhotoStore` of
`lily/Core/Media/Implementations`), reads every coach's circle off it when it answers a coach, and answers the
moderation mock whether a coach holds a photo (`holdsPhoto(_:ofCoach:)`). The fixtures give two coaches in three
drawn photos (`MockCoachFixtures+Photos.swift`), so a page with a cover and a page without are both there.

## Interface

- `[lily/Features/Coaches/Implementations/RemoteCoachRepository.swift:RemoteCoachRepository]`,
  `[lily/Features/Coaches/Implementations/RemoteMyCoachRepository.swift:RemoteMyCoachRepository]`,
  `[lily/Features/Coaches/Implementations/RemoteBookingRepository.swift:RemoteBookingRepository]`: each
  `init(client: any APIClient)` and its protocol's members. Since 2026-12-11 (Phase 2) those include
  `RemoteBookingRepository.approve(id: String, message: String?) async throws -> Booking` (it was `approve(id:)`)
  and `RemoteMyCoachRepository.saveInvitation(_ text: String?) async throws`. Since 2026-12-12 (Phase 3)
  `RemoteBookingRepository` also has `propose(id: String, startsAt: Date)`, `acceptProposal(id: String,
  proposalID: String?)`, `declineProposal(id: String, proposalID: String?)`, `withdrawProposal(id: String)`,
  `saveNotes(id: String, _ draft: SessionNotesDraft)` and `removeNotes(id: String)`, each `async throws ->
  Booking`, and `moveSlots(bookingID: String, from day: CalendarDay, days: Int) async throws -> CoachSlots`.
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
  String) throws -> Bool`. Since 2026-12-11 (Phase 2): `sentInvitations: [String: String]` (what a coach wrote
  with an approval, by booking id; it starts as `MockCoachFixtures.seededInvitations`), a third synchronous read
  for the other mocks, `invitationMessage(for bookingID: String) -> String?`, and the two boundaries' members
  `approve(id: String, message: String?)` in `+Bookings` (it was `approve(id:)`) and `saveInvitation(_ text:
  String?)` in `+MyCoach`. Since 2026-12-12 (Phase 3): the bookings boundary's seven new members, six in
  `+SessionChanges` (`propose(id:startsAt:)`, `acceptProposal(id:proposalID:)`, `declineProposal(id:proposalID:)`,
  `withdrawProposal(id:)`, `saveNotes(id:_:)`, `removeNotes(id:)`) and `moveSlots(bookingID:from:days:)` in
  `+MoveSlots`; three more stored tables, internal like the others, `acceptedProposals: [String:
  AcceptedProposal]` (the last new time of a booking that was taken and the side that took it),
  `requestedStarts: [String: Date]` (the start a booking was first asked for, once its session moved) and
  `endedProposals: [String: [EndedProposal]]` (the new times of a booking that no longer wait, oldest first,
  which the mock chat reads: [`../../Chat/Implementations/EGM.md`](../../Chat/Implementations/EGM.md)); the
  calendar is `calendar(of coach: Coach, leavingOut bookingID: String? = nil) -> SlotCalendar` (it was
  `calendar(of:)`); and `party(to id: String) throws -> (Booking, BookingRole)` and `countSessions(of:_:)` in
  `+Bookings` went from private to internal for the new files.
- `[lily/Features/Coaches/Implementations/MockCoachRepository+SessionChanges.swift:EndedProposal]` and
  `[lily/Features/Coaches/Implementations/MockCoachRepository+SessionChanges.swift:AcceptedProposal]`
  (2026-12-12, Phase 3): two `nonisolated struct`s, `Hashable` and `Sendable`. `EndedProposal` is a proposed
  time that was answered or taken back, as the world remembers it for the conversation of the two: `proposal:
  BookingProposal`, `replacedStartsAt: Date`, `event: BookingEvent`, `by: BookingRole`, `at: Date`,
  `confirmedARequest: Bool`. `AcceptedProposal` is `id: String` and `by: BookingRole`, what a repeat of an
  accept is told by.
- `[lily/Features/Coaches/Implementations/MockCoachFixtures.swift:MockCoachFixtures]`: `nonisolated enum`.
  `callerMarker`, the six coach ids (`martaID`, `jonasID`, `aylinID`, `tomaszID`, `lenaID`, `danielID`), `coachIDs`,
  `timeZone`, `zone`, `currencyCode`, the offer ids a test or a screen names (`martaPrivateLessonID`,
  `martaExtendedSessionID`, `martaJuniorLessonID`, `aylinRunningFormID`, `callerLessonID`), `martaAbout`,
  `templates`, `callerTemplate`, `coaches(now:callerIsCoach:)`, `next(_:at:after:)`, `daysAgo(_:at:from:)`,
  `personID(_:)`, `displayName(ofUser:)`, `people`; in `+Bookings`: `callerPendingBookingID`,
  `callerUpcomingBookingID`, `callerFinishedBookingID`, `piotrRequestID`, `saraRequestID`, `miaSessionID`,
  `callerPendingNote`, `piotrRequestNote`, `bookings(coaches:now:callerIsCoach:)`; in `+Reviews`: `reviewers`,
  `reviews(now:)`. Since 2026-12-11 (Phase 2): `martaMeetingPoint`, `aylinMeetingPoint`, `tomaszMeetingPoint`,
  `callerMeetingPoint`, `callerInvitation`, `aylinInvitation`, two optional fields of the nested `Template`
  (`meetingPoint: String?`, `invitation: String?`), and in `+Bookings` `seededInvitations: [String: String]`.
  Since 2026-12-12 (Phase 3): in `+Bookings` the booking ids `callerNewTimeBookingID`, `callerNotedBookingID`,
  `felixSessionID` and `piotrFinishedSessionID` (a name for a booking the world already had), the proposal ids
  `martaProposalID` and `felixProposalID`, and the seeded notes' two texts, `notesSummary` and `notesHomework`;
  in the main file `next(_ weekday: Int, at hour: Int, after now: Date, weeksLater: Int = 0) -> Date` (it was
  `next(_:at:after:)`; `weeksLater` moves the date on by whole weeks) and `clockTime(_ hour: Int, daysAfter
  days: Int, _ moment: Date) -> Date` (`hour` on the coaches' clock, `days` days after the date `moment` falls
  on there).
- `[lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter]`: `final class BookingWriter:
  BookingWriting`. `init(repository:store:changes:identity:errorCenter:logger:tryAgainDelay:)`. Since 2026-12-11
  (Phase 2) the approval is `approve(_ booking: Booking, message: String?) async -> Booking?` (it was
  `approve(_:)`).
  `AppError.isBookingRefusal` and `AppError.saysTheBookingMoved` are declared beside it. Since 2026-12-12
  (Phase 3) the protocol's six new members are in the extension file
  `[lily/Features/Coaches/Implementations/BookingWriter+SessionChanges.swift:BookingWriter]`: `propose(_
  booking: Booking, startsAt: Date)`, `acceptProposal(_ booking: Booking)`, `declineProposal(_ booking:
  Booking)`, `withdrawProposal(_ booking: Booking)`, `saveNotes(_ booking: Booking, _ draft:
  SessionNotesDraft)` and `removeNotes(_ booking: Booking)`, each `async -> Booking?`: the booking as the
  write left it, `nil` when it did not land. For that file three stored properties (`repository`, `identity`,
  `logger`) and the gate's one frame went from private to internal: `write(_ verb: String, _ booking: Booking,
  landedWhen intent: (Booking) -> Bool, repeatedAs repeatRefusal: AppError? = nil, _ send: () async throws ->
  Booking) async -> Booking?` (`repeatedAs` is new). Since 2026-12-12 (Phase 4) the init is
  `init(repository:store:packs:changes:identity:errorCenter:logger:tryAgainDelay:)`: `packs: (any PacksStore)? =
  nil`, the caller's packs whose counts follow the sessions written here (a writer built without them moves
  none), and the private `keep` is `keep(_ booking: Booking, from started: Booking?, for userID: String)` (it
  was `keep(_:for:)`).
  (Superseded 2026-12-18, the fixes before the merge: `keep(_ booking: Booking, from started: Booking?, for userID:
  String, sentAfter answers: Int?)`; the item of that date at the end of this section.)
- `[lily/Features/Coaches/Implementations/CoachSideBookingWriter.swift:CoachSideBookingWriter]` (2026-12-12,
  Phase 3): `final class CoachSideBookingWriter: BookingWriting`. `init(writer: any BookingWriting, answers: any
  CoachSideAnswers, identity: any IdentityProvider, changes: ChangeTracker)` and the protocol's eleven
  members, each handed on to `writer`.
- `[lily/Features/Coaches/Implementations/UserDefaultsCoachFilterStore.swift:UserDefaultsCoachFilterStore]`
  (2026-12-06, slice Y2): `final class UserDefaultsCoachFilterStore: CoachFilterStore`. `init(defaults:
  UserDefaults = .standard, logger: any Logging)`; `load()`, `save(_:)`, `clear()`.
- `[lily/Features/Coaches/Implementations/NoOpCoachFilterStore.swift:NoOpCoachFilterStore]` (2026-12-06): `final
  class NoOpCoachFilterStore: CoachFilterStore` with no stored state; the default `filterStore` of
  `CoachListViewModel.init` and of `FilterStores` (`lily/App/AppDependencies+Events.swift`).
- `[lily/Features/Coaches/Implementations/InMemoryCoachCache.swift:InMemoryCoachCache]` (2026-12-10): `@Observable
  final class InMemoryCoachCache: CoachCache, SessionObserver`. `init(logger: any Logging, limit: Int =
  AppConfig.Coaches.pageCacheLimit)`; `coach(id:)`, `store(_:)`, `remove(id:)`, `sessionDidEnd()` and, since
  2026-12-13 (the corrections round), `areaName(of coach: Coach) -> String?` and `store(areaName name: String,
  of coach: Coach)`
  [`lily/Features/Coaches/Implementations/InMemoryCoachCache.swift:InMemoryCoachCache.areaName(of:)`,
  `lily/Features/Coaches/Implementations/InMemoryCoachCache.swift:InMemoryCoachCache.store(areaName:of:)`].
- `[lily/Features/Coaches/Implementations/NoOpCoachCache.swift:NoOpCoachCache]` (2026-12-10): `final class
  NoOpCoachCache: CoachCache` with no stored state, the default `cache` of `CoachPageViewModel.init` and
  `CoachListViewModel.init`; since 2026-12-13 (the corrections round) it meets the two area calls too,
  answering `nil` and keeping nothing.
- `[lily/Features/Coaches/Implementations/CoachPreloader.swift:CoachPreloader]` (2026-12-10): `final class
  CoachPreloader: CoachPreloading, SessionObserver`. `init(repository: any CoachRepository, cache: any CoachCache,
  identity: any IdentityProvider, changes: ChangeTracker, logger: any Logging)`; `preload(coachesOf:)`,
  `sessionDidEnd()`.
- `[lily/Features/Coaches/Implementations/NoOpCoachPreloader.swift:NoOpCoachPreloader]` (2026-12-10): `final class
  NoOpCoachPreloader: CoachPreloading`, the default `preloader` of `MySessionsViewModel.init`.
- `[lily/Features/Coaches/Implementations/SnapshotCoachDoorHints.swift:SnapshotCoachDoorHints]` (2026-12-11):
  `final class SnapshotCoachDoorHints: CoachDoorHints`. `init(snapshots: any ListSnapshotStore, logger: any
  Logging)`; `isCardPutAway(for userID: String?) -> Bool`, `putCardAway(for userID: String?)`. What it stores
  is a private `nonisolated struct Hint: Codable` with one field, `cardPutAway`.
- `[lily/Features/Coaches/Implementations/AnsweredWrite.swift:AnsweredWrite]` (2026-12-12, Phase 4): `struct
  AnsweredWrite<Item>` with five stored members, `gate: WriteGate`, `identity: any IdentityProvider`, `logger:
  any Logging`, `readBack: (@escaping (Item) -> Void) -> LostAnswer<Item>` (the read-back for the thing written
  to, handed where to put what it reads) and `keep: (Item, String) -> Void` (the thing as the backend now
  holds it, and the caller it is kept for).
  (Superseded 2026-12-18, the fixes before the merge: six stored members; `keep` is `(_ item: Item, _ isOwn: Bool, _
  userID: String) -> Void`, and `var lost: () -> Void = {}` is new; the item of that date at the end of this section.)
  One method: `run(_ what: String, landedWhen intent: (Item) -> Bool,
  _ send: () async throws -> Item) async -> Item?`. Used with `Booking` by `BookingWriter.write` and with
  `SessionPack` by `PackWriter.write`.
- `[lily/Features/Coaches/Implementations/RemotePackRepository.swift:RemotePackRepository]` (2026-12-12, Phase
  4): `final class RemotePackRepository: PackRepository`. `init(client: any APIClient, logger: any Logging)`;
  `request(_ request: PackRequest)`, `packs(as role: BookingRole) -> [SessionPack]`, `pack(coachID:id:)`,
  `approve(coachID:id:)`, `decline(coachID:id:)`, `cancel(coachID:id:)`, `close(coachID:id:)`, each `async
  throws` and, but for the list, answering a `SessionPack`. Beside it
  `[lily/Features/Coaches/Implementations/RemotePackRepository.swift:PacksResponse]`: `nonisolated struct
  PacksResponse: Decodable, Equatable, Sendable` with `packs: [SessionPack]`, the list's answer.
- `[lily/Features/Coaches/Implementations/PackWriter.swift:PackWriter]` (2026-12-12, Phase 4): `final class
  PackWriter: PackWriting`. `init(repository: any PackRepository, store: any PacksStore, changes: ChangeTracker,
  identity: any IdentityProvider, errorCenter: ErrorCenter, logger: any Logging, tryAgainDelay: Duration =
  AppConfig.API.tryAgainDelay)`; `request(_ request: PackRequest)`, `approve(_ pack: SessionPack)`,
  `decline(_:)`, `cancel(_:)`, `close(_:)`, each `async -> SessionPack?`: the pack as the write left it, `nil`
  when it did not land. Declared beside it, on `AppError`: `isPackRefusal` and `saysThePackMoved`.
- `[lily/Features/Coaches/Implementations/SnapshotPackRequestLedger.swift:SnapshotPackRequestLedger]`
  (2026-12-12, Phase 4): `final class SnapshotPackRequestLedger: PackRequestKeeping`. `init(snapshots: any
  ListSnapshotStore, identity: any IdentityProvider, packs: any PacksStore, logger: any Logging)`;
  `request(coachID: String, offer: CoachOffer, pack: OfferPack) -> PackRequest`, `keep(_ request: PackRequest)`,
  `settle(_ request: PackRequest)`. What it stores is a private `nonisolated struct Entry: Codable, Equatable`
  with two fields, `clientPackId` and `ask` (the coach, the offer and its length, the count, the amount and
  the currency joined by `|`).
- `[lily/Features/Coaches/Implementations/MockCoachRepository+Packs.swift:MockCoachRepository]` (2026-12-12,
  Phase 4): `extension MockCoachRepository: PackRepository`, the boundary's seven members, and one question of
  the other mocks, `packs(with userID: String) -> [SessionPack]` (every pack between the caller and one other
  person, on either side, oldest first, as the caller reads them: what the mock conversation of the two tells
  of, [`../../Chat/Implementations/EGM.md`](../../Chat/Implementations/EGM.md)). In
  `[lily/Features/Coaches/Implementations/MockCoachRepository+PackRules.swift:MockCoachRepository]`, internal
  for the sibling files: `read(_ pack: SessionPack) -> SessionPack`, `viewed(_:)`, `unlapsedPack(_ id: String)
  -> SessionPack?`, `isLapsed(_:at:)`, `keep(_ pack: SessionPack)`, `packVersionRead(for request:
  BookingRequest) async -> Int?`, `claimedPack(for request: BookingRequest, of coach: Coach, readAt version:
  Int?) throws -> SessionPack?`, `noteSessionTaken(from:)` and `requireHeldOffersStay(in offers: [CoachOffer])
  throws`. The class gained two stored properties, `storedPacks: [String: SessionPack]` (seeded in `init` from
  `MockCoachFixtures.packs(coaches:now:callerIsCoach:)`) and `packVersions: [String: Int]`, and `+Bookings`
  one static, `waitForADaysCap(of cap: Int, made: [Date], at moment: Date) -> TimeInterval?`, which the
  session's and the pack's caps of a day both count by.
- `[lily/Features/Coaches/Implementations/MockCoachFixtures+Packs.swift:MockCoachFixtures]` (2026-12-12, Phase
  4): the pack ids `callerActivePackID`, `callerPendingPackID`, `piotrPackRequestID` and `miaPackID` (lower-case
  UUIDs of the stem `9ac4e700-0000-4000-8000-`, numbered 1, 2, 21 and 22); the packs three offers list,
  `martaPrivateLessonPacks`, `aylinRunningFormPacks` and `callerLessonPacks`; `seededPackSizes` (the size of
  each pack a seeded booking was taken from, by pack id); and `packs(coaches: [String: Coach], now: Date,
  callerIsCoach: Bool) -> [String: SessionPack]`. In `MockCoachFixtures.swift` the private `offer` helper
  takes `packs: [OfferPack]? = nil`, and in `+Bookings` a private `Seed` has `packID: String?`.
- `[lily/Features/Coaches/Implementations/MockCoachFixtures.swift:MockCoachFixtures.Template]` (2026-12-13, the
  corrections round): a template states its place as `let venueName: String?` and `let coordinate:
  Coordinate` (`let place: EventLocation` until then), and the private helper that made a place is `spot(_
  latitude: Double, _ longitude: Double) -> Coordinate`. No signature of `MockCoachRepository` changed; its
  `storedBookings`, `storedPacks`, `endedProposals`, `withdrawnAt` and `now` are what the mock inbox reads
  the world by since this round (`lily/Features/Inbox/Implementations/MockInboxRepository.swift`).
- `[lily/Features/Coaches/Implementations/BookingWordGate.swift:BookingWordGate]` (2026-12-18, the fixes before the
  merge: a word is given only on what was asked): `struct BookingWordGate: BookingWordGating`, with the memberwise
  init over `let stays: AppStays`, `let errorCenter: ErrorCenter` and `let logger: any Logging`. `var stay: Int`;
  `func standing(of asked: Booking, about word: BookingWord, in holder: any BookingHolding) async -> BookingStanding`;
  `func asksAgain(toCancel fresh: Booking, after asked: Booking, at moment: Date) -> Bool`. Same file: `private enum
  MovedCancel: String` (`askedAgain`, `told`, `dropped`, whose raw values are the words of a log line) with `init(of
  asked: Booking, movedTo fresh: Booking, at moment: Date)`. `AppStays` is `lily/Core/Changes/AppStays.swift`
  ([`../../../Core/Changes/EGM.md`](../../../Core/Changes/EGM.md)). The composition root hands one out wherever it is
  asked (`lily/App/AppDependencies+Sessions.swift:AppDependencies.bookingWords`), over the app's one `AppStays`
  [`lily/Features/Coaches/Implementations/BookingWordGate.swift:BookingWordGate.standing(of:about:in:)`,
  `lily/Features/Coaches/Implementations/BookingWordGate.swift:BookingWordGate.asksAgain(toCancel:after:at:)`,
  `lily/Features/Coaches/Implementations/BookingWordGate.swift:MovedCancel`].
- `[lily/Features/Coaches/Implementations/AnsweredWrite.swift:AnsweredWrite]` (2026-12-18, the fixes before the merge:
  requests and packs): six stored members. `keep` is `let keep: (_ item: Item, _ isOwn: Bool, _ userID: String) ->
  Void` (it took the item and the caller), and `var lost: () -> Void = {}` is new. `run(_:landedWhen:_:)` keeps its
  signature [`lily/Features/Coaches/Implementations/AnsweredWrite.swift:AnsweredWrite.keep`,
  `lily/Features/Coaches/Implementations/AnsweredWrite.swift:AnsweredWrite.lost`].
- `[lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter]` (2026-12-18, the fixes before the merge:
  requests and packs): no signature a caller sees changed. One private stored property more, `private var unsettled:
  Set<String>`; a private helper, `sentMark(for booking: Booking) -> Int?`; and the private `keep` is `keep(_ booking:
  Booking, from started: Booking?, for userID: String, sentAfter answers: Int?)`.
  `write(_:_:landedWhen:repeatedAs:_:)` is as it was, internal for `BookingWriter+SessionChanges.swift`
  [`lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.keep`,
  `lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.sentMark(for:)`].
- `[lily/Features/Coaches/Implementations/PackWriter.swift:PackWriter]` (2026-12-18, the fixes before the merge): no
  signature changed; the frame its writes run in is built with the three-argument `keep`, of which it uses the pack
  alone.
- `[lily/Features/Coaches/Implementations/RemoteMyCoachRepository.swift:RemoteMyCoachRepository.requestPhotoUpload(_:)]`
  (2026-12-22, photos): `requestPhotoUpload(_:)`, `addPhoto(_:)`, `orderPhotos(_:)`, `removePhoto(id:)`, the four
  photo requirements of `MyCoachRepository` ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)).
- `[lily/Features/Coaches/Implementations/MockCoachRepository+Photos.swift:MockCoachRepository.addPhoto(_:)]` (2026-12-22,
  photos): the same four on the mock world, in an extension file. In the main file: `var photos = MockPhotoStore()`
  (the composition root replaces it with the bucket every mock shares) and
  `func holdsPhoto(_ photoID: String, ofCoach coachID: String) throws -> Bool`
  [`lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.photos`,
  `lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.holdsPhoto(_:ofCoach:)`].
- `[lily/Features/Coaches/Implementations/MockCoachFixtures+Photos.swift:MockCoachFixtures.drawnPhotos(of:place:)]`
  (2026-12-22, photos): `static func drawnPhotos(of coachID: String, place: Int) -> [CoachPhoto]`, the photos a
  coach of the mock world holds, by the coach's place among the fixtures.

## Invariants

- `[lily/Features/Coaches/Implementations/RemoteMyCoachRepository.swift:RemoteMyCoachRepository.coach]`: `404
  COACH_NOT_FOUND` answers `nil`; every other failure throws. `save` refuses a draft without a spot on the map with
  `.coachUpdateFailed` before any request. Since 2026-12-08 (slice Y7) the backend answers the save of an
  account still under its default display name `409 DISPLAY_NAME_REQUIRED`, which the shared mapping reads as
  `.displayNameRequired` over the route's fallback
  (`lily/Core/Networking/APIFailureMapping.swift:BackendErrorCode.displayNameRequired`); the repository does not
  judge the name itself and sends none (`SaveCoachPayload` has no key for it).
- `[lily/Features/Coaches/Implementations/RemoteMyCoachRepository.swift:RemoteMyCoachRepository.saveInvitation]`
  (2026-12-11, Phase 2): one `PUT` of `AppConfig.API.Paths.myCoachInvitation` (`/api/me/coach/invitation`,
  `lily/Config/AppConfig+CoachInvitation.swift`) with a `CoachInvitationPayload`
  (`lily/Features/Coaches/Models/CoachInvitationPayloads.swift`, [`../Models/EGM.md`](../Models/EGM.md)): the
  text trimmed under the key `text`, and for a blank text or none an empty object, never `null`, which clears
  what is stored. The answer carries nothing (`NoContent`); the repository judges no length
  (`AppConfig.Coaches.invitationLimit` is the backend's and the screens' to hold). Unlike `coach()`, a `404
  COACH_NOT_FOUND` here is thrown as `.coachNotFound`: someone who is no coach has no usual text. The word
  filter's `CONTENT_REJECTED` arrives as `.contentRejected`; a refusal the app has no case for (a `400
  VALIDATION_FAILED` for a text over the backend's length, a `404` without a body) is the fallback
  `.coachUpdateFailed`.
- `[lily/Features/Coaches/Implementations/RemoteBookingRepository.swift:RemoteBookingRepository]`: `FORBIDDEN`,
  which the shared mapping reads as `.insufficientRole`, is rethrown as `.notYourBooking` on every booking route.
  `BOOKING_ID_REUSED` arrives as `.bookingAlreadyRequested` and `BOOKING_ID_TAKEN` as the request's fallback
  (`lily/Core/Networking/APIFailureMapping.swift`), never as `.createIdReused`: a booking has no update route.
- `[lily/Features/Coaches/Implementations/RemoteBookingRepository.swift:RemoteBookingRepository.approve]`
  (2026-12-11, Phase 2): the approval's body is optional. With a message it is an `ApproveBookingPayload`
  (`lily/Features/Coaches/Models/CoachInvitationPayloads.swift`), the message trimmed under the key `message`;
  with none, or a blank one, the request has no body at all, exactly the request it was before there were
  messages. The repository judges no length. `CONTENT_REJECTED` arrives as `.contentRejected` (nothing was
  approved), a `400` under a code the app has no case for (`VALIDATION_FAILED`: a message over the backend's
  length) as the fallback `.bookingActionFailed`, and the route's other refusals as before
  (`BOOKING_NOT_PENDING`, `FORBIDDEN` as `.notYourBooking`).
- `[lily/Features/Coaches/Implementations/RemoteBookingRepository.swift:RemoteBookingRepository.propose]`
  (2026-12-12, Phase 3), a new time's four routes (`AppConfig.API.Paths.bookingProposal`,
  `bookingProposalAccept`, `bookingProposalDecline`, `lily/Config/AppConfig+SessionChanges.swift`), each sent
  once and each answering the booking. `propose` posts a `ProposeTimePayload`, the start under `startsAt`
  (`lily/Features/Coaches/Models/CoachPayloads.swift`, [`../Models/EGM.md`](../Models/EGM.md)); the repository
  judges no start. `acceptProposal` and `declineProposal` post a `ProposalAnswerPayload`, the proposal's id
  under `proposalId`, when the call names one, and no body at all when it names none, exactly the request it
  was before an answer could name a proposal (the payload's initializer is failable and answers `nil` without
  an id). `withdrawProposal` is a `DELETE` of the proposal's route with no body: the proposer's own, it names
  nothing. All four fall back to `.bookingActionFailed`, which the writer reads back like any lost answer.
  The codes arrive through the shared mapping whatever status carries them: `PROPOSAL_EXISTS` as
  `.proposalExists`, `PROPOSAL_NOT_FOUND` as `.proposalNotFound` (nothing to answer, or another proposal
  stands in place of the one the answer names), `SLOT_UNAVAILABLE`, `BOOKING_STARTED`, `BOOKING_NOT_ACTIVE`,
  `BOOKING_NOT_FOUND`, `TRY_AGAIN`, `ACCOUNT_SUSPENDED`; `FORBIDDEN` is `.notYourBooking` (the booker of a
  request proposes nothing, nobody answers their own proposal or takes back the other side's); a `400
  VALIDATION_FAILED` (a start off the grid, not ahead, beyond the horizon or the one the session has) is the
  fallback
  [`lily/Features/Coaches/Implementations/RemoteBookingRepository.swift:RemoteBookingRepository.acceptProposal`,
  `lily/Features/Coaches/Implementations/RemoteBookingRepository.swift:RemoteBookingRepository.declineProposal`,
  `lily/Features/Coaches/Implementations/RemoteBookingRepository.swift:RemoteBookingRepository.withdrawProposal`].
- `[lily/Features/Coaches/Implementations/RemoteBookingRepository.swift:RemoteBookingRepository.saveNotes]`
  (2026-12-12, Phase 3), the notes' two routes (`AppConfig.API.Paths.bookingNotes`). `saveNotes` is a `PUT`
  of a `SessionNotesPayload`: `summary` trimmed, `homework` trimmed and left out, never `null`, when it is
  blank. `removeNotes` is a `DELETE` of the same route with no body and no query. Both answer the booking,
  with its notes or without, and both fall back to `.bookingActionFailed`. The repository judges no length and
  no emptiness (`AppConfig.Coaches.notesSummaryLimit`, 1000, and `notesHomeworkLimit`, 600, are the backend's
  and the sheet's to hold). `BOOKING_NOT_ENDED` arrives as `.bookingNotEnded`, `BOOKING_NOT_ACTIVE` as
  `.bookingNotActive`, `CONTENT_REJECTED` as `.contentRejected`, `FORBIDDEN` as `.notYourBooking` (the notes
  are the coach's), `BOOKING_NOT_FOUND` as `.bookingNotFound`, and a `400 VALIDATION_FAILED` as the fallback
  [`lily/Features/Coaches/Implementations/RemoteBookingRepository.swift:RemoteBookingRepository.removeNotes`].
- `[lily/Features/Coaches/Implementations/RemoteBookingRepository.swift:RemoteBookingRepository.moveSlots]`
  (2026-12-12, Phase 3): one `GET` of `AppConfig.API.Paths.bookingSlots` (`/api/bookings/{id}/slots`) with the
  range a coach's slots take, `from` and `days` (`CalendarDay.rangeItems(days:)`,
  `lily/Features/Coaches/Models/CalendarDay+QueryItems.swift`), and no offer: the starts are for the booking's
  own length. The answer has the shape of a coach's slots (`CoachSlots`). A failure reads as the bookings'
  own, `.bookingsUnavailable`, since the route is a booking's and not a coach's: a `400` for days outside the
  range and a `5xx` are that fallback, `FORBIDDEN` is `.notYourBooking`, `BOOKING_NOT_FOUND`
  `.bookingNotFound`.
- `[lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository]`: one instance serves the
  three boundaries (four since 2026-12-12, Phase 4, with `PackRepository`: a session booked from a pack is one
  fewer left in it), so a request holds its half hours on the coach's slots, an approval moves `sessionCount` and a
  review moves the rating. The caller is `MockCoachFixtures.callerMarker` in every stored row and whoever
  `identity` names on the way out; a coach id equal to the signed-in user's resolves to the marker (`key(for:)`).
  The four `CoachRepository` reads are anonymous; everything else throws `.sessionExpired` for a guest first. The
  word filter and blocks are not mirrored.
- `[lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.coaches(near:type:)]`: the
  listed coaches only, nearest first around a position and newest coach first without one, at most
  `AppConfig.Coaches.listLimit`, narrowed by sport. Each is read with `nextFreeAt` for its shortest offer and
  without `weeklyHours`; the owner's read (`MyCoachRepository.coach`, `save`) carries the hours.
- `[lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.read(_:asOwner:)]`
  (2026-12-11, Phase 2): the usual invitation is the owner's alone, as the general hours are. The coach is
  stored with its `invitationText`; a read that is not the owner's (`coaches(near:type:)`, `coach(id:)`, the
  caller's own coach read by its id included) answers the coach without it, and only `MyCoachRepository.coach()`
  and `save(_:)` answer it. The meeting point is public: every read of a coach carries it.
- `[lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.slots]`: days outside
  `1...14` throw the route's fallback; an unknown coach `.coachNotFound`, an unknown offer `.offerNotFound`; a
  paused coach's starts are all taken. Starts and their freedom come from `SlotCalendar` over the coach's weekly
  hours, overrides and the half hours its bookings hold at that moment.
- `[lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.calendar(of:leavingOut:)]`
  (2026-12-12, Phase 3; `calendar(of:)` until then): the half hours a coach's bookings hold are each booking's
  own while it holds its time and, beside them, the ones proposed for it while that proposal stands
  (`Booking.heldHalfHours(now:)`, `lily/Features/Coaches/Models/BookingProposal.swift`,
  [`../Models/EGM.md`](../Models/EGM.md)), as Laurel holds the proposed half hours for the booking while the
  answer is awaited. So `slots`, `nextFreeAt` and a fresh `request` read a proposed time as taken until it is
  accepted, declined, withdrawn, or its start or the booking's own passes (the coach's `schedule` lists the
  booking with its proposal by a rule of its own, below);
  a request left unanswered past its start holds neither its own half hours nor the proposed ones. With
  `leavingOut:` one booking's half hours, its own and its proposal's, are left out, so a new time for that
  booking is judged as if it held nothing: `propose` asks for the calendar that way, and `moveSlots` adds the
  booking's standing proposal back.
- `[lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.reviews]`: newest first,
  `AppConfig.Coaches.reviewsPageSize` a page; the cursor is the id of the last review of the page before.
- `[lily/Features/Coaches/Implementations/MockCoachRepository+MyCoach.swift:MockCoachRepository.save]`: a draft with
  issues throws `.coachUpdateFailed` (the route's own, `CoachDraft.issues`; the draft's `nameIssues` are not
  asked); a first save creates the coach under the caller; a later one replaces what a
  coach may set and keeps the rating, count and creation. Since 2026-12-11 (Phase 2) the meeting point is among
  what a save sets, the draft's trimmed and a blank one read as none, so a save without one removes the stored
  one; and the usual invitation is among what a save keeps, since it has a route of its own: a save never
  erases or changes `invitationText` (`Coach.saving(_:at:named:)`, [`../Models/EGM.md`](../Models/EGM.md)). A
  booking made before the save keeps the meeting point it took at its request. A meeting point over
  `AppConfig.Coaches.meetingPointLimit` (120, in code points) is one of the draft's issues since then
  (`CoachDraft.issues`), so the mock refuses such a draft as `.coachUpdateFailed` like any other.
  Since 2026-12-13 (the corrections round) the area is required and the venue is not: a draft without a spot,
  with one that was only proposed, or with a venue named over a spot that is an area's alone is refused by
  its issues, and a draft with a chosen spot and no venue is stored without one. What is stored is
  `Coach.saving(_:at:named:)`'s: the venue's name or none, the meeting point only with a venue, and the spot
  as a save keeps it (`CoachDraft.storedSpot`: a venue's as it came, an area's rounded to two decimals of a
  degree), which is the backend's rule (the item of 2026-12-13 at the end of this section).
  Since 2026-12-08 (slice Y7) the name is judged next,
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
  the bookings that hold time and start in the range, as the coach reads them. Since 2026-12-12 (Phase 3) a
  booking that holds time is also listed when its standing proposal starts in the range, though its own start
  lies outside it (`Booking.holdsTime(in:now:)`, `lily/Features/Coaches/Models/BookingProposal.swift`); the
  booking read carries the proposal, so the coach's grid can draw the proposed time. Until then only a start
  in the range listed a booking.
- `[lily/Features/Coaches/Implementations/MockCoachRepository+MyCoach.swift:MockCoachRepository.saveInvitation]`
  (2026-12-11, Phase 2): judged in the backend's order. A guest is refused first (`.sessionExpired`). The text is
  trimmed, a blank one or none reading as none; one over `AppConfig.Coaches.invitationLimit` (600, counted in
  code points after the trim) is the route's fallback `.coachUpdateFailed`, whoever sends it, coach or not, and
  leaves the stored text as it was. Only then someone who is no coach is `.coachNotFound`. Otherwise the
  caller's stored coach gets the text, or none, which clears it; nothing else of the coach changes, and the
  text is read back by the owner's reads alone (`read(_:asOwner:)`).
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
- `[lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.request]`
  (2026-12-11, Phase 2): a booking takes its coach's meeting point at the request, with the rest of the coach's
  snapshot (the initializer that makes a pending request from a coach copies it:
  `lily/Features/Coaches/Models/Booking.swift:Booking.meetingPoint`, [`../Models/EGM.md`](../Models/EGM.md)):
  `nil` for a coach who names none. The stored booking keeps it whatever the coach sets afterwards: a save of
  the coach touches no booking.
- `[lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.replay]`
  (2026-12-12, Phase 3): a request replayed after its session moved to a proposed time is still that request,
  as Laurel answers the booking for a request replayed after an accepted move. The start a replay is held
  against is the one the booking was first asked for: an accept that moves a booking notes it once in
  `requestedStarts`, and "the same details" are `BookingRequest.describes(_:askedFor:)` with that start
  (`lily/Features/Coaches/Models/BookingRequest.swift`), the booking's own start for one that never moved.
  The replay answers the booking where it stands now; the same id asked for at the new start, which was never
  asked for, is `.bookingAlreadyRequested`.
- `[lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.waitForTheDaysCap]`
  (2026-12-07, slice Y5): the day's cap counts every booking the caller made in the last 24 hours by `createdAt`,
  whatever became of it (a cancelled or declined one counts). At `AppConfig.Coaches.maxRequestsPerDay` (20) the
  request throws `.rateLimited(retryAfter:)`, the error the backend's `429` with its `Retry-After` arrives as,
  with the seconds until the oldest of those twenty is a day old; the
  popup reads such a wait as "later" (`AppConfig.API.longRetryAfter`). The fixtures start the day with one made:
  the caller's request with Marta. Since 2026-12-12 (Phase 4) the counting itself is the static
  `[lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.waitForADaysCap]`
  (`waitForADaysCap(of:made:at:)`: `nil` under the cap, else the seconds until the oldest of the cap's worth of
  requests made within a day is a day old), which `waitForTheDaysCap` hands the caller's bookings and the pack
  request hands the caller's packs with its own cap: a session's day and a pack's day are counted apart.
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
- `[lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.approve]`
  (2026-12-11, Phase 2), the message an approval carries (`approve(id:message:)`), judged in the backend's
  order, ahead of the rules above. A guest is refused first (`.sessionExpired`), before the message is read.
  The message is trimmed, a blank one counting as none; one over `AppConfig.Coaches.invitationLimit` (600,
  counted in code points) is the route's fallback `.bookingActionFailed`, thrown before the booking is looked
  at, so for a booking that is not there too, and nothing is approved. Then the booking's rules apply as above.
  The approval that lands keeps its message by the booking's id (`sentInvitations`; none for an approval
  without one). A repeat of an approval that landed answers the stored booking and keeps nothing more: the
  first message stands, whatever the repeat carried, and the count and the log line are not repeated either. A
  refused approval keeps no message.
- `[lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.answered]`
  (2026-12-12, Phase 3), the booking's older writes with a proposal standing, as the contract's 3.1 has them.
  An approval settles the request at the time that was asked for and drops the proposal; a decline and a
  cancel end the booking and drop it too (`Booking.approving(at:)`, `declining(at:)`, `cancelling(by:)`,
  [`../Models/EGM.md`](../Models/EGM.md)); each frees the proposed half hours, since a proposal that is gone
  holds nothing. None of the three notes an `EndedProposal`: only an accept, a decline of the proposal and a
  withdrawal do, so the world tells the other mocks nothing of a proposal that went with its booking. An
  approval of a request the person who booked already confirmed, by taking the time its coach proposed, is a
  repeat: the stored booking is answered where it moved, nothing is counted again, no message is kept and no
  line is logged
  [`lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.approve`,
  `lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.cancel`].
- `[lily/Features/Coaches/Implementations/MockCoachRepository+SessionChanges.swift:MockCoachRepository.propose]`
  (2026-12-12, Phase 3), judged in Laurel's order (the contract's 3.1; `BookingProposals.propose` there): a
  guest (`.sessionExpired`); a stranger to the booking, or a request that left the lists
  (`.bookingNotFound`, `party(to:)`); the booker of a request, which is its coach's alone to move
  (`.notYourBooking`); a booking that was declined, cancelled or left unanswered past its start
  (`.bookingNotActive`); a confirmed session that started, under way or long over (`.bookingStarted`); a
  proposal that stands already, whoever made it (`.proposalExists`); a start that is no new time at all, the
  one the session has, one that is not ahead or one beyond `AppConfig.Coaches.bookingHorizon` (the route's
  fallback `.bookingActionFailed`, Laurel's bare `400`); and the calendar last (`requireOpen`): a coach who is
  no longer stored has no free start (`.slotUnavailable`), a start off the half-hour grid of the coach's clock
  is the fallback again, and a start that is not one of the coach's for the booking's own length, or that
  another booking or another proposal holds, is `.slotUnavailable`. So how the booking stands is said before
  the start is judged, and off the grid before a hold on it. The calendar is the coach's with this booking
  left out (`calendar(of:leavingOut:)`), so the booking's own half hours do not stand in its way (a move by
  half an hour lands); it asks no lead (`SlotCalendar.isUnheld`, not `isFree`), and it does not ask whether
  the coach is listed, so a coach who paused still moves the sessions they have. The proposal that lands has
  a new lower-case UUID, the booking's own length, the caller's side as `by` and the mock's `now` as
  `createdAt`; the booking keeps its time and status; `acceptedProposals` forgets the booking. A refusal
  leaves no proposal and holds nothing. A proposal whose start passed no longer stands, though the stored
  booking still carries it, and leaves room for another
  [`lily/Features/Coaches/Implementations/MockCoachRepository+SessionChanges.swift:MockCoachRepository.requireAhead`,
  `lily/Features/Coaches/Implementations/MockCoachRepository+SessionChanges.swift:MockCoachRepository.requireOpen`,
  `lily/Features/Coaches/Implementations/MockCoachRepository+SessionChanges.swift:MockCoachRepository.isOnGrid`].
- `[lily/Features/Coaches/Implementations/MockCoachRepository+SessionChanges.swift:MockCoachRepository.acceptProposal]`
  (2026-12-12, Phase 3), judged as Laurel's `BookingProposals` judges an accept (the contract's 3.1 and 3.4):
  a guest and a stranger first, as for every booking write. With a proposal on the booking: the side that
  proposed is refused (`.notYourBooking`) before the id is looked at, so the proposer learns nothing from a
  wrong id; an answer that names a proposal other than the one on the booking is `.proposalNotFound` and
  nothing moves, and one that names none answers whichever waits; a request left unanswered past its start
  is `.bookingNotActive`; a session whose own start, or whose proposed start, has passed is `.bookingStarted`. The
  accept that lands moves the session to the proposed start and end and drops the proposal; a request is
  approved by it (`answeredAt` the mock's `now`) and counts as a session of the coach's from then on, while a
  confirmed session keeps its approval's `answeredAt` and is not counted again
  (`Booking.acceptingProposal(at:)`). The old half hours are free and the proposed ones are the session's
  own. The world notes three things: the proposal's id and the side that took it (`acceptedProposals`), the
  start the booking was first asked for, once (`requestedStarts`), and an `EndedProposal` with the event
  `.timeAccepted` and whether it confirmed a request. An accept that approves a request keeps no invitation
  message. With no proposal on the booking (`acceptedBefore`): a confirmed session whose last new time this
  same side took, the one the call names when it names one, is a repeat and is answered again, moved and
  logged once; otherwise a booking that is over is `.bookingNotActive`, and anything else, an accept nobody
  made or one that names another proposal, is `.proposalNotFound`
  [`lily/Features/Coaches/Implementations/MockCoachRepository+SessionChanges.swift:MockCoachRepository.acceptedBefore`].
- `[lily/Features/Coaches/Implementations/MockCoachRepository+SessionChanges.swift:MockCoachRepository.endProposal]`
  (2026-12-12, Phase 3), a decline and a withdrawal (`declineProposal(id:proposalID:)`,
  `withdrawProposal(id:)`): a guest and a stranger first. With no proposal standing, one that was answered,
  taken back or whose start passed, the booking is answered again as it reads now, whoever asks and whichever
  proposal a decline names; nothing is noted and nothing is logged, so a proposal that lapsed is told to
  nobody (an accept of one is `.bookingStarted`, above). With one standing, a decline is the other side's and
  a withdrawal the proposer's own, either refused to the wrong side as `.notYourBooking`, again before the id
  is looked at; a decline that names another proposal than the one standing is `.proposalNotFound` and turns
  nothing down; a withdrawal names none. Either leaves the booking at its time and status, frees the proposed
  half hours and notes an `EndedProposal` (`.timeDeclined` or `.timeWithdrawn`, never one that confirmed a
  request). After it another time may be proposed, by either side that may
  [`lily/Features/Coaches/Implementations/MockCoachRepository+SessionChanges.swift:MockCoachRepository.declineProposal`,
  `lily/Features/Coaches/Implementations/MockCoachRepository+SessionChanges.swift:MockCoachRepository.withdrawProposal`].
- `[lily/Features/Coaches/Implementations/MockCoachRepository+SessionChanges.swift:MockCoachRepository.saveNotes]`
  (2026-12-12, Phase 3), judged in Laurel's order (the contract's 3.2 and 3.4; the body is validated on the
  controller before the handler runs): a guest (`.sessionExpired`); a draft the validation refuses, a summary
  with nothing in it or a part over its length in code points (`SessionNotesDraft.isValid`,
  `AppConfig.Coaches.notesSummaryLimit` and `notesHomeworkLimit`), which is the route's fallback
  `.bookingActionFailed` whoever sends it, a stranger and the person who booked included; then who the caller
  is to the booking, `.bookingNotFound` for a stranger and `.notYourBooking` for the person who booked (the
  private `coached(_:)`); then how the booking stands: anything but a confirmed session, and a session with
  someone whose account is gone, is `.bookingNotActive`, and only then a session that has not ended is
  `.bookingNotEnded`. A session is over at its end, to the second. A save of the two texts the booking
  carries already (`SessionNotesDraft.describes(_:)`) answers the booking as it is: no edit is stamped and
  none is logged, as the backend answers a repeat. Otherwise the first save stamps `writtenAt` with the mock's
  `now` and no `updatedAt`; a later one replaces both parts, a blank homework reading as none, keeps
  `writtenAt` and stamps `updatedAt` (`Booking.writingNotes(_:at:)`). Both sides read the notes on every read
  of the booking, the lists included. The word filter is not mirrored, so the mock never answers
  `.contentRejected`, and nothing is hidden from a booker who blocks the coach.
- `[lily/Features/Coaches/Implementations/MockCoachRepository+SessionChanges.swift:MockCoachRepository.removeNotes]`
  (2026-12-12, Phase 3), like Laurel's removal: the coach alone (a guest `.sessionExpired`, a stranger
  `.bookingNotFound`, the person who booked `.notYourBooking`), and nothing is asked of how the booking
  stands, so a session that carries no notes, one still ahead included, is answered as it is. Notes that are
  there go whole, both parts and both times (`Booking.removingNotes()`); a repeat answers the bare booking
  again; notes written afterwards are first notes once more, with a new `writtenAt` and no `updatedAt`.
- `[lily/Features/Coaches/Implementations/MockCoachRepository+MoveSlots.swift:MockCoachRepository.moveSlots]`
  (2026-12-12, Phase 3), the starts a booking could move to, by the rules `propose` judges a new time by, so
  the grid a person picks from offers what a proposal would take (the contract's 3.4, `GET
  /api/bookings/{id}/slots`). A guest is refused first; days outside `AppConfig.Coaches.daysPerRequestRange`
  (1 to 14) are the route's fallback `.bookingsUnavailable`; then the read is the booking's two parties'
  alone, the person who booked as much as the coach (`.bookingNotFound` for anyone else); a coach who is no
  longer stored is `.coachNotFound`. The starts are the coach's for the booking's own length, whatever the
  coach made of the offer since, and whether or not the coach is listed: a coach who paused keeps the
  sessions they have, where `slots` reads every start of theirs taken. A start is free when the booking can
  still move (`Booking.canCancel(now:)`: a request or a confirmed session before its start), the start is not
  the one the session has, it lies ahead and inside the horizon, and nobody holds it
  (`SlotCalendar.isOpen`): the half hours of the booking itself do not count, those of every other booking
  and of every standing proposal do, this booking's own standing proposal included (the private
  `calendar(of:around:at:)`). No lead is owed, so a start half an hour ahead is free where a fresh request
  could not have it. A booking that was called off or has started gets its coach's starts back with none
  free. The answer carries the coach's time zone, the calendar's step, and `from` and `days` as asked.
  Blocks and a suspended coach, for whom Laurel shows none free, are not mirrored.
- `[lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.invitationMessage(for:)]`
  (2026-12-11, Phase 2): what the coach sent with the approval of a booking, by the booking's id; `nil` for an
  approval without a message, for a booking nobody approved and for an id that is not there. It starts from
  `MockCoachFixtures.seededInvitations`. A plain read of what `approve` kept: no caller is asked for and
  nothing is judged. `MockChatRepository.addBookingRows(to:)` asks it for the ordinary message that follows a
  confirmation in the conversation of the two
  ([`../../Chat/Implementations/EGM.md`](../../Chat/Implementations/EGM.md)).
- `[lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.requests(with:)]`
  (2026-12-07, slice Y5): every stored booking between the caller and one other person, on either side (the
  caller booked that coach, or that person booked the caller's coach), oldest first by `createdAt`, the id
  settling a tie; rows as stored (the marker, not the signed-in id; no expiry judged). It is what
  `MockChatRepository.addBookingRows(to:)` (since 2026-12-11, Phase 2; `addRequestRows(to:)` until then) builds
  a conversation's session rows from: the request cards and, since Phase 2, the rows of what became of each
  request ([`../../Chat/Implementations/EGM.md`](../../Chat/Implementations/EGM.md)).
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
  (`mock-coach-marta`, `-jonas`, `-aylin`, `-tomasz`, `-lena`, `-daniel`; since 2026-12-13, the corrections
  round, five of them at a venue and Jonas at none, see the item of that date at the end of this section)
  whose ratings are their star counts and
  whose review lists have exactly that many reviews; the caller's three bookings (a request with Marta next Tuesday
  18:00, a confirmed session with Aylin next Saturday 09:00, a session with Marta yesterday 18:00 that can be
  reviewed; five since 2026-12-12, Phase 3, with the two below); three other people's bookings in Marta's
  coming week; and, with `callerIsCoach`, the caller's own
  coach with two requests waiting (Piotr, with two earlier sessions; Sara, new) and a confirmed session (Mia;
  since 2026-12-12 a second one, Felix's, below, so six bookings on the coach's side where there were five).
  Offer and booking ids are lower-case UUIDs. `next(_:at:after:)` is a date after today's, so every coming fixture
  start is further ahead than the lead time whenever the run begins.
- `[lily/Features/Coaches/Implementations/MockCoachFixtures.swift:MockCoachFixtures.coaches]`
  (2026-12-11, Phase 2): three of the six coaches name a meeting point (Marta `martaMeetingPoint`, Aylin
  `aylinMeetingPoint`, Tomasz `tomaszMeetingPoint`); Jonas, Lena and Daniel name none. The caller's own coach
  (`callerTemplate`, with `callerIsCoach`) has a meeting point (`callerMeetingPoint`) and a usual invitation
  (`callerInvitation`), and is the only coach stored with an `invitationText`. The coaches are stored with it
  and with their general hours; the repository's read hands both to the owner alone.
- `[lily/Features/Coaches/Implementations/MockCoachFixtures+Bookings.swift:MockCoachFixtures.bookings]`
  (2026-12-11, Phase 2): every seeded booking is made from its stored coach as a request is, so it carries that
  coach's meeting point (the caller's request and finished session Marta's, the confirmed session Aylin's, the
  caller's own coach's on the coach's side). `seededInvitations` holds one message, `aylinInvitation` under
  `callerUpcomingBookingID`: Aylin approved the caller's confirmed session with a message, and no other seeded
  approval carries one.
- `[lily/Features/Coaches/Implementations/MockCoachFixtures+Bookings.swift:MockCoachFixtures.bookings]`
  (2026-12-12, Phase 3), which seeded bookings carry a proposal or notes. On the booker's side, in every mock
  run, two of the caller's five: `callerNewTimeBookingID`, a confirmed private lesson with Marta next Saturday
  at 12:00 (asked five days ago, approved four), carries the one proposal there, `martaProposalID`, by the
  coach, for 13:00 the same day, made three hours ago, so the caller is the side that answers; it begins
  after the session with Aylin on the same Saturday, which so stays the caller's next. `callerNotedBookingID`,
  a private lesson with Marta six days ago at 18:00 that the caller already reviewed (nothing asks about it),
  carries the one set of notes there, `notesSummary` and `notesHomework`, written two hours after its end and
  never edited. Yesterday's session with Marta has no notes. On the coach's side, with `callerIsCoach`:
  `felixSessionID`, a confirmed lesson with Felix on the Tuesday a week after next Tuesday at 19:00 (asked
  three days ago, approved two), carries the one proposal there, `felixProposalID`, by the booker, for 18:00
  the day after, made five hours ago, so the caller answers as the coach; `weeksLater: 1` puts the session
  outside the week that holds today whichever day a week begins on. No booking on the coach's side carries
  notes: `piotrFinishedSessionID`, Piotr's lesson two weeks ago, is the finished session nothing is written
  about yet, and his lesson four weeks ago has none either. A seeded proposal keeps the booking's length and
  holds its half hours on its coach's calendar like one made in the run; its id is a lower-case UUID of a
  stem of its own. A seed is dressed in this order: the notes, the review, the proposal (the private
  `dressed(_:as:now:)`). The caller's own coach counts four sessions (`callerTemplate`; three until then):
  Piotr's two, Mia's and Felix's
  [`lily/Features/Coaches/Implementations/MockCoachFixtures.swift:MockCoachFixtures.callerTemplate`,
  `lily/Features/Coaches/Implementations/MockCoachFixtures.swift:MockCoachFixtures.next`,
  `lily/Features/Coaches/Implementations/MockCoachFixtures.swift:MockCoachFixtures.clockTime`].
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
  nothing stale (since 2026-12-12, Phase 4, `.packNotFound`, `.packNotActive` and `.packExhausted` bump the
  counter too: the caller's packs behind a pack that has ended or has no session left are stale; see the Phase
  4 bullets below). For a caller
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
- `[lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.approve]` (2026-12-11, Phase 2), the
  message (`approve(_:message:)`): it is trimmed and a blank one counts as none before anything is sent, so the
  repository is handed the trimmed text or `nil`; the writer judges no length. The rules are the gate's above,
  with the message along. A lost race (`TRY_AGAIN`) repeats the approval once with the same message: the
  backend sends the message once, with the approval that lands. An answer that was lost (`.network`,
  `.bookingActionFailed`) is settled by reading the booking back, landed when it reads approved, and nothing is
  sent a second time. `.contentRejected`, the word filter's refusal of the message, approves nothing: it is
  reported to the popup, is no refusal that says the booking moved, so nothing is read back, nothing is kept
  and the change counter stays; the answer is `nil` (what the invitation's sheet does with it:
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)). A refusal that says the booking moved (`.bookingNotPending`
  for a request withdrawn meanwhile) is reported and the booking read back and kept, as for an approval
  without a message.
- `[lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.approve]` (2026-12-12, Phase 3), an
  approval the other side's accept overtook. The person who booked may confirm a request first, by taking the
  time its coach proposed, while the coach's screen still offers Approve. The backend then answers the
  approval with the session again, confirmed where it moved, and sends no message. The writer tells the two
  apart by the start: an answer at the start the caller's copy had is an approval, logged as before; an
  answer at another start is logged at warning, "Approval of booking <id> was overtaken: it stands confirmed
  at its proposed time", with no "approved with a message" line. Either way the caller gets the booking, it
  is kept like any answer, and nothing is reported.
- `[lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.write]` (2026-12-12, Phase 3): the
  one frame an answer and a cancel run through is also the six new writes', so each of them is refused to a
  guest before anything is sent, repeats one `TRY_AGAIN`, reads the booking back after a lost answer
  (`.network`, `.bookingActionFailed`) and after a refusal of `saysTheBookingMoved`, keeps the freshest
  booking the backend answered (into the caller's bookings when they booked it, else the change counter
  alone), drops an answer for a caller who signed out meanwhile, and answers the booking only when the write
  landed. What is new is `repeatedAs:`, the refusal the backend answers a second sending of a write that has
  no repeat which answers again. Such a refusal says no more of the outcome than a lost answer does, so it
  counts among the failures that leave the outcome unknown for that write alone, and the booking read back
  decides by the write's own `landedWhen`. Only `propose` passes one (`.proposalExists`); for every other
  write the same error stays a refusal whatever the booking read back shows
  [`lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.bookingReadBack`].
- `[lily/Features/Coaches/Implementations/BookingWriter+SessionChanges.swift:BookingWriter.propose]`
  (2026-12-12, Phase 3): sends `repository.propose(id:startsAt:)` with the start as given; the writer judges
  no start. The write landed, on a read-back, when the booking carries this start as a proposal by the
  caller's own side (`proposal.startsAt == startsAt` and `proposal.by` the caller's role): the other side's
  proposal, or the caller's own for another start, is not taken for it. A proposal sent again after it landed
  unseen is refused as `PROPOSAL_EXISTS`; the booking is read back, and when it carries exactly this proposal
  the write counts as landed, nothing is reported, and the read-back's "landed despite" line and the writer's
  one "New time proposed" line are logged. When it carries another, the refusal stands: reported, logged at
  warning, and the booking with the proposal that stands is kept, so the screens behind show it.
  `.slotUnavailable`, a start that cannot be had, says nothing about the booking: reported, nothing read
  back, nothing kept, the change counter as it was. `.bookingStarted` and `.bookingNotActive` read the
  booking back like any stale answer. The booking that lands keeps its time until the answer.
- `[lily/Features/Coaches/Implementations/BookingWriter+SessionChanges.swift:BookingWriter.acceptProposal]`
  (2026-12-12, Phase 3), and `declineProposal`: each names the proposal the caller's copy of the booking
  carries (`booking.proposal?.id`; none, and so no body, for a copy without one), so a proposal that replaced
  it is never taken, nor turned down, unseen. On a read-back an accept landed when the session stands
  confirmed at the start the caller saw with no proposal left, a decline when no proposal is left and the
  booking is at the start the caller's copy had. `PROPOSAL_NOT_FOUND` (`.proposalNotFound`: the proposal was
  withdrawn, lapsed, or another stands in its place) is a refusal that says the booking moved: nothing
  moves, the refusal is reported and logged at warning, and the booking is read back and kept, so the caller's
  bookings, or the screens that reload on the counter, show the proposal that stands now, or none. An accept
  of a time proposed for a request answers it approved (`answeredAt` set), which the writer keeps like any
  answer
  [`lily/Features/Coaches/Implementations/BookingWriter+SessionChanges.swift:BookingWriter.declineProposal`].
- `[lily/Features/Coaches/Implementations/BookingWriter+SessionChanges.swift:BookingWriter.withdrawProposal]`
  (2026-12-12, Phase 3): names no proposal; landed when no proposal is left to take back. The backend answers
  a withdrawal with nothing standing as it answers one that landed, so an accept by the other side that came
  first shows only in the booking, which stands at the proposed time. The writer answers that booking, not
  `nil`, reports nothing, keeps it like any answer, and tells the two outcomes apart by the start alone: at
  the start the caller's copy had it logs at info that the proposed time was taken back; at another start it
  logs at warning, "Withdrawal of booking <id>'s new time was overtaken: the other side took it first", and
  no "taken back" line. A withdrawal whose answer was lost is judged the same way off the booking read back;
  one whose read-back shows the proposal still standing did not land and is reported. What the session's page
  says of an overtaken withdrawal: [`../ViewModels/EGM.md`](../ViewModels/EGM.md).
- `[lily/Features/Coaches/Implementations/BookingWriter+SessionChanges.swift:BookingWriter.saveNotes]`
  (2026-12-12, Phase 3), and `removeNotes`: the draft goes to the repository as it is (the payload trims). On
  a read-back a save landed when the booking's notes are the draft's words (`SessionNotesDraft.describes(_:)`),
  so earlier notes are not taken for an edit that did not land; a removal landed when the booking carries no
  notes. `.bookingNotEnded` (a session that has not ended after all) and `.bookingNotActive` say the booking
  moved: reported, logged at warning, the booking read back and kept. `.contentRejected`, words the filter
  refuses, and `.notYourBooking` say nothing about the booking: reported and logged at warning, nothing read
  back, nothing kept. The notes are a coach's writes, so what they keep reaches the change counter, once for
  each write that answered, and never the caller's bookings. The log says whether a save was the first
  ("written", the answered notes carry no `updatedAt`) or an edit ("edited"), never what was written
  [`lily/Features/Coaches/Implementations/BookingWriter+SessionChanges.swift:BookingWriter.removeNotes`].
- `[lily/Features/Coaches/Implementations/CoachSideBookingWriter.swift:CoachSideBookingWriter]` (2026-12-12,
  Phase 3): every write goes on to the writer unchanged and its answer comes back unchanged. The writer puts
  a booking the caller booked into their bookings; one they coach has no store to go to, only the change
  counter, so a write made on another screen would leave the Coaching pane on its older copy until it had read
  its list again. So each answer that is a booking and in which the caller is the coach
  (`Booking.role(of:)` of the current user) is handed to `answers.keep(_:at:)` with `changes.version` as it
  stands once the write has returned, the count that write brought the counter to; what the pane makes of it
  is in [`../Interfaces/EGM.md`](../Interfaces/EGM.md) (`CoachSideAnswers`) and
  [`../State/EGM.md`](../State/EGM.md) (`CoachAnswerLedger`). Nothing is kept for a booking the caller
  booked, for a write that answered `nil` (refused, or a guest's), for `request(_:)` (the booker's own: their
  bookings take it) or for `review(_:_:)` (the booker's alone, and no booking comes back). It holds no state
  of its own and reports nothing
  [`lily/Features/Coaches/Implementations/CoachSideBookingWriter.swift:CoachSideBookingWriter.kept`].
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
  `.offerNotFound`, `.coachNotFound` and `.rateLimited` with any wait (slice Y6a), since 2026-12-11 (Phase 2)
  `.contentRejected` (the word filter refused an approval's message), and everything of
  `saysTheBookingMoved`. They are logged at warning, by the gate ("<Verb> booking <id> failed: <error>") and,
  since slice Y6a, by the request's `CreateFlow`; anything else is a fault at error. Since 2026-12-12
  (Phase 3) the three refusals of a new time and of the notes are among them through `saysTheBookingMoved`
  (`.proposalExists`, `.proposalNotFound`, `.bookingNotEnded`), `.slotUnavailable` and `.notYourBooking`
  already were, and `.contentRejected` now also stands for notes the word filter refused; the case list of
  `isBookingRefusal` itself did not change (it did on 2026-12-12, Phase 4: `.packNotFound`, `.packNotActive`
  and `.packExhausted`, what the pack a session was to come from refuses, are among them, so a request refused
  for its pack is logged at warning; none of the three is in `saysTheBookingMoved`, since nothing was booked).
- `[lily/Features/Coaches/Implementations/BookingWriter.swift:AppError.saysTheBookingMoved]`: the refusals that
  mean the screen held an older state of the booking than the backend, worth reading it back:
  `.bookingNotPending`, `.bookingStarted`, `.bookingNotActive`, `.reviewNotAllowed`, since 2026-12-07 (slice
  Y6a) `.coachNotFound` and, since 2026-12-12 (Phase 3), `.proposalExists`, `.proposalNotFound` and
  `.bookingNotEnded`: a proposal that stands already or is no longer there, and a session that has not ended
  after all, are news of the booking too.
  `.offerChanged` and `.offerNotFound` are refusals and not among them: nothing was
  booked, so there is no booking to read back. Nor, since 2026-12-11 (Phase 2), is `.contentRejected`: the
  message was refused and the booking stands as the screen holds it. `.coachNotFound` is among them for every
  write of the gate; on a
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
  nothing to observe [`lily/Features/Coaches/Implementations/NoOpCoachCache.swift:NoOpCoachCache`]. Since
  2026-12-13 (the corrections round) the cache also keeps what a kept coach's area is called, and the names
  are observed with the coaches (the item of that date at the end of this section).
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
- `[lily/Features/Coaches/Implementations/SnapshotCoachDoorHints.swift:SnapshotCoachDoorHints.isCardPutAway]`
  (2026-12-11): the hint lives under `ListSnapshotKey(list: AppConfig.Lists.coachDoorSnapshot, userID:)`
  (`coach-door`, `lily/Config/AppConfig+CoachDoors.swift`), one small file per caller, a guest (`nil`) under
  the store's guest name, so one caller never sees another's answer and a guest's is kept apart from every
  account's. Nothing stored, or a value that does not read, answers `false`: the card shows. Asking stores
  nothing. `putCardAway(for:)` saves `Hint(cardPutAway: true)` for that caller and nothing else; nothing here
  ever saves `false`. The type keeps no state and observes no session: the snapshot store sweeps the file when
  the session ends and on a fresh start, the guest's with the accounts', and in a mock run, whose store keeps
  nothing, every walk starts with the card
  [`lily/Features/Coaches/Implementations/SnapshotCoachDoorHints.swift:SnapshotCoachDoorHints.putCardAway`,
  `lily/Features/Coaches/Implementations/SnapshotCoachDoorHints.swift:SnapshotCoachDoorHints.key`].
- `[lily/Features/Coaches/Implementations/AnsweredWrite.swift:AnsweredWrite.run]` (2026-12-12, Phase 4), the
  frame of one write on a thing two people hold, whose every write answers how the thing now stands. A guest
  (`identity.currentUserID` is `nil`) writes nothing. The write goes through the gate (`WriteGate.run`: one
  `TRY_AGAIN` repeated, a failure logged and reported); a lost answer, and a refusal that says the screen was
  stale, are settled by the read-back (`LostAnswer.settle`), where `intent` reads the thing that was read back
  and answers whether it shows what the write meant to do. Whatever the backend answered, directly or on the
  read-back, is handed to `keep` with the caller the write was made for, landed or refused; the answer is
  `nil` unless the write landed. A caller who signed out or changed meanwhile gets nothing and keeps nothing
  (`isStillCaller`, the dropped answer named `<what> answer`), and so does a write the backend answered with
  nothing to keep. This is `BookingWriter.write` as it stood until Phase 4, moved here unchanged; the booking
  writer's `write` now builds the frame with its own gate, `bookingReadBack` and `keep(_:from:for:)`
  [`lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.write`].
  (Since 2026-12-18, the fixes before the merge: `keep` is also told whether the thing is the write's own doing, a
  write that ends with nothing to keep and an outcome nobody learnt tells `lost`, and the writer's `keep` is
  `keep(_:from:for:sentAfter:)`; the items of that date at the end of this section.)
- `[lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.keep]` (2026-12-12, Phase 4; it
  was `keep(_:for:)`): as before the booking goes into the caller's bookings when they booked it (which records
  the change), else the change is recorded alone. Then, when the writer was built with packs,
  `PacksStore.countSession(_:was:recordedAfter:)` is told the booking as it now stands, the booking as it was
  and the change counter's count from before the write was recorded: the pack the booking is a session of
  counts the difference, on whichever side the caller holds it, and stays fresh for the one change recorded
  here, so the caller's own write costs the packs no read while a change made elsewhere still earns one
  ([`../State/EGM.md`](../State/EGM.md), `MyPacksStore.countSession`). "As it was" is what the caller's
  bookings hold of the booking, read before the answer is applied, since their packs were read with them: a
  list read while the write was out has the session already, and it is not counted twice. A booking they do
  not hold (one the caller coaches, a request just made) was as the write started from it, `started`, which is
  `nil` for a request (`request` keeps with `from: nil`; a review with the booking it was given). A writer
  built without packs (`packs: nil`, the default) moves no count.
  (Superseded 2026-12-18, the fixes before the merge: the pack counts the session only where this write is known to
  have made the booking so. A booking read back, looked up, answered as someone else left it, or answered after a
  write on it whose outcome nobody learnt leaves the pack to its next read, and `countSession` is told the packs' list
  answers as the write was sent; the item of that date at the end of this section.)
- `[lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.noteRefusal]` (2026-12-12, Phase
  4): a request refused as `.packNotFound`, `.packNotActive` or `.packExhausted` records a change, as
  `.slotUnavailable` and the offer's refusals do: the caller's packs are behind a pack that has ended or has no
  session left, and every side reads again at its next look. The request itself carries its pack to the
  boundary as `BookingRequest.packID` ([`../Models/EGM.md`](../Models/EGM.md)); the writer adds nothing to it.
- `[lily/Features/Coaches/Implementations/RemotePackRepository.swift:RemotePackRepository.packs]` (2026-12-12,
  Phase 4): one `GET` of `AppConfig.API.Paths.myPacks` (`/api/me/packs`) with `role` as its wire name, answered
  as `{packs: [Pack]}` without a cursor, through `APIClient.sendIfServed(_:failingWith:)`
  ([`../../../Core/Networking/EGM.md`](../../../Core/Networking/EGM.md)): a `404` whose body names no code the
  app knows means the backend does not serve the path, and the list is then empty, never a failure, with one
  warning under `.network`. Every other failure maps as any route's does, the fallback `.bookingsUnavailable`.
  Only the list is read that way: `pack(coachID:id:)` and the five writes go through `send(_:failingWith:)`,
  so a missing route under them is their fallback.
- `[lily/Features/Coaches/Implementations/RemotePackRepository.swift:RemotePackRepository.asPackRoute]`
  (2026-12-12, Phase 4): every call of the repository, the list included, runs inside it. The shared mapping
  reads `FORBIDDEN` as a group role's refusal (`.insufficientRole`); on a pack route it is the other side's
  write (only the coach answers a request, only the person who asked withdraws it), so it is rethrown as
  `.notYourPack`. Fallbacks: the request `.bookingRequestFailed` (it reads as a booking request's does), the
  list and the one pack `.bookingsUnavailable`, the four writes on a pack `.packActionFailed`. The repository
  sends once and repeats nothing.
- `[lily/Features/Coaches/Implementations/PackWriter.swift:PackWriter.request]` (2026-12-12, Phase 4): a guest
  writes nothing. The request goes through `CreateFlow` (noun `pack`, category `.coaches`) under
  `clientPackId`: one `TRY_AGAIN` repeat; after `.network` or `.bookingRequestFailed` the pack is looked up by
  that id under its coach (`repository.pack(coachID:id:)`, `notFound: .packNotFound`) and counts only when the
  caller asked for it (`bookerId`). A pack has no update: the flow's `update` throws `.packIDReused`, since the
  route never answers `.createIdReused`. A pack that landed reaches `PacksStore.apply`; an answer for a caller
  who signed out meanwhile is dropped (`Pack request answer`) and nothing is kept or marked stale. A refusal is
  reported once to the popup and then settled in
  `[lily/Features/Coaches/Implementations/PackWriter.swift:PackWriter.noteRefusal]`: `.offerChanged`,
  `.offerNotFound` and `.coachNotFound` record a change (the coach's page behind an offer that was edited or
  removed, or a coach who paused or left), and so do `.network` and `.bookingRequestFailed` (a request whose
  outcome nobody learnt shows at the next look if it landed after all); `.packIDReused` and
  `.tooManyPackRequests` reload the booker's side of the packs quietly (`reload(as: .booker, quietly: true)`:
  the earlier request under the id stands, or more wait than this device knew), the refusal being on the popup
  already, where a failed read must not take its place. Any other refusal, the day's cap (`.rateLimited`)
  among them, marks nothing stale.
- `[lily/Features/Coaches/Implementations/PackWriter.swift:PackWriter.write]` (2026-12-12, Phase 4), the four
  writes on a pack that exists, each one `AnsweredWrite<SessionPack>` named `<Verb> pack <id>` (`Approving`,
  `Declining`, `Withdrawing`, `Closing`) and judged by the pack the backend answers: `approve` landed when the
  pack is `.active`, `decline` when `.declined`, `cancel` when `.cancelled`, `close` when `.closed`. The gate
  repeats one `TRY_AGAIN`, reports a failure to the popup and hands it on; the read-back
  (`[lily/Features/Coaches/Implementations/PackWriter.swift:PackWriter.packReadBack]`) reads the pack by its
  coach and id after `.network` or `.packActionFailed` (outcome unknown) and after a refusal that
  `saysThePackMoved`. The pack as answered, directly or read back, reaches `PacksStore.apply` whether the write
  landed or was refused, so a stale row is replaced by how the pack stands; the method's answer is `nil` unless
  it landed. A write refused as `.packNotFound` leaves nothing to keep: the change counter is bumped, so the
  lists the pack stood on read again and its row goes instead of earning the same refusal at every tap. A
  close that landed on a pack carrying no `closedBy` is one the backend had ended by itself (every session of
  it took place) and is logged as such, not as closed by the caller
  [`lily/Features/Coaches/Implementations/PackWriter.swift:PackWriter.close`].
- `[lily/Features/Coaches/Implementations/PackWriter.swift:AppError.isPackRefusal]` (2026-12-12, Phase 4): the
  refusals a pack's screen expects, logged at warning by the gate and by the request's `CreateFlow`:
  `.packNotFound`, `.notYourPack`, `.packIDReused`, `.tooManyPackRequests`, `.cannotBookSelf`, `.offerChanged`,
  `.offerNotFound`, `.coachNotFound`, `.rateLimited` with any wait, and everything of
  `[lily/Features/Coaches/Implementations/PackWriter.swift:AppError.saysThePackMoved]` (`.packNotPending`,
  `.packNotActive`: the screen held an older state of the pack than the backend, worth reading it back).
  Anything else is a fault at error. `.packExhausted` is not among them: it answers a booking request, never a
  pack write, and is an `isBookingRefusal`.
- `[lily/Features/Coaches/Implementations/SnapshotPackRequestLedger.swift:SnapshotPackRequestLedger.request]`
  (2026-12-12, Phase 4): makes a `PackRequest` for the coach, the offer and the pack, under a new
  `clientPackId` unless the caller's kept entries hold the same ask (the coach, the offer and its length, the
  count, the amount and the currency, compared as one string so that nothing is parsed back). A kept id is
  handed out again only while its request may still wait unseen: when the caller's packs
  (`PacksStore.pack(id:)`) hold a pack under it that is no longer a request the booker can withdraw
  (`SessionPack.canWithdraw(as: .booker)` is false: approved, turned down, taken back, closed), the entry is
  settled and the request is a new one; when they hold none under it, or one that still waits, the request
  goes out under the kept id, which the backend answers with the stored pack. `keep(_:)` stores the entry
  of a request that is going out (a guest keeps nothing, the same entry twice is one, an older entry of the
  same ask is replaced, and only the newest `AppConfig.Coaches.keptPackRequests`, 20, stay); `settle(_:)`
  removes the entry of that id once the request is known to have landed, or to have ended since; when each is
  called is the sheet's model's ([`../ViewModels/EGM.md`](../ViewModels/EGM.md), `PackRequestViewModel`). The
  entries live
  under `ListSnapshotKey(list: AppConfig.Lists.packRequestsSnapshot, userID:)` (`pack-requests`), one small
  file per caller: one caller never repeats another's request, the file is swept with the session and on a
  fresh start, and in a mock run, whose snapshot store keeps nothing, every sheet asks under a new id
  [`lily/Features/Coaches/Implementations/SnapshotPackRequestLedger.swift:SnapshotPackRequestLedger.keep`,
  `lily/Features/Coaches/Implementations/SnapshotPackRequestLedger.swift:SnapshotPackRequestLedger.settle`].
- `[lily/Features/Coaches/Implementations/MockCoachRepository+Packs.swift:MockCoachRepository.request]`
  (2026-12-12, Phase 4), a pack request in the backend's order (the contract's 4.2 and 4.4). A guest is
  `.sessionExpired`. A stored id whose row has not lapsed answers first, so a repeat is never refused by a cap:
  the caller's own request with the same details (`PackRequest.describes`) is the stored pack again, other
  details under that id and an id another person holds are `.packIDReused` alike. Then the body (sessions
  outside `AppConfig.Coaches.packSessionsRange`, 2 to 20, or a price of nothing: `.bookingRequestFailed`, the
  bare `400`), the coach (unknown or paused: `.coachNotFound`), the offer (`.offerNotFound`), the pack as the
  offer lists it now at the length the person saw (`.offerChanged`), oneself (`.cannotBookSelf`), and the
  caller's two caps over all coaches: `AppConfig.Coaches.pendingPacksLimit` (3) requests waiting
  (`.tooManyPackRequests`), judged first, then `maxPackRequestsPerDay` (5) made within a day whatever became of
  them (`.rateLimited(retryAfter:)`, the seconds until the oldest of the five is a day old), so a withdrawal
  gives none back. The pack is stored pending under the client's id with the offer's id, name and length and
  the pack's count and price, and answered as the caller reads it.
- `[lily/Features/Coaches/Implementations/MockCoachRepository+Packs.swift:MockCoachRepository.packs]`
  (2026-12-12, Phase 4): the caller's packs on one side, a guest refused, the coach's side for a coach alone
  (`ownCoach()` throws for anyone else), a side this build cannot name `.bookingsUnavailable`. Rows past their
  keeping are left out; each of the rest is read through `viewed(_:)`, so a list closes the finished packs it
  meets; the order is `SessionPack.listsBefore`, newest first, the id settling a tie.
  `pack(coachID:id:)` and the four writes find their pack through the private `party(toPack:of:)`: a pack
  that is not there, whose row has lapsed, that is not under this coach's path or that the caller is no party
  to is `.packNotFound`.
- `[lily/Features/Coaches/Implementations/MockCoachRepository+Packs.swift:MockCoachRepository.answered]`
  (2026-12-12, Phase 4), `approve` and `decline`: the coach alone (`.notYourPack` for the person who asked); a
  repeat of the same answer is the stored pack again; a request answered otherwise, withdrawn or closed since
  is `.packNotPending`. `cancel`: the person who asked alone (`.notYourPack` for the coach); a repeat on a
  withdrawn request answers it again; anything else that is not pending is `.packNotPending`. `close`: either
  party; a repeat on a closed pack answers it again; a pack that is not approved is `.packNotActive`; the
  closer's side is stored as `closedBy`, and the pack's bookings stay as they are and still count. A pack that
  finished and that no read has closed yet is still approved, so a close of it is its caller's
  [`lily/Features/Coaches/Implementations/MockCoachRepository+Packs.swift:MockCoachRepository.cancel`,
  `lily/Features/Coaches/Implementations/MockCoachRepository+Packs.swift:MockCoachRepository.close`].
- `[lily/Features/Coaches/Implementations/MockCoachRepository+PackRules.swift:MockCoachRepository.read]`
  (2026-12-12, Phase 4): what a pack has used is never stored. Every read counts it from the stored bookings
  that name the pack and hold time (`Booking.holdsTime(now:)`: confirmed, whenever they are, or asked for and
  not yet started), so a session declined, cancelled or expired is back in the pack at the next read, and
  swaps the marker for the caller. `viewed(_:)`, the pack as a list, the single read and a repeated write
  answer it, first closes a pack that finished: an approved pack whose every session is a confirmed booking
  that has started is stored closed, by nobody (`SessionPack.finishing(at:)`, no `closedBy`), with one info
  line, and read as closed. Not an expiry: sessions that were never booked never lapse
  [`lily/Features/Coaches/Implementations/MockCoachRepository+PackRules.swift:MockCoachRepository.viewed`].
- `[lily/Features/Coaches/Implementations/MockCoachRepository+PackRules.swift:MockCoachRepository.isLapsed]`
  (2026-12-12, Phase 4): a request that waits and a pack that runs never lapse. A request declined or taken
  back keeps its row `AppConfig.Coaches.requestRetention` (7 days) from its end, a closed pack
  `bookingsLookback` (90 days); from then on the row reads as none (`unlapsedPack`), every route answers
  `.packNotFound` for it and its id is free for a new request. The row itself is not removed from memory.
- `[lily/Features/Coaches/Implementations/MockCoachRepository+PackRules.swift:MockCoachRepository.claimedPack]`
  (2026-12-12, Phase 4), the session a booking request takes from a pack, `nil` for a request that names none;
  judged in `request` after oneself and before the start
  [`lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.request`]. In
  the backend's order (the contract's 4.4): the pack is there, unlapsed, the caller's and this coach's, else
  `.packNotFound`; it is approved, else `.packNotActive`; it is of the offer asked for, else `.packNotFound`;
  its sessions are of the length asked for, else `.offerChanged`; nobody changed the pack's row or took a
  session from it since the request read its version, else `.tryAgain` (a lost race to send again); a session
  is left, else `.packExhausted`. What the row itself refuses is answered before the lost race. The version
  is read at the start of `request` (`packVersionRead(for:)`, followed by one `Task.yield()`, which stands for
  the time between the backend's read and its write), `keep(_:)` and `noteSessionTaken(from:)` move it, so two
  requests racing for the last session cannot both take it: the loser is `.tryAgain` and, sent again,
  `.packExhausted`. A booking taken from a pack is stored with `packId` and `packSessions`
  (`Booking.takenFromPack(id:sessions:)`), and a replay under the same booking id with another pack is a
  reuse (`BookingRequest.describes` compares the pack).
- `[lily/Features/Coaches/Implementations/MockCoachRepository+PackRules.swift:MockCoachRepository.requireHeldOffersStay]`
  (2026-12-12, Phase 4), judged by the save of the caller's coach after the draft's validation and the
  account's name [`lily/Features/Coaches/Implementations/MockCoachRepository+MyCoach.swift:MockCoachRepository.save`]:
  an offer that a pack of the caller's coach holds can be neither removed nor given another length
  (`.offerHasPacks`); its name, its price and its packs may change. A request that waits holds its offer, and
  an approved pack does until every one of its sessions is a confirmed booking that has started (a session
  booked ahead can still be cancelled back into the pack, so a pack with none left may hold its offer too); a
  pack that was declined, withdrawn or closed holds nothing. The same save refuses an offer whose packs break
  the backend's rules (`CoachOffer.hasValidPacks`: at most three, only on an offer with a price, distinct
  counts in range, each price more than nothing and no more than its sessions one by one) as
  `.coachUpdateFailed`, the bare `400`, and stores each offer's packs with the coach, so every coach read
  answers them.
- `[lily/Features/Coaches/Implementations/MockCoachFixtures+Packs.swift:MockCoachFixtures.packs]` (2026-12-12,
  Phase 4), the seeded world, which is also Laurel's local seed (the contract's 4.4). On offer: Marta's
  "Private lesson" (45 EUR) in packs of 5 for 210 and 10 for 400, Aylin's "Running form check" (30 EUR) in a
  pack of 5 for 135, and the caller's own "Lesson" (40 EUR) in a pack of 5 for 180. Held by the caller in every
  mock run: `callerActivePackID`, five private lessons with Marta asked for twelve days ago and approved a day
  later, from which the two finished lessons and the confirmed one she proposed a new time for were taken
  (three used, two left); and `callerPendingPackID`, five running form checks asked of Aylin three hours ago,
  inside the day the cap counts. Under `-mock-coach` also the coach's side: `piotrPackRequestID`, Piotr's
  request for five lessons made four hours ago, and `miaPackID`, Mia's pack of five asked for six days ago and
  approved a day later, from which her confirmed session was taken (one used, four left). Each seed takes the
  offer's pack of five as the stored coach lists it; a missing coach, an offer the coach does not list or one
  without such a pack seeds nothing. What a pack has used is not seeded: the four bookings carry `packId` and
  `packSessions` (`Seed.packID`, `seededPackSizes`) and the mock counts
  [`lily/Features/Coaches/Implementations/MockCoachFixtures+Bookings.swift:MockCoachFixtures.dressed`].
- `[lily/Features/Coaches/Implementations/MockCoachFixtures.swift:MockCoachFixtures.coaches]` (2026-12-13, the
  corrections round): five of the world's six coaches work at a venue, by its name and its own spot (Marta at
  Tennis Club Tiergarten, Aylin at Volkspark Friedrichshain, Tomasz at Padel Berlin Mitte, Lena at Stadtbad
  Mitte, Daniel at Mauerpark Courts), and Jonas Weber (`mock-coach-jonas`, football) at none: he was at the
  Jahn-Sportpark, 52.5431 / 13.4053, until this round, and is now stored with no `locationName` and the spot
  52.54 / 13.41, the centre of the area he works in, as coarse as the backend keeps a spot without a venue
  (two decimals, `AppConfig.Coaches.areaDecimals`). He has no meeting point, is listed, is found by his spot
  like anyone (a list asked around it puts him where his area lies) and is booked like anyone: a request to
  him takes his spot and no venue, and its card says the place is to be agreed. None of the caller's seeded
  bookings is with him, so every walk that reads a place still finds one. The caller's own coach under
  `-mock-coach` keeps a venue (Tennisplätze Monbijoupark). Laurel's local seed is the same world: by the
  round's review of Laurel (`review-laurel-3.md` in the round's folder) its coach without a venue is Jonas
  Weber too, sent at 52.5431 / 13.4053 and stored at 52.54 / 13.41 through the real save, and Daniel Okafor
  keeps Mauerpark Courts
  [`lily/Features/Coaches/Implementations/MockCoachFixtures.swift:MockCoachFixtures.Template`,
  `lily/Config/AppConfig+CoachArea.swift:areaDecimals`].
- `[lily/Features/Coaches/Implementations/MockCoachRepository+MyCoach.swift:MockCoachRepository.save]`
  (2026-12-13, the corrections round): the backend's rule of a coach's place, as the mock applies it. The
  area is required: a draft without a spot is a bare `400`, which reads as the route's fallback
  (`.coachUpdateFailed`), as is every draft whose own `issues` stand. The venue is not: a draft with a chosen
  spot and no venue is stored with no `locationName`, with its spot rounded to two decimals of a degree and
  with no meeting point, whatever the meeting point's field holds (`Coach.saving(_:at:named:)` over
  `CoachDraft.storedSpot(_:)` and `trimmedMeetingPoint`); with a venue the name, the meeting point and the
  spot as it came are stored. Laurel answers `400 VALIDATION_FAILED` to a meeting point sent without a venue;
  the mock cannot be handed one, since neither the draft nor `SaveCoachPayload` carries a meeting point
  beside no venue, so it drops the field where Laurel would refuse: the same for every save this app can
  send. A coach read back after a save without a venue stands at the rounded spot, which is why a lost
  answer is recognised within the grain and not by an equal spot (`CoachDraft.isStored(_:as:)`,
  [`../State/EGM.md`](../State/EGM.md)), and why a venue named later over that spot waits for a spot of its
  own (`CoachDraft.venueSpotIssues`, [`../Models/EGM.md`](../Models/EGM.md)). A new coach begins at the
  draft's spot (the private `newCoach(in:at:)`)
  [`lily/Features/Coaches/Models/Coach.swift:Coach.saving(_:at:named:)`,
  `lily/Features/Coaches/Models/CoachDraft+Spot.swift:CoachDraft.storedSpot(_:)`].
- `[lily/Features/Coaches/Implementations/InMemoryCoachCache.swift:InMemoryCoachCache.areaName(of:)]`
  (2026-12-13, the corrections round): what the surroundings of a kept coach's spot are called, by the
  coach's id, with the spot that was asked about (`NamedArea`). `store(areaName:of:)` keeps a name only for a
  coach the cache holds, under the spot that coach has now; `areaName(of:)` answers it only while the coach
  handed in still stands at that spot, so a coach who moved reads none. A name goes with its coach: when the
  coach is evicted over the limit, removed as gone, and when the session ends. Storing the coach again leaves
  the name, which then answers or not by the spot. The names are observed as the coaches are, so a page that
  read none inside an observation is told when one is stored. `NoOpCoachCache` answers `nil` and keeps
  nothing [`lily/Features/Coaches/Implementations/InMemoryCoachCache.swift:InMemoryCoachCache.store(areaName:of:)`,
  `lily/Features/Coaches/Implementations/NoOpCoachCache.swift:NoOpCoachCache`].
- `[lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.read(_:as:)]`
  (2026-12-13, the corrections round; the rule is older, its telling is new): a request reads `expired` to
  both of its sides from the second its start passes, on every read; the coach can then no longer answer it
  (`.bookingStarted`) and neither side can call it off (`.bookingNotActive`). The world stores nothing of a
  lapse and runs no timer: the request stays as it was asked, and the lapse is met by the first read after
  it. Since this round the other mocks tell it off the world as it stands: the mock inbox files the two
  notices (`booking_expired`, one to each side, the caller's alone into the caller's inbox) on its next read
  of a page, and the mock conversation posts the `expired` row, in the booker's name, when it is next read.
  The same two read a request the person who asked took back while it waited as a withdrawal, not a
  cancelled session (`Booking.isWithdrawnRequest`: cancelled by the booker and never answered, stamped in
  `withdrawnAt`), a proposed time its proposer took back (`endedProposals`) and a pack request taken back
  (`storedPacks`, `cancelled`). The rules of who is told are those mocks'
  ([`../../Inbox/Implementations/EGM.md`](../../Inbox/Implementations/EGM.md), `MockCoachingNotices`;
  [`../../Chat/Implementations/EGM.md`](../../Chat/Implementations/EGM.md), `MockBookingRows`). Still not
  mirrored: a notice or a row arriving live at the moment something moves, and the other person's inbox,
  which no run shows.
- `[lily/Features/Coaches/Implementations/BookingWordGate.swift:BookingWordGate.standing(of:about:in:)]` (2026-12-18,
  the fixes before the merge: a word is given only on what was asked): the one place that decides whether a copy is
  too old to write on. `stay` is `AppStays.current`. Where the holder holds a copy of `asked` from another stay than
  the app is in (superseded the same day, after the last review: from before the stay the word is given in, or with no
  stay at all; the next entry), the holder is asked to read the booking once (`BookingHolding.read(_:)`, which reads
  aloud); a copy of this stay is judged as it is held, and nothing is read. Then, in this order: a holder with no copy
  answers `.gone`; a copy still from another stay (since the same day: still older than the stay the word was given
  in; the read failed, which the holder reported, or the holder kept what it had) answers `.unread`; otherwise the
  copy stands as the caller saw it or it does not (`Booking.standsAs(_:about:)`,
  [`../Models/EGM.md`](../Models/EGM.md)): `.stands(copy)` or `.moved(copy)`, each with the booking as the holder now
  holds it, so a caller writes on the fresh copy and never on `asked`. The gate sends nothing and reports nothing
  itself. What was wrong: what happens to a booking while the app is in the background reaches a screen by no notice,
  so a session's page left open kept the booking it had read and a cancel there called off the session the coach had
  confirmed meanwhile; and every screen compared its own copy without a thought for its age
  [`lily/Features/Coaches/Implementations/BookingWordGate.swift:BookingWordGate.stay`].
- `[lily/Features/Coaches/Implementations/BookingWordGate.swift:BookingWordGate.standing(of:about:in:)]` (2026-12-18,
  after the last review of the fixes before the merge): the copy is held against the stay the word is given in, noted
  once as the call begins (`asking`), and no longer against the stay the app is in once the read has answered.
  Compared with the app's stay after the read, a scene that reached the background while the pre-read was out moved
  the count: the copy just read counted as old, and the word was dropped as `.unread` with nothing wrong. A copy read
  once the word was given is no older than the word, wherever the scene went meanwhile
  (`BookingCopy.isNoOlder(than:)`, [`../Models/EGM.md`](../Models/EGM.md)). A copy with no stay, one the screen was
  handed and has not read itself, is older than any: the holder reads first, and where that read fails the answer is
  `.unread`. The three log lines are unchanged.
- `[lily/Features/Coaches/Implementations/BookingWordGate.swift:BookingWordGate.asksAgain(toCancel:after:at:)]`
  (2026-12-18, the fixes before the merge): what a cancel's question comes to once its booking moved behind it
  (`MovedCancel`). Nothing is left to cancel (`fresh.canCancel(now: moment)` is false): `dropped`, and the screen
  already shows why. The booking can still be cancelled and kept its status: it moved in time, `told`, and
  `AppError.tryAgain` is reported to the shared popup, since the question's words would be the same for another time;
  a cancel of the moved session is a new tap on what the screen then shows. It can still be cancelled under another
  status, a request that became a session: `askedAgain`, the one case that answers `true`, where the caller is asked
  in the session's words. Until this date the question was put again whenever anything was left to cancel: after a
  session only moved in time the same alert stood again word for word, which read as a tap that did not register, and
  the second tap cancelled the moved session
  [`lily/Features/Coaches/Implementations/BookingWordGate.swift:MovedCancel`].
- `[lily/Features/Coaches/Implementations/AnsweredWrite.swift:AnsweredWrite.run]` (2026-12-18, the fixes before the
  merge: requests and packs): what the frame keeps comes with the word whether it is the write's own doing. `isOwn` is
  true only when the write's own sending answered the thing (a thing read back is never the write's own) and `intent`
  says it shows what the write meant to do: this write made it so. A thing read back, or answered as someone else left
  it, says how it stands and not since when; it is kept all the same, and the answer is still the thing whenever the
  sending was answered. `lost` is called when the write ends with nothing to keep after a failure that says nothing of
  its outcome (`LostAnswer.leavesOutcomeUnknown`, any error that is no `AppError`, a cancellation among them): it may
  have landed all the same. A refusal is an outcome and calls nothing. `lost` is called before the caller is asked
  about, `keep` after, as before [`lily/Features/Coaches/Implementations/AnsweredWrite.swift:AnsweredWrite.keep`,
  `lily/Features/Coaches/Implementations/AnsweredWrite.swift:AnsweredWrite.lost`].
- `[lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.keep]` (2026-12-18, the fixes before the
  merge: requests and packs): the booking goes into the caller's bookings when they booked it, else the change is
  recorded alone, as before. The pack it is a session of counts the difference to the booking as it was, and stays
  fresh for the one change recorded here, only when this write is known to have made the booking so: `answers` is
  given (the packs' list answers as the write was sent) and no earlier write on the booking went unanswered. `answers`
  is `nil` for a booking read back, looked up or answered as someone else left it: `request` passes its mark unless
  the look-up found the booking (`isFound`); `write` passes it when the frame says the booking is the write's own
  (`isOwn`); `review` passes it when nothing was read back. `sentMark(for:)` is `PacksStore.listAnswers(as:)` for the
  side the caller is on, taken before the write is sent; `nil` for a writer without packs and for someone who is no
  party to the booking. Any other booking says how it stands and not since when, and the packs' lists are read apart
  from the bookings': the pack may count it already, so `countSession` is not called, the side is left stale for the
  change recorded here and reads again. "As it was" is what the caller's bookings hold of it, which an answer repeated
  to them has in already, else what the write started from, which is nothing for a request. What was wrong: a request
  answered again after the packs were read (its first answer lost, the session already in the list) was counted once
  more, and a cancel answered as the other side had left the booking gave a session back that the list had given back
  already [`lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.sentMark(for:)`,
  `lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.request`,
  `lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.write`,
  `lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.review`].
- `[lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.unsettled]` (2026-12-18, the fixes before
  the merge): the bookings a write from here may have changed with nobody the wiser. An id joins when a request ends
  with no booking after a look-up that failed otherwise than with `.bookingNotFound`, or with no refusal at all (a
  sending that was cancelled), and when the frame of any other write calls `lost`. What is answered under such an id
  next may be that earlier write's doing: the next `keep` of the booking takes the id out and counts nothing. Known
  and left: an id nobody follows with another write stays in the set for the writer's lifetime; it holds ids alone.
- (2026-12-18, the fixes before the merge) Known and left for the owner's list, each older than the wave or narrow
  (`~/.claude/projects/<project>/reviews/2026-12-16-max-review/STATE.md`): on the coach's side "as it was" is
  the screen's copy, since the caller's bookings hold only what they booked, so a second cancel or decline of one
  booking answered from a page that was stale can still give a session back twice; and a request whose id is reused
  with other details over a booking that has ended is told "Request already sent" before it is asked anew
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- `[lily/Features/Coaches/Implementations/RemoteMyCoachRepository.swift:RemoteMyCoachRepository.addPhoto(_:)]` (2026-12-22,
  photos): the ticket is `POST AppConfig.API.Paths.myCoachPhotoUploads` with the `PhotoUploadRequest` as its body,
  the add `POST AppConfig.API.Paths.myCoachPhotos` with `AddCoachPhotoPayload`, both falling back to
  `.photo(.uploadFailed)`; the order is `PUT` on the same path with `CoachPhotoOrderPayload { photoIds }` and the
  removal `DELETE AppConfig.API.Paths.myCoachPhoto(id:)`, both falling back to `.photo(.updateFailed)`. The three
  writes decode a `Coach`. Each sends once: the repeat of a race and the read-back of a lost answer are the
  store's ([`../State/EGM.md`](../State/EGM.md)). A code the backend names is its own failure on any of the four
  (`PHOTOS_DISABLED`, `PHOTO_TOO_LARGE`, `PHOTO_NOT_ALLOWED`, `PHOTO_NOT_FOUND`, `PHOTO_LIMIT_REACHED`,
  `COACH_NOT_FOUND`, `TRY_AGAIN`)
  [`lily/Features/Coaches/Implementations/RemoteMyCoachRepository.swift:RemoteMyCoachRepository.orderPhotos(_:)`,
  `lily/Features/Coaches/Implementations/RemoteMyCoachRepository.swift:RemoteMyCoachRepository.removePhoto(id:)`].
- `[lily/Features/Coaches/Implementations/MockCoachRepository+Photos.swift:MockCoachRepository.addPhoto(_:)]` (2026-12-22,
  photos): the mock keeps the backend's rules. A ticket needs a caller and no coach, and is `.photo(.tooLarge)`
  for a size over `AppConfig.Media.coachPhotoMaxBytes` or a small copy over `coachPhotoThumbnailMaxBytes`. An add
  needs the caller's coach (`.coachNotFound` without one): an upload that is one of the coach's photos already
  answers the coach as stored; the eleventh (`AppConfig.Media.coachPhotosMax` held) is `.photo(.limitReached)`; an
  upload that never reached the bucket is `.photo(.notFound)`; otherwise the upload is published and joins the
  coach's photos last, under the upload's id, with the pixel size the payload names. An order must name exactly
  the photos held, each once, or it is `.tryAgain`, the race the backend names; the photos then stand in the
  order named. A removal of a photo that is not there answers the coach as stored; otherwise its bytes leave the
  bucket and the photo the coach. Every answer is the coach as its owner reads it
  [`lily/Features/Coaches/Implementations/MockCoachRepository+Photos.swift:MockCoachRepository.requestPhotoUpload(_:)`,
  `MockCoachRepository.orderPhotos(_:)`, `MockCoachRepository.removePhoto(id:)`].
- `[lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.read(_:asOwner:)]` (2026-12-22,
  photos): the circle on a coach is the account's photo, read when the coach is answered, as the backend does: every
  coach the mock answers carries `photos.avatar(of:caller:)` for the coach's id, so the caller's own coach wears
  what they set through the profile mock, or nothing, and every other coach the drawn portrait two in three of the
  world's people have. The whole-profile save keeps the coach's photos (`Coach.saving(_:at:named:)`,
  [`../Models/EGM.md`](../Models/EGM.md)). `holdsPhoto(_:ofCoach:)` answers whether the stored coach holds a photo
  of that id, and throws `.coachNotFound` for a coach who is not there
  [`lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.holdsPhoto(_:ofCoach:)`].
- `[lily/Features/Coaches/Implementations/MockCoachFixtures+Photos.swift:MockCoachFixtures.drawnPhotos(of:place:)]`
  (2026-12-22, photos): two coaches in three hold three to six drawn court scenes and the third none, by the
  coach's place among the fixtures; the caller's own coach (`-mock-coach`) starts without any. A scene's address
  is `MockPhotoStore.fixtureScene(_:of:)`, stable across launches, its id `scene-<n>`, and the same address serves
  as its small copy [`lily/Features/Coaches/Implementations/MockCoachFixtures.swift:MockCoachFixtures.coaches`].
- The mock's reviews since 2026-12-25: the one the caller posts is stored `mine: true`, the fixtures' carry no mark, and
  every answer (the page, the POST's) goes through `CoachReview.read(signedIn:)`, so a guest reads none as their
  own. No marker id stands in for the caller any more
  [`lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.reviews`,
  `lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.review`].

- **2026-12-26.** `MockCoachRepository.propose` refuses a side's fourth new time for one booking within 24 hours with
  `.rateLimited(retryAfter:)` (the wait until the oldest counted one is a day old), before the calendar is
  read; a proposal the calendar refuses counts nothing
  [`lily/Features/Coaches/Implementations/MockCoachRepository+SessionChanges.swift:MockCoachRepository.propose(id:startsAt:)`].
  `review` keeps one counted and listed review per person and coach: a later one takes the earlier one's place
  in the list and its stars in the rating, and a repeat by the earlier review's id answers it
  [`lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.review(bookingID:_:)`].

## Side Effects

- Remote routes (`AppConfig.API.Paths` in `lily/Config/AppConfig+Coaches.swift`; the usual invitation's in
  `lily/Config/AppConfig+CoachInvitation.swift`, and those of 2026-12-12, Phase 3, in
  `lily/Config/AppConfig+SessionChanges.swift`):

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
| `RemoteMyCoachRepository.saveInvitation(_:)` (2026-12-11, Phase 2) | PUT `/api/me/coach/invitation` | `CoachInvitationPayload` (`{}` for no text) | `NoContent` | `.coachUpdateFailed` |
| `RemoteBookingRepository.request(_:)` | POST `/api/coaches/{id}/bookings` | `BookingRequestPayload` | `Booking` | `.bookingRequestFailed` |
| `RemoteBookingRepository.bookings(as:)` | GET `/api/me/bookings?role=booker\|coach` | none | `Page<Booking>` | `.bookingsUnavailable` |
| `RemoteBookingRepository.booking(id:)` | GET `/api/bookings/{id}` | none | `Booking` | `.bookingsUnavailable` |
| `RemoteBookingRepository.approve(id:message:)` (`approve(id:)` until 2026-12-11, Phase 2) | POST `/api/bookings/{id}/approve` | `ApproveBookingPayload` with a message, none without one (always none until Phase 2) | `Booking` | `.bookingActionFailed` |
| `RemoteBookingRepository.decline(id:)` | POST `/api/bookings/{id}/decline` | none | `Booking` | `.bookingActionFailed` |
| `RemoteBookingRepository.cancel(id:)` | POST `/api/bookings/{id}/cancel` | none | `Booking` | `.bookingActionFailed` |
| `RemoteBookingRepository.review(bookingID:_:)` | POST `/api/bookings/{id}/review` | `ReviewPayload` | `CoachReview` | `.reviewFailed` |
| `RemoteBookingRepository.propose(id:startsAt:)` (2026-12-12, Phase 3) | POST `/api/bookings/{id}/proposal` | `ProposeTimePayload` | `Booking` | `.bookingActionFailed` |
| `RemoteBookingRepository.acceptProposal(id:proposalID:)` (2026-12-12, Phase 3) | POST `/api/bookings/{id}/proposal/accept` | `ProposalAnswerPayload` with an id, none without one | `Booking` | `.bookingActionFailed` |
| `RemoteBookingRepository.declineProposal(id:proposalID:)` (2026-12-12, Phase 3) | POST `/api/bookings/{id}/proposal/decline` | `ProposalAnswerPayload` with an id, none without one | `Booking` | `.bookingActionFailed` |
| `RemoteBookingRepository.withdrawProposal(id:)` (2026-12-12, Phase 3) | DELETE `/api/bookings/{id}/proposal` | none | `Booking` | `.bookingActionFailed` |
| `RemoteBookingRepository.saveNotes(id:_:)` (2026-12-12, Phase 3) | PUT `/api/bookings/{id}/notes` | `SessionNotesPayload` | `Booking` | `.bookingActionFailed` |
| `RemoteBookingRepository.removeNotes(id:)` (2026-12-12, Phase 3) | DELETE `/api/bookings/{id}/notes` | none | `Booking` | `.bookingActionFailed` |
| `RemoteBookingRepository.moveSlots(bookingID:from:days:)` (2026-12-12, Phase 3) | GET `/api/bookings/{id}/slots?from&days` | none | `CoachSlots` | `.bookingsUnavailable` |
| `RemotePackRepository.request(_:)` (2026-12-12, Phase 4) | POST `/api/coaches/{coachId}/packs` | `PackRequestPayload` | `SessionPack` | `.bookingRequestFailed` |
| `RemotePackRepository.packs(as:)` (2026-12-12, Phase 4) | GET `/api/me/packs?role=booker\|coach` | none | `PacksResponse` (a `404` without a known code is no packs) | `.bookingsUnavailable` |
| `RemotePackRepository.pack(coachID:id:)` (2026-12-12, Phase 4) | GET `/api/coaches/{coachId}/packs/{packId}` | none | `SessionPack` | `.bookingsUnavailable` |
| `RemotePackRepository.approve(coachID:id:)` (2026-12-12, Phase 4) | POST `/api/coaches/{coachId}/packs/{packId}/approve` | none | `SessionPack` | `.packActionFailed` |
| `RemotePackRepository.decline(coachID:id:)` (2026-12-12, Phase 4) | POST `/api/coaches/{coachId}/packs/{packId}/decline` | none | `SessionPack` | `.packActionFailed` |
| `RemotePackRepository.cancel(coachID:id:)` (2026-12-12, Phase 4) | POST `/api/coaches/{coachId}/packs/{packId}/cancel` | none | `SessionPack` | `.packActionFailed` |
| `RemotePackRepository.close(coachID:id:)` (2026-12-12, Phase 4) | POST `/api/coaches/{coachId}/packs/{packId}/close` | none | `SessionPack` | `.packActionFailed` |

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
  what makes its popup read "later". Since 2026-12-11 (Phase 2) two more routes of this directory can answer
  the word filter's `CONTENT_REJECTED` (`.contentRejected` by the shared mapping, as the save of the caller's
  coach already could): an approval with a message and the save of the usual text. The save of the caller's
  coach carries the meeting point when one is set
  (`lily/Features/Coaches/Models/CoachPayloads.swift:SaveCoachPayload`, [`../Models/EGM.md`](../Models/EGM.md)).
  Since 2026-12-12 (Phase 3) three more codes arrive on the booking routes: `PROPOSAL_EXISTS` `.proposalExists`
  (a new time while one waits), `PROPOSAL_NOT_FOUND` `.proposalNotFound` (an answer with nothing to answer, or
  to a proposal that was replaced) and `BOOKING_NOT_ENDED` `.bookingNotEnded` (notes for a session that is not
  over); the save of the notes can answer `CONTENT_REJECTED` too. The bodies are
  `lily/Features/Coaches/Models/CoachPayloads.swift:ProposeTimePayload`, `ProposalAnswerPayload` and
  `SessionNotesPayload`.
- `MockCoachRepository` keeps its world in memory for the process and logs under `.coaches`: reads at debug (`Mock
  coaches served`, `Mock coach <id> served`, `Mock slots of coach <id> served for N days from <date>`, `Mock reviews
  of coach <id> served: N from M`, `Mock own coach served`, `Mock schedule served for N days from <date>`, `Mock
  bookings served for the <role>`), writes at info (`Mock booking <id> requested of coach <id>`, `Mock booking <id>
  request replayed`, `Mock booking <id> approved`, `... declined`, `... cancelled by the <role>`, `Mock review
  posted for booking <id> of coach <id>`, `Mock coach of user <id> saved (N offers)`, `Mock hours of <date> set (N
  intervals)`, `Mock hours of <date> reset`). Since 2026-12-08 (slice Y7) a save reads the caller's profile
  through the injected `ProfileRepository` when one was given, which in a mock run creates the mock profile on
  its first read, and a save refused for want of a name logs at debug `Mock coach save refused: the account
  has no display name`; the name itself is never logged. Since 2026-12-11 (Phase 2) the approval's line says
  whether a message went with it, `Mock booking <id> approved with a message` or `... approved without a
  message` (it was `Mock booking <id> approved`), still once per approval that lands, and the usual text's
  write logs at info `Mock usual invitation saved` or `Mock usual invitation cleared`; neither text is ever
  logged. What the mock keeps besides, in memory for the process: the messages approvals landed with
  (`sentInvitations`) and the caller's coach's `invitationText`. Since 2026-12-12 (Phase 3) a write that
  changes a booking logs one info line, never one for a repeat or for a call that found nothing to do: `Mock
  booking <id> has a new time proposed by the <role>`, `Mock booking <id> moved to its proposed time by the
  <role>`, `Mock booking <id> keeps its time: the proposed one was turned down by the <role>` or `... taken
  back by the <role>`, `Mock notes of booking <id> written` or `... edited`, `Mock notes of booking <id>
  removed`; the read logs at debug `Mock move slots of booking <id> served for N days from <date>`. The notes'
  words are never logged. A refusal logs nothing. What the mock keeps for these, in memory for the process:
  the proposal and the notes on the stored booking, and the three tables `acceptedProposals`,
  `requestedStarts` and `endedProposals`.
- `BookingWriter` calls `BookingRepository`, `BookingsStore.apply` and `reload`, `ChangeTracker.recordChange`,
  `ErrorCenter.report`, and logs under `.coaches`, ids only. At info: `Booking created <id> (requested of coach
  <id>, offer <id>)` (the `CreateFlow` line), `Booking <id> approved with a message` or `Booking <id> approved
  without a message` (since 2026-12-11, Phase 2; `Booking <id> approved` until then; once per approval,
  whether or not a lost race repeated it), `Booking <id> declined`, `Booking <id>
  cancelled by the booker|coach`, `Review posted for booking <id> of coach <id>` (since 2026-12-07, slice Y6a,
  without the stars: a rating is not for the log). The failure lines are the shared types', at warning for an
  `isBookingRefusal` and at error for a fault: `Create failed for booking <clientBookingId>: <error>`
  (`CreateFlow`), and from `WriteGate` `Cancelling booking <id> failed: <error>`, `Approving booking <id> failed:
  <error>`, `Declining booking <id> failed: <error>`, `Reviewing booking <id> failed: <error>`. `CreateFlow`,
  `LostRace` and `LostAnswer` add their own lines for a landed lookup (`Create landed for booking <id> despite
  <error>`), a repeat (`... lost a race; retrying once`) and a read-back (`... outcome unknown (<error>); reading
  back`, `Reading back after <error> on ...`, `... landed despite <error>; nothing to report`). An answer for a
  caller who signed out meanwhile is dropped by `isStillCaller` under the names `Booking request answer`,
  `<Verb> booking <id> answer` and `Review answer`. A note, a name, a review text or a rating is never logged,
  nor, since 2026-12-11 (Phase 2), an approval's message: the line says only whether there was one.
- `BookingWriter`'s writes of a new time and of the notes (2026-12-12, Phase 3) call the same collaborators
  (six of `BookingRepository`'s seven new members, `moveSlots` being a read the writer never makes;
  `booking(id:)` for a read-back; `BookingsStore.apply`, `ChangeTracker.recordChange`, `ErrorCenter.report`)
  and log under
  `.coaches`, ids and sides only. At info, once per write that landed, whether or not a lost race repeated it
  or a read-back settled it: `New time proposed for booking <id> by the booker|coach`, `Booking <id> moved to
  its proposed time`, `Booking <id> keeps its time: the proposed one was turned down`, `Booking <id> keeps its
  time: the proposed one was taken back`, `Notes of booking <id> written` or `... edited`, `Notes of booking
  <id> removed`. At warning, for an answer the other side's accept overtook, in place of the info line:
  `Withdrawal of booking <id>'s new time was overtaken: the other side took it first` and `Approval of booking
  <id> was overtaken: it stands confirmed at its proposed time`. The gate's failure lines name the write:
  `Proposing a new time for booking <id> failed: <error>`, `Accepting the new time of booking <id> failed:
  <error>`, `Declining the new time of booking <id> failed: <error>`, `Withdrawing the new time of booking <id>
  failed: <error>`, `Saving the notes of booking <id> failed: <error>`, `Removing the notes of booking <id>
  failed: <error>`, at warning for an `isBookingRefusal` and at error for a fault, and `LostRace` and
  `LostAnswer` add theirs under the same names. A proposed time is never logged, nor a word of the notes.
- `CoachSideBookingWriter` (2026-12-12, Phase 3) calls the writer it wraps and `CoachSideAnswers.keep(_:at:)`,
  reads `IdentityProvider.currentUserID` and `ChangeTracker.version`, makes no request of its own, reports
  nothing and logs nothing; the line for an answer that was kept is the ledger's
  ([`../State/EGM.md`](../State/EGM.md)).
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
- `SnapshotCoachDoorHints` (2026-12-11) reads and writes one snapshot file per caller through the injected
  `ListSnapshotStore` (a read for each `isCardPutAway`, a write for each `putCardAway`) and makes no request.
  One log line, `.cache` at debug: "Coach door hint stored: the card was put away"; whose answer it is stays
  out of the log.
- Session packs (2026-12-12, Phase 4), the remote side. The seven pack routes are the last rows of the table
  above; their paths are `AppConfig.API.Paths.myPacks`, `coachPacks(coachID:)`, `coachPack(coachID:id:)` and
  its `Approve`, `Decline`, `Cancel` and `Close` in `lily/Config/AppConfig+Packs.swift`
  ([`../../../../Config/EGM.md`](../../../../Config/EGM.md)). Seven codes arrive as errors of their own through
  the shared mapping (`lily/Core/Networking/APIFailureMapping.swift:BackendErrorCode`): `OFFER_HAS_PACKS`
  `.offerHasPacks` (on the save of the caller's coach), `PACK_NOT_FOUND` `.packNotFound`, `PACK_NOT_PENDING`
  `.packNotPending`, `PACK_NOT_ACTIVE` `.packNotActive`, `PACK_EXHAUSTED` `.packExhausted` (on a booking
  request alone), `PACK_ID_REUSED` `.packIDReused` and `TOO_MANY_PACK_REQUESTS` `.tooManyPackRequests`;
  `FORBIDDEN` on a pack route is `.notYourPack`, and the day's cap on pack requests is `.rateLimited(retryAfter:)`
  like the bookings'. Two older bodies carry a pack: a booking request its `packId` when the session is to
  come from one (`lily/Features/Coaches/Models/CoachPayloads.swift:BookingRequestPayload`), and the save of
  the caller's coach each offer's `packs`, with no key for an offer that lists none, so an offer saved without
  packs loses the ones it had (`SaveCoachPayload`, [`../Models/EGM.md`](../Models/EGM.md)).
  `RemotePackRepository` logs one line of its own, at warning under `.network`: `The backend serves no
  /api/me/packs: no packs as the booker|coach`. The client under it has logged that `404` at error before the
  repository reads it as "no packs" (`URLSessionAPIClient`, a known gap recorded in `docs/notes/coaches.md`,
  Phase 4).
- `PackWriter` (2026-12-12, Phase 4) calls `PackRepository` (`request`, `pack(coachID:id:)` for a lookup and a
  read-back, `approve`, `decline`, `cancel`, `close`), `PacksStore.apply` and, after two refusals of a request,
  `PacksStore.reload(as: .booker, quietly: true)`; `ChangeTracker.recordChange()` after a request refused for
  its offer or coach, after one whose outcome nobody learnt and after a write on a pack that is gone (the
  store records the change of a pack it applied itself, [`../State/EGM.md`](../State/EGM.md)); and
  `ErrorCenter.report` for every failure. Log lines under `.coaches`, ids, counts and sides only. At info, once
  per write that landed: `Pack <id> approved`, `Pack <id> declined`, `Pack <id> withdrawn before an answer`,
  `Pack <id> closed by the booker|coach` or `Pack <id> had ended already; nobody closed it`, and `Pack <id> is
  gone; the lists it stood on are read again`. The failure lines are the shared types', at warning for an
  `isPackRefusal` and at error for a fault: `Create failed for pack <clientPackId>: <error>` and the flow's
  other lines for a request (`CreateFlow`, with the pack described as `(<n> sessions of coach <id>, offer
  <id>)`), and from `WriteGate` `Approving pack <id> failed: <error>`, `Declining pack <id> failed: <error>`,
  `Withdrawing pack <id> failed: <error>`, `Closing pack <id> failed: <error>`; `LostRace` and `LostAnswer` add
  theirs under the same names. An answer for a caller who left is dropped under `Pack request answer` or `<Verb>
  pack <id> answer`. A name, an offer's name or a price is never logged.
- `BookingWriter` (2026-12-12, Phase 4) calls one more collaborator, `PacksStore.countSession(_:was:recordedAfter:)`,
  once for every booking it keeps (a request that landed, an answer, a cancel, a review, each write of a new
  time and of the notes, landed or refused with a booking read back), and reads `BookingsStore.booking(id:)`
  and `ChangeTracker.version` before it applies the answer. It makes no request for a pack and logs nothing
  more.
  (Superseded 2026-12-18, the fixes before the merge: `countSession(_:was:sentAfter:recordedAfter:)` is called only
  for a booking the write itself is known to have made so, `PacksStore.listAnswers(as:)` is read as each write is
  sent, and one debug line is new; the item of that date below.)
- `SnapshotPackRequestLedger` (2026-12-12, Phase 4) reads and writes one snapshot file per caller through the
  injected `ListSnapshotStore` (a read for each `request`, `keep` and `settle`, a write for a `keep` that adds
  an entry and a `settle` that removes one), reads `PacksStore.pack(id:)` and makes no request. Log lines:
  `.coaches` at info `Pack request <id> of coach <id> is taken up again under its id` and `Pack <id> no longer
  waits; the next request of coach <id> is a new one`; `.cache` at debug `Pack request <id> kept until it is
  known to have landed` and `Pack request <id> is settled; its id is spent`. What was asked for stays out of
  the log.
- `MockCoachRepository`'s packs (2026-12-12, Phase 4) live in memory with the rest of the world and log under
  `.coaches`: at debug `Mock packs served for the <role>`; at info `Mock pack <id> requested of coach <id>`,
  `Mock pack <id> request replayed`, `Mock pack <id> approved`, `... declined`, `Mock pack <id> withdrawn
  before an answer`, `Mock pack <id> closed by the <role>` and `Mock pack <id> closed: every session of it
  took place`. A read that meets a finished pack writes (it stores the pack closed); no other read does. The
  mock tells nobody: no notice, no push and no conversation row is made here (the mock conversation reads the
  packs through `packs(with:)` when it is read; since 2026-12-13, the corrections round, the mock inbox reads
  the world too and files the notice of a pack request the other person took back, see the item of that date
  below).
- (2026-12-13, the corrections round) `InMemoryCoachCache` keeps the area names in memory with the coaches,
  writes nothing to disk and logs nothing of a name; its two log lines are the ones it had (`.cache` at debug,
  a coach evicted over the limit, the cache cleared with the session), and a name leaves with either. Who
  asks the geocoder and what is logged of that is the view models' (`CoachPageArea`,
  `CoachProfileEditor+Area`, [`../ViewModels/EGM.md`](../ViewModels/EGM.md)). `MockCoachRepository.save`
  logs as before (`.coaches` at info, `Mock coach of user <id> saved (N offers)`; at debug the refusal for an
  account without a display name) and says nothing of the venue or the spot. The mock world itself still
  tells nobody: it makes no notice and no row. What is new is that two other mocks read it on their own
  reads, on the world's clock: `MockInboxRepository` files the notices `MockCoachingNotices` reads off
  `storedBookings`, `storedPacks`, `endedProposals` and `withdrawnAt` (one info line each, under `.inbox`),
  and `MockChatRepository` posts the `expired` and `withdrawn` rows when a conversation is read. Neither
  arrives live, and nothing is filed for the other person. The remote repositories make the requests they
  made; a save without a venue is one `PUT /api/me/coach` whose body has no `locationName` key
  [`lily/Features/Inbox/Implementations/MockInboxRepository.swift:MockInboxRepository.fileCoachingNotices`,
  `lily/Features/Chat/Implementations/MockChatRepository+Bookings.swift:MockChatRepository.addBookingRows(to:)`].
- `BookingWordGate` (2026-12-18, the fixes before the merge) makes no request of its own: for a copy from an earlier
  stay it asks the holder to read, which is one `GET /api/bookings/{id}` by the holder, aloud; a copy of this stay
  costs nothing. It reads `AppStays.current` and writes nothing. Log lines, `.coaches`, ids only: at debug `Booking
  <id> was read before the app's last return; it is read before the word on it`; at warning `Booking <id> is held by
  its screen no more; nothing is written on it` and `Booking <id> was not read since the app's return; nothing is
  written on it`; and from `asksAgain`, at warning, `Booking <id> changed behind its cancel's question: ` followed by
  `the question is put again`, `it moved in time, and the caller is told to look again` or `nothing is left to
  cancel`. The second of those three also reports `AppError.tryAgain` to `ErrorCenter`, the one popup the gate raises.
- `BookingWriter` (2026-12-18, the fixes before the merge) reads `PacksStore.listAnswers(as:)` once as each write is
  sent, calls `PacksStore.countSession(_:was:sentAfter:recordedAfter:)` only for a booking the write itself is known
  to have made so, and keeps `unsettled` in memory. One log line is new, `.cache` at debug, for a booking of a pack it
  does not count: `Booking <id> may not be this write's doing; its pack is left to the next read`. `AnsweredWrite` has
  no effect of its own beyond calling `keep` or `lost`, each once at most per run; `PackWriter` does what it did.
- (2026-12-22, photos) Network: `POST /api/me/coach/photos/uploads`, `POST` and `PUT /api/me/coach/photos` and
  `DELETE /api/me/coach/photos/{id}`, each sent once, with no logging of the remote repository's own. The mock
  writes its stored coach and the mock world's bucket and logs `.coaches` at info: `Mock coach photo added (<n>)`,
  `Mock coach photos ordered`, `Mock coach photo removed (<n>)`; a ticket, a repeat and a removal of a photo that
  is not there log nothing
  [`lily/Features/Coaches/Implementations/MockCoachRepository+Photos.swift:MockCoachRepository.store(_:_:)`].

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root): `RemoteCoachRepositoryTests` (every route, body, refusal
  and fallback over `FakeAPIClient`; the approval's body and the usual text's route, 2026-12-11, Phase 2, are
  in `ApproveInviteRequestTests`, below), `MockCoachFixtureTests` (the plan's world and its ids),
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
  `MockRequestCapsTests`. `CoachesConfigTests.bookingRefusalsAreExpectedAndFaultsAreNot` names the seven refusals
  that say the booking moved (four until 2026-12-12, Phase 3, which added the three of a new time and of the
  notes) and five that do not; no test asks `saysTheBookingMoved` of `.coachNotFound`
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
- The door's hints (2026-12-11), under the same command: `CoachDoorHintsTests`
  (`lilyTests/Coaches/CoachDoorHintsTests.swift`), a new `SnapshotCoachDoorHints` for every call over one
  `InMemoryListSnapshotStore`: `nobodyPutTheCardAwayOnADeviceThatHoldsNothing` (`false` for an account and for
  a guest, and asking saves nothing), `aCardPutAwayStaysAwayForThatCallerAlone` (the answer outlives the object
  that stored it; the one file is `coach-door.u-1.json`; one "Coach door hint stored" line at debug under
  `.cache`, without the user's id), `aGuestsAnswerIsKeptApartFromEveryAccounts` (`coach-door.guest.json`),
  `theHintGoesWithTheSession` (the store's `sessionDidEnd()` forgets an account's and a guest's) and
  `aRunWithoutSnapshotsKeepsNothing` (over `NoOpListSnapshotStore`, as a mock run). The door the composition
  root makes is exercised in a mock run alone
  (`AppNavigationCoachesTests.theAskOpensTheFlowForACallerWhoIsNoCoachAndThePaneForACoach`,
  `lilyTests/Navigation/AppNavigationCoachesTests.swift`): that a real run's hints sit on the session's file
  store is read from `lily/App/AppDependencies+CoachDoors.swift` and pinned by no test. The card put away and
  the row in its place are walked by `LilyCoachesTests.testNotNowPutsTheCardAwayForTheRowUnderTheList`
  (`./scripts/ci.sh ui`), in a mock run too, where the hint is the door's own memory and no file.
- The invitation's two routes (2026-12-11, Phase 2), under `./scripts/ci.sh unit`: `ApproveInviteRequestTests`
  (`lilyTests/Coaches/ApproveInviteRequestTests.swift`, over `FakeAPIClient`).
  `anApprovalCarriesItsMessageAndNoBodyWithoutOne` (three `POST /api/bookings/b1/approve`: the body
  `{"message":"See you at the clubhouse door."}` for a message typed with space around it, no body for none
  and none for a blank one), `anApprovalWithAMessageMapsItsRefusals` (`CONTENT_REJECTED` as `.contentRejected`,
  a `400` under a code the app has no case for as `.bookingActionFailed`, `BOOKING_NOT_PENDING`, `FORBIDDEN` as
  `.notYourBooking`), `theUsualTextIsPutWithItsTextOrWithAnEmptyBody` (three `PUT /api/me/coach/invitation`:
  `{"text":"Bring water and flat shoes."}`, and `{}` for none and for a blank one) and
  `theUsualTextMapsItsRefusalsAndItsFallback` (`CONTENT_REJECTED`, `404 COACH_NOT_FOUND` thrown as
  `.coachNotFound`, a `400` under an unmapped code and a `404` without a body as `.coachUpdateFailed`, no
  connection as `.network`).
- The writer's approval with a message (2026-12-11, Phase 2), under the same command:
  `BookingWriterInvitationTests` (`lilyTests/Coaches/BookingWriterInvitationTests.swift`, over `CoachHarness`,
  `lilyTests/Support/CoachDoubles.swift`). `anApprovalCarriesItsMessageTrimmedAndABlankOneAsNone` (the
  repository is handed the trimmed message, then `nil` for a blank one and for none; one line mentioning
  `Booking r1 approved with a message`, two mentioning `approved without a message`, no line with the
  message's words), `aLostRaceRepeatsTheApprovalWithItsMessage` (the same message handed over twice, one
  "approved" line, no popup), `anApprovalWhoseAnswerWasLostIsReadBack` (one send, one look-up, one `landed
  despite` line), `aMessageTheWordFilterRefusesApprovesNothing` (the popup's `.contentRejected`, no look-up,
  the booking still pending, the change counter at 0, one `Approving booking r1 failed` line at warning and
  none at error; `.contentRejected` is an `isBookingRefusal` and not `saysTheBookingMoved`) and
  `anApprovalOfARequestThatMovedIsReportedAndTheBookingReadBack` (`.bookingNotPending`, one look-up, the
  counter at 1, no "approved" line). The older suites approve through `approve(_:)` and `approve(id:)`, test
  extensions that pass no message (`lilyTests/Support/ApproveInviteDoubles.swift`), so
  `BookingWriterTests`' "approved" fragments still hold. No test sends an approval whose message is over the
  length through the writer: that the fallback it earns is read back like any lost answer is read from the
  code.
- The mock's rules for the message, the usual text and the meeting point (2026-12-11, Phase 2), under the same
  command: `MockInvitationRulesTests` (`lilyTests/Coaches/MockInvitationRulesTests.swift`, a `-mock-coach` world
  on a held clock, `lilyTests/Support/MockCoachWorld.swift`). The message:
  `anApprovalKeepsTheMessageTheCoachSent` (trimmed; a blank one keeps none; no line with its words),
  `aRepeatedApprovalKeepsTheFirstMessage` (a repeat with another message and one with none answer the same
  booking, the first message stands, one "approved" line), `aMessageOverTheLimitApprovesNothing`
  (`.bookingActionFailed` one over `AppConfig.Coaches.invitationLimit`, the booking still pending; a message of
  exactly the limit in emoji is kept, so the count is in code points),
  `anApprovalsRefusalsComeInTheBackendsOrder` (too long is told before `.bookingNotFound`, and a guest's
  `.sessionExpired` before either), `aRefusedApprovalKeepsNoMessage` (`.bookingNotPending` after a decline,
  `.notYourBooking` for the person who booked) and `theSeededInvitationsAreAnswered`. The usual text:
  `theUsualTextIsReadByTheOwnerAlone` (the own coach carries it; the same coach read by id and the list carry
  none, and the read by id still carries the meeting point), `theUsualTextIsSavedTrimmedAndClearedByABlankOne`
  (and by none; no line with its words) and `theUsualTextsRefusals` (over the limit `.coachUpdateFailed` with
  the stored text left, for someone who is no coach too, who is otherwise `.coachNotFound`; a guest
  `.sessionExpired` first; exactly the limit in emoji is saved). The meeting point:
  `aProfileSaveSetsTheMeetingPointAndKeepsTheUsualText` (trimmed, a blank one none, the usual text as it was
  after both saves) and `aRequestTakesTheMeetingPointFromItsCoach` (Marta's on a request made in the run; a
  stored booking keeps its own after its coach saved another). The fixtures:
  `CoachMeetingPointTests.theMockWorldHasMeetingPointsAndAnInvitation`
  (`lilyTests/Coaches/CoachMeetingPointTests.swift`: the caller's own coach has both, Marta, Aylin and Tomasz a
  meeting point, no other coach an invitation, seeded bookings their coach's meeting point, and
  `seededInvitations` Aylin's message under the caller's confirmed session); the model rules the mock stands
  on, in the same suite: `aBookingTakesItsCoachsMeetingPointAtTheRequest` and
  `aSaveKeepsTheUsualInvitationWhichIsSetApart` ([`../Models/EGM.md`](../Models/EGM.md)). What the mock chat
  makes of `invitationMessage(for:)`:
  `MockChatRepositoryBookingRowsTests.aConfirmedSessionsConversationCarriesTheRequestTheApprovalAndTheInvitation`
  (`lilyTests/Chat/MockChatRepositoryBookingRowsTests.swift`). Through the composition root, under
  `-mock-coach`: `CoachShareViewModelTests.theRootMakesTheSheetForTheCallersOwnCoach` reads the own coach's
  `callerMeetingPoint` and `callerInvitation` off the own-coach store. No test saves a draft whose meeting
  point is too long through the mock: the limit is pinned on the draft
  (`CoachMeetingPointTests.theMeetingPointIsHeldToItsLimit`).
- As rendered (2026-12-11, Phase 2), against the mock world, `./scripts/ci.sh ui`: the approval with and
  without a message and the usual text kept for the next one
  (`LilyCoachingTests.testTheCoachApprovesWithThePrefilledInvitation`,
  `testARequestIsApprovedWithoutAMessageFromItsPage` and `testATextOfTheCoachsOwnIsKeptForTheNextInvitation`,
  `lilyUITests/LilyCoachingTests+ApproveInvite.swift`); the fixtures' meeting points on a session's page and a
  coach's page (`LilyCoachBookingTests.testASessionsPageSaysWhereExactlyTheTwoMeetAndSoDoesTheCoachsPage`,
  `lilyUITests/LilyCoachBookingTests+MeetingPoint.swift`) and a meeting point saved through the mock
  (`LilyCoachingTests.testACoachChangesTheMeetingPointAndTheirOwnPageOffersItsQRCode`,
  `lilyUITests/LilyCoachingTests+Share.swift`). Aylin's seeded message in the conversation is asserted by no
  UI test (the walk to that conversation's card,
  `LilyCoachBookingTests.testAConfirmedSessionsCardInTheConversationOpensTheSession`, looks at the card alone).
  The remote repositories are not rendered: UI tests run against the mock.
- The routes of a new time and of the notes (2026-12-12, Phase 3), under `./scripts/ci.sh unit`:
  `SessionChangeRequestTests` (`lilyTests/Coaches/SessionChangeRequestTests.swift`, over `FakeAPIClient`).
  `aNewTimeAndItsAnswersUseTheirRoutes` (`POST /api/bookings/b1/proposal` with a `ProposeTimePayload`, the
  accept and the decline with `{"proposalId":"p1"}` and `p2`, `DELETE /api/bookings/b1/proposal` with no body,
  no query on any), `anAnswerThatNamesNoProposalSendsNoBody` (both answers; `ProposalAnswerPayload(proposalID:
  nil)` is `nil`), `theNotesArePutTrimmedAndWithoutABlankHomework` (two `PUT /api/bookings/b1/notes`: both
  parts trimmed, and `{"summary": ...}` alone for a blank homework),
  `theRemovalOfTheNotesAndTheMoveSlotsUseTheirRoutes` (`DELETE /api/bookings/b1/notes` with no body and no
  query; `GET /api/bookings/b1/slots` with `from=2026-12-08` and `days=7`),
  `theRemovalAndTheMoveSlotsMapTheirRefusals` (`FORBIDDEN` as `.notYourBooking` and `BOOKING_NOT_FOUND` on
  both, `TRY_AGAIN` on the removal, a `400` on the read as `.bookingsUnavailable`, a `500` as
  `.bookingActionFailed` and `.bookingsUnavailable`, no connection as `.network`),
  `aNewTimesRefusalsBecomeTheirErrors` (nine codes on `propose`, `PROPOSAL_EXISTS`, `SLOT_UNAVAILABLE`,
  `BOOKING_STARTED`, `BOOKING_NOT_ACTIVE`, `TRY_AGAIN`, `BOOKING_NOT_FOUND`, `FORBIDDEN`, `VALIDATION_FAILED`
  as the fallback and `ACCOUNT_SUSPENDED`), `theAnswersMapTheirRefusals` (`PROPOSAL_NOT_FOUND` on an accept
  and on a decline that names a proposal, `BOOKING_STARTED`, `BOOKING_NOT_ACTIVE`, `FORBIDDEN` on all three,
  `BOOKING_NOT_FOUND`), `theNotesMapTheirRefusals` (`BOOKING_NOT_ENDED`, `BOOKING_NOT_ACTIVE`,
  `CONTENT_REJECTED`, `VALIDATION_FAILED` as the fallback, `FORBIDDEN`) and
  `everyRouteFallsBackToTheBookingsOwnFailure` (a `500` on the five writes it sends, no connection as
  `.network`). The three new codes and their copy: `CoachesConfigTests.aNewTimeAndTheNotesHaveTheirOwnRefusalCopy`.
  `CoachesConfigTests.theRoutesAreThePlans` does not ask the five new path builders; they are pinned through
  the requests above.
- The writer's new time (2026-12-12, Phase 3), under the same command: `BookingWriterProposalTests`
  (`lilyTests/Coaches/BookingWriterProposalTests.swift`, over `CoachHarness` and `FakeBookingRepository`,
  whose session changes are in `lilyTests/Support/SessionChangeDoubles.swift`).
  `aProposalLandsInTheCallersBookingsAndIsLogged` (the session keeps its time, the caller's bookings hold
  the proposal, the counter at 1, one `New time proposed for booking b1 by the booker` line),
  `theCoachsProposalTellsTheSiblings` (nothing in the caller's bookings, the counter at 1, `... by the
  coach`), `aProposalThatLostARaceIsSentAgainOnce` (two sends, one `lost a race` line, no popup),
  `aProposalWhoseAnswerWasLostIsReadOffTheBooking` (landed after `.network` with one `landed despite` line and
  the "New time proposed" line once; a second one that did not land is reported and logs none),
  `anotherSidesProposalIsNotTakenForTheCallersOwn`, `aRefusedProposalIsReportedAndOnlyNewsOfTheBookingIsReadBack`
  (`.proposalExists`: one look-up, the standing proposal in the caller's bookings, one `Proposing a new time
  for booking b1 failed` line at warning and none at error; `.slotUnavailable`: no further look-up, the
  counter unmoved), `anAcceptedTimeMovesTheSessionInTheCallersBookings` (the list reorders by the new start;
  one `Booking b1 moved to its proposed time` line), `acceptingATimeProposedForARequestApprovesIt`,
  `anAcceptWhoseAnswerWasLostIsReadOffTheBooking`, `anAcceptWithNothingLeftToAcceptShowsTheBookingAsItStands`
  (`.proposalNotFound`: one look-up, the booking without a proposal kept, one `Accepting the new time of
  booking b1 failed` line at warning, no "moved" line), `aDeclineAndAWithdrawalLeaveTheBookingAtItsTime`
  (the two info lines, by `keeps its time` with `turned down` and with `taken back`),
  `aLostDeclineOrWithdrawalIsSettledByTheBooking` and `aGuestProposesAndAnswersNothing` (the six new writes
  for a guest: nothing sent, nothing looked up, no popup).
- What the writer makes of an answer that does not say what the screen expected (2026-12-12, Phase 3):
  `BookingWriterStaleAnswerTests` (`lilyTests/Coaches/BookingWriterStaleAnswerTests.swift`).
  `aProposalSentAgainAfterItLandedUnseenIsTheOneThatStands` (`.proposalExists` with exactly this proposal
  standing: the booking is answered, no popup, one look-up, one `Proposing a new time for booking b1 landed
  despite` line, one "New time proposed" line, nothing at error), `aProposalThatStandsInTheWayIsStillARefusal`
  (the caller's own for another start and the other side's for this one: both reported, two `Proposing a new
  time for ... failed` lines at warning, no "New time proposed" line), `onlyAProposalIsJudgedAsItsOwnRepeat`
  (`.proposalExists` on a decline stays a refusal though the booking read back has no proposal),
  `anAnswerNamesTheProposalItsCallerSaw` (the fake's `namedProposalIDs` are `p1` and `p2`; a withdrawal names
  none), `anAcceptOfAProposalThatWasReplacedMovesNothing` and
  `aDeclineOfAProposalThatWasReplacedTurnsNothingDown` (`.proposalNotFound` reported, the stored booking
  unchanged, the proposal that stands in the caller's bookings, no "moved" and no "turned down" line),
  `aWithdrawalTheAcceptOvertookAnswersTheSessionWhereItMoved` (the answer is the booking at the proposed
  start, no popup, one warning mentioning `Withdrawal of booking b1` and `overtaken`, no `taken back` line),
  `aLostWithdrawalTheAcceptOvertookIsJudgedTheSame` (after `.network` and one look-up),
  `anApprovalTheAcceptOvertookIsNotLoggedAsAnApprovalWithAMessage` (one warning mentioning `Approval of
  booking r1` and `overtaken`, no `approved with a message` line, no line with the message's words) and
  `anApprovalAtTheRequestsOwnTimeIsLoggedAsOne`.
- The writer's notes (2026-12-12, Phase 3): `BookingWriterNotesTests`
  (`lilyTests/Coaches/BookingWriterNotesTests.swift`). `theNotesAreSavedTrimmedAndTheSiblingsAreTold` (the
  counter at 1, nothing in the caller's bookings, one `Notes of booking c1 written` line),
  `anEditIsLoggedAsOneAndTheWordsNeverAre` (one `... edited` line beside the one `... written`, `writtenAt`
  kept, no line with a word of the notes), `aSaveThatLostARaceIsSentAgainOnce`,
  `aSaveWhoseAnswerWasLostIsReadOffTheBooking`, `earlierNotesAreNotTakenForTheEdit`,
  `aRefusedSaveIsReportedAndOnlyNewsOfTheBookingIsReadBack` (`.bookingNotEnded`: one look-up, the counter at
  1, one `Saving the notes of booking c1 failed` line at warning; `.contentRejected`: no further look-up, the
  counter unmoved, nothing at error), `theNotesAreRemovedAndTheSiblingsAreTold` (one change for each write,
  one `Notes of booking c1 removed` line), `aRemovalIsRepeatedReadBackAndReportedAsEveryWriteIs` (a lost race
  and a lost answer on one removal, `Removing the notes of booking c1 landed despite`; `.notYourBooking`: one
  `Removing the notes of booking c2 failed` line at warning) and
  `theNewRefusalsAreExpectedAndSayTheBookingMoved` (the three new refusals are `isBookingRefusal` and
  `saysTheBookingMoved`; `.slotUnavailable` is the first and not the second). No test sends a decline or a
  withdrawal that the backend refuses for a reason other than the ones above, and none asserts the gate's
  `Declining the new time of` or `Withdrawing the new time of` failure lines by fragment.
- The writer that keeps the coach's side (2026-12-12, Phase 3): `CoachSideAnswersTests`
  (`lilyTests/Coaches/CoachSideAnswersTests.swift`, over `CoachingDashboardHarness`, whose `screensWriter` is
  a `CoachSideBookingWriter` over the harness's writer and a `CoachAnswerLedger`,
  `lilyTests/Support/CoachingHarness.swift`). `theScreensWriterKeepsWhatItAnswersForTheCoachsSideAlone` (an
  approval of a booking the caller coaches is kept; a cancel of one the caller booked is not, and the
  caller's bookings took it; a refused cancel keeps nothing new) is the one test of the class by itself; the
  suite's other three pin the ledger and the pane ([`../State/EGM.md`](../State/EGM.md),
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)), `anAnswerAtAnotherStartStandsWhereThatStartBelongs` going
  through `screensWriter.acceptProposal`. That `request` and `review` keep nothing, and that the version
  handed over is the counter's after the write, are read from the code; no test asserts either directly.
- The mock's rules for proposing a new time (2026-12-12, Phase 3), under the same command, on a held clock
  (`lilyTests/Support/MockCoachWorld.swift`, one world for the booker and one under `-mock-coach`):
  `MockProposalRulesTests` (`lilyTests/Coaches/MockProposalRulesTests.swift`).
  `theBookerOfAConfirmedSessionProposesAndTheTimeIsHeld` (the proposal's side, length, id shape and
  `createdAt`; the proposed hour and the half hours that run into it read taken on the coach's slots while
  the session holds its own; one line mentioning `new time proposed by the booker`),
  `aMoveByHalfAnHourIsNotStoppedByTheBookingsOwnHalfHours`, `aStartThatCannotBeHadIsUnavailable` (held by
  someone else, running into a held half hour, outside the hours: `.slotUnavailable` and no proposal left
  behind; a start half an hour ahead, too soon for a fresh request, is taken),
  `aPausedCoachStillMovesTheSessionsTheyHave`, `aStartTheValidationRefusesIsTheRoutesFallback` (off the grid
  by ten minutes and by a second, not ahead, beyond the horizon, the start the session has),
  `theRefusalsComeInTheBackendsOrder` (a stranger, the booker of a request, a second proposal and a cancelled
  booking are each said before the start is judged; a guest first),
  `theCalendarIsAskedLastAndTheCoachsStandingBeforeTheGrid` (off the grid before a hold; a coach who is gone `.slotUnavailable` on the grid or off it; no new time at
  all `.bookingActionFailed` whoever the coach is), `aBookingWhoseStartPassedTakesNoProposal` (declined and
  expired `.bookingNotActive`, started `.bookingStarted`), `aSecondProposalIsRefusedUntilTheFirstIsGone` (the
  refused start is not held; a proposal whose start passed is left out of a read and leaves room) and
  `theSlotsAndTheScheduleCountTheProposedHalfHours` (Felix's seeded proposal on everyone's slots, and his
  session listed with its proposal in the schedule of the week that holds its own start). No test asks the
  mock's `schedule` for a range that holds the proposed start alone: that such a booking is listed is pinned
  on the model's rule, `BookingProposalRulesTests.aStandingProposalHoldsItsHalfHoursBesideTheBookingsOwn`
  (`lilyTests/Coaches/BookingProposalRulesTests.swift`, [`../Models/EGM.md`](../Models/EGM.md)).
- The mock's rules for answering one (2026-12-12, Phase 3): `MockProposalAnswerTests`
  (`lilyTests/Coaches/MockProposalAnswerTests.swift`): `theOtherSideAcceptsAndTheSessionMoves` (the old hour
  free, the new one the session's, the approval's `answeredAt` kept, a repeat answered again, Marta's count
  unmoved, one line mentioning `moved to its proposed time by the booker`),
  `acceptingATimeProposedForARequestApprovesIt` (`answeredAt` the clock's, the coach's count up by one, the
  hour that was asked for free), `eachSideDoesItsOwnPartOfAProposal` (`.notYourBooking` four ways),
  `anAcceptIsRefusedByHowTheBookingAndTheProposalStand` (`.proposalNotFound` with none, `.bookingNotFound`,
  `.bookingStarted` for the booking's start and for the proposed one, `.bookingNotActive` after a cancel, a
  guest), `aDeclineAndAWithdrawalKeepTheTimeAndFreeTheProposedOne` (repeats answered again, whoever asks; the
  lines mentioning `turned down by the booker` and `taken back by the coach`),
  `theCoachDeclinesTheClientsProposalAndProposesAnother`, `anAnswerOrACancelOfTheBookingTakesAStandingProposalWithIt`
  (an approval at the time that was asked for, a decline and a cancel, each freeing the proposed hour) and
  `anExpiredRequestHoldsNeitherItsTimeNorTheProposedOne`. An answer that names its proposal:
  `MockProposalNamedAnswerTests` (`lilyTests/Coaches/MockProposalNamedAnswerTests.swift`):
  `anAnswerThatNamesTheProposalThatStandsLands`, `anAnswerThatNamesAProposalThatWasReplacedMovesNothing`
  (`.proposalNotFound` for the accept and the decline, no `EndedProposal` noted, no line logged, and the one
  that stands taken by its own id), `anAnswerThatNamesNoProposalAnswersWhicheverWaits`,
  `aRepeatOfAnAcceptIsOfTheProposalThatWasTaken`, `whoseAnswerItIsComesBeforeWhichProposalItNames`,
  `aProposalThatLapsedIsAnsweredAgainAndToldToNobody` and
  `aRequestReplayedAfterItsSessionMovedIsStillThatRequest` (the replay answers the moved booking; the same
  id at the new start is `.bookingAlreadyRequested`). That an approval, a decline or a cancel which takes a
  proposal with it notes no `EndedProposal` is pinned from the chat mock's side,
  `MockProposalEndingRowsTests.aProposalThatWentWithTheBookingBeforeTheFirstReadIsNotTold`
  (`lilyTests/Chat/MockProposalEndingRowsTests.swift`), which names it a known gap of the mock. No test
  repeats an approval of a request the booker confirmed by an accept against the mock itself; the writer's
  side of it is `BookingWriterStaleAnswerTests`, above, over the fake.
- The mock's notes and its move slots (2026-12-12, Phase 3): `MockNotesRulesTests`
  (`lilyTests/Coaches/MockNotesRulesTests.swift`): `theCoachWritesTheNotesOfAFinishedSession` (trimmed, read
  back by `booking(id:)` and in the coach's list, one line mentioning `notes of booking` and `written`, no
  line with a word of them), `anEditReplacesBothPartsAndKeepsWhenTheyWereWritten`,
  `thePersonWhoBookedReadsTheNotes`, `notesWaitForTheSessionsEnd` (`.bookingNotEnded` a minute before the end,
  saved at it), `theRefusalsComeInTheBackendsOrder` (an empty summary is `.bookingActionFailed` for five
  bookings of every standing and for the booker; then `.bookingNotFound`, `.notYourBooking`,
  `.bookingNotEnded`, `.bookingNotActive` for a request and for a cancelled session; a guest first),
  `notesForSomeoneWhoseAccountIsGoneAreRefused` (`.bookingNotActive`, said before the session's end is
  asked), `aSaveOfTheSameTwoTextsIsNoEdit`, `theCoachRemovesTheNotes` (a repeat answers the bare booking,
  one line mentioning `removed`, and notes written afterwards are first notes), `onlyTheCoachRemovesTheNotes`
  (a session still ahead with no notes is answered as it is) and `notesOverTheirLengthAreTheRoutesFallback`
  (one over each limit refused, exactly the limits in emoji saved). `MockMoveSlotsTests`
  (`lilyTests/Coaches/MockMoveSlotsTests.swift`): `theBookingsOwnHalfHoursAreFreeAndTheStartItHasIsNoNewTime`
  (and what the read offers, a proposal takes), `otherBookingsAndTheirProposalsAreTaken`,
  `theBookingsOwnStandingProposalIsTaken`, `aPausedCoachsHoursCount`, `theStartsAreForTheBookingsOwnLength`,
  `noLeadIsOwedAndOnlyAStartAheadInsideTheHorizonIsFree`, `aBookingThatCanNoLongerMoveHasNowhereToGo` and
  `theReadIsTheBookingsTwoPartiesAlone` (`.bookingNotFound`, `.bookingsUnavailable` for 0 and 15 days, a
  guest). The calendar's two questions the mock asks are pinned on the value in
  `lilyTests/Coaches/SlotCalendarNewTimeTests.swift` ([`../Models/EGM.md`](../Models/EGM.md)). No test asks
  the mock's `moveSlots` for a booking whose coach is no longer stored.
- The fixtures (2026-12-12, Phase 3): `MockSessionChangeFixtureTests`
  (`lilyTests/Coaches/MockSessionChangeFixtureTests.swift`): `theCallerHasANewTimeToAnswer` (Marta's session
  and proposal to the hour, the one thing to answer, the session with Aylin still the next),
  `theCallerHasAFinishedSessionWithNotes` (reviewed, its notes written two hours after its end, the only
  booking with notes, Marta's rating unmoved), `theCoachHasANewTimeToAnswerAndASessionToWriteUp` (the six
  bookings of the coach's side in order, Felix's proposal, no notes on any, two sessions notes can be
  written for, the own coach's count at 4) and `theNewBookingsHoldWheneverTheWorldStarts` (nine starts, the
  two nights the clocks change in Berlin among them: each proposed start is one its coach's calendar could
  give the booking, and Felix's session stands outside the week that holds today for a week that begins on
  either day). The older suites follow: `MockCoachFixtureTests.theCallersBookingsAreThePlansThree` counts
  five bookings in the backend's order and `withTheLaunchArgumentTheCallerIsACoachWithRequestsWaiting` six
  on the coach's side with a session count of 4, `theWorldHoldsWheneverItStarts` the same two counts;
  `MockRequestCapsTests.theWorldAnswersTheOtherMocks` counts four requests between the caller and Marta.
- As rendered (2026-12-12, Phase 3), against the mock world, `./scripts/ci.sh ui`: Marta's seeded proposal
  accepted and declined on the session's page and a session moved by half an hour over its own time
  (`LilyCoachBookingTests.testACoachsProposedTimeIsAcceptedOnTheSessionsPageWhichThenShowsIt`,
  `testACoachsProposedTimeIsDeclinedAfterAQuestionAndTheSessionKeepsItsTime`,
  `testTheNextSessionIsMovedByHalfAnHourOverItsOwnTime`, `lilyUITests/LilyCoachBookingTests+NewTime.swift`);
  the coach's proposal for Mia's session and its withdrawal
  (`LilyCoachingTests.testTheCoachProposesANewTimeFromASessionsPageAndWaitsForTheAnswer`,
  `lilyUITests/LilyCoachingTests+NewTime.swift`); the seeded notes read by the person who booked
  (`LilyCoachBookingTests.testAFinishedSessionsPageShowsTheCoachsNotesAndHomework`,
  `lilyUITests/LilyCoachBookingTests+Notes.swift`); notes written, edited and removed through the mock
  (`LilyCoachingTests.testTheCoachWritesTheNotesOfAFinishedSessionAndEditsThem`,
  `testTheCoachRemovesTheNotesAfterTheQuestionAndTheInvitationStandsAgain`,
  `lilyUITests/LilyCoachingTests+Notes.swift`); and Piotr's two finished lessons under "Recent sessions"
  (`LilyCoachingTests.testTheCoachOpensAFinishedSessionFromRecentSessions`,
  `lilyUITests/LilyCoachingTests+Recent.swift`). No UI test walks a refused save of notes, a refused
  proposal's popup over the page of starts, an answer to a proposal that was replaced, or a withdrawal the
  other side's accept overtook: the mock run has no second actor. The remote repository's seven routes are
  not rendered.
- Session packs (2026-12-12, Phase 4), under `./scripts/ci.sh unit`, in `lilyTests/Coaches/` unless named
  otherwise. Nothing below was run after the review fixes of 2026-12-12 evening: the simulator service was lost
  system-wide (`docs/notes/build-test-and-simulator.md`, same date), the tree compiles for all three targets
  and lints, and the unit and UI numbers are owed after a reboot.
  The routes, `PackRoutesTests` over `FakeAPIClient`: `aRequestIsPostedToTheCoachWithThePackAsSeen`,
  `theListsAskForOneSideAndReadThePacksKey`, `onePackAndTheFourWritesAreUnderTheCoachsPath`,
  `aBackendWithoutPacksHoldsNone` and `onlyAMissingListRouteReadsAsNoPacks` (the list's `404` without a known
  code is an empty list; the same under the one pack or a write is that route's failure),
  `theDaysCapOnRequestsIsAThrottleWithItsWait`, `thePackCodesBecomeTheirOwnErrors`,
  `theWrongSideIsToldItIsTheOtherSides` (`FORBIDDEN` as `.notYourPack`), `eachRouteHasItsFallback` and
  `aSessionFromAPackIsAskedOnTheBookingsRoute` (`packId` in the booking request's body). The codes and the
  copy: `PackRefusalCopyTests` (`theSevenCodesBecomeTheirErrorsOnAnyRoute`, `thePathsAreTheContracts`,
  `eachPackRefusalSaysWhatHappened`, `theOfferRefusalSaysWhatHoldsTheOffer`,
  `theOtherSidesWriteHasThePacksOwnWords`, `whatReadsAsABookingDoesKeepsItsWords`,
  `theCapOfWaitingRequestsIsNamedFromTheConfiguration`, `noPackErrorReadsTheGenericCopy`).
  The writer, `PackWriterTests` over `PackHarness` and `FakePackRepository`
  (`lilyTests/Support/PackDoubles.swift`, `PackSamples.swift`): `aRequestLandsInTheCallersPacksAndIsLogged`,
  `aRequestThatLostARaceIsSentAgainOnce`, `aRequestWhoseAnswerWasLostIsLookedUp`,
  `anotherPersonsPackUnderTheIdIsNotOurs`, `aPackTheOfferNoLongerListsIsReportedAndInvalidatesTheCoach`,
  `aReusedIdAndTheCapAreReportedAndThePacksAreReadAgain`, `aGuestWritesNothing`,
  `theCoachApprovesOneRequestAndDeclinesAnother`, `theAskerWithdrawsARequestAndClosesAPack`,
  `theCoachClosesAPackToo`, `aWriteThatLostARaceIsRepeatedOnce`, `aLostAnswerIsSettledByThePackReadBack`,
  `aReadBackThatFailsKeepsTheFailure`, `aRefusalAStaleScreenEarnedIsReadBackAndShown` and
  `packRefusalsAreExpectedAndFaultsAreNot`; and `PackWriterOutcomeTests`:
  `aRequestThatLosesTheRaceTwiceIsTold`, `aWriteThatLosesTheRaceTwiceIsTold`,
  `aRequestWhoseOutcomeNobodyLearntRecordsAChange`, `theDaysCapIsAToldRefusal`,
  `aFailedReadAfterARefusalLeavesTheRefusalOnThePopup` (the quiet reload),
  `aPackThatIsGoneIsToldAndTheListsReadAgain`, `theOtherSidesWriteIsToldAndChangesNothing` and `aPackThatHadEndedByItselfIsNotLoggedAsClosedByTheCaller`.
  The ledger, `PackRequestRepeatTests`: `aRepeatOnANewSheetFindsTheStoredPackUnderTheIdTheDeviceKept`,
  `anotherPackAnotherPriceAnotherLengthAndAnotherCallerGetIdsOfTheirOwn`,
  `theIdOutlivesItsSheetAndGoesWithTheSession`, `theIdIsKeptOnlyWhileItsRequestMayStillWait` and
  `aRepeatThatFindsTheEarlierRequestEndedAsksAnew`; that the composition root keeps the ids with the session's
  snapshots, `AppDependenciesPlayerPackTests.thePackRequestIdsLiveWithTheSessionsSnapshots`
  (`lilyTests/App/`).
  The booking writer's part, `BookingWriterPackTests` (`theRequestCarriesItsPackToTheBoundary`,
  `aPackThatCannotGiveTheSessionIsReportedAndThePacksGoStale`,
  `theLoserOfARaceForTheLastSessionIsToldThereIsNoneLeft`, `thePacksRefusalsOfASessionAreExpected`,
  `theSharedFrameAnswersOnlyAWriteThatLanded`, the one test that names `AnsweredWrite`'s rule) and
  `BookingWriterPackCountTests` (`aSessionAskedFromAPackIsOneFewerLeftAtOnce`,
  `aChangeMadeElsewhereStillEarnsARead`, `aSessionTheListsReadWhileTheRequestWasOutIsNotCountedTwice`,
  `aCancelledSessionIsBackInThePack`, `theCoachsAnswersMoveTheClientsPack`,
  `aRefusedWriteThatReadTheBookingBackMovesTheCountToo`,
  `aSessionOfNoPackTheSideHoldsLeavesThePacksToTheirNextRead`, `aSessionCountsAsTheBackendCountsIt`); the
  older `BookingWriterTests` and the Phase 3 suites run the same writes through the frame and pin that it
  moved unchanged.
  The mock, on the held clock of `lilyTests/Support/MockCoachWorld.swift`. `MockPackRulesTests`:
  `aRequestIsPendingAndListedFirst`, `aRepeatAnswersTheStoredPackAndAReuseIsRefused`,
  `aRequestIsRefusedForWhoOrWhatItNames`, `aPackIsNotAskedOfOneselfOrOfACoachWhoPaused`,
  `atMostThreeRequestsWaitAtOnce`, `theCoachAnswersARequestOnce`,
  `aDeclinedRequestIsOverAndTheAnswerIsTheCoachsAlone`, `theAskerWithdrawsARequestThatWaits`,
  `eitherSideClosesAnApprovedPackAndItsSessionsStay`, `aPackIsItsTwoPartiesAlone`,
  `whatEndedIsKeptForItsTimeAndIsNoneAfterIt` and `theConversationOfTwoReadsTheirPacks` (`packs(with:)`).
  `MockPackBackendRulesTests`: `atMostFiveRequestsAreMadeWithinADay`, `theWaitingCapIsJudgedBeforeTheDays`,
  `aPackWhoseEverySessionTookPlaceIsClosedByTheReadThatMeetsIt`, `aListClosesTheFinishedPacksItMeets`,
  `aLapsedRequestsIdIsFreeAgain` and `packsOfOneInstantAreListedInTheOrderOfTheirIds`. `MockPackSessionTests`:
  `aSessionTakenFromThePackIsOneFewerLeft`, `aSessionThatDoesNotStandIsBackInThePack`,
  `aSessionTheCoachCancelsIsBackInTheClientsPack`, `aSessionIsTakenOnlyFromTheCallersApprovedPackOfThatOffer`,
  `aSessionOfAnotherLengthThanThePacksIsRefusedAsAnOfferThatChanged`, `aPackWithNothingLeftTakesNoSession`,
  `theSameIdWithAnotherPackIsAReuse`, `twoRequestsRacingForTheLastSessionCannotBothTakeIt` and
  `aCloseThatOvertakesARequestIsToldAtOnce`. `MockOfferPacksTests`:
  `packsAreSavedWithTheCoachAndReadByEveryone`, `packsTheBackendWouldRefuseAreTheRoutesFallback`,
  `anOfferALivePackNamesIsNeitherRemovedNorRetimed`, `anOfferIsFreeOnceItsPacksHaveEnded`,
  `aPackHoldsItsOfferUntilEveryOneOfItsSessionsHasStarted` and `theRefusalNamesWhatToDoFirst`. The fixtures,
  `MockPackFixtureTests`: `theOffersListThePlansPacks`, `theCallerHoldsAnApprovedPackAndARequestThatWaits`,
  `threeOfTheCallersSessionsWereTakenFromThePack`,
  `withTheLaunchArgumentTheCoachHasARequestToAnswerAndAPackRunning`,
  `withoutTheLaunchArgumentThereIsNoCoachsSide` and `thePacksHoldWheneverTheWorldStarts`.
  Through the composition root (`lilyTests/App/`): `AppDependenciesPackTests`
  (`mockEventsPutOneWorldBehindThePacksAndTheDefaultTheBackend`,
  `aSessionBookedFromAPackIsOneFewerLeftInTheStore`, `aPackAskedForThroughTheWriterStandsInTheStoreAtOnce`,
  `theCoachAnswersARequestOnTheirSideOfTheStore`, `twoSessionsRacingForTheLastOneEndInOneBooking`,
  `signingOutClearsThePacks`) and
  `AppDependenciesCoachPackTests.anOfferALivePackNamesIsNeitherRetimedNorRemovedAndThePopupSaysWhy`.
  Not pinned by a test, as far as the suites' names say: `AnsweredWrite` apart from the two writers that run
  in it, the ledger's four log lines, the mock's log lines, and the warning `RemotePackRepository` logs for a
  backend without packs (the tests assert the empty list).
- As rendered (2026-12-12, Phase 4), against the mock world, `./scripts/ci.sh ui`, each a file of an existing
  class: the caller's approved pack and a session booked from it, and a request withdrawn
  (`LilyCoachBookingTests.testMyPacksShowsTheApprovedPackAndASessionBookedFromItSaysSo`,
  `testARequestForAPackIsWithdrawnAfterTheQuestion`, `lilyUITests/LilyCoachBookingTests+Packs.swift`); a pack
  of ten asked of Marta (`LilyCoachesTests.testAPlayerAsksForAPackOfTenAndItWaitsUnderMyPacks`,
  `lilyUITests/LilyCoachesTests+Packs.swift`); Piotr's request approved, Mia's pack closed and a pack added to
  the caller's offer (`LilyCoachingTests.testTheCoachApprovesAPackRequestAndTheCountFollows`,
  `testAClientsPackStandsUnderPacksAndIsClosedAfterTheQuestion`,
  `testTheCoachAddsAPackToAnOfferAndSeesItOnTheirPage`, `lilyUITests/LilyCoachingTests+Packs.swift`). No UI
  test walks Close on the player's side, a spent pack, a refused pack write's popup, the day's cap or two
  sessions racing for the last one: the mock run has no second actor. The remote repository's seven routes
  are not rendered.
- (2026-12-13, the corrections round) Under the same command, in `lilyTests/Coaches` unless a folder is named;
  this entry names the suites and claims no run (the numbers are the notes' to carry,
  `docs/notes/coaches.md`, 2026-12-13).
  - The mock's place rule: `MockCoachVenueTests` (`theWorldsCoachWithoutAVenueIsFoundByHisAreaAndBooked`: no
    `locationName`, the spot 52.54 / 13.41 equal to itself rounded, found around it, a request that takes
    the spot and no venue and says "Place to be agreed"; `everyOtherCoachOfTheWorldHasAVenue`, no seeded
    session of the caller being with Jonas; `aSaveNeedsTheAreaAndTakesTheVenueOrNone`: a save without a venue
    stored coarse and without the meeting point typed beside it, a venue named later over that spot waiting
    for its own, a save with a venue keeping the name, the meeting point and the spot as it came, a draft
    without a spot refused). `MockCoachFixtureTests.theListIsThePlansSixCoaches` reads the six venues, `nil`
    for Jonas, and his spot; `MockCoachRepositoryTests.theListIsNearestFirstAndNarrowsBySport` finds him by
    his area, second from a spot beside it.
  - The remote side: `RemoteCoachVenueTests` (`aSaveWithoutAVenueSendsTheSpotAndNoPlaceName`,
    `aSaveWithAVenueSendsItsNameAndItsMeetingPoint`, `theListKeepsACoachWithoutAVenue`), over the samples in
    `lilyTests/Support/CoachVenueSamples.swift`; `MyCoachStoreTests.aLostAnswerOfASaveWithoutAVenueIsRecognisedAsLanded`
    for the answer read back at the coarser spot ([`../State/EGM.md`](../State/EGM.md)).
  - The cache's area names: `CoachPageAreaTests.theCacheKeepsANameWithItsCoachAndForItsSpot` (a coach the
    cache does not hold keeps no name, another spot reads none, the name leaves with the coach,
    `NoOpCoachCache` keeps none) and `theAreaIsNamedOncePerPageAndKeptWithTheCachedCoach`. The names'
    eviction over the limit is not pinned apart from the coach's.
  - The lapse and what the other mocks read: `MockLapseRulesTests`
    (`aRequestReadsExpiredToBothSidesFromTheSecondItsStartPasses`, `aLapsedRequestIsNeitherAnsweredNorCalledOff`,
    `theLapseHoldsHoweverLateItIsRead`); the notices in `MockCoachingNoticesTests` (`lilyTests/Inbox`), the
    rows in `MockChatRepositoryLapseRowTests` and `MockWithdrawnRequestTests` (`lilyTests/Chat`).
  - UI, each a file of an existing class: `LilyCoachBookingTests.testACoachWithoutAVenueIsFoundWithADistanceBookedAndOffersNoWayThere`
    (`lilyUITests/LilyCoachBookingTests+Venue.swift`, Jonas from Find to a request) and
    `LilyCoachingTests.testTheFlowIsFinishedWithoutAVenueAndTheLastLookSaysSo`
    (`lilyUITests/LilyCoachingTests+Venue.swift`, the mock's save without a venue). No UI test walks a save
    refused for a venue without a spot of its own against the mock, and the remote repositories are not
    rendered. The suites were read, not executed, in this documentation pass.
- (2026-12-18, the fixes before the merge) Under `./scripts/ci.sh unit`; the suites were read, not executed, in this
  documentation pass, and the run is the merge gate of 2026-12-18.
  - `BookingWordGate`: `BookingWordGateTests` (`lilyTests/Coaches`, the gate over a holder of the test's own and a
    `SpyLogger`): `aCopyOfThisStayIsJudgedAsItIsHeldAndNothingIsRead`,
    `aCopyFromBeforeTheAppWasAwayIsReadOnceAndJudgedAsItThenStands`, `aCopyThatCouldNotBeReadIsNotWrittenOn`,
    `aBookingTheScreenHoldsNoMoreIsNotWrittenOn`, `aWordAboutAProposalIsHeldAgainstTheProposal` and
    `aCancelsQuestionIsPutAgainOnlyWhereItsWordsChange`. Through the three screens that hold a booking:
    `SessionPageReturnTests`, `SessionPageWordTests`, `SessionPageCancelQuestionTests`
    (`aSessionMovedBehindItsQuestionIsToldAndNotAskedAboutAgain`), `MySessionsCancelQuestionTests` (the same name, and
    `aCancelOnACopyFromBeforeTheAppWasAwayReadsTheBookingFirst`) and `CoachingDashboardWordTests`
    ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). Since the same day, after the last review:
    `aCopyReadAfterTheWordIsNoOlderThanTheWordWhereverTheSceneWentMeanwhile` and
    `aCopyTheScreenWasHandedIsReadBeforeAWordOnIt`, and through the session's page `SessionPageOpenerCopyTests`.
  - `AnsweredWrite`: `BookingWriterPackTests.theSharedFrameAnswersOnlyAWriteThatLanded`, re-pinned: what the frame
    keeps is called the write's own only when the write's own sending answered it and it shows what the write meant, a
    thing answered as someone else left it is kept and answered without that word, and `lost` is told only after a
    failure that says nothing of the outcome.
  - `BookingWriter` and the packs: `BookingWriterPackReplayTests`
    (`aRequestAnsweredAgainAfterThePacksWereReadIsNotCountedTwice`,
    `aListTakenInWhileTheRequestWasOutIsNotCountedOnTopOf`,
    `aCancelAnsweredAsTheOtherSideLeftItGivesNothingBackTwice`,
    `aCancelAnsweredAgainAfterNobodyLearntItsOutcomeGivesNothingBackTwice`, the last for `unsettled`) and
    `BookingWriterPackCountTests`, where `aRefusedWriteThatReadTheBookingBackMovesTheCountToo` is re-pinned as
    `aRefusedWriteThatReadTheBookingBackLeavesThePackToItsNextRead` and the other seven stand.
  - The mock world, whose sources did not change:
    `MockPackBackendRulesTests.anotherPackOfTheKindIsAskedForWhileOneIsApproved` pins that a pack of the kind the
    caller holds approved is asked for like any other, as the backend takes it, which is why "Get a pack" for a pack
    found approved asks for nothing and says so ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
  - On screen: the coach UI classes were split for the CI's shards. The walks this file cites under
    `LilyCoachingTests+Packs`, `+Share` and `+Venue` are `LilyCoachSetupTests`' now, in files of the same suffix, and
    those under `LilyCoachBookingTests+MeetingPoint`, `+NewTime` and `+Notes` are `LilyCoachSessionsTests`'; the test
    names are as they were, and the entries above name the classes of their dates.
  - Not pinned: that `unsettled` is ever emptied of an id nobody writes on again (it is not); `PackWriter` with the
    new `keep`, beyond its suite passing as it did; the gate's log lines by more than the fragments the suites above
    count.
- **2026-12-22, photos.** `lilyTests/Coaches/CoachPhotoWritesTests.swift`.
  - `CoachPhotoWritesTests.theRoutesAreTheContracts`: the four requests' methods and paths, and the bodies of the
    add and the order as the contract shows them. The fallbacks are pinned through the store
    ([`../State/EGM.md`](../State/EGM.md)).
  - `MockCoachPhotoRulesTests`: `aPhotoJoinsLastAndARepeatAnswersTheCoachAsStored`,
    `theEleventhIsRefusedAndAnUploadThatNeverArrivedNotFound` (which also holds a ticket for a photo over the cap
    to `.photo(.tooLarge)`), `anOrderMustNameExactlyThePhotosHeld`,
    `aSaveOfTheProfileKeepsThePhotos` and `theWorldsCoachesWearDrawnPhotosAndTheCircleIsTheAccounts` (Marta holds
    three and Daniel none, a drawn photo is served when asked for, and the caller's coach wears the account's
    photo or none).
  - On screen: `lilyUITests/LilyCoachesTests+Photos.swift` reads Marta's cover and row and Daniel's page without
    either; `lilyUITests/LilyCoachSetupTests+Photos.swift` adds, reorders and removes the mock coach's photos.
  - Not pinned: `holdsPhoto(_:ofCoach:)` through the moderation mock, a removal of a photo that is not there, and
    the mock's three log lines.
- 2026-12-25: `MockReviewRulesTests.aGuestReadsNoReviewAsTheirOwn` and the suite's older cases.

- **2026-12-26**: `lilyTests/Coaches/MockCoachBackendCapsTests.swift` (4).

- **2026-12-26, the review's low bucket (LA1-01, LA1-02, LA2-09): written, compiled, not run.**
  `BookingWriter.request` counts a booking looked up after a lost answer as the request only where
  `BookingRequest.describes` holds; the caller's own under that id with other details is reported as
  `.bookingAlreadyRequested`, logged at warning ("stands as an earlier sending"), and the bookings are read
  again (`lily/Features/Coaches/Implementations/BookingWriter.swift:requestFlow`). `noteRefusal` records a change
  for `.network` and `.bookingRequestFailed` too, as `PackWriter` does
  (`lily/Features/Coaches/Implementations/BookingWriter.swift:noteRefusal`). Tests:
  `BookingWriterTests.aLookedUpBookingWithOtherDetailsIsNoReplay`,
  `BookingRefusalTests.anUnknownOutcomeLeavesTheListsStale`. Not mirrored: the mock's two rules of LA1-05.

### The follow-up after the merge, 2026-12-26 (part 11)

- The 13 `Mock*.swift` files of this directory are built into debug builds alone (`#if DEBUG`), like the launch arguments that ask for the mock world; `ci.sh lint` refuses a `Mock*.swift` file or a `#Preview` outside one.
