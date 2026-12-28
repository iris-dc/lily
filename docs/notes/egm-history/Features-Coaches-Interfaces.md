The contract of `lily/Features/Coaches/Interfaces` as it stood on 2026-12-26: an append-only history kept for its reasons and dates; superseded entries are NOT marked reliably.
The present contract is `docs/egm/lily/Features/Coaches/Interfaces/EGM.md`.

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
where a notice about a booking leads, whichever way it arrived: an inbox card, a tapped notification or, since
2026-12-11 (Phase 2), a session's card in a conversation, the request card and the cards of what became of it
(the request card alone until then) ([`../Services/EGM.md`](../Services/EGM.md)). `CoachCache` and
`CoachPreloading` (2026-12-10, a file each) are the first frame of a coach's page: the coaches the app read
this session by id, observable so a page that is already open draws one stored later, and
the fetch-ahead of the coaches a list of bookings opens. `CoachDoorHints` and `SessionMessaging` (2026-12-11, a
file each) came with the ways into coaching and a session's own page: what this device remembers of how a
caller answered Find's become-a-coach card, read by `CoachDoor` ([`../State/EGM.md`](../State/EGM.md)), and the
conversation a session's card or page offers with the other side of the booking
([`../Services/EGM.md`](../Services/EGM.md)). `CoachLinkOpening` (2026-12-11, Phase 2, a file of its own) is
where a link to a coach's page leads, whichever way it reached the app: a universal link, a debug launch's
`-open-url` or a tap on the link in a chat message ([`../Services/EGM.md`](../Services/EGM.md)). Phase 2 of
the coaches' second round (2026-12-11; the wire is the "Phase 2 contract" of
`~/.claude/projects/<project>/groups-plan/coaches-contact-plan.md`) also changed three requirements
of the other protocols and added three: an approval takes the message that goes with it
(`BookingRepository.approve(id:message:)`,
`BookingWriting.approve(_:message:)`), the text a coach usually sends with an approval has a write of its own
(`MyCoachRepository.saveInvitation(_:)`, `CoachProfileStore.saveInvitation(_:)`), a session's conversation
takes a message from outside its chat (`SessionMessaging.send(_:about:as:)`, answering Chat's
`MessageSendOutcome`, [`../../Chat/Models/EGM.md`](../../Chat/Models/EGM.md)), and whoever opens a booking
says whether it is news (`BookingNoticeOpening.open(for:bookingID:from:tellingTheLists:)`). Since 2026-12-12
(Phase 3; the wire is the "Phase 3 contract" of the same plan, 3.1 to 3.4) the bookings boundary carries a
session's new time and the coach's notes: `BookingRepository` gained seven requirements (`propose`,
`acceptProposal`, `declineProposal`, `withdrawProposal`, `saveNotes`, `removeNotes` and the read `moveSlots`,
the starts a booking could move to) and `BookingWriting` the six writes among them. Two protocols came with
them, a file each. `CoachSideAnswers` is what the booking writes just answered for the caller as a coach, which
the Coaching pane, a list without a store, draws in place of its older copy
([`../State/EGM.md`](../State/EGM.md), `CoachAnswerLedger`). `CoachStartsPicking` is a week of a coach's starts
to pick one from, as the view that draws it reads it: the schedule behind "Book a session" and the page where
a session's new time is picked draw the same grid over different questions
([`../ViewModels/EGM.md`](../ViewModels/EGM.md), [`../Views/EGM.md`](../Views/EGM.md)) (since 2026-12-13, the
corrections round, it is the weeks of a coach's starts, one on screen and the weeks around it a page away, see
the last paragraph of this section). No concrete
types, state or I/O live here. All fifteen (ten until 2026-12-11, twelve after Phase 1 of that day, thirteen
after its Phase 2, until 2026-12-12; nineteen since Phase 4 of 2026-12-12, see the last paragraph of this
section) are plain
declarations under the app target's
default `@MainActor`
isolation; the logic here is what every conformer shares, written once in an extension:
`CoachProfileStore.offersBecomingCoach(signedIn:)` (2026-12-07, slice Y6a), `CoachCache.store(_:)` for a
list of coaches (2026-12-10), since 2026-12-11 (Phase 2) `BookingNoticeOpening.open(for:bookingID:from:)`,
the call of a notice, which is news, and since 2026-12-12 (Phase 3) `CoachStartsPicking.isSelected(_:)`,
whether a cell is the chosen start. A further rule every `CoachProfileStore` shares, `profileRow`
(2026-12-11, what the profile's row into coaching offers), is an extension too, declared beside its value in
`lily/Features/Coaches/Models/CoachProfileRow.swift` ([`../Models/EGM.md`](../Models/EGM.md)).

Since 2026-12-12 (Phase 4, session packs; the wire is the "Phase 4 contract" of `coaches-contact-plan.md`, 4.1 to
4.4) four protocols more live here, a file each, which makes nineteen. `PackRepository` is the packs boundary,
a fourth repository beside the three: asking a coach for a pack, the caller's packs on one side, one pack, and
the four writes that follow a request (approve, decline, cancel, close). `PacksStore` is what a screen reads of
the caller's packs on each side for the app's lifetime ([`../State/EGM.md`](../State/EGM.md), `MyPacksStore`),
and where a booking write moves a pack's count. `PackWriting` is where a screen sends a pack write, run as a
booking write is. `PackRequestKeeping` keeps the ids of the pack requests this device sent and never saw
land, so a request made again goes out under the id the first went out with. A session is booked from a pack
through the bookings boundary, not through these (`BookingRequest.packID`, [`../Models/EGM.md`](../Models/EGM.md)).
The same phase added one extension to `BookingNoticeOpening`, `openCard(for:bookingID:)`, the tap on a session's
card in a conversation, and two to `PacksStore`, the reads without `quietly`, which read aloud. The protocol a
pack's notice is opened through, `PackNoticeOpening`, is not in this directory: it lives under
`lily/Features/Inbox/Interfaces/` ([`../../Inbox/Interfaces/EGM.md`](../../Inbox/Interfaces/EGM.md)) while its
one conformer is this feature's `BookingNoticeOpener` ([`../Services/EGM.md`](../Services/EGM.md)).

Since 2026-12-13 (the corrections round; `docs/notes/coaches.md`, same date) no protocol was added and four
changed. `BookingsStore` and `CoachProfileStore` take `quietly:` on their two reads, as `PacksStore` has since
Phase 4, so that a screen that shows something else (Profile's Activity, which lists the caller's finished
sessions) reads them without a popup of theirs. `CoachStartsPicking` is the weeks of a coach's starts, one on
screen and the weeks around it a page away, since the weeks slide sideways and the next is read ahead (the
owner: "horizontal scrolling to the coach schedule menu when moving weeks … preload next weeks schedule").
`CoachCache` keeps, with a coach, what this device calls the surroundings of their spot, for a coach without
a venue. And one sentence of `PackRepository` turned: a pack request taken back is told to its coach. Three
more extensions are logic every conformer shares: the aloud `loadIfStale()` and `reload()` of the two stores,
and `CoachStartsPicking.showsOwnZone(in:)`.
Since 2026-12-15 (the round's last wave, after the second-look reviews; `docs/notes/coaches.md`, same date)
no protocol was added and three gained a member. `BookingsStore` and `CoachProfileStore` have
`takeUntoldFailure()`: a screen that read quietly and tells the failure itself takes the failure the read
kept, so the store's next aloud read does not tell it a second time (Profile's Activity told a failed read
and the next loud read of the same store told it again). `BookingNoticeOpening` has
`openRow(of:as:from:)`: a row that drew a booking hands it on as the session page's first frame, since the
caller's bookings hold only what they booked and a session they gave has no other copy.
Since 2026-12-16 (the improvements round; `docs/notes/coaches.md`, same date) three protocols are added and none
changed: `RequestSheetRaising` and `PackSheetRaising`, through which the schedule page's model and the model of
"Get a pack" reach the sheet their request stands on, which the Coaches tab presents above its stack, and
`RequestSheetStanding`, what such a sheet is up for, as its host needs it
([`../State/EGM.md`](../State/EGM.md)). The owner's "When I book a session and press 'Done' it teleports me to
the 'My sessions' window instead of smoothly hiding the panel" is why: the sheet has to outlive the page the
request was made on, so that page cannot be what presents it.

Since 2026-12-18 (the fixes before the merge, what the review of everything `main` lacked found;
`docs/notes/coaches.md`, same date) one file is added, 23 in all, with two protocols, and four protocols changed.
`BookingWordGating.swift` declares the one rule for a write that is the caller's word on a booking
(`BookingWordGating`: a cancel, a decline, an approval, an answer to a proposed time, from a session's page and from
the lists alike) and what the rule asks of the screen that holds the booking (`BookingHolding`: its copy with the stay
of the app it was read in, and a read of that one booking). A page left open while the app was in the background wrote
on the booking it had read before; now a copy from before the app's last return is read first, and nothing is written
on one that could not be read or no longer stands as the caller saw it. `BookingsStore` is a `BookingHolding`.
`PacksStore` counts the list answers a side has taken in (`listAnswers(as:)`) and `countSession` is told that count as
the write was sent, so a session a list already holds is not counted on top of it. `RequestSheetRaising.leadOn` names
the request beside its booking, since a request asked anew goes out under another id than the one its sheet knows it
by, and both raising protocols have `cameToNothing(_:)`, by which a sheet that yielded while its request was out stops
waiting for an answer that will not come.

Since 2026-12-22 (photos; `docs/notes/photos.md`) one file is added, 24 in all, with one protocol, and one protocol
grew. `MyCoachRepository` has the four routes of the caller's coach's photos: the upload ticket, which needs no
coach yet, and the add, the order and the removal, each answering the whole coach. `CoachPhotoWriting.swift`
declares what a screen sends a photo write to: the same four, but settled, reported and answered as whether they
landed (the add as the stored photo, or why it was not stored), apart from the profile's save, since a photo is added, moved or removed by itself the moment the coach does
it. Its conformer is the own-coach store ([`../State/EGM.md`](../State/EGM.md)) and its one caller
`CoachPhotosModel` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).

## Interface

- `[lily/Features/Coaches/Interfaces/CoachRepository.swift:CoachRepository]`: four `async throws` reads.

```swift
func coaches(near position: Coordinate?, type: EventType?) async throws -> [Coach]
func coach(id: String) async throws -> Coach
func slots(coachID: String, offerID: String, from day: CalendarDay, days: Int) async throws -> CoachSlots
func reviews(coachID: String, cursor: String?) async throws -> Page<CoachReview>
```

- `[lily/Features/Coaches/Interfaces/MyCoachRepository.swift:MyCoachRepository]`: six `async throws` requirements
  (five until 2026-12-11, Phase 2, which added `saveInvitation(_:)`; ten since 2026-12-22, with the four of a
  coach's photos, the bullet of that date at the end of this section)
  [`lily/Features/Coaches/Interfaces/MyCoachRepository.swift:saveInvitation`].

```swift
func coach() async throws -> Coach?
func save(_ draft: CoachDraft) async throws -> Coach
func schedule(from day: CalendarDay, days: Int) async throws -> CoachSchedule
func setHours(_ hours: [HoursInterval], on day: CalendarDay) async throws
func resetHours(on day: CalendarDay) async throws
func saveInvitation(_ text: String?) async throws
```

- `[lily/Features/Coaches/Interfaces/BookingRepository.swift:BookingRepository]`: fourteen `async throws`
  requirements (seven until 2026-12-12).
  Since 2026-12-11 (Phase 2) the approval takes the message that goes with it (`approve(id:)` until then)
  [`lily/Features/Coaches/Interfaces/BookingRepository.swift:approve`]. Since 2026-12-12 (Phase 3) seven more:
  the four writes of a new time, the two of the notes, each answering the booking, and one read, the starts a
  booking could move to, answering a `CoachSlots` as a coach's slots do
  [`lily/Features/Coaches/Interfaces/BookingRepository.swift:propose`,
  `lily/Features/Coaches/Interfaces/BookingRepository.swift:acceptProposal`,
  `lily/Features/Coaches/Interfaces/BookingRepository.swift:declineProposal`,
  `lily/Features/Coaches/Interfaces/BookingRepository.swift:withdrawProposal`,
  `lily/Features/Coaches/Interfaces/BookingRepository.swift:saveNotes`,
  `lily/Features/Coaches/Interfaces/BookingRepository.swift:removeNotes`,
  `lily/Features/Coaches/Interfaces/BookingRepository.swift:moveSlots`].

```swift
func request(_ request: BookingRequest) async throws -> Booking
func bookings(as role: BookingRole) async throws -> [Booking]
func booking(id: String) async throws -> Booking
func approve(id: String, message: String?) async throws -> Booking
func decline(id: String) async throws -> Booking
func cancel(id: String) async throws -> Booking
func review(bookingID: String, _ draft: ReviewDraft) async throws -> CoachReview
func propose(id: String, startsAt: Date) async throws -> Booking
func acceptProposal(id: String, proposalID: String?) async throws -> Booking
func declineProposal(id: String, proposalID: String?) async throws -> Booking
func withdrawProposal(id: String) async throws -> Booking
func saveNotes(id: String, _ draft: SessionNotesDraft) async throws -> Booking
func removeNotes(id: String) async throws -> Booking
func moveSlots(bookingID: String, from day: CalendarDay, days: Int) async throws -> CoachSlots
```

- `[lily/Features/Coaches/Interfaces/BookingsStore.swift:BookingsStore]`: `protocol BookingsStore: AnyObject, Observable`.
  (Since 2026-12-18, the fixes before the merge: `protocol BookingsStore: AnyObject, Observable, BookingHolding`; the
  item of that date at the end of this section.)
  Since 2026-12-13 (the corrections round) the two reads take `quietly:` (`loadIfStale()` and `reload()`
  until then), and an extension in the same file keeps the two spellings without it, which read aloud
  [`lily/Features/Coaches/Interfaces/BookingsStore.swift:BookingsStore.loadIfStale(quietly:)`,
  `lily/Features/Coaches/Interfaces/BookingsStore.swift:BookingsStore.reload(quietly:)`].

```swift
var bookings: [Booking] { get }
var listState: ListState { get }
var isLoading: Bool { get }
var loadFailed: Bool { get }
var hasLoaded: Bool { get }
func booking(id: String) -> Booking?
func bookingToReview(coachID: String) -> Booking?
func loadIfStale(quietly: Bool) async
func reload(quietly: Bool) async
@discardableResult func takeUntoldFailure() -> (any Error)?   // since 2026-12-15
func apply(_ booking: Booking)

// extension BookingsStore
func loadIfStale() async   // loadIfStale(quietly: false)
func reload() async        // reload(quietly: false)
```

- `[lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore]`:
  `protocol CoachProfileStore: AnyObject, Observable`. Since 2026-12-07 (slice Y6a) it also requires a create
  (`create(_:)` then), and an extension in the same file gives every conformer `offersBecomingCoach(signedIn:)`
  [`lily/Features/Coaches/Interfaces/CoachProfileStore.swift:create`,
  `lily/Features/Coaches/Interfaces/CoachProfileStore.swift:offersBecomingCoach(signedIn:)`]. Since 2026-12-08
  (slice Y7) it requires `markStale()`, the create is `create(_:after:)`, taking what the caller does between
  the answer that they are no coach and the save, and it and `save(_:)` answer a `CoachSaveOutcome`
  (`lily/Features/Coaches/Models/CoachSaveOutcome.swift:CoachSaveOutcome`; both answered `Coach?` before)
  [`lily/Features/Coaches/Interfaces/CoachProfileStore.swift:markStale`]. Since 2026-12-11 (Phase 2) it
  requires `saveInvitation(_:)`, the write of the coach's usual invitation
  [`lily/Features/Coaches/Interfaces/CoachProfileStore.swift:saveInvitation`]. Since 2026-12-13 (the
  corrections round) the two reads take `quietly:` (`loadIfStale()` and `reload()` until then), and the
  extension keeps the two spellings without it, which read aloud
  [`lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore.loadIfStale(quietly:)`,
  `lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore.reload(quietly:)`].

```swift
var coach: Coach? { get }
var isCoach: Bool { get }
var isLoading: Bool { get }
var loadFailed: Bool { get }
var hasLoaded: Bool { get }
func loadIfStale(quietly: Bool) async
func reload(quietly: Bool) async
@discardableResult func takeUntoldFailure() -> (any Error)?   // since 2026-12-15
func markStale()
func create(_ draft: CoachDraft, after prepare: () async -> Bool) async -> CoachSaveOutcome
func save(_ draft: CoachDraft) async -> CoachSaveOutcome
func setHours(_ hours: [HoursInterval], on day: CalendarDay) async -> Bool
func resetHours(on day: CalendarDay) async -> Bool
func saveInvitation(_ text: String?) async -> Bool

// extension CoachProfileStore
func loadIfStale() async   // loadIfStale(quietly: false), since 2026-12-13
func reload() async        // reload(quietly: false), since 2026-12-13
func offersBecomingCoach(signedIn: Bool) -> Bool
```

- `[lily/Features/Coaches/Interfaces/BookingWriting.swift:BookingWriting]`: eleven `async` requirements (five
  until 2026-12-12), none throwing.
  Since 2026-12-11 (Phase 2) the approval takes the message that goes with it (`approve(_:)` until then)
  [`lily/Features/Coaches/Interfaces/BookingWriting.swift:approve`]. Since 2026-12-12 (Phase 3) six more, a new
  time proposed, accepted, declined and withdrawn and the notes saved and removed; each takes the booking as
  the screen holds it and answers the booking as it now stands, or `nil`. The accept and the decline take no
  proposal id: the proposal answered is the one the booking handed in carries
  [`lily/Features/Coaches/Interfaces/BookingWriting.swift:propose`,
  `lily/Features/Coaches/Interfaces/BookingWriting.swift:acceptProposal`,
  `lily/Features/Coaches/Interfaces/BookingWriting.swift:declineProposal`,
  `lily/Features/Coaches/Interfaces/BookingWriting.swift:withdrawProposal`,
  `lily/Features/Coaches/Interfaces/BookingWriting.swift:saveNotes`,
  `lily/Features/Coaches/Interfaces/BookingWriting.swift:removeNotes`].

```swift
func request(_ request: BookingRequest) async -> Booking?
func cancel(_ booking: Booking) async -> Booking?
func approve(_ booking: Booking, message: String?) async -> Booking?
func decline(_ booking: Booking) async -> Booking?
func review(_ booking: Booking, _ draft: ReviewDraft) async -> Bool
func propose(_ booking: Booking, startsAt: Date) async -> Booking?
func acceptProposal(_ booking: Booking) async -> Booking?
func declineProposal(_ booking: Booking) async -> Booking?
func withdrawProposal(_ booking: Booking) async -> Booking?
func saveNotes(_ booking: Booking, _ draft: SessionNotesDraft) async -> Booking?
func removeNotes(_ booking: Booking) async -> Booking?
```

- `[lily/Features/Coaches/Interfaces/CoachFilterStore.swift:CoachFilterStore]` (2026-12-06, slice Y2): three
  synchronous requirements, none throwing.

```swift
func load() -> CoachFilter?
func save(_ filter: CoachFilter)
func clear()
```

- `[lily/Features/Coaches/Interfaces/BookingNoticeOpening.swift:BookingNoticeOpening]` (2026-12-07, slice Y5): one
  `async` requirement, not throwing (two since 2026-12-15, with `openRow(of:as:from:)`: the item of that date
  at the end of this section). Since 2026-12-11 (Phase 2) the requirement takes `tellingTheLists`, and
  an extension in the same file gives every conformer the three-argument call, which was the requirement until
  then [`lily/Features/Coaches/Interfaces/BookingNoticeOpening.swift:open`].

```swift
func open(for role: BookingRole, bookingID: String, from source: String, tellingTheLists: Bool) async
func openRow(of booking: Booking, as role: BookingRole, from source: String) async   // since 2026-12-15

// extension BookingNoticeOpening
func open(for role: BookingRole, bookingID: String, from source: String) async
```

- `[lily/Features/Coaches/Interfaces/CoachCache.swift:CoachCache]` (2026-12-10): `protocol CoachCache: AnyObject,
  Observable` (as `BookingsStore` is; observation rides the conforming `@Observable` class),
  and an extension that stores a list
  [`lily/Features/Coaches/Interfaces/CoachCache.swift:CoachCache.store(_:)`]. Since 2026-12-13 (the
  corrections round) two more requirements: what this device calls the surroundings of a kept coach's spot
  [`lily/Features/Coaches/Interfaces/CoachCache.swift:CoachCache.areaName(of:)`,
  `lily/Features/Coaches/Interfaces/CoachCache.swift:CoachCache.store(areaName:of:)`].

```swift
func coach(id: String) -> Coach?
func store(_ coach: Coach)
func remove(id: String)
func areaName(of coach: Coach) -> String?          // since 2026-12-13
func store(areaName name: String, of coach: Coach)  // since 2026-12-13
func store(_ coaches: [Coach])   // extension: each coach in turn
```

- `[lily/Features/Coaches/Interfaces/CoachPreloading.swift:CoachPreloading]` (2026-12-10): `protocol CoachPreloading:
  AnyObject`.

```swift
func preload(coachesOf bookings: [Booking])
```

- `[lily/Features/Coaches/Interfaces/CoachDoorHints.swift:CoachDoorHints]` (2026-12-11): two synchronous
  requirements, none throwing; `userID` is `nil` for a guest.

```swift
func isCardPutAway(for userID: String?) -> Bool
func putCardAway(for userID: String?)
```

- `[lily/Features/Coaches/Interfaces/SessionMessaging.swift:SessionMessaging]` (2026-12-11): one synchronous
  and, since Phase 2 of the same day, two `async` requirements (one until then), none throwing; `role` is the
  side the caller is on. `send(_:about:as:)` (2026-12-11, Phase 2) answers a `MessageSendOutcome`
  (`lily/Features/Chat/Models/MessageSendOutcome.swift:MessageSendOutcome`: `sent | failed(AppError) |
  dropped`, with `isSent`) [`lily/Features/Coaches/Interfaces/SessionMessaging.swift:send`]. Since 2026-12-13
  two more requirements, the first two below, the same question and the same opening by the person alone
  (`SessionCounterpart`, [`../Models/EGM.md`](../Models/EGM.md)), for a card about someone with no booking:
  five requirements in all, two synchronous and three `async`
  [`lily/Features/Coaches/Interfaces/SessionMessaging.swift:SessionMessaging.offersChat(with:)`,
  `lily/Features/Coaches/Interfaces/SessionMessaging.swift:SessionMessaging.conversation(with:)`].

```swift
func offersChat(with person: SessionCounterpart) -> Bool
func conversation(with person: SessionCounterpart) async -> SportGroup?
func offersChat(for booking: Booking, as role: BookingRole) -> Bool
func conversation(for booking: Booking, as role: BookingRole) async -> SportGroup?
func send(_ text: String, about booking: Booking, as role: BookingRole) async -> MessageSendOutcome
```

- `[lily/Features/Coaches/Interfaces/CoachLinkOpening.swift:CoachLinkOpening]` (2026-12-11, Phase 2): one
  synchronous requirement, not throwing, whose answer may be discarded.

```swift
@discardableResult
func receive(_ url: URL) -> Bool
```

- `[lily/Features/Coaches/Interfaces/CoachSideAnswers.swift:CoachSideAnswers]` (2026-12-12, Phase 3):
  `protocol CoachSideAnswers: AnyObject, Observable` (as `BookingsStore` and `CoachCache` are; observation
  rides the conforming `@Observable` class). Two synchronous requirements, none throwing; `version` is a count
  of the coach-changes counter.

```swift
func answer(to bookingID: String, after version: Int) -> Booking?
func keep(_ booking: Booking, at version: Int)
```

- `[lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking]` (2026-12-12, Phase 3):
  `protocol CoachStartsPicking: AnyObject`. Seven read-only properties, three synchronous calls and one
  `async` one, none throwing, and an extension that says whether a cell is the chosen start
  [`lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:isSelected`] (gone by 2026-12-26: a week's chosen start
  is `WeekSpan.choice(_:)` of `selectedStart`, read by the views). `WeekSpan`, `WeekGrid.Cell` and
  `CoachScheduleState` are in [`../Models/EGM.md`](../Models/EGM.md). Since 2026-12-13 (the corrections round)
  the protocol is the weeks of a coach's starts, not one week: it requires `coachZone`, `weeks`, `state(of:)`
  and `show(_:)`; `state` and `showsOwnZone`, which spoke of the week on screen alone, are no requirements
  any more (they stand, as `state(of: week)` and `showsOwnZone(in: week)`, in an extension the tests declare,
  `lilyTests/Support/CoachScheduleHarness.swift`); and the extension gained `showsOwnZone(in:)`. So seven
  read-only properties, five synchronous calls and one `async` one. The listing is the protocol as it stands
  [`lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking.weeks`,
  `lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking.state(of:)`,
  `lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking.show(_:)`,
  `lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking.showsOwnZone(in:)`].

```swift
var calendar: Calendar { get }
var coachZone: TimeZone { get }
var weeks: [WeekSpan] { get }
var week: WeekSpan { get }
func state(of week: WeekSpan) -> CoachScheduleState
var selectedStart: Date? { get }
var canShowPreviousWeek: Bool { get }
var canShowNextWeek: Bool { get }
func select(_ cell: WeekGrid.Cell)
func show(_ week: WeekSpan)
func showPreviousWeek()
func showNextWeek()
func reload() async

// extension CoachStartsPicking
func showsOwnZone(in week: WeekSpan) -> Bool
func isSelected(_ cell: WeekGrid.Cell) -> Bool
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
  `AppDependencies.bookingNotices`, since 2026-12-11 (Phase 2) by `BookingRowView`
  (`lily/Features/Chat/Views/BookingRowView.swift`; until then by `ChatRowView`,
  `lily/Features/Chat/Views/ChatRowView.swift`, which now hands a session's row to it). Since
  2026-12-11: `SnapshotCoachDoorHints` conforms to `CoachDoorHints`
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)), with the double `FakeCoachDoorHints` in
  `lilyTests/Support/CoachDoorDoubles.swift`, and is held by `CoachDoor` alone
  (`lily/Features/Coaches/State/CoachDoor.swift`); `SessionMessenger` conforms to `SessionMessaging`
  ([`../Services/EGM.md`](../Services/EGM.md)), whose suites run the real messenger over
  `FakeConversationStarter` and, since Phase 2, `FakeRoomMessageSender` (`lilyTests/Support/SessionDoubles.swift`).
  Since 2026-12-11 (Phase 2) the protocol has one double (none until then), `NoChatMessaging` in
  `lilyTests/Support/ApproveInviteDoubles.swift`, for someone who cannot be written to: it offers nothing, opens
  nothing and answers `.dropped`. The protocol is held by `MySessionsViewModel.Routes`, `SessionPageViewModel`,
  `CoachingDashboardViewModel` and `HomeNextSessionViewModel` and, since Phase 2, as an optional by
  `CoachScheduleViewModel` and `RequestSentModel` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
  Since 2026-12-11 (Phase 2): `CoachLinkRouter` conforms to `CoachLinkOpening`
  ([`../Services/EGM.md`](../Services/EGM.md)); it has no test double (the suites run the real router over
  `AppNavigation` and `SpyLogger`). The composition root makes it where it is asked for
  (`AppDependencies.coachLinks` in `lily/App/AppDependencies+CoachShare.swift`) and asks it itself in
  `AppDependencies.receiveLink(_:)`, after the invite link's router; outside the feature it is held, as an
  optional, by `MessageLinkOpener.coachLinks` (`lily/Features/Chat/Services/MessageLinkOpener.swift`), which
  `ChatTranscript` makes with it. The doubles of the requirements Phase 2 changed: `FakeBookingRepository`
  records each approval's message (`approvalMessages`) and `HeldBookingRepository`
  (`lilyTests/Support/SessionDoubles.swift`) passes it on; `ParkedBookingWriter`
  (`lilyTests/Support/CoachingHarness.swift`) records it for `BookingWriting`; `FakeMyCoachRepository` keeps
  the usual text on its stored coach and records what it was asked to keep (`savedInvitations`; the
  requirement is met by an extension in `lilyTests/Support/ApproveInviteDoubles.swift`), `EarlyReadMyCoachRepository`
  in the same file passes it on, and `ScriptedScheduleRepository` (`lilyTests/Support/CoachingHarness.swift`)
  refuses it; `SpyCoachProfileStore` records it (`savedInvitations`) and lands it or not (`savesInvitation`);
  `SpyBookingNoticeOpener` records `tellingTheLists` with each opening. Two test-only extensions in
  `lilyTests/Support/ApproveInviteDoubles.swift`, `BookingRepository.approve(id:)` and
  `BookingWriting.approve(_:)`, are an approval without a message for the suites that are not about the
  invitation.
  Since 2026-12-12 (Phase 3): `RemoteBookingRepository` and `MockCoachRepository` meet the seven new
  requirements of `BookingRepository` (the mock's in `MockCoachRepository+SessionChanges.swift` and
  `MockCoachRepository+MoveSlots.swift`), and `BookingWriter` the six of `BookingWriting`, in
  `BookingWriter+SessionChanges.swift`. `BookingWriting` has a second conformer, `CoachSideBookingWriter`, over
  the first: it is the writer the composition root hands every screen (`CoachDependencies.bookingWriter` in
  `lily/App/AppDependencies+Coaches.swift`), and it holds `CoachSideAnswers`
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)). `CoachAnswerLedger` conforms to
  `CoachSideAnswers` ([`../State/EGM.md`](../State/EGM.md)); the protocol has no test double (the suites run
  the real ledger) and is held by `CoachSideBookingWriter` and, as an optional, by
  `CoachingDashboardViewModel` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). `CoachScheduleViewModel` and
  `NewTimeViewModel` conform to `CoachStartsPicking` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)), which
  one view holds, `CoachStartsPicker`, as `any CoachStartsPicking` ([`../Views/EGM.md`](../Views/EGM.md)); it
  has no test double either, and a test-only extension in `lilyTests/Support/CoachScheduleHarness.swift` gives
  both conformers `grid` and `tap(_:free:)`. The doubles of the requirements Phase 3 added:
  `FakeBookingRepository` meets the seven in an extension in `lilyTests/Support/SessionChangeDoubles.swift`,
  recording each write (`sessionChanges`, a `SessionChange` per call), the proposal each accept and decline
  named (`namedProposalIDs`) and each read of the starts (`moveSlotRequests`), storing a write the way the
  backend would through its scripted failures and its lost answer, refusing an answer that names another
  proposal than the stored booking carries as `.proposalNotFound`, and answering `movableSlots` to
  `moveSlots` unless `moveSlotsError` is set, parked while `moveSlotsHold` is enabled;
  `HeldBookingRepository` (`lilyTests/Support/SessionDoubles.swift`) passes all seven on and parks the four
  writes of a new time behind `proposalHold`; `ParkedBookingWriter` answers `nil` to the six of
  `BookingWriting`; and `HeldNotesWriter` (`lilyTests/Support/SessionNotesDoubles.swift`) is a `BookingWriting`
  over another whose save and removal of the notes can be parked, each recorded first (`savedDrafts`,
  `removedIDs`). Two more test-only extensions, in `lilyTests/Support/SessionChangeDoubles.swift`,
  `BookingRepository.acceptProposal(id:)` and `declineProposal(id:)`, are an answer that names no proposal,
  for the suites that are not about which one is answered.

- `[lily/Features/Coaches/Interfaces/PackRepository.swift:PackRepository]` (2026-12-12, Phase 4): seven `async
  throws` requirements; every write answers the pack as the backend now holds it.

```swift
func request(_ request: PackRequest) async throws -> SessionPack
func packs(as role: BookingRole) async throws -> [SessionPack]
func pack(coachID: String, id: String) async throws -> SessionPack
func approve(coachID: String, id: String) async throws -> SessionPack
func decline(coachID: String, id: String) async throws -> SessionPack
func cancel(coachID: String, id: String) async throws -> SessionPack
func close(coachID: String, id: String) async throws -> SessionPack
```

- `[lily/Features/Coaches/Interfaces/PacksStore.swift:PacksStore]` (2026-12-12, Phase 4): `protocol PacksStore:
  AnyObject, Observable` (as `BookingsStore` is), every read by side, and an extension with the two reads that
  are not quiet [`lily/Features/Coaches/Interfaces/PacksStore.swift:PacksStore.loadIfStale`].

```swift
func packs(as role: BookingRole) -> [SessionPack]
func listState(as role: BookingRole) -> ListState
func isLoading(as role: BookingRole) -> Bool
func loadFailed(as role: BookingRole) -> Bool
func hasLoaded(as role: BookingRole) -> Bool
func pack(id: String) -> SessionPack?
func bookablePack(coachID: String, offerID: String) -> SessionPack?
func loadIfStale(as role: BookingRole, quietly: Bool) async
func reload(as role: BookingRole, quietly: Bool) async
func apply(_ pack: SessionPack)
func countSession(_ booking: Booking, was before: Booking?, recordedAfter previous: Int)
// superseded 2026-12-18, the fixes before the merge:
//   func listAnswers(as role: BookingRole) -> Int
//   func countSession(_ booking: Booking, was before: Booking?, sentAfter answers: Int, recordedAfter previous: Int)

// extension PacksStore
func loadIfStale(as role: BookingRole) async   // quietly: false
func reload(as role: BookingRole) async        // quietly: false
```

- `[lily/Features/Coaches/Interfaces/PackWriting.swift:PackWriting]` (2026-12-12, Phase 4): five `async`
  requirements, none throwing; each answers the pack, or `nil` after a failure, which was reported.

```swift
func request(_ request: PackRequest) async -> SessionPack?
func approve(_ pack: SessionPack) async -> SessionPack?
func decline(_ pack: SessionPack) async -> SessionPack?
func cancel(_ pack: SessionPack) async -> SessionPack?
func close(_ pack: SessionPack) async -> SessionPack?
```

- `[lily/Features/Coaches/Interfaces/PackRequestKeeping.swift:PackRequestKeeping]` (2026-12-12, Phase 4): three
  synchronous requirements, none throwing.

```swift
func request(coachID: String, offer: CoachOffer, pack: OfferPack) -> PackRequest
func keep(_ request: PackRequest)
func settle(_ request: PackRequest)
```

- `[lily/Features/Coaches/Interfaces/BookingNoticeOpening.swift:BookingNoticeOpening.openCard]` (2026-12-12,
  Phase 4): one more extension member, no new requirement.

```swift
// extension BookingNoticeOpening
func openCard(for role: BookingRole, bookingID: String) async
```

- Conformers of the four (2026-12-12, Phase 4): `RemotePackRepository` and `MockCoachRepository` (an extension
  in `MockCoachRepository+Packs.swift`) for `PackRepository`, `PackWriter` for `PackWriting`,
  `SnapshotPackRequestLedger` for `PackRequestKeeping` ([`../Implementations/EGM.md`](../Implementations/EGM.md)),
  `MyPacksStore` for `PacksStore` ([`../State/EGM.md`](../State/EGM.md)). Holders: `PackWriter`, `BookingWriter`
  (for `countSession`), `SnapshotPackRequestLedger`, `MySessionsRefresh`, `CoachPaneCounts`,
  `CoachScheduleViewModel`, `CoachingPacksViewModel`, `MyPacksViewModel` and `PackRequestViewModel` hold one or
  more of them as `any`; the composition root hands them out
  (`lily/App/AppDependencies+Packs.swift:AppDependencies.packRepository` (gone 2026-12-26: read as `packs.repository`,
  `PackDependencies.repository`), `myPacks`, `packWriter`;
  `lily/App/AppDependencies+PlayerPacks.swift` for the ledger). Test doubles: `FakePackRepository`
  (`lilyTests/Support/PackDoubles.swift`, with `PackHarness`, the real store and writer over it),
  `HeldPackRepository` (`lilyTests/Support/PlayerPackDoubles.swift`, a `PackRepository` over the fake whose
  request, close and withdrawal can each be parked between the backend's commit and its answer) and
  `ParkedPackWriter` (`lilyTests/Support/CoachingPackDoubles.swift`, which parks an approval and a close and
  answers nothing to the other writes). `PacksStore` and `PackRequestKeeping` have no double: the suites run
  the real `MyPacksStore` and the real ledger over `InMemoryListSnapshotStore` (`PlayerPackHarness`, same
  file as `HeldPackRepository`).
- `[lily/Features/Coaches/Interfaces/BookingsStore.swift:BookingsStore.takeUntoldFailure]` (2026-12-15, the
  last wave): `@discardableResult func takeUntoldFailure() -> (any Error)?`, a requirement of `BookingsStore`
  and, with the same signature, of `CoachProfileStore`
  [`lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore.takeUntoldFailure`]. No
  extension gives a default: each conformer hands the call to its loader
  ([`../State/EGM.md`](../State/EGM.md)), and the two doubles in `lilyTests/Support/CoachScreenDoubles.swift`
  (`SpyBookingsStore`, `SpyCoachProfileStore`) implement it.
- `[lily/Features/Coaches/Interfaces/BookingNoticeOpening.swift:BookingNoticeOpening.openRow]` (2026-12-15,
  the last wave): `func openRow(of booking: Booking, as role: BookingRole, from source: String) async`, the
  protocol's second requirement, `async` and not throwing. `role` is the caller's side of the booking and
  `source` names what asked, for the log. Conformer: `BookingNoticeOpener`
  ([`../Services/EGM.md`](../Services/EGM.md)); caller: Profile's Activity
  (`lily/Features/Profile/Implementations/SessionHistoryReader.swift:SessionHistoryReader.open`); the double
  `SpyBookingNoticeOpener` (`lilyTests/Support/CoachScreenDoubles.swift`) records it with the booking handed
  on (`Opened.preview`).
- `[lily/Features/Coaches/Interfaces/RequestSheetRaising.swift:RequestSheetRaising]` (2026-12-16, the
  improvements round: the request's sheet): `protocol RequestSheetRaising: AnyObject`, where the sheet of a
  session request stands. Four requirements, none `async` and none throwing: `func raise(_ request:
  BookingRequest, on form: CoachScheduleViewModel) -> Bool`, `func takeDown(_ request: BookingRequest)`, `func
  say(_ sent: RequestSentModel, of request: BookingRequest, on form: CoachScheduleViewModel)` and `func
  leadOn(with booking: Booking)`.
  (Superseded 2026-12-18, the fixes before the merge: five requirements; the fourth is `func leadOn(with booking:
  Booking, of request: BookingRequest)` and the fifth `func cameToNothing(_ request: BookingRequest)`, so the citation
  of `leadOn(with:)` below is superseded too; the item of that date at the end of this section.)
  Conformer: `RequestSheetHost` where `Standing == SessionRequestStanding`
  ([`../State/EGM.md`](../State/EGM.md)); caller: `CoachScheduleViewModel`, which holds it as `sheet`
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). No extension gives a default
  [`lily/Features/Coaches/Interfaces/RequestSheetRaising.swift:RequestSheetRaising.raise(_:on:)`,
  `lily/Features/Coaches/Interfaces/RequestSheetRaising.swift:RequestSheetRaising.takeDown`,
  `lily/Features/Coaches/Interfaces/RequestSheetRaising.swift:RequestSheetRaising.say(_:of:on:)`,
  `lily/Features/Coaches/Interfaces/RequestSheetRaising.swift:RequestSheetRaising.leadOn(with:)`].
- `[lily/Features/Coaches/Interfaces/PackSheetRaising.swift:PackSheetRaising]` (2026-12-16, the improvements
  round: the request's sheet): `protocol PackSheetRaising: AnyObject`, where "Get a pack" stands, with one
  requirement: `func say(_ pack: SessionPack, of request: PackRequestViewModel)`.
  (Since 2026-12-18, the fixes before the merge, a second: `func cameToNothing(_ request: PackRequestViewModel)`; the
  item of that date at the end of this section.)
  Conformer: `RequestSheetHost`
  where `Standing == PackRequestViewModel` ([`../State/EGM.md`](../State/EGM.md)); caller:
  `PackRequestViewModel.submit()` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). Raising the sheet and taking
  it down are not behind the protocol: the coach's page calls the host itself
  ([`../Views/EGM.md`](../Views/EGM.md))
  [`lily/Features/Coaches/Interfaces/PackSheetRaising.swift:PackSheetRaising.say(_:of:)`].
- `[lily/Features/Coaches/Interfaces/RequestSheetStanding.swift:RequestSheetStanding]` (2026-12-16, the improvements
  round: the request's sheet): `protocol RequestSheetStanding: Identifiable`, with `associatedtype Sent`, what the
  sheet says once the request went through. Requirements: `var logName: String { get }`, `func sentRequest(of sent:
  Sent) -> SentRequest` ([`../Models/EGM.md`](../Models/EGM.md)), `func sheetClosedUnsent()`, `func ledNowhere()` and
  `func holdsSheet(saying sent: Sent) -> Bool`; one extension gives `holdsSheet(saying:)` a default, `false`.
  Conformers: `SessionRequestStanding` ([`../State/EGM.md`](../State/EGM.md); `Sent` is `RequestSentModel`) and
  `PackRequestViewModel` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md); `Sent` is `SessionPack`). The one generic
  user is `RequestSheetHost<Standing: RequestSheetStanding>`, with the view modifier that presents it
  [`lily/Features/Coaches/Interfaces/RequestSheetStanding.swift:RequestSheetStanding.logName`,
  `lily/Features/Coaches/Interfaces/RequestSheetStanding.swift:RequestSheetStanding.sentRequest(of:)`,
  `lily/Features/Coaches/Interfaces/RequestSheetStanding.swift:RequestSheetStanding.holdsSheet(saying:)`]. Since
  2026-12-18, after the last review of the fixes before the merge, the protocol also asks `var isOut: Bool { get }`:
  whether the request is out, or about to go out, so that its answer is still to come whatever becomes of its sheet.
  `SessionRequestStanding` answers the page's `isRequesting`, `PackRequestViewModel` its own; the host keeps a form
  that yields only while it holds ([`../State/EGM.md`](../State/EGM.md))
  [`lily/Features/Coaches/Interfaces/RequestSheetStanding.swift:RequestSheetStanding.isOut`].
- `[lily/Features/Coaches/Interfaces/BookingWordGating.swift:BookingHolding]` (2026-12-18, the fixes before the merge:
  a word is given only on what was asked): `@MainActor protocol BookingHolding: AnyObject`, a screen's own copy of a
  booking as the rule asks for it. Two requirements: `func copy(of bookingID: String) -> BookingCopy?` and `func
  read(_ bookingID: String) async`. On the main actor by name, since the bookings store's interface inherits it and is
  conformed to outside the app's module. Conformers: `MyBookingsStore`, through `BookingsStore`
  ([`../State/EGM.md`](../State/EGM.md)); `SessionPageViewModel` and `CoachingDashboardViewModel`, each by an
  extension in its own file ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)); and in the tests `SpyBookingsStore`
  (`lilyTests/Support/CoachScreenDoubles.swift`) and `BookingWordGateTests.Screen`. `BookingCopy` is
  [`../Models/EGM.md`](../Models/EGM.md)'s
  [`lily/Features/Coaches/Interfaces/BookingWordGating.swift:BookingHolding.copy(of:)`,
  `lily/Features/Coaches/Interfaces/BookingWordGating.swift:BookingHolding.read(_:)`].
- `[lily/Features/Coaches/Interfaces/BookingWordGating.swift:BookingWordGating]` (2026-12-18, the fixes before the
  merge): `protocol BookingWordGating`. `var stay: Int { get }`; `func standing(of asked: Booking, about word:
  BookingWord, in holder: any BookingHolding) async -> BookingStanding`; `func asksAgain(toCancel fresh: Booking,
  after asked: Booking, at moment: Date) -> Bool`. No extension gives a default. Conformer: `BookingWordGate`
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)), handed out by the composition root as
  `AppDependencies.bookingWords` (`lily/App/AppDependencies+Sessions.swift`); callers: `SessionPageViewModel`,
  `MySessionsViewModel` and `CoachingDashboardViewModel`, each of which holds it as `words`. `BookingWord` and
  `BookingStanding` are [`../Models/EGM.md`](../Models/EGM.md)'s
  [`lily/Features/Coaches/Interfaces/BookingWordGating.swift:BookingWordGating.stay`,
  `lily/Features/Coaches/Interfaces/BookingWordGating.swift:BookingWordGating.standing(of:about:in:)`,
  `lily/Features/Coaches/Interfaces/BookingWordGating.swift:BookingWordGating.asksAgain(toCancel:after:at:)`].
- `[lily/Features/Coaches/Interfaces/BookingsStore.swift:BookingsStore]` (2026-12-18, the fixes before the merge):
  `protocol BookingsStore: AnyObject, Observable, BookingHolding`. No requirement of its own was added or changed; a
  conformer now also answers `copy(of:)` and `read(_:)`.
- `[lily/Features/Coaches/Interfaces/PacksStore.swift:PacksStore.listAnswers(as:)]` (2026-12-18, the fixes before the
  merge: requests and packs): one requirement more, `func listAnswers(as role: BookingRole) -> Int`, and
  `countSession` takes a fourth argument: `func countSession(_ booking: Booking, was before: Booking?, sentAfter
  answers: Int, recordedAfter previous: Int)`. The other requirements and the extension's two reads are as they were.
  Conformer: `MyPacksStore` ([`../State/EGM.md`](../State/EGM.md)); both are called by `BookingWriter` alone
  ([`../Implementations/EGM.md`](../Implementations/EGM.md))
  [`lily/Features/Coaches/Interfaces/PacksStore.swift:PacksStore.countSession(_:was:sentAfter:recordedAfter:)`].
- `[lily/Features/Coaches/Interfaces/RequestSheetRaising.swift:RequestSheetRaising.leadOn(with:of:)]` (2026-12-18, the
  fixes before the merge: requests and packs): five requirements. `func leadOn(with booking: Booking, of request:
  BookingRequest)` stands where `leadOn(with:)` stood, and `func cameToNothing(_ request: BookingRequest)` is new;
  `raise(_:on:)`, `takeDown(_:)` and `say(_:of:on:)` are as they were. On `PackSheetRaising`, `func cameToNothing(_
  request: PackRequestViewModel)` is new beside `say(_:of:)`. Conformers and callers as before: `RequestSheetHost`
  ([`../State/EGM.md`](../State/EGM.md)), `CoachScheduleViewModel.submitRequest()` and `PackRequestViewModel.submit()`
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md))
  [`lily/Features/Coaches/Interfaces/RequestSheetRaising.swift:RequestSheetRaising.cameToNothing`,
  `lily/Features/Coaches/Interfaces/PackSheetRaising.swift:PackSheetRaising.cameToNothing`].
- `[lily/Features/Coaches/Interfaces/MyCoachRepository.swift:MyCoachRepository.requestPhotoUpload(_:)]` (2026-12-22,
  photos): four more `async throws` requirements.

```swift
func requestPhotoUpload(_ request: PhotoUploadRequest) async throws -> PhotoUploadTicket
func addPhoto(_ payload: AddCoachPhotoPayload) async throws -> Coach
func orderPhotos(_ ids: [String]) async throws -> Coach
func removePhoto(id: String) async throws -> Coach
```

  Conformers: `RemoteMyCoachRepository` and `MockCoachRepository` ([`../Implementations/EGM.md`](../Implementations/EGM.md));
  the double `FakeMyCoachRepository` records them (`lilyTests/Support/CoachDoubles.swift`). `PhotoUploadRequest` and
  `PhotoUploadTicket` are `lily/Core/Media/Models`', `AddCoachPhotoPayload` is [`../Models/EGM.md`](../Models/EGM.md)'s.
- `[lily/Features/Coaches/Interfaces/CoachPhotoWriting.swift:CoachPhotoWriting]` (2026-12-22, photos):
  `protocol CoachPhotoWriting: AnyObject`, main-actor isolated by the target's default.

```swift
func requestPhotoUpload(_ request: PhotoUploadRequest) async throws -> PhotoUploadTicket
func addPhoto(uploadID: String, width: Int, height: Int, quietly: Bool) async -> Result<CoachPhoto, AppError>
func orderPhotos(_ ids: [String]) async -> Bool
func removePhoto(id: String) async -> Bool
```

  Conformer: `MyCoachStore` (`lily/Features/Coaches/State/MyCoachStore+Photos.swift`); the composition root hands it
  out as `coachPhotoWriter` (`lily/App/AppDependencies+CoachPhotos.swift`). It has no test double: the suites hand
  the model the real store over `FakeMyCoachRepository`.

## Invariants

- `[lily/Features/Coaches/Interfaces/CoachRepository.swift:CoachRepository]`: failures arrive as `AppError`. The
  list is the listed coaches ranked around the position (or a signed-in caller's home area), at most
  `AppConfig.Coaches.listLimit`, each with `nextFreeAt`; `type` narrows on the server and every other filter is the
  device's. `coach(id:)` also answers a paused coach and throws `.coachNotFound` for one that is gone, deleted or
  suspended. `slots` takes a range of the coach's own dates (1 to 14 days) and throws `.coachNotFound` or
  `.offerNotFound`. `reviews` pages newest first by the last page's `nextCursor`.
- `[lily/Features/Coaches/Interfaces/MyCoachRepository.swift:MyCoachRepository.coach]`: `nil` means the caller is no
  coach (the backend's `404 COACH_NOT_FOUND` on `GET /api/me/coach`), an answer and never a failure. Since
  2026-12-11 (Phase 2) the coach it answers carries the usual invitation (`invitationText`) when one is kept;
  a coach read through `CoachRepository` never does, and carries the meeting point as the owner's read does
  ([`../Models/EGM.md`](../Models/EGM.md)).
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
- `[lily/Features/Coaches/Interfaces/MyCoachRepository.swift:saveInvitation]` (2026-12-11, Phase 2): keeps
  `text` as what the coach usually sends with an approval; a blank text or `nil` clears what is kept. It
  answers nothing: the caller's own coach then carries the text as `invitationText`
  ([`../Models/EGM.md`](../Models/EGM.md)). It throws `.coachNotFound` for someone who is no coach,
  `.contentRejected` for a text the word filter refuses, and the route's fallback, `.coachUpdateFailed`, for a
  text of more than `AppConfig.Coaches.invitationLimit` code points and for any other refusal. The profile's
  `save(_:)` is another route: it sends no usual text and clears none, and its answer is the caller's coach
  with the usual text the backend holds ([`../Implementations/EGM.md`](../Implementations/EGM.md) has the
  route and the mock's order of checks).
- `[lily/Features/Coaches/Interfaces/BookingRepository.swift:BookingRepository]`: every write answers what the
  backend now holds, and a repeat of a write that landed answers it again (since 2026-12-12, Phase 3, with one
  exception: a proposal sent a second time is refused as `.proposalExists`, and the booking read back settles
  whether the first landed; `propose`, below). `request` is idempotent by
  `BookingRequest.clientBookingId` with the same details; other details under that id throw
  `.bookingAlreadyRequested`. Since 2026-12-07 (slice Y5) the request carries the offer's length and price as the
  caller saw them, and a new request whose terms are no longer the offer's throws `.offerChanged`; the requests of
  a day are capped (`.rateLimited(retryAfter:)`), and a request declined or withdrawn before an answer leaves
  `bookings(as:)` and `booking(id:)` after `AppConfig.Coaches.requestRetention`
  ([`../Implementations/EGM.md`](../Implementations/EGM.md) has the mock's order of checks). `bookings(as:)`
  answers one side from `AppConfig.Coaches.bookingsLookback` before now
  onwards, by start; the coach's side carries `sessionsTogether` and throws `.coachNotFound` for someone who is no
  coach. `booking(id:)` is for the two parties alone; since 2026-12-11 a session's own page reads it behind the
  copy it opens on, and its `.bookingNotFound` is how the page learns that the booking is gone for the caller
  (`SessionPageViewModel`, [`../ViewModels/EGM.md`](../ViewModels/EGM.md)). Since 2026-12-12 (Phase 3) a
  booking either read answers carries its `proposal` while one stands (a read leaves out one whose start, or
  whose booking's own start, has passed) and its `notes`, the same for both sides
  ([`../Models/EGM.md`](../Models/EGM.md)); and a request replayed after its session moved to a proposed time
  is still that request: it answers the booking where it stands, not `.bookingAlreadyRequested`.
- `[lily/Features/Coaches/Interfaces/BookingRepository.swift:approve]` (2026-12-11, Phase 2; `approve(id:)`
  until then): the coach confirms a request before its start, with the message that goes with the
  confirmation or with none. With a message the person who booked gets it in the conversation of the two,
  after the confirmation; a blank one counts as none, and `nil` is the approval as it was before there were
  messages. A repeat of an approval that landed answers the booking again and sends nothing more: the first
  message stands. A message the word filter refuses throws `.contentRejected` and nothing is approved; one of
  more than `AppConfig.Coaches.invitationLimit` code points throws the route's fallback,
  `.bookingActionFailed`, and nothing is approved either. The approval's other refusals are as they were
  (`.bookingNotPending` for a request that was answered or withdrawn, `.notYourBooking` for anyone but its
  coach, `.bookingNotFound`). How the message travels, and how the mock keeps it, is in
  [`../Implementations/EGM.md`](../Implementations/EGM.md).
- `[lily/Features/Coaches/Interfaces/BookingRepository.swift:propose]` (2026-12-12, Phase 3): proposes another
  start for the session, which keeps its length; the answer is the booking with its `proposal`, at the time it
  had. Who may: either side of a confirmed session, and of a request its coach alone; before the booking's
  start; one proposal at a time, whoever made the one that stands. The start must be one of the coach's hours
  for the booking's own length that nobody else holds, the starts `moveSlots` reads free: the half hours the
  booking itself holds do not stand in its way (a move by half an hour is a start it can have), no lead time
  is owed, and a coach who paused may still move the sessions they have. The proposed half hours are held for
  the booking until the proposal is answered, taken back or lapses. It throws `.proposalExists` while a
  proposal stands, `.slotUnavailable` for a start that cannot be had (held by someone else, running into a
  held half hour, outside the coach's hours, a coach who is gone), `.bookingStarted` once the start passed,
  `.bookingNotActive` for a booking that was declined, cancelled or left unanswered past its start,
  `.notYourBooking` for the person who booked a request that still waits, `.bookingNotFound` for anyone but
  the two parties, and the route's fallback, `.bookingActionFailed`, for what the body's validation refuses:
  a start off the half-hour grid, not ahead, beyond the booking horizon, or the one the session already has.
  It is the one write here without a repeat that answers again: sent a second time after it landed, it is
  `.proposalExists`, so whoever repeats it reads the booking, which carries this start as this side's proposal
  or does not (`BookingWriter.propose`, [`../Implementations/EGM.md`](../Implementations/EGM.md), which also
  has the mock's order of checks).
- `[lily/Features/Coaches/Interfaces/BookingRepository.swift:acceptProposal]` (2026-12-12, Phase 3): the side
  that did not propose takes the new time. The session moves to the proposal's start and end, the proposal is
  gone, the half hours of the old time are free again, and a request is approved by it (`answeredAt` set); a
  confirmed session stays confirmed. `proposalID` names the proposal the caller saw, so a newer one is never
  taken unseen: when another stands in its place, or none is left to accept, it throws `.proposalNotFound` and
  nothing moves; `nil` answers whichever proposal waits. A repeat after it landed answers the booking again
  (a repeat that names a proposal is one of the proposal that was taken). It throws `.notYourBooking` for the
  proposer, `.bookingStarted` once the booking's start or the proposed one has passed, `.bookingNotActive`
  for a booking that was declined, cancelled or left unanswered past its start, and `.bookingNotFound`.
- `[lily/Features/Coaches/Interfaces/BookingRepository.swift:declineProposal]` (2026-12-12, Phase 3): the side
  that did not propose keeps the session's time; the answer is the booking without the proposal, and the
  proposed half hours are free again. `proposalID` names the proposal the caller saw: another one standing in
  its place throws `.proposalNotFound` and is not turned down. With none standing the booking is answered
  again, whatever the call names and whoever asks; so a decline never fails for a proposal that was already
  withdrawn or has lapsed. `.notYourBooking` for the proposer while the proposal stands.
- `[lily/Features/Coaches/Interfaces/BookingRepository.swift:withdrawProposal]` (2026-12-12, Phase 3): the
  side that proposed takes its proposal back and names none: there is one at a time. With none standing the
  booking is answered again as it stands, which is at the proposed time when the other side accepted first:
  the answer does not say which of the two happened, the booking's start does. `.notYourBooking` for the other
  side while the proposal stands.
- `[lily/Features/Coaches/Interfaces/BookingRepository.swift:saveNotes]` (2026-12-12, Phase 3): the coach
  writes, or replaces, the notes of a confirmed session that ended; the answer is the booking with its
  `notes`. The draft travels trimmed, a blank homework not at all (`SessionNotesPayload`,
  [`../Models/EGM.md`](../Models/EGM.md)). The first save stamps `writtenAt`; a later one replaces both parts,
  keeps `writtenAt` and sets `updatedAt`; a save of the two texts the booking carries already answers the
  booking again and stamps no edit. It throws `.bookingNotEnded` before the session's end,
  `.bookingNotActive` for a booking that is no confirmed session or whose booker's account is gone,
  `.notYourBooking` for the person who booked, `.contentRejected` for words the filter refuses,
  `.bookingNotFound`, and the route's fallback, `.bookingActionFailed`, for a summary that is empty or over
  `AppConfig.Coaches.notesSummaryLimit` code points or a homework over `AppConfig.Coaches.notesHomeworkLimit`.
- `[lily/Features/Coaches/Interfaces/BookingRepository.swift:removeNotes]` (2026-12-12, Phase 3): the coach
  takes the notes down, both parts and both times; the answer is the booking without them, and nobody is
  told. Nothing is asked of how the booking stands, and a repeat with none answers the booking again.
  `.notYourBooking` for the person who booked, `.bookingNotFound` for anyone else.
- `[lily/Features/Coaches/Interfaces/BookingRepository.swift:moveSlots]` (2026-12-12, Phase 3): the starts the
  booking could move to over `days` dates (1 to 14, `AppConfig.Coaches.daysPerRequestRange`) from `day`, both
  in the coach's zone, for the booking's two parties alone. The answer has the shape of a coach's slots
  (`CoachSlots`) and is for the booking's own length, whatever the coach made of the offer since. A start
  reads free when it lies ahead and inside the horizon and nobody else holds it: the half hours of the session
  itself are free, every other booking's are taken, and so are the ones a proposal holds, this booking's own
  standing one included; no lead is owed, and a paused coach's hours count. The start the session has is no
  new time and reads taken, and so does every start of a booking that can no longer move (called off, or
  started). It agrees with what `propose` takes, which is why the page where a new time is picked reads this
  and not `CoachRepository.slots` (`NewTimeViewModel`, [`../ViewModels/EGM.md`](../ViewModels/EGM.md)). It
  throws `.bookingNotFound` for anyone but the two parties (a `FORBIDDEN` on the route arrives as
  `.notYourBooking`, as on every booking route) and the route's fallback, `.bookingsUnavailable`, for a range
  outside 1 to 14 days and any other failure: it fails as a read of the booking does, since the route is one.
- `[lily/Features/Coaches/Interfaces/BookingsStore.swift:BookingsStore]`: `bookings` are the caller's as the person
  who booked, by start; `bookingToReview(coachID:)` is the first with that coach and `canReview`, what "Write a
  review" on the coach's page opens (there is no `firstToReview` any more: the review prompt picks its own
  session, [`../State/EGM.md`](../State/EGM.md)); `apply`
  replaces in place or inserts where
  the start belongs, leaves out a booking the caller did not make, and tells sibling screens.
- `[lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore]`: `coach` is `nil` for someone who
  is no coach, a guest, or before any answer or snapshot; `hasLoaded` says the backend answered for the signed-in
  caller, coach or not, and until then `coach` is the last run's snapshot. The four writes (five since
  2026-12-11, Phase 2, with `saveInvitation`) report their own
  failures; since 2026-12-08 (slice Y7) `create` and `save` then answer `.nameRequired` or `.notStored` (`nil`
  before), `setHours`, `resetHours` and `saveInvitation` `false`. A create that sent nothing because the caller
  is a coach already is no failure: it answers `.existing` and reports nothing.
- `[lily/Features/Coaches/Interfaces/CoachProfileStore.swift:saveInvitation]` (2026-12-11, Phase 2): keeps
  `text` as what the coach usually sends with an approval, and `coach` in step with it: after a save that
  landed `coach.invitationText` is the text trimmed, or `nil` for a blank text or none, which clears it. It
  answers whether it landed, a failure having been reported. Nothing is sent for someone who is no coach, a
  guest included: the answer is `false` and nothing is reported. The profile's `save(_:)` does not send the
  usual text; `coach` takes the one its answer carries. How the write is run, what a lost answer is read off
  and who is told is the conformer's ([`../State/EGM.md`](../State/EGM.md)). The invitation's sheet asks it
  after an approval that landed, and only then (`ApproveInviteViewModel`,
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- `[lily/Features/Coaches/Interfaces/CoachProfileStore.swift:loadIfStale]` (2026-12-08, slice Y7): loads once
  per `AppConfig.Lists.staleAfter`, or sooner when the caller changed or the caller's coach changed where the
  store did not get the answer (`markStale()`). An answer of "no coach" is held as long as any other. Somebody's
  booking, cancel or review says nothing about the caller's own coach and costs no read (until slice Y7 the
  conformer reloaded on every change to anything of coaches). A guest has no coach: the store is cleared
  without a request. `reload()` asks whatever the store holds. Since 2026-12-13 (the corrections round) both
  are `loadIfStale(quietly:)` and `reload(quietly:)`, with the spellings without the argument kept in the
  extension as the aloud ones; what a quiet read does is in the items of 2026-12-13 at the end of this section.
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
  not heard of. It is an extension, not a requirement, so a conformer cannot answer otherwise. Since 2026-12-11
  it has two readers, the door on Find (`lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.placement`,
  which passes whether a caller is signed in) and the profile's row
  (`lily/Features/Coaches/Models/CoachProfileRow.swift:CoachProfileStore.profileRow`, which passes `true`: the
  row is drawn for a signed-in caller); `CoachesView` no longer asks it itself.
- `[lily/Features/Coaches/Interfaces/BookingWriting.swift:BookingWriting]`: each write repeats one `TRY_AGAIN`,
  reads a lost answer back before reporting, logs the key event with ids only, updates the caller's bookings and
  the change counter, and reports a failure to the shared popup; the caller keeps its own busy flag. Nothing but
  a `TRY_AGAIN` is sent twice: a refusal, the day's cap of requests included, is reported once. `request`,
  `cancel`, `approve` and `decline` answer `nil` after a failure and `review` `false`; which refusals mark what
  stale, and which read the booking back, is the conformer's
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)). Since 2026-12-11 (Phase 2) `approve(_:message:)`
  (`approve(_:)` until then) takes the message that goes to the person who booked, or none: a blank one counts
  as none, a `TRY_AGAIN` repeats the approval with its message, and a message the word filter refuses
  approves nothing and is reported as any refusal is, so the answer is `nil`. The log says whether a message
  went with the approval, never its words. Its two callers are the screens a request is answered on,
  `SessionPageViewModel` and `CoachingDashboardViewModel`, which hand on the message of the invitation's sheet
  or `nil` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)); `SessionMessaging.send(_:about:as:)` has one,
  `RequestSentModel`, and `BookingRepository.approve(id:message:)` one, `BookingWriter`. Since 2026-12-12
  (Phase 3) the six writes of a new time and of the notes are run the same way and answer `nil` after a
  failure, which was reported; for a guest nothing is sent and the answer is `nil`. What they answer is judged
  by the booking the backend sends, directly or read back, since an answer says how the booking stands and not
  which write made it so (the six bullets below). With two conformers since that day, the rule holds for
  both: `CoachSideBookingWriter` hands every write on to `BookingWriter` unchanged and keeps what it answered
  for the booking's coach ([`../Implementations/EGM.md`](../Implementations/EGM.md)).
- `[lily/Features/Coaches/Interfaces/BookingWriting.swift:propose]` (2026-12-12, Phase 3): proposes `startsAt`
  as the session's new start and answers the booking with its proposal. It answers it also when this very
  proposal stood already: one sent again after its answer was lost is refused by the backend as a proposal
  that exists, and the booking read back, which carries this start as the caller's own side's proposal, is
  the write having landed; nothing is reported then. A proposal that stands in the way, the caller's own for
  another start or the other side's for this one, stays a refusal: reported, `nil`. After any failure the
  screen that offered the start reads its starts again; its one caller is `NewTimeViewModel`
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- `[lily/Features/Coaches/Interfaces/BookingWriting.swift:acceptProposal]` (2026-12-12, Phase 3): the side
  that did not propose takes the new time `booking` carries, and no other: the write names that proposal's id
  (`BookingRepository.acceptProposal(id:proposalID:)`), so a page that is behind never accepts a time its
  reader did not see. One that was replaced meanwhile is refused (`.proposalNotFound`), reported and the
  booking read back for the screens behind; the answer is `nil` and nothing moved. Landed, it answers the
  booking confirmed at the proposed start with no proposal left. Called with a booking that carries no
  proposal it names none. Its one caller is `SessionPageViewModel`.
- `[lily/Features/Coaches/Interfaces/BookingWriting.swift:declineProposal]` (2026-12-12, Phase 3): the side
  that did not propose keeps the session's time, turning down the proposal `booking` carries and no other,
  named by its id as an accept names it. It answers the booking without the proposal, at the time it had. Its
  one caller is `SessionPageViewModel`, after the page's question.
- `[lily/Features/Coaches/Interfaces/BookingWriting.swift:withdrawProposal]` (2026-12-12, Phase 3): the side
  that proposed takes its proposal back. It answers the booking without a proposal as it now stands: at its
  own time, or at the proposed one when the other side's accept came first. Neither is a failure and neither
  is reported: the caller tells the two apart by the booking's start, and `SessionPageViewModel`, its one
  caller, says so in one line when the session moved.
- `[lily/Features/Coaches/Interfaces/BookingWriting.swift:saveNotes]` (2026-12-12, Phase 3): the coach writes
  or edits the notes of a finished session; the answer is the booking with the notes as stored, which are the
  draft's words trimmed. A save whose answer was lost counts as landed when the booking read back carries
  those words (`SessionNotesDraft.describes(_:)`, [`../Models/EGM.md`](../Models/EGM.md)), and not when it
  still carries earlier ones. The log says whether the notes were written or edited, never what they say.
  Its one caller is `SessionNotesViewModel`.
- `[lily/Features/Coaches/Interfaces/BookingWriting.swift:removeNotes]` (2026-12-12, Phase 3): the coach takes
  the notes of a session down; the answer is the booking without them. A removal whose answer was lost counts
  as landed when the booking read back carries no notes. Its one caller is `SessionNotesViewModel`.
- `[lily/Features/Coaches/Interfaces/BookingNoticeOpening.swift:BookingNoticeOpening.open]` (2026-12-07, slice
  Y5): `role` is the side the notice was addressed to, and it alone picks the pane: a coach's notice lands on the
  Coaching pane, a booker's on My sessions. Since 2026-12-11 the call opens the session's own page over that
  pane, so Back leads to the pane (until then it landed on the pane alone). `source` names what asked, for the
  log, and `bookingID` is logged and names that page; the conformer never looks the booking up, the page reads
  it. The call does not throw and reports nothing to the popup; it returns once the shell has landed.
  Since 2026-12-07 (slice Y6a) a build without the Coaches tab opens nothing: every way to a booking notice ends
  in this call, so the conformer returns before it moves or asks anything
  ([`../Services/EGM.md`](../Services/EGM.md)). Since 2026-12-11 (Phase 2) the requirement takes
  `tellingTheLists`: whether the booking moved, so that the coaches' lists are to read again. A notice is such
  news; a card that stands in a conversation is not. With `false` the call opens the same page over the same
  pane and marks nothing stale. The three-argument call is an extension that passes `true`, not a requirement,
  so a conformer cannot answer it otherwise: the inbox and a tapped notification call it and read as they
  did, and the chat's session row passes `false` (`lily/Features/Chat/Views/BookingRowView.swift`)
  [`lily/Features/Coaches/Interfaces/BookingNoticeOpening.swift:open`].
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
  asked for first. Held by `MySessionsViewModel`; since 2026-12-11 its cards open the session's own page, so
  the coach's page the fetch-ahead serves is one tap further, from that page's header.
- `[lily/Features/Coaches/Interfaces/CoachDoorHints.swift:CoachDoorHints]` (2026-12-11): what this device
  remembers of how a caller answered the ways into coaching, which today is one fact: whether they put Find's
  card away ("Not now"). Kept per caller, a guest (`nil`) being one, and gone with the session. A hint and never
  the truth: a lost one only brings the card back, so `isCardPutAway(for:)` answers `false` for a caller the
  device holds nothing of and never fails. `putCardAway(for:)` has no way back; nothing un-puts a card but the
  session's end. Neither call throws or reports. A read may cost a file, so the holder reads once per caller and
  never while a view draws ([`../State/EGM.md`](../State/EGM.md), `CoachDoor.recall()`).
- `[lily/Features/Coaches/Interfaces/SessionMessaging.swift:SessionMessaging]` (2026-12-11): the conversation
  a session's card or page offers is the direct one with the other side of the booking, the coach for the
  person who booked and that person for the coach. `offersChat(for:as:)` says whether the side `role` is on is
  offered one at all: chat can be pulled from a build, and an account that is gone takes no message; a screen
  asks it while it draws and leaves "Message" out where it answers `false`. `conversation(for:as:)` opens (or
  reopens) that conversation and answers `nil` where none is offered, while another one is opening, and after
  a failure, which was reported: the caller keeps no busy flag and reports nothing, and pushes the chat the
  answer names where its screen stands. It does not throw. Since 2026-12-11 (Phase 2) `send(_:about:as:)`
  opens that conversation and sends `text` there as one ordinary message, the way a chat sends what is typed
  in it. It answers `.sent` once the room holds the message; `.dropped`, with nothing sent, where no
  conversation is offered, while another message or conversation is on its way, and where the conversation
  did not open (its starter reported why); and `.failed(_:)` with the error after a send that failed, which
  was reported. The caller reports nothing itself and paces itself by the failure it is answered: the pause
  after one message too many (`.rateLimited`) is the screen's to keep. It does not throw. One thing at a time
  holds across the two: a conversation asked for while a message is on its way answers `nil`
  ([`../Services/EGM.md`](../Services/EGM.md))
  [`lily/Features/Coaches/Interfaces/SessionMessaging.swift:send`,
  `lily/Features/Chat/Models/MessageSendOutcome.swift:MessageSendOutcome`]. Since 2026-12-13 a card about a
  person with no booking yet, who asked a coach for a pack, offers the same conversation by the person alone:
  `offersChat(with:)` answers by the rule above (chat in the build, an account that is not gone), and
  `conversation(with:)` opens (or reopens) the direct conversation with that person and answers `nil` where
  none is offered, while another one is opening, and after a failure, which was reported. The booking's two
  are the same question and the same opening for `booking.counterpart(for: role)`, so one thing at a time
  holds across all of them: a person's conversation asked for while a booking's is opening answers `nil`,
  and the other way round
  [`lily/Features/Coaches/Interfaces/SessionMessaging.swift:SessionMessaging.conversation(with:)`].
- `[lily/Features/Coaches/Interfaces/CoachLinkOpening.swift:CoachLinkOpening]` (2026-12-11, Phase 2): where a
  link to a coach's page leads, whichever way it reached the app: a universal link, a debug launch's
  `-open-url`, or a tap on the link in a chat message. `receive(_:)` shows the coach's page when `url` is a
  coach's share link (`CoachShareLink`, [`../Models/EGM.md`](../Models/EGM.md)) and coaches are in this build,
  and answers whether it did. Any other URL is left alone and answers `false`, and so does a coach's link in
  a build without the Coaches tab, so whoever asked may hand the URL on: the chat leaves it to the browser. It
  is synchronous, does not throw and reports nothing to the popup; whether there is such a coach is the
  page's to find out. The answer may be discarded (`@discardableResult`). Both callers ask the group chat's
  invite link first (`AppDependencies.receiveLink(_:)` in `lily/App/AppDependencies+CoachShare.swift`,
  `MessageLinkOpener.takes(_:)` in `lily/Features/Chat/Services/MessageLinkOpener.swift`); what the conformer
  shows, and for whom, is in [`../Services/EGM.md`](../Services/EGM.md)
  [`lily/Features/Coaches/Interfaces/CoachLinkOpening.swift:receive`].
- `[lily/Features/Coaches/Interfaces/CoachSideAnswers.swift:CoachSideAnswers]` (2026-12-12, Phase 3): the
  bookings a write just answered for the caller as their coach. The Coaching pane reads its list and keeps it
  in no store, so a write made on another screen (a new time answered on the session's page, the notes
  written there) reaches the pane here: it draws the answer in place of the older copy its list holds, until
  the list is read again. `keep(_:at:)` keeps `booking` as a write answered it; `version` is the count that
  write brought the coach-changes counter to. `answer(to:after:)` is the booking as a write answered it after
  the counter stood at `version`, so newer than a list read at that count, and `nil` when no write has
  answered the booking since: a list read at the write's own count, or later, holds the write already and is
  the newer word. A hint, never the truth, and for the coach's side alone: a booking the caller booked goes
  to `BookingsStore` and is never kept here. Neither call throws, reports or reads anything. The protocol is
  `Observable`, so a pane, and the count in its title, redraw when an answer arrives. What is kept, for how
  long and what is logged is the conformer's ([`../State/EGM.md`](../State/EGM.md))
  [`lily/Features/Coaches/Interfaces/CoachSideAnswers.swift:answer`,
  `lily/Features/Coaches/Interfaces/CoachSideAnswers.swift:keep`].
- `[lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking]` (2026-12-12, Phase 3): a
  week of a coach's starts to pick one from, as the view that draws it reads it; the booking page's schedule
  and the page of a session's new time are the two models behind the one grid, and the view that draws it
  does not know which of the two questions it shows. `calendar` is the one the grid is drawn in, the device's
  week and zone;
  `week` the span on screen; `state` what that week holds (nothing yet, its grid, no start at all, or why
  there is nothing: `CoachScheduleState`); `selectedStart` the start the caller chose, `nil` while nothing is
  chosen; `showsOwnZone` whether the device's clock differs from the coach's during the week on screen, so
  the page says whose clock its times are on; `canShowPreviousWeek` and `canShowNextWeek` whether the arrows
  lead anywhere. `select(_:)` is a tap on a cell: a free start is chosen, the chosen one let go again, and
  nothing else is a choice (a taken start and a closed cell are none). `showPreviousWeek()` and
  `showNextWeek()` move the week; `reload()` is pull-to-refresh and Try again, the week on screen read again.
  Nothing here throws; what a conformer reads, and what it reports when a read fails, is its own
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). (Superseded in part 2026-12-13, the corrections round: the
  protocol speaks of weeks, `state` is `state(of:)` and `showsOwnZone` is `showsOwnZone(in:)`, each for any of
  the page's weeks, and the choice stays while its week is off screen; see the item of 2026-12-13 at the end
  of this section.)
- `[lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:isSelected]` (gone by 2026-12-26: a week's chosen start
  is `WeekSpan.choice(_:)` of `selectedStart`, read by the views) (2026-12-12, Phase 3): whether
  `cell` is the chosen start: true only for the cell `.free(startsAt:)` of `selectedStart`, false while
  nothing is chosen and for every other kind of cell at that instant. An extension, not a requirement, so the
  two conformers cannot answer it differently; the grid asks it for each cell it draws
  (`lily/Features/Coaches/Views/CoachStartsPicker.swift`).
- `[lily/Features/Coaches/Interfaces/PackRepository.swift:PackRepository.request]` (2026-12-12, Phase 4): asks
  for a pack the coach's offer lists (`POST /api/coaches/{coachId}/packs`); the answer is the pack, `pending`
  until the coach answers it, and its id is the request's `clientPackId`. The request is idempotent by that
  id: a repeat with the same id and the same details answers the stored pack. Other details under the id, and
  an id another person holds under that coach, are `.packIDReused`; a pack the offer no longer lists, or
  lists for sessions of another length, is `.offerChanged` (by the contract's 4.4 also what a person the
  coach blocked is told: the block is not disclosed); a fourth request waiting at once is
  `.tooManyPackRequests`; one more than `AppConfig.Coaches.maxPackRequestsPerDay` within a day is
  `.rateLimited`; a coach who cannot be booked is `.coachNotFound`, as a booking request answers. The
  request sends once: repeats and the lost answer are `PackWriting`'s.
- `[lily/Features/Coaches/Interfaces/PackRepository.swift:PackRepository.packs]` (2026-12-12, Phase 4): the
  caller's packs on one side (`GET /api/me/packs?role=booker|coach`), newest first: every request waiting,
  every approved pack, a request declined or taken back within `AppConfig.Coaches.requestRetention` and a
  pack that ended within `AppConfig.Coaches.bookingsLookback`. A backend that has no packs yet answers none
  at all, an empty list and never a failure, so every screen that reads packs stands as it does without
  them; this is what lets the app roll out against a Laurel without Phase 4. Someone who is no coach asking
  for the coach's side may be told `.coachNotFound`, which the store reads as none
  ([`../State/EGM.md`](../State/EGM.md)).
- `[lily/Features/Coaches/Interfaces/PackRepository.swift:PackRepository.pack]` (2026-12-12, Phase 4): one pack
  under its coach, for its two parties alone and for as long as its list keeps it; `.packNotFound` otherwise
  (a stranger, a pack past its retention, a pack that went with its coach). It is what a lost answer and a
  refusal a stale screen earned are settled by.
- `[lily/Features/Coaches/Interfaces/PackRepository.swift:PackRepository.approve]` (2026-12-12, Phase 4), with
  `decline`, `cancel` and `close`: the coach approves or declines a request that waits; the person who asked
  takes one back before it is answered, and nobody is told of that (since 2026-12-13, the corrections round,
  the coach is told: the backend files the inbox notice `pack_cancelled` and sends its push beside the
  conversation's row, [`../../Inbox/Models/EGM.md`](../../Inbox/Models/EGM.md); a coach who tries the write is
  refused `.notYourPack`); either side ends an approved pack, after
  which no further session is booked from it and the sessions it has stay as they are. A repeat of a write
  that landed answers the pack again. A request that no longer waits is `.packNotPending`; a pack that is
  not approved is `.packNotActive`; the other side's write is `.notYourPack`; `close` on a pack the backend
  ended by itself, because every session of it took place, answers it as it stands, closed by nobody
  (`SessionPack.closedBy` absent).
- `[lily/Features/Coaches/Interfaces/PacksStore.swift:PacksStore]` (2026-12-12, Phase 4): two sides, `.booker`
  (the packs the caller asked coaches for) and `.coach` (the ones asked of them); a side this build cannot
  name holds nothing. What a pack has left is the backend's count of its sessions, so a side is read again
  whenever a booking or a pack changed anywhere (the coach-changes counter), once per
  `AppConfig.Lists.staleAfter` otherwise, and for another caller; a guest has no packs and both sides are
  cleared without a request. The conformer is observable: a screen redraws when a load or a write changes a
  side. Cleared when the session ends.
- `[lily/Features/Coaches/Interfaces/PacksStore.swift:PacksStore.loadIfStale]` (2026-12-12, Phase 4): `quietly`
  is the asker's word on whether a failure is theirs to tell. A read made for a title, or beside a screen
  that shows something else, is quiet: it reports no failure, and the side's next read that is not quiet
  tells it, unless one answered first. The extension's `loadIfStale(as:)` and `reload(as:)` pass `false`: a
  screen that shows the side reads it aloud. `reload` always asks the backend.
- `[lily/Features/Coaches/Interfaces/PacksStore.swift:PacksStore.bookablePack]` (2026-12-12, Phase 4): the pack
  the caller books their next session of this coach's offer from: approved, with a session left, the oldest
  first, so one pack is used up before the next is begun; `nil` when they hold none.
- `[lily/Features/Coaches/Interfaces/PacksStore.swift:PacksStore.apply]` (2026-12-12, Phase 4): a pack as a
  write just answered it is replaced in place on the side the caller holds it, or put where its age belongs;
  one the caller is no party to is left out; sibling screens learn of the change.
- `[lily/Features/Coaches/Interfaces/PacksStore.swift:PacksStore.countSession]` (2026-12-12, Phase 4): a
  booking as a write just answered it, beside the booking as it was (`nil` for a request the caller's
  bookings did not hold): the pack its session came from, on the side the caller holds it, counts the session
  as the booking now stands. `previous` is the coach-changes counter before the write's answer was recorded;
  the side stays fresh for that one change, so its own booking costs it no read, and a read that could
  still miss the write cannot put the old count back. Its one caller is `BookingWriter`
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)).
  (Superseded 2026-12-18, the fixes before the merge: the booking is one its own write just made, the call carries the
  side's `listAnswers` as the write was sent, and a side that took in a list since counts nothing and owes a read; the
  item of that date at the end of this section.)
- `[lily/Features/Coaches/Interfaces/PackWriting.swift:PackWriting]` (2026-12-12, Phase 4): every pack write a
  screen makes goes through here and is run as a booking write is: a `TRY_AGAIN` repeated once, an answer
  that was lost read back before anything is reported, the key event logged with ids only, the caller's packs
  and every sibling screen told of the change, and a failure reported to the shared popup. None of the five
  throws; `nil` means the failure was reported, and a screen keeps its own busy flag and acts on the answer.
  `request` answers the pending pack also when this very request stood already (sent again after its answer
  was lost). `approve` and `decline` are the coach's, `cancel` is the withdrawal of the person who asked,
  `close` is either side's on an approved pack. A session is booked from a pack through
  `BookingWriting.request`, never through this protocol.
- `[lily/Features/Coaches/Interfaces/PackRequestKeeping.swift:PackRequestKeeping.request]` (2026-12-12, Phase
  4): the request for `pack` of `offer` goes out under the id an earlier one for the same coach, offer,
  length and pack went out with, while that one may still wait unseen, and under a new id otherwise. `keep`
  is called as a request goes out and keeps its id until the request is settled; `settle` says the request
  under this id is known to have landed, or to have ended since, so the id is spent and the next request for
  the same pack is a new one. Kept per caller, longer than the sheet and the page the request was made on,
  and gone with the session. It is a hint: a lost one costs a repeat its id and nothing else (the backend then
  stores a second request that waits beside the first, within its cap of three waiting). So a request whose
  outcome nobody learnt, made again on a new sheet, keeps its `clientPackId`; the length of the offer's
  sessions is part of what is compared, as it is part of what is sent (`minutes`).
- `[lily/Features/Coaches/Interfaces/BookingNoticeOpening.swift:BookingNoticeOpening.openCard]` (2026-12-12,
  Phase 4): the tap on a session's card in a conversation, read from `role`'s side:
  `open(for:bookingID:from:tellingTheLists:)` with the source `a conversation` and `tellingTheLists: false`.
  The card stands there whatever became of the session since: it is no news, and the coaches' lists are left
  as they are. An extension, not a requirement, so a conformer cannot answer it otherwise. Since Phase 4 the
  chat's session row calls this instead of passing `false` itself
  (`lily/Features/Chat/Views/BookingRowView.swift`; the sentence in the bullet of 2026-12-07 above that says
  it "passes `false`" describes the row before Phase 4). A pack's card has the same on its own protocol
  (`PackNoticeOpening.openCard(of:readBy:)`, [`../../Inbox/Interfaces/EGM.md`](../../Inbox/Interfaces/EGM.md)).
- `[lily/Features/Coaches/Interfaces/BookingsStore.swift:BookingsStore.loadIfStale(quietly:)]` (2026-12-13, the
  corrections round): `loadIfStale(quietly:)` loads once per `AppConfig.Lists.staleAfter`, or sooner when a
  booking changed anywhere or the caller changed; a guest has no bookings and the list is cleared without a
  request. A read made `quietly`, beside a screen that shows something else, reports no failure: the next
  read that is not quiet tells it, unless one answered first. `reload(quietly:)` always asks the backend, also
  within the wait after a failed load (pull-to-refresh, a screen's retry). The extension's `loadIfStale()`
  and `reload()` pass `false`: a screen that shows the bookings reads them aloud, so every earlier caller
  compiles and reports as before. `CoachProfileStore` has the same pair by the same rule, for a read beside a
  screen that tells its own failures. The one quiet caller of both is Profile's Activity
  (`SessionHistoryReader`, [`../../Profile/Implementations/EGM.md`](../../Profile/Implementations/EGM.md)):
  beside a list that answered before a failed read is not that screen's news, and with none ever loaded the
  screen tells the failure itself, once, and its retry asks again at once through `reload(quietly: true)`.
  How a failure is kept and told is the loader's
  ([`../../../Core/Changes/EGM.md`](../../../Core/Changes/EGM.md), `StoreLoader`), through the conformers
  ([`../State/EGM.md`](../State/EGM.md))
  [`lily/Features/Coaches/Interfaces/BookingsStore.swift:BookingsStore.reload(quietly:)`,
  `lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore.loadIfStale(quietly:)`,
  `lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore.reload(quietly:)`,
  `lily/Features/Profile/Implementations/SessionHistoryReader.swift:SessionHistoryReader.load()`].
- `[lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking.weeks]` (2026-12-13, the
  corrections round): the weeks of a coach's starts to pick one from, as the view that draws them reads them:
  one week on screen, the weeks around it a page away. `coachZone` is the zone the coach's hours are local to.
  `weeks` are the weeks the page pages through, in order, from the week that holds today to the last that
  begins within the booking horizon; `week`, the one on screen, is always one of them. `state(of:)` is what
  any of them holds (nothing yet, its grid, no start at all, or why there is nothing), and a week that was
  read ahead holds its grid before it comes on screen. `selectedStart` stays chosen while its week is off
  screen. `show(_:)` brings one of `weeks` on screen, the one the pages came to rest on after the user's drag;
  `showPreviousWeek()` and `showNextWeek()` are the header's arrows. `showsOwnZone(in:)`, an extension, is
  whether the device's clock differs from the coach's during a week (`WeekSpan.isOnAnotherClock(than:)` over
  `coachZone`), so that week says whose clock its times are on. `state` and `showsOwnZone`, for the week on
  screen alone, are read by tests only and are declared in their extension
  (`lilyTests/Support/CoachScheduleHarness.swift`). What is read, read ahead and reported is the conformers'
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md), `CoachScheduleViewModel+Starts`,
  `NewTimeViewModel+Starts`); the pager that calls `show(_:)` is `CoachWeekPager`
  ([`../Views/EGM.md`](../Views/EGM.md))
  [`lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking.state(of:)`,
  `lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking.show(_:)`,
  `lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking.showsOwnZone(in:)`].
- `[lily/Features/Coaches/Interfaces/CoachCache.swift:CoachCache.areaName(of:)]` (2026-12-13, the corrections
  round): with a coach goes what this device calls the surroundings of their spot, once a page asked, so the
  next page of a coach without a venue says roughly where from its first frame and asks nothing.
  `areaName(of:)` is `nil` until a name was stored for the spot the coach has now, so a coach who moved is
  asked about again; `store(areaName:of:)` keeps the name for as long as the coach is kept, and a coach the
  cache does not hold keeps none. A hint like the coach itself: the wire carries no area name, and the name
  is the reader's device's ([`../ViewModels/EGM.md`](../ViewModels/EGM.md), `CoachPageArea`)
  [`lily/Features/Coaches/Interfaces/CoachCache.swift:CoachCache.store(areaName:of:)`].
- `[lily/Features/Coaches/Interfaces/PackRepository.swift:PackRepository.cancel]` (2026-12-13, the corrections
  round): the person who asked takes a request back before it is answered, and the coach is told of it; a
  coach who tries is refused with `.notYourPack`. The signature did not change. The notice is the backend's
  (`pack_cancelled`, [`../../Inbox/Models/EGM.md`](../../Inbox/Models/EGM.md)); the mock files it on the
  inbox's next read ([`../../Inbox/Implementations/EGM.md`](../../Inbox/Implementations/EGM.md),
  `MockCoachingNotices`).
- `[lily/Features/Coaches/Interfaces/BookingsStore.swift:BookingsStore.takeUntoldFailure]` (2026-12-15, the
  last wave): hands over the failure a quiet read kept for the next reader, which is then told by no later
  read; `nil` where none is kept. It is for a screen that tells what the failure means itself: Activity reads
  both stores quietly and throws the failure for its own popup, and until this wave the store still held it,
  so the next read that was not quiet (the Coaches tab's, a pull-to-refresh) told the same failure again (the
  second-look review's finding on the notices, N2 of `LAST-FIX-BRIEF.md`). The rule of
  2026-12-13 above ("the next read that is not quiet tells it, unless one answered first") therefore has a
  third way out: unless the screen that asked took it. `CoachProfileStore.takeUntoldFailure()` is the same
  rule for the caller's own coach. Whose failure it is and how it is kept are the loader's
  (`StoreLoader.takeUntoldFailure()`, [`../../../Core/Changes/EGM.md`](../../../Core/Changes/EGM.md)): only
  one kept for the signed-in caller is handed over
  [`lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore.takeUntoldFailure`,
  `lily/Features/Profile/Implementations/SessionHistoryReader.swift:SessionHistoryReader.load()`].
- `[lily/Features/Coaches/Interfaces/BookingNoticeOpening.swift:BookingNoticeOpening.openRow]` (2026-12-15,
  the last wave): a row that drew `booking` leads to the session's page, which opens on what the row showed.
  The caller's bookings hold only what they booked, so a session they gave has no other copy for the first
  frame: opened by its id alone, as a notice opens one, the page of a given session stood empty until its own
  read answered (Q1 of `LAST-FIX-BRIEF.md`). A row is no news, as a conversation's card is none: the coaches'
  lists are left as they are. Since this wave an Activity row opens through `openRow`, where the entry of
  2026-12-13 had it go through `open(for:bookingID:from:tellingTheLists:)` with `tellingTheLists: false`; a
  conversation's card still goes through `openCard(for:bookingID:)`, by the id, since a card carries no
  booking.
- `[lily/Features/Coaches/Interfaces/RequestSheetRaising.swift:RequestSheetRaising]` (2026-12-16, the
  improvements round: the request's sheet): the sheet stands above the page the request is made on, so it
  outlives that page once the request went through and the caller is led on under it. `raise(_:on:)` raises the
  sheet for `request`, whose form is filled on `form`, and answers whether it did: one sheet stands at a time,
  so a caller answered `false` has no sheet and lets its request go. `takeDown(_:)` says that `request` is no
  longer asked for (its start was taken, its offer changed, its coach takes no bookings): its sheet goes down,
  unless it already says the request was sent. `say(_:of:on:)` says that `request`, sent from `form`, went
  through: its sheet says so with `sent`, and the caller is led on from there; with that sheet down the
  conformer does what `leadOn(with:)` does. `leadOn(with:)` is for a request that went through with its sheet
  down: the caller is led on at once, unless the sheet had yielded to a screen they asked for, which leads
  nowhere and has the page told so. When the caller is led on, and that it is once, is the conformer's to keep
  ([`../State/EGM.md`](../State/EGM.md)).
  (Since 2026-12-18, the fixes before the merge: `leadOn(with:of:)` names the request beside the booking, and a
  request that came to nothing is told with `cameToNothing(_:)`; the item of that date at the end of this section.)
- `[lily/Features/Coaches/Interfaces/PackSheetRaising.swift:PackSheetRaising.say(_:of:)]` (2026-12-16, the
  improvements round: the request's sheet): `request` went through: its sheet says so with `pack`, and the
  caller is led on from there; with that sheet down they are led on at once, unless it had yielded to a screen
  they asked for. The sheet stands above the coach's page the pack is asked on, and outlives it as a session
  request's does.
- `[lily/Features/Coaches/Interfaces/RequestSheetStanding.swift:RequestSheetStanding]` (2026-12-16, the
  improvements round: the request's sheet): `id` is how the host knows whose sheet stands: a session's request
  by its `clientBookingId`, "Get a pack" by its model's own id, one per sheet whatever id its request goes out
  under.
  (Superseded 2026-12-18, the fixes before the merge, for a session's request: by the request's own `id`, which stays
  when it is asked anew under another `clientBookingId`; `logName` still names the id it goes out under.)
  `logName` names the request in a log line by its kind and the id it goes out under, and by nothing
  else. `sentRequest(of:)` is the request once it went through, as My sessions shows it: what a landing made for
  it carries. `sheetClosedUnsent()`: the sheet went down with the request still to send. `ledNowhere()`: the
  request went through and the caller is led nowhere, its sheet having yielded to a screen they asked for; what
  the request was made on stands again as before it. `holdsSheet(saying:)`: whether the sheet that says `sent`
  cannot close yet, something written on it being on its way; `false` unless a conformer says otherwise
  [`lily/Features/Coaches/Interfaces/RequestSheetStanding.swift:RequestSheetStanding.sheetClosedUnsent`,
  `lily/Features/Coaches/Interfaces/RequestSheetStanding.swift:RequestSheetStanding.ledNowhere`].
- `[lily/Features/Coaches/Interfaces/BookingWordGating.swift:BookingWordGating]` (2026-12-18, the fixes before the
  merge: a word is given only on what was asked): the one rule for a write that is the caller's word on a booking. The
  word is for the booking as the caller saw it. What happened to it while the app was in the background reached the
  screen by no notice, so a copy from before the app's last return is read first, and nothing is written when that
  read fails; nor on a booking that no longer stands as the caller saw it. Nothing is read on the return itself: only
  a word asks. `stay` is the stay the app is in, what a screen stamps a copy with as it asks the backend for it.
  `standing(of:about:in:)` answers how `asked`, the booking as the caller saw it at the tap or when the question they
  answered was raised, stands in `holder` for a word `about` it. `asksAgain(toCancel:after:at:)` answers what becomes
  of a cancel's question whose booking moved behind it, to `fresh`: the question is put again only where its words
  change, a request that became a session (`true`); where the same words would name another time the caller is told to
  look again, through the popup, and where nothing is left to cancel the screen already shows why (`false` for both,
  and a cancel is a new tap on what the screen then shows). Before this date the rule was a cancel's alone, each
  screen compared its own copy with no thought for its age, and a question was put again word for word after a session
  only moved in time, which read as a tap that did not register and whose second tap cancelled the moved session
  [`lily/Features/Coaches/Interfaces/BookingWordGating.swift:BookingWordGating.standing(of:about:in:)`,
  `lily/Features/Coaches/Interfaces/BookingWordGating.swift:BookingWordGating.asksAgain(toCancel:after:at:)`].
- `[lily/Features/Coaches/Interfaces/BookingWordGating.swift:BookingHolding]` (2026-12-18, the fixes before the
  merge): `copy(of:)` is the copy held now, with the stay of the app it was read in, and `nil` where none is held: a
  page whose booking is gone, a list that no longer holds it. `read(_:)` reads the booking again (`GET
  /api/bookings/{id}`), aloud, and takes the answer in place of the copy; it answers nothing, and the rule looks at
  `copy(of:)` again to learn what came of it. A holder is the screen's own copy and nothing shared: the session's page
  holds one booking, the bookings store the caller's as the person who booked, the Coaching pane's model the caller's
  as the coach [`lily/Features/Coaches/Interfaces/BookingWordGating.swift:BookingHolding.copy(of:)`,
  `lily/Features/Coaches/Interfaces/BookingWordGating.swift:BookingHolding.read(_:)`].
- `[lily/Features/Coaches/Interfaces/BookingsStore.swift:BookingsStore]` (2026-12-18, the fixes before the merge): the
  store holds each copy with the stay of the app it was read in and reads one again where a word on it asks
  (`BookingHolding`). The staleness rules of its lists are as they were: nothing is read because the app came back.
- `[lily/Features/Coaches/Interfaces/PacksStore.swift:PacksStore.countSession(_:was:sentAfter:recordedAfter:)]`
  (2026-12-18, the fixes before the merge: requests and packs): what a pack has left is still the backend's count of
  its sessions, but a write moves it here only where this device knows the booking to be that write's own doing; a
  side is read again whenever a booking changed anywhere else, or changed here in a way the device cannot tell the
  list from. `listAnswers(as:)` is how many list answers that side has taken in: what a write on a session notes
  before it is sent. `countSession` is handed a booking as its own write just made it, beside the booking as it was
  (`nil` for a request the caller's bookings did not hold), and counts the session as the booking now stands.
  `answers` is that side's `listAnswers` when the write was sent: a list taken in since may hold the session already,
  so the count is left alone and the side owes a read. `previous` is the change counter before the write's answer was
  recorded; a side whose count was settled here stays fresh for that one change, so its own booking costs it no read.
  What was wrong: a request answered again after the packs were read, and a list taken in while a request was out,
  were each counted on top of a count that already held the session, so a pack's count was one off until its next read
  [`lily/Features/Coaches/Interfaces/PacksStore.swift:PacksStore.listAnswers(as:)`].
- `[lily/Features/Coaches/Interfaces/RequestSheetRaising.swift:RequestSheetRaising.leadOn(with:of:)]` (2026-12-18, the
  fixes before the merge: requests and packs): `leadOn(with:of:)` is for `request` that went through, as `booking`,
  with its sheet down by then: the caller is led on at once, unless the sheet had yielded to a screen they asked for,
  which leads nowhere and has the page told so. The request is named because its sheet is known by the request's own
  `id`, which is no longer the booking's once a request was asked anew under another id
  ([`../Models/EGM.md`](../Models/EGM.md), `BookingRequest`). `cameToNothing(_:)`: `request` came to nothing: it was
  refused, or its sheet went down before it was sent; a sheet that yielded while it was out waits for no answer of it.
  `PackSheetRaising.cameToNothing(_:)` is the same for a pack's request that was refused. Without the word a sheet
  that yielded kept what stood on it, and through it the page's model, until the same id was raised again or the
  session ended [`lily/Features/Coaches/Interfaces/RequestSheetRaising.swift:RequestSheetRaising.cameToNothing`,
  `lily/Features/Coaches/Interfaces/PackSheetRaising.swift:PackSheetRaising.cameToNothing`].
- `[lily/Features/Coaches/Interfaces/MyCoachRepository.swift:MyCoachRepository.addPhoto(_:)]` (2026-12-22, photos):
  `requestPhotoUpload(_:)` answers where to PUT a coach photo and its small copy and needs no coach yet, so the
  become-a-coach flow uploads before the coach exists. `addPhoto(_:)` makes the uploaded photo the coach's last
  one; a repeat of an upload already added answers the coach as stored, and a coach who holds as many as one may
  is `.photo(.limitReached)`. `orderPhotos(_:)` sets the order of the photos the coach holds; `ids` must be
  exactly theirs, or the backend names the race (`.tryAgain`). `removePhoto(id:)` removes one; an id the coach
  does not hold answers the coach as stored. All three writes answer the whole coach, and someone who is no coach
  is `.coachNotFound`
  [`lily/Features/Coaches/Interfaces/MyCoachRepository.swift:MyCoachRepository.orderPhotos(_:)`,
  `lily/Features/Coaches/Interfaces/MyCoachRepository.swift:MyCoachRepository.removePhoto(id:)`].
- `[lily/Features/Coaches/Interfaces/CoachPhotoWriting.swift:CoachPhotoWriting.addPhoto(uploadID:width:height:quietly:)]`
  (2026-12-22, photos): the ticket throws, since the caller words an upload's failure itself; the three writes
  never throw. `addPhoto` answers the photo as stored, or why it was not, which was reported to the shared
  popup unless `quietly`: the become-a-coach flow adds several at once and tells of them together. The reason is
  the caller's to act on (whether another try has anything to gain, and whether the upload still stands), never
  to report again. `orderPhotos`
  and `removePhoto` answer whether the write landed, a failure having been reported. A write whose answer was lost
  and that is found to have landed counts as landed
  [`lily/Features/Coaches/Interfaces/CoachPhotoWriting.swift:CoachPhotoWriting.orderPhotos(_:)`,
  `lily/Features/Coaches/Interfaces/CoachPhotoWriting.swift:CoachPhotoWriting.removePhoto(id:)`].

## Side Effects

- None. This directory declares protocols; all I/O belongs to the conformers.
- (2026-12-13, the corrections round) Still none. `quietly:` on `BookingsStore` and `CoachProfileStore` names
  an effect a conformer withholds (the report to the shared popup) and performs nothing here;
  `CoachCache.store(areaName:of:)` is the conformer's to keep or to drop.
- (2026-12-15, the last wave) Still none. `takeUntoldFailure()` names something a conformer gives up (a failure
  it would have told) and `openRow(of:as:from:)` a landing the conformer makes; neither performs anything
  here.
- (2026-12-16, the improvements round: the request's sheet) Still none. The three protocols name effects of
  their conformers (a sheet raised and lowered, a landing made, a page told) and perform nothing here; the
  default of `RequestSheetStanding.holdsSheet(saying:)` answers `false` and does nothing.
- (2026-12-18, the fixes before the merge) Still none. `BookingHolding.read(_:)` names a request and a report its
  conformer makes, `BookingWordGating.asksAgain(toCancel:after:at:)` a popup its conformer raises,
  `PacksStore.listAnswers(as:)` a count its conformer keeps, and `cameToNothing(_:)` something a host lets go of;
  nothing is performed here.
- (2026-12-22, photos) Still none. The four routes and the report `quietly` withholds are the conformers'.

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
- `CoachDoorHints` and `SessionMessaging` (2026-12-11), under the same command: `CoachDoorHintsTests`
  (`lilyTests/Coaches/CoachDoorHintsTests.swift`), over `SnapshotCoachDoorHints` on `InMemoryListSnapshotStore`
  (`nobodyPutTheCardAwayOnADeviceThatHoldsNothing`, `aCardPutAwayStaysAwayForThatCallerAlone`,
  `aGuestsAnswerIsKeptApartFromEveryAccounts`, `theHintGoesWithTheSession`, `aRunWithoutSnapshotsKeepsNothing`),
  whose `theProfilesRowFollowsWhatTheBackendSaidOfTheCaller` pins `CoachProfileStore.profileRow` over
  `SpyCoachProfileStore`; and `SessionMessengerTests` (`lilyTests/Coaches/SessionMessengerTests.swift`), over
  `SessionMessenger` on `FakeConversationStarter` (`theConversationIsWithTheOtherSideOfTheBooking`,
  `noConversationIsOfferedWithoutChatOrWithADeletedAccount`, `aSecondTapWhileOneIsOpeningIsDropped`,
  `aConversationThatDidNotStartOpensNothing` and, since 2026-12-13,
  `aPersonWithNoBookingIsWrittenToByTheSameRules` for `offersChat(with:)` and `conversation(with:)`: offered
  by the same rule, a booking's conversation and a second tap dropped while the person's is opening, nothing
  started for an account that is gone, one start and one info line, "opened from the card of user <id>").
  `BookingNoticeOpening`'s page over the pane:
  `BookingNoticeOpenerTests` ([`../Services/EGM.md`](../Services/EGM.md)).
- The requirements Phase 2 changed or added (2026-12-11, Phase 2), under the same command, in
  `lilyTests/Coaches/` unless a path says otherwise. `BookingRepository.approve(id:message:)`:
  `ApproveInviteRequestTests` over `RemoteBookingRepository` (`anApprovalCarriesItsMessageAndNoBodyWithoutOne`,
  `anApprovalWithAMessageMapsItsRefusals`: `.contentRejected`, the fallback for a body the backend finds
  invalid, `.bookingNotPending`, `.notYourBooking`) and `MockInvitationRulesTests` over the mock
  (`anApprovalKeepsTheMessageTheCoachSent`, `aRepeatedApprovalKeepsTheFirstMessage`,
  `aMessageOverTheLimitApprovesNothing`, `anApprovalsRefusalsComeInTheBackendsOrder`,
  `aRefusedApprovalKeepsNoMessage`). `BookingWriting.approve(_:message:)`: `BookingWriterInvitationTests` over
  `BookingWriter` (`anApprovalCarriesItsMessageTrimmedAndABlankOneAsNone`, with the log naming no word of the
  message; `aLostRaceRepeatsTheApprovalWithItsMessage`; `anApprovalWhoseAnswerWasLostIsReadBack`;
  `aMessageTheWordFilterRefusesApprovesNothing`;
  `anApprovalOfARequestThatMovedIsReportedAndTheBookingReadBack`). `MyCoachRepository.saveInvitation(_:)`:
  `ApproveInviteRequestTests.theUsualTextIsPutWithItsTextOrWithAnEmptyBody` and
  `theUsualTextMapsItsRefusalsAndItsFallback` (`.contentRejected`, `.coachNotFound`, `.coachUpdateFailed`,
  `.network`), and over the mock `MockInvitationRulesTests.theUsualTextIsSavedTrimmedAndClearedByABlankOne`,
  `theUsualTextsRefusals` and `theUsualTextIsReadByTheOwnerAlone` (the owner's read carries the text, a read
  as anyone and the list never, both the meeting point). `CoachProfileStore.saveInvitation(_:)`:
  `MyCoachStoreInvitationTests` over `MyCoachStore` (`theUsualTextIsSavedTrimmedAndTheCoachKeptInStep`,
  `aBlankTextClearsIt`, `aSaveRepeatsALostRaceAndReportsARefusal`, `aSaveWhoseAnswerWasLostIsReadBack`,
  `aCoachTheBackendNoLongerHasIsReported`, `nothingIsSentForSomeoneWhoIsNoCoachOrForAGuest`,
  `aReadThatWasOutWhileTheTextWasSavedRunsOnceMore`, `aProfileSaveKeepsTheUsualTextItsAnswerCarries`); that
  the sheet asks it only after an approval that landed, over `SpyCoachProfileStore`:
  `ApproveInviteViewModelTests.theUsualTextIsSavedAfterTheApprovalLanded` and
  `nothingIsSavedWhenTheApprovalDidNotLand`. `SessionMessaging.send(_:about:as:)`: `SessionMessengerTests`
  over `SessionMessenger` on `FakeConversationStarter` and `FakeRoomMessageSender`
  (`aMessageGoesIntoTheConversationAndTheNextCostsItsSendAlone`, `theCoachsMessageGoesToWhoeverBooked`,
  `wordsThatDidNotGoAreSentAgainUnderTheSameId`, `aMessageThatFailedAnswersWhatFailedIt` for `.failed` with
  its error, `.dropped` where the conversation did not open and `.sent`,
  `nothingIsSentWhereNoConversationIsOfferedOrOpens`, `aSecondMessageWhileOneIsOnItsWayIsDropped`, which also
  expects no conversation meanwhile); what a screen does with the three outcomes is pinned through
  `RequestSentModelTests`. `BookingNoticeOpening.open(for:bookingID:from:tellingTheLists:)`:
  `BookingNoticeOpenerTests.aConversationsCardOpensTheSessionAndMarksNothingStale` for `false`, and the
  suite's other tests, which make the three-argument call, for a notice
  (`aBookersNoticeOpensTheSessionOverMySessionsAndMarksTheListsStale` among them), in
  `lilyTests/Coaches/BookingNoticeTests.swift`. No unit test pins that the chat's row passes `false`: the call
  is a view's (`BookingRowView`). `CoachLinkOpening`: `CoachLinkRouterTests` over `CoachLinkRouter`
  (`aCoachLinkShowsTheCoachsPageAloneOverFind`, `theSameLinkAgainPushesNothingAndAnotherCoachsTakesItsPlace`,
  `aBuildWithoutCoachesTakesNoLink`, `anyOtherAddressIsLeftAlone`) and through the composition root
  (`aGuestIsShownTheCoachByTheLink`, `aSignedInCallerIsShownTheCoachAndAnInviteLinkKeepsItsRouter`,
  `aDebugLaunchOpensTheCoachsPage`, `aLinkToNobodyOpensAPageThatFindsNoCoach`); held by the chat,
  `MessageLinkOpenerTests` in `lilyTests/Chat/MessageLinkOpenerTests.swift`
  (`aCoachsShareLinkOpensTheirPageInTheApp`, `theCoachLinksLeaveEveryOtherLinkWhereItWent`,
  `aCoachLinkNobodyTakesGoesToTheBrowser`). As rendered (`./scripts/ci.sh ui`):
  `LilyCoachingTests.testTheCoachApprovesWithThePrefilledInvitation`,
  `testARequestIsApprovedWithoutAMessageFromItsPage` and `testATextOfTheCoachsOwnIsKeptForTheNextInvitation`
  (`lilyUITests/LilyCoachingTests+ApproveInvite.swift`),
  `LilyCoachBookingTests.testARequestSentSaysHelloAndTheMessagesStandInTheConversationWithTheCoach`
  (`lilyUITests/LilyCoachBookingTests+RequestSent.swift`),
  `LilyCoachBookingTests.testAConfirmedSessionsCardInTheConversationOpensTheSession`
  (`lilyUITests/LilyCoachBookingTests+ChatCards.swift`) and
  `LilyCoachesTests.testACoachLinkOpensThatCoachsPageForAGuestAndBackLeadsToFind`
  (`lilyUITests/LilyCoachesTests+Link.swift`). Not run in this documentation pass (2026-12-11): the suites
  were read, not executed.
- The requirements and protocols Phase 3 added (2026-12-12, Phase 3), under the same command, in
  `lilyTests/Coaches/`. `BookingRepository`'s seven, over `RemoteBookingRepository` on `FakeAPIClient`:
  `SessionChangeRequestTests` (`aNewTimeAndItsAnswersUseTheirRoutes`, the four routes, the proposed start as
  the body and each answer naming the proposal its caller saw; `anAnswerThatNamesNoProposalSendsNoBody`;
  `theRemovalOfTheNotesAndTheMoveSlotsUseTheirRoutes`, with the range as `from` and `days`;
  `theNotesArePutTrimmedAndWithoutABlankHomework`; `aNewTimesRefusalsBecomeTheirErrors`, one test over nine
  codes, `PROPOSAL_EXISTS` to `.proposalExists` and a `VALIDATION_FAILED` to the fallback among them;
  `theAnswersMapTheirRefusals`, `.proposalNotFound`, `.bookingStarted`, `.bookingNotActive`, `.notYourBooking`
  and `.bookingNotFound`; `theNotesMapTheirRefusals`, `.bookingNotEnded`, `.bookingNotActive`,
  `.contentRejected`, the fallback and `.notYourBooking`; `theRemovalAndTheMoveSlotsMapTheirRefusals`, where
  the read's fallback is `.bookingsUnavailable`; `everyRouteFallsBackToTheBookingsOwnFailure`). The same seven
  over the mock, which holds the backend's rules and their order: `MockProposalRulesTests` for `propose`
  (`theBookerOfAConfirmedSessionProposesAndTheTimeIsHeld`,
  `aMoveByHalfAnHourIsNotStoppedByTheBookingsOwnHalfHours`, `aStartThatCannotBeHadIsUnavailable`,
  `aPausedCoachStillMovesTheSessionsTheyHave`, `aStartTheValidationRefusesIsTheRoutesFallback`,
  `theRefusalsComeInTheBackendsOrder`, `theCalendarIsAskedLastAndTheCoachsStandingBeforeTheGrid`,
  `aBookingWhoseStartPassedTakesNoProposal`, `aSecondProposalIsRefusedUntilTheFirstIsGone`,
  `theSlotsAndTheScheduleCountTheProposedHalfHours`); `MockProposalAnswerTests` for the three answers
  (`theOtherSideAcceptsAndTheSessionMoves`, `acceptingATimeProposedForARequestApprovesIt`,
  `eachSideDoesItsOwnPartOfAProposal`, `anAcceptIsRefusedByHowTheBookingAndTheProposalStand`,
  `aDeclineAndAWithdrawalKeepTheTimeAndFreeTheProposedOne`,
  `theCoachDeclinesTheClientsProposalAndProposesAnother`,
  `anAnswerOrACancelOfTheBookingTakesAStandingProposalWithIt`,
  `anExpiredRequestHoldsNeitherItsTimeNorTheProposedOne`); `MockProposalNamedAnswerTests` for `proposalID`
  and for an answer that finds none standing (`anAnswerThatNamesTheProposalThatStandsLands`,
  `anAnswerThatNamesAProposalThatWasReplacedMovesNothing`, `anAnswerThatNamesNoProposalAnswersWhicheverWaits`,
  `aRepeatOfAnAcceptIsOfTheProposalThatWasTaken`, `whoseAnswerItIsComesBeforeWhichProposalItNames`,
  `aProposalThatLapsedIsAnsweredAgainAndToldToNobody`,
  `aRequestReplayedAfterItsSessionMovedIsStillThatRequest`); `MockNotesRulesTests` for the notes
  (`theCoachWritesTheNotesOfAFinishedSession`, `anEditReplacesBothPartsAndKeepsWhenTheyWereWritten`,
  `thePersonWhoBookedReadsTheNotes`, `notesWaitForTheSessionsEnd`, `theRefusalsComeInTheBackendsOrder`,
  `notesForSomeoneWhoseAccountIsGoneAreRefused`, `aSaveOfTheSameTwoTextsIsNoEdit`, `theCoachRemovesTheNotes`,
  `onlyTheCoachRemovesTheNotes`, `notesOverTheirLengthAreTheRoutesFallback`); and `MockMoveSlotsTests` for
  `moveSlots` (`theBookingsOwnHalfHoursAreFreeAndTheStartItHasIsNoNewTime`,
  `otherBookingsAndTheirProposalsAreTaken`, `theBookingsOwnStandingProposalIsTaken`, `aPausedCoachsHoursCount`,
  `theStartsAreForTheBookingsOwnLength`, `noLeadIsOwedAndOnlyAStartAheadInsideTheHorizonIsFree`,
  `aBookingThatCanNoLongerMoveHasNowhereToGo`, `theReadIsTheBookingsTwoPartiesAlone`).
  `BookingWriting`'s six, over `BookingWriter` on `FakeBookingRepository`: `BookingWriterProposalTests`
  (`aProposalLandsInTheCallersBookingsAndIsLogged`, `theCoachsProposalTellsTheSiblings`,
  `aProposalThatLostARaceIsSentAgainOnce`, `aProposalWhoseAnswerWasLostIsReadOffTheBooking`,
  `anotherSidesProposalIsNotTakenForTheCallersOwn`,
  `aRefusedProposalIsReportedAndOnlyNewsOfTheBookingIsReadBack`,
  `anAcceptedTimeMovesTheSessionInTheCallersBookings`, `acceptingATimeProposedForARequestApprovesIt`,
  `anAcceptWhoseAnswerWasLostIsReadOffTheBooking`, `anAcceptWithNothingLeftToAcceptShowsTheBookingAsItStands`,
  `aDeclineAndAWithdrawalLeaveTheBookingAtItsTime`, `aLostDeclineOrWithdrawalIsSettledByTheBooking`,
  `aGuestProposesAndAnswersNothing`); `BookingWriterStaleAnswerTests`, for an answer that does not say what
  the screen expected (`aProposalSentAgainAfterItLandedUnseenIsTheOneThatStands`,
  `aProposalThatStandsInTheWayIsStillARefusal`, `onlyAProposalIsJudgedAsItsOwnRepeat`,
  `anAnswerNamesTheProposalItsCallerSaw`, `anAcceptOfAProposalThatWasReplacedMovesNothing`,
  `aDeclineOfAProposalThatWasReplacedTurnsNothingDown`,
  `aWithdrawalTheAcceptOvertookAnswersTheSessionWhereItMoved`,
  `aLostWithdrawalTheAcceptOvertookIsJudgedTheSame`; its last two,
  `anApprovalTheAcceptOvertookIsNotLoggedAsAnApprovalWithAMessage` and
  `anApprovalAtTheRequestsOwnTimeIsLoggedAsOne`, are about `approve(_:message:)` beside a proposal); and
  `BookingWriterNotesTests` (`theNotesAreSavedTrimmedAndTheSiblingsAreTold`,
  `anEditIsLoggedAsOneAndTheWordsNeverAre`, `aSaveThatLostARaceIsSentAgainOnce`,
  `aSaveWhoseAnswerWasLostIsReadOffTheBooking`, `earlierNotesAreNotTakenForTheEdit`,
  `aRefusedSaveIsReportedAndOnlyNewsOfTheBookingIsReadBack`, `theNotesAreRemovedAndTheSiblingsAreTold`,
  `aRemovalIsRepeatedReadBackAndReportedAsEveryWriteIs`,
  `theNewRefusalsAreExpectedAndSayTheBookingMoved`). `CoachSideAnswers`: `CoachSideAnswersTests`, over
  `CoachAnswerLedger`, `CoachSideBookingWriter` and the Coaching pane
  (`anAnswerIsNewerOnlyThanAListReadBeforeItsWrite`, `theScreensWriterKeepsWhatItAnswersForTheCoachsSideAlone`,
  `aPanesOwnWriteShowsOnceAndALaterReadIsTheNewerWord`, `anAnswerAtAnotherStartStandsWhereThatStartBelongs`).
  `CoachStartsPicking`: `select(_:)` and `isSelected(_:)` through each conformer,
  `CoachScheduleViewModelTests.onlyAFreeStartCanBeChosen` and
  `NewTimeViewModelTests.onlyAFreeStartOfTheWeekOnScreenCanBeChosen`; the rest of the protocol through those
  two suites and `NewTimeRefusalTests` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). No unit test holds
  the protocol itself: there is no double of it, and the view that reads it is not under unit test. As
  rendered against the mock world (`./scripts/ci.sh ui`):
  `LilyCoachBookingTests.testACoachsProposedTimeIsAcceptedOnTheSessionsPageWhichThenShowsIt`,
  `testACoachsProposedTimeIsDeclinedAfterAQuestionAndTheSessionKeepsItsTime` and
  `testTheNextSessionIsMovedByHalfAnHourOverItsOwnTime` (`lilyUITests/LilyCoachBookingTests+NewTime.swift`),
  `LilyCoachingTests.testTheCoachProposesANewTimeFromASessionsPageAndWaitsForTheAnswer`, which also
  withdraws (`lilyUITests/LilyCoachingTests+NewTime.swift`),
  `LilyCoachingTests.testTheCoachWritesTheNotesOfAFinishedSessionAndEditsThem` and
  `testTheCoachRemovesTheNotesAfterTheQuestionAndTheInvitationStandsAgain`
  (`lilyUITests/LilyCoachingTests+Notes.swift`) and
  `LilyCoachBookingTests.testAFinishedSessionsPageShowsTheCoachsNotesAndHomework`
  (`lilyUITests/LilyCoachBookingTests+Notes.swift`). No UI test walks a write of a new time or of the notes
  that is refused, and none answers a proposal that was replaced meanwhile. Not run in this documentation
  pass (2026-12-12): the suites were read, not executed.
- The four pack protocols (2026-12-12, Phase 4), each pinned through its conformer under `./scripts/ci.sh
  unit`, the suites in `lilyTests/Coaches/`. `PackRepository`, the remote side: `PackRoutesTests`
  (`aRequestIsPostedToTheCoachWithThePackAsSeen`, `theListsAskForOneSideAndReadThePacksKey`,
  `onePackAndTheFourWritesAreUnderTheCoachsPath`, `aBackendWithoutPacksHoldsNone`,
  `onlyAMissingListRouteReadsAsNoPacks`, `theDaysCapOnRequestsIsAThrottleWithItsWait`,
  `thePackCodesBecomeTheirOwnErrors`, `theWrongSideIsToldItIsTheOtherSides`, `eachRouteHasItsFallback`,
  `aSessionFromAPackIsAskedOnTheBookingsRoute`); the mock's side of the same rules: `MockPackRulesTests`,
  `MockPackBackendRulesTests`, `MockPackSessionTests`, `MockOfferPacksTests`
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)). `PacksStore`: `MyPacksStoreTests` and, for
  `countSession`, `BookingWriterPackCountTests` ([`../State/EGM.md`](../State/EGM.md)). `PackWriting`:
  `PackWriterTests` (`aRequestLandsInTheCallersPacksAndIsLogged`, `aRequestThatLostARaceIsSentAgainOnce`,
  `aRequestWhoseAnswerWasLostIsLookedUp`, `anotherPersonsPackUnderTheIdIsNotOurs`,
  `aPackTheOfferNoLongerListsIsReportedAndInvalidatesTheCoach`,
  `aReusedIdAndTheCapAreReportedAndThePacksAreReadAgain`, `aGuestWritesNothing`,
  `theCoachApprovesOneRequestAndDeclinesAnother`, `theAskerWithdrawsARequestAndClosesAPack`,
  `theCoachClosesAPackToo`, `aWriteThatLostARaceIsRepeatedOnce`, `aLostAnswerIsSettledByThePackReadBack`,
  `aReadBackThatFailsKeepsTheFailure`, `aRefusalAStaleScreenEarnedIsReadBackAndShown`,
  `packRefusalsAreExpectedAndFaultsAreNot`) and `PackWriterOutcomeTests`
  (`aRequestThatLosesTheRaceTwiceIsTold`, `aWriteThatLosesTheRaceTwiceIsTold`,
  `aRequestWhoseOutcomeNobodyLearntRecordsAChange`, `theDaysCapIsAToldRefusal`,
  `aFailedReadAfterARefusalLeavesTheRefusalOnThePopup`, `aPackThatIsGoneIsToldAndTheListsReadAgain`,
  `theOtherSidesWriteIsToldAndChangesNothing`, `aPackThatHadEndedByItselfIsNotLoggedAsClosedByTheCaller`).
  `PackRequestKeeping`: `PackRequestRepeatTests`, over `PlayerPackHarness` and the request sheet's model
  (`aRepeatOnANewSheetFindsTheStoredPackUnderTheIdTheDeviceKept`,
  `anotherPackAnotherPriceAnotherLengthAndAnotherCallerGetIdsOfTheirOwn`,
  `theIdOutlivesItsSheetAndGoesWithTheSession`, `theIdIsKeptOnlyWhileItsRequestMayStillWait`,
  `aRepeatThatFindsTheEarlierRequestEndedAsksAnew`). `BookingNoticeOpening.openCard(for:bookingID:)` is
  pinned by no test of its own: the opener's side of a card's tap is
  `BookingNoticeOpenerTests.aConversationsCardOpensTheSessionAndMarksNothingStale`, which calls the
  four-argument requirement ([`../Services/EGM.md`](../Services/EGM.md)). No unit test holds `PacksStore` or
  `PackRequestKeeping` as a double. As rendered against the mock world (`./scripts/ci.sh ui`): the walks in
  `lilyUITests/LilyCoachBookingTests+Packs.swift` and `+PackCards.swift`, `LilyCoachesTests+Packs.swift`,
  `LilyCoachingTests+Packs.swift` and `+PackCards.swift` ([`../Views/EGM.md`](../Views/EGM.md)).
- Phase 4 as run (2026-12-12): after the review's fixes of that evening nothing could be run on a simulator
  (`xcodebuild` had lost the simulator service system-wide; `docs/notes/build-test-and-simulator.md`, same
  date). The tree compiles for all three targets and lints; the unit and UI numbers of the suites named in the
  bullet above are owed after a reboot.
- (2026-12-13, the corrections round) Under the same command; this entry names the suites and claims no run
  (the numbers are the notes' to carry, `docs/notes/coaches.md`, 2026-12-13).
  - `BookingsStore` and `CoachProfileStore`, the quiet reads, through their conformers:
    `MyBookingsStoreTests` (`aQuietReadKeepsItsFailureForTheNextReader`,
    `aReloadAsksInsideTheWaitAfterAFailureQuietlyOrAloud`, `aQuietReadThatAnswersLeavesNothingToTell`) and
    `MyCoachStoreTests.aQuietReadReportsNothingAndAQuietReloadAsksInsideTheWait`
    ([`../State/EGM.md`](../State/EGM.md)); the quiet caller in `SessionHistoryReaderTests` and
    `SessionHistoryUnreadTests` (`lilyTests/Profile`). The two doubles in
    `lilyTests/Support/CoachScreenDoubles.swift` count the quiet loads and reloads apart
    (`quietLoadCount`, `quietReloadCount`).
  - `CoachStartsPicking`: `weeks`, `state(of:)`, `show(_:)` and the choice that stays a page away through
    each conformer, `CoachScheduleWeeksTests`, `CoachScheduleReadsTests` and `NewTimeWeeksTests`
    ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)); the suites of Phase 3 keep reading `state` and
    `showsOwnZone` through the tests' extension in `lilyTests/Support/CoachScheduleHarness.swift`. No test
    reads `showsOwnZone(in:)` for a week that is not on screen.
  - `CoachCache`, the area's name: `CoachPageAreaTests.theCacheKeepsANameWithItsCoachAndForItsSpot` (a coach
    the cache does not hold keeps no name, another spot reads none, the name leaves with the coach and with
    the session, `NoOpCoachCache` keeps none) and `theAreaIsNamedOncePerPageAndKeptWithTheCachedCoach`.
  - `PackRepository.cancel`'s notice is not this directory's to pin: the mock's side is
    `MockCoachingNoticesTests` (`lilyTests/Inbox`,
    `whatTheCallerTookBackIsTheOtherPersonsToRead`, `whatTheOtherPersonTookBackIsFiledForTheCallerOnce`).
- (2026-12-15, the last wave) Under the same command; this entry names the suites and claims no run.
  - `takeUntoldFailure()`: the rule is pinned at the loader, `StoreLoaderQuietTests`
    (`aFailureTheAskingScreenTookIsToldByNoLaterCall`, `nothingIsTakenThatIsNotKeptForTheCaller`,
    `lilyTests/Changes`), and through the caller that takes it, `SessionHistoryReaderTests`
    (`aFailureThrownIsTakenFromTheStoreThatKeptIt`, `theOwnCoachIsReadQuietlyAndAskedAgainAfterAFailedRead`)
    and, over the real stores, `ActivitySessionsRetryTests`
    (`tryAgainAsksForTheCallersBookingsInsideTheWaitAfterAFailure`,
    `aFailedReadOfTheOwnCoachRaisesOnePopupAndTheRetryAsksAgain`: one popup, the screen's, never the store's
    before it nor after it; `lilyTests/Profile`). No test of `MyBookingsStoreTests` or `MyCoachStoreTests`
    calls the store's own `takeUntoldFailure()` directly.
  - `openRow(of:as:from:)`: `BookingNoticeOpenerReadTests.aRowsBookingTravelsWithTheSessionsPage` (the page
    is pushed with the row's booking, on either side, and the row is no news), the caller's side in
    `SessionHistoryReaderTests.aRowOpensItsSessionOnTheCallersSideWithItsBookingAndWithoutNewsForTheLists`,
    and through the composition root
    `AppDependenciesActivityTests.aGivenSessionsRowShowsItsPageOverCoachingWithTheRowsBooking` and
    `aTakenSessionsRowShowsItsPageOverMySessionsAndLowersTheProfileSheet` (`lilyTests/App`). UI:
    `LilyProfileTests.testACoachsActivityAlsoListsTheSessionsTheyGave`
    (`lilyUITests/LilyProfileTests+Sessions.swift`).
- (2026-12-16, the improvements round: the request's sheet) Under the same command; this entry names the suites
  and claims no run.
  - `RequestSheetRaising` and `PackSheetRaising` have no double: the suites give the two view models the real
    host (`CoachScheduleHarness.sheet`, `PlayerPackHarness.sheet`, and a host of its own in
    `CoachRequestCountTests`), so each word is pinned with its one conformer. `RequestSheetRaising`:
    `RequestSheetHostTests`, `RequestSheetYieldTests`, `CoachScheduleLandingTests`
    (`aRequestTheSheetCannotBeRaisedForIsLetGo` for a `raise` answered `false`; the two `…LeadsOnAtOnce` for
    `takeDown`, the host's sheet being down once the page dropped its request, and for `leadOn(with:)`) and
    `CoachScheduleRequestTests.aRequestThatLandsSaysSoOnItsSheet` for `say`. `PackSheetRaising`:
    `PackSheetHostTests` and `PackRequestViewModelTests.aRequestThatLandsSaysSoOnItsSheet`
    ([`../State/EGM.md`](../State/EGM.md), [`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
  - `RequestSheetStanding`: `sentRequest(of:)` by what the hosts' two closures are handed (`.session(id:)` in
    `RequestSheetHostTests`, `.pack(id:)` in `PackSheetHostTests`); `sheetClosedUnsent()` by
    `RequestSheetHostTests.aFormClosedUnsentIsToldToItsPage`; `ledNowhere()` by `RequestSheetYieldTests`;
    `holdsSheet(saying:)` by `CoachScheduleRequestTests.doneWaitsForAFirstMessageThatIsOnItsWay`. No test names
    the default: it is what lets Done close a pack's sent page
    (`PackSheetHostTests.doneIsThenTheSheetsLeavingAlone`).
  - Known and left: both raising protocols name the view models themselves (`CoachScheduleViewModel`,
    `PackRequestViewModel`), not a protocol of the page.
- (2026-12-18, the fixes before the merge) Under `./scripts/ci.sh unit`; the suites were read, not executed, in this
  documentation pass, and the run is the merge gate of 2026-12-18.
  - `BookingWordGating` and `BookingHolding`: `BookingWordGateTests` (`lilyTests/Coaches`, the real gate over a holder
    of its own, `Screen`: `aCopyOfThisStayIsJudgedAsItIsHeldAndNothingIsRead`,
    `aCopyFromBeforeTheAppWasAwayIsReadOnceAndJudgedAsItThenStands`, `aCopyThatCouldNotBeReadIsNotWrittenOn`,
    `aBookingTheScreenHoldsNoMoreIsNotWrittenOn`, `aWordAboutAProposalIsHeldAgainstTheProposal`,
    `aCancelsQuestionIsPutAgainOnlyWhereItsWordsChange`); and with the three real holders,
    `MyBookingsStoreRereadTests` and `MySessionsCancelQuestionTests` (the store), `SessionPageReturnTests` and
    `SessionPageWordTests` (the page), `CoachingDashboardWordTests` (the pane) ([`../State/EGM.md`](../State/EGM.md),
    [`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
  - `PacksStore.listAnswers(as:)` and `countSession(_:was:sentAfter:recordedAfter:)`: `BookingWriterPackReplayTests`
    (`aRequestAnsweredAgainAfterThePacksWereReadIsNotCountedTwice`,
    `aListTakenInWhileTheRequestWasOutIsNotCountedOnTopOf`,
    `aCancelAnsweredAsTheOtherSideLeftItGivesNothingBackTwice`,
    `aCancelAnsweredAgainAfterNobodyLearntItsOutcomeGivesNothingBackTwice`) and `BookingWriterPackCountTests`, whose
    `aRefusedWriteThatReadTheBookingBackMovesTheCountToo` is re-pinned as
    `aRefusedWriteThatReadTheBookingBackLeavesThePackToItsNextRead`.
  - `RequestSheetRaising.leadOn(with:of:)` and `cameToNothing(_:)`, with the real host: `RequestSheetYieldTests`
    (`aYieldedRequestThatIsRefusedIsLetGo`, `aYieldedRequestsAnswerLeavesAnotherPagesSheetAlone`,
    `twoRequestsThatYieldedAreEachOwedTheirOwnAnswer`, `noSecondRequestIsBegunWhileTheFirstIsOut`),
    `CoachScheduleRepeatTests` and `CoachScheduleUnreadPacksTests` ([`../State/EGM.md`](../State/EGM.md),
    [`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
  - On screen: the coach UI classes were split for the CI's shards. The walks this file cites under
    `LilyCoachingTests+Packs` are `LilyCoachSetupTests`' now, in a file of the same suffix, and those under
    `LilyCoachBookingTests+ChatCards`, `+NewTime` and `+Notes` are `LilyCoachSessionsTests`'; the test names are as
    they were, and the entries above name the classes of their dates.
  - Not pinned: `PackSheetRaising.cameToNothing(_:)` by a test that names it (no test of `PackSheetHostTests` refuses
    a pack's request after its sheet yielded); `BookingsStore`'s two inherited requirements on the double
    `SpyBookingsStore`, which answers a copy and reads nothing.
- **2026-12-22, photos.** `lilyTests/Coaches/CoachPhotoWritesTests.swift`: `CoachPhotoWritesTests` pins the four
  requirements of `MyCoachRepository` on the remote conformer (`theRoutesAreTheContracts`) and `CoachPhotoWriting`
  on the store (`anAddedPhotoIsTheStoresAndTheListsReload`, `anOrderAndARemovalAnswerWhetherTheyLanded`,
  `aLostAnswerIsReadBack`, `aRaceIsTriedOnceMoreAndARefusalReported`, `anOrderOverAChangedSetReadsTheCoachAgain`,
  `aQuietAddReportsNothing`,
  `nothingIsWrittenForAGuest`); `MockCoachPhotoRulesTests`, in the same file, pins the mock conformer's rules.
  `CoachPhotoWriting`'s caller is pinned over the real store in
  `lilyTests/Coaches/CoachPhotosModelTests.swift` and `CoachPhotosModelTests+Failures.swift`
  (`CoachPhotosModelTests`, which acts on the reason an add answers) and in
  `lilyTests/Coaches/CoachWizardPhotosTests.swift`.

- **2026-12-26, the review's low bucket (LA2-04, LA3-17): written, compiled, not run.** `CoachStartsPicking`'s
  extension holds `nextWeek`, `chosenWeek` and the default `showNextWeek()` and `showPreviousWeek()`, which the
  two conformers no longer repeat (`lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:nextWeek`).
  `isSelected(_:)` is gone: the grid draws `WeekSpan.choice(_:)`, and the tests ask that.
