# Coaches: Implementations

Source: `lily/Features/Coaches/Implementations/`

The concrete types behind the protocols of [`../Interfaces/EGM.md`](../Interfaces/EGM.md): the four repositories
over the Laurel backend, the writers every coaching screen shares, the session's caches and device hints, and
the mock world (one in-memory instance behind the four repository protocols, with its fixtures).
`lily/App/AppDependencies` builds these types; every other caller holds the protocol, and names a concrete type
only as the no-op default of a parameter (`NoOpCoachCache`, `NoOpCoachPreloader`, `NoOpCoachFilterStore`).

This directory never draws, never navigates and never holds a screen's state. The mock world mirrors the
backend's rules, refusals and their order, and is compiled into debug builds only (`#if DEBUG`); a rule that
changes in Laurel changes here too.

## Interface

### Remote repositories

- `lily/Features/Coaches/Implementations/RemoteCoachRepository.swift:RemoteCoachRepository`: `CoachRepository`
  over `APIClient`: the anonymous reads.
  - `lily/Features/Coaches/Implementations/RemoteCoachRepository.swift:RemoteCoachRepository.init(client:)` and
    the protocol's four reads, one route each.
- `lily/Features/Coaches/Implementations/RemoteMyCoachRepository.swift:RemoteMyCoachRepository`:
  `MyCoachRepository` over `APIClient`: the caller's coach, schedule, per-date hours, invitation text and
  photos.
  - `lily/Features/Coaches/Implementations/RemoteMyCoachRepository.swift:RemoteMyCoachRepository.init(client:)`
    and the protocol's ten requirements, one route each.
- `lily/Features/Coaches/Implementations/RemoteBookingRepository.swift:RemoteBookingRepository`:
  `BookingRepository` over `APIClient`.
  - `lily/Features/Coaches/Implementations/RemoteBookingRepository.swift:RemoteBookingRepository.init(client:)`
    and the protocol's fourteen requirements, one route each.
- `lily/Features/Coaches/Implementations/RemotePackRepository.swift:RemotePackRepository`: `PackRepository` over
  `APIClient`.
  - `lily/Features/Coaches/Implementations/RemotePackRepository.swift:RemotePackRepository.init(client:logger:)`
    and the protocol's seven requirements, one route each.
- `lily/Features/Coaches/Implementations/RemotePackRepository.swift:PacksResponse`: the answer of `GET
  /api/me/packs`, `{packs: [...]}`.

### Shared writers and the word gate

- `lily/Features/Coaches/Implementations/AnsweredWrite.swift:AnsweredWrite`: the frame one write on a booking or
  on a pack runs in, shared by `BookingWriter` and `PackWriter`.
  - `lily/Features/Coaches/Implementations/AnsweredWrite.swift:AnsweredWrite.run(_:landedWhen:_:)`; its parts:
    `gate`, `identity`, `logger`, `readBack`, `keep`, `lost`.
- `lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter`: `BookingWriting` over
  `BookingRepository`, `BookingsStore`, `PacksStore` (optional), `ChangeTracker`, `IdentityProvider`,
  `ErrorCenter` and `Logging`.
  - `lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.init(repository:store:packs:changes:identity:errorCenter:logger:tryAgainDelay:)`;
    the request, the cancel, the two answers and the review are in the main file, with
    `write(_:_:landedWhen:repeatedAs:_:)`, which the extension file's writes run through.
  - A new time and the notes:
    `lily/Features/Coaches/Implementations/BookingWriter+SessionChanges.swift:BookingWriter.propose(_:startsAt:)`,
    `acceptProposal(_:)`, `declineProposal(_:)`, `withdrawProposal(_:)`, `saveNotes(_:_:)`, `removeNotes(_:)`.
  - `lily/Features/Coaches/Implementations/BookingWriter.swift:AppError.isBookingRefusal`,
    `saysTheBookingMoved`: which refusals a booking write expects, and which of them mean the screen held an
    older booking.
- `lily/Features/Coaches/Implementations/CoachSideBookingWriter.swift:CoachSideBookingWriter`: `BookingWriting`
  that hands every write on to the writer it wraps and keeps the answer in `CoachSideAnswers` when the caller is
  the booking's coach.
  - `lily/Features/Coaches/Implementations/CoachSideBookingWriter.swift:CoachSideBookingWriter.init(writer:answers:identity:changes:)`.
- `lily/Features/Coaches/Implementations/PackWriter.swift:PackWriter`: `PackWriting` over `PackRepository`,
  `PacksStore`, `ChangeTracker`, `IdentityProvider`, `ErrorCenter` and `Logging`.
  - `lily/Features/Coaches/Implementations/PackWriter.swift:PackWriter.init(repository:store:changes:identity:errorCenter:logger:tryAgainDelay:)`
    and the protocol's five writes.
  - `lily/Features/Coaches/Implementations/PackWriter.swift:AppError.isPackRefusal`, `saysThePackMoved`.
- `lily/Features/Coaches/Implementations/BookingWordGate.swift:BookingWordGate`: `BookingWordGating` over
  `AppStays`, `ErrorCenter` and `Logging`.
  - Its stored `stays`, `errorCenter` and `logger`, and the protocol's three members
    (`lily/Features/Coaches/Implementations/BookingWordGate.swift:BookingWordGate.standing(of:about:in:)`).

### Caches and device hints

- `lily/Features/Coaches/Implementations/InMemoryCoachCache.swift:InMemoryCoachCache`: `CoachCache` in memory,
  bounded, `@Observable`, a `SessionObserver`.
  - `lily/Features/Coaches/Implementations/InMemoryCoachCache.swift:InMemoryCoachCache.init(logger:limit:)`, the
    protocol's five members, `sessionDidEnd()`.
- `lily/Features/Coaches/Implementations/CoachPreloader.swift:CoachPreloader`: `CoachPreloading` over
  `CoachRepository` and `CoachCache`; a `SessionObserver`.
  - `lily/Features/Coaches/Implementations/CoachPreloader.swift:CoachPreloader.init(repository:cache:identity:changes:logger:)`,
    `preload(coachesOf:)`, `sessionDidEnd()`.
- `lily/Features/Coaches/Implementations/UserDefaultsCoachFilterStore.swift:UserDefaultsCoachFilterStore`:
  `CoachFilterStore` in `UserDefaults`.
  - `lily/Features/Coaches/Implementations/UserDefaultsCoachFilterStore.swift:UserDefaultsCoachFilterStore.init(defaults:logger:)`
    and the protocol's three members.
- `lily/Features/Coaches/Implementations/SnapshotCoachDoorHints.swift:SnapshotCoachDoorHints`: `CoachDoorHints`
  in the session's snapshots (`ListSnapshotStore`).
  - `lily/Features/Coaches/Implementations/SnapshotCoachDoorHints.swift:SnapshotCoachDoorHints.init(snapshots:logger:)`
    and the protocol's two members.
- `lily/Features/Coaches/Implementations/SnapshotPackRequestLedger.swift:SnapshotPackRequestLedger`:
  `PackRequestKeeping` in the session's snapshots, read against the caller's packs.
  - `lily/Features/Coaches/Implementations/SnapshotPackRequestLedger.swift:SnapshotPackRequestLedger.init(snapshots:identity:packs:logger:)`
    and the protocol's three members.
- `lily/Features/Coaches/Implementations/NoOpCoachCache.swift:NoOpCoachCache`,
  `lily/Features/Coaches/Implementations/NoOpCoachFilterStore.swift:NoOpCoachFilterStore`,
  `lily/Features/Coaches/Implementations/NoOpCoachPreloader.swift:NoOpCoachPreloader`: what a view model built
  without one (previews, tests) is given: nothing is kept, stored or fetched.

### The mock world (debug builds only)

- `lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository`: the coaches world in
  memory, one instance behind `CoachRepository`, `MyCoachRepository` (`+MyCoach`, `+Photos`),
  `BookingRepository` (`+Bookings`, `+SessionChanges`, `+MoveSlots`) and `PackRepository` (`+Packs`,
  `+PackRules`).
  - `lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.init(identity:logger:profiles:callerIsCoach:now:)`;
    `callerIsCoach` seeds the caller's own coach and its bookings (`-mock-coach`).
  - For the other mocks:
    `lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.requests(with:)`,
    `invitationMessage(for:)`, `endedProposals` and
    `lily/Features/Coaches/Implementations/MockCoachRepository+Packs.swift:MockCoachRepository.packs(with:)`
    (the chat mock's booking and pack rows, the inbox mock's notices), `holdsReview(_:ofCoach:)`,
    `holdsPhoto(_:ofCoach:)` (the moderation mock's reports), `photos` (the mock world's bucket).
  - Shared by the extension files:
    `lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.requireCaller()`,
    `key(for:)`, `stored(_:)`, `calendar(of:leavingOut:)`, `read(_:asOwner:)`,
    `lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.read(_:as:)`,
    `party(to:)`, `waitForADaysCap(of:made:at:)`,
    `lily/Features/Coaches/Implementations/MockCoachRepository+MyCoach.swift:MockCoachRepository.ownCoach()`,
    `lily/Features/Coaches/Implementations/MockCoachRepository+PackRules.swift:MockCoachRepository.viewed(_:)`,
    `claimedPack(for:of:readAt:)`, `requireHeldOffersStay(in:)`.
- `lily/Features/Coaches/Implementations/MockCoachRepository+SessionChanges.swift:EndedProposal` and
  `lily/Features/Coaches/Implementations/MockCoachRepository+SessionChanges.swift:AcceptedProposal`: what the
  mock remembers of a proposed time that ended, for the conversation's rows and for telling a repeated accept.
- `lily/Features/Coaches/Implementations/MockCoachFixtures.swift:MockCoachFixtures`: the seed of a mock run,
  around Berlin and relative to the clock: six coaches, the caller's bookings and packs, other people's
  sessions, the reviews and the drawn photos.
  - `lily/Features/Coaches/Implementations/MockCoachFixtures.swift:MockCoachFixtures.callerMarker`, `coachIDs`,
    `coaches(now:callerIsCoach:)`, `displayName(ofUser:)`, `personID(_:)`, `next(_:at:after:weeksLater:)`.
  - `lily/Features/Coaches/Implementations/MockCoachFixtures+Bookings.swift:MockCoachFixtures.bookings(coaches:now:callerIsCoach:)`,
    `seededInvitations`,
    `lily/Features/Coaches/Implementations/MockCoachFixtures+Packs.swift:MockCoachFixtures.packs(coaches:now:callerIsCoach:)`,
    `lily/Features/Coaches/Implementations/MockCoachFixtures+Reviews.swift:MockCoachFixtures.reviews(now:)`,
    `lily/Features/Coaches/Implementations/MockCoachFixtures+Photos.swift:MockCoachFixtures.drawnPhotos(of:place:)`;
    the fixture ids (`martaID`, `callerPendingBookingID`, `callerActivePackID` and their like) are what the unit
    tests name rows by, and the UI tests mirror their literals.

## Invariants

### Remote repositories

- Every route passes a fallback `AppError` to `client.send(_:failingWith:)`, so a failure without a backend code
  still reads as the route's own: `.coachesUnavailable` for the anonymous reads
  (`lily/Features/Coaches/Implementations/RemoteCoachRepository.swift:RemoteCoachRepository.coach(id:)`);
  `.bookingRequestFailed`, `.bookingsUnavailable`, `.bookingActionFailed` and `.reviewFailed` for bookings
  (`lily/Features/Coaches/Implementations/RemoteBookingRepository.swift:RemoteBookingRepository.request(_:)`);
  `.coachesUnavailable` for the read of the caller's coach and `.coachUpdateFailed`, `.scheduleUnavailable`,
  `.availabilityUpdateFailed`, `.photo(.uploadFailed)` and `.photo(.updateFailed)` for the rest of its routes
  (`lily/Features/Coaches/Implementations/RemoteMyCoachRepository.swift:RemoteMyCoachRepository.save(_:)`).
- Paths and query names come from `AppConfig.API.Paths` and `AppConfig.API.Query`; no route is spelled here
  (`lily/Features/Coaches/Implementations/RemoteCoachRepository.swift:RemoteCoachRepository.slots(coachID:offerID:from:days:)`).
- `lily/Features/Coaches/Implementations/RemoteCoachRepository.swift:RemoteCoachRepository.coaches(near:type:)`
  sends the position coarse, both parts or neither, and reads `{items: [Coach]}` without a cursor.
- `lily/Features/Coaches/Implementations/RemoteMyCoachRepository.swift:RemoteMyCoachRepository.coach()` answers
  `nil` for `404 COACH_NOT_FOUND`: a state, not a failure.
- `lily/Features/Coaches/Implementations/RemoteMyCoachRepository.swift:RemoteMyCoachRepository.save(_:)` throws
  `.coachUpdateFailed` without a request for a draft `SaveCoachPayload` cannot be made from.
- `lily/Features/Coaches/Implementations/RemoteBookingRepository.swift:RemoteBookingRepository.approve(id:message:)`
  sends no body for an approval without a message, and
  `lily/Features/Coaches/Implementations/RemoteBookingRepository.swift:RemoteBookingRepository.acceptProposal(id:proposalID:)`
  none for an answer that names no proposal.
- `lily/Features/Coaches/Implementations/RemoteBookingRepository.swift:RemoteBookingRepository.withdrawProposal(id:)`
  and
  `lily/Features/Coaches/Implementations/RemoteBookingRepository.swift:RemoteBookingRepository.removeNotes(id:)`
  are `DELETE`s that answer the booking.
- `lily/Features/Coaches/Implementations/RemoteBookingRepository.swift:RemoteBookingRepository.moveSlots(bookingID:from:days:)`
  reads the shape of a coach's slots and fails as the bookings' own (`.bookingsUnavailable`).
- `lily/Features/Coaches/Implementations/RemoteBookingRepository.swift:RemoteBookingRepository.send(_:failingWith:)`
  turns the shared mapping's `.insufficientRole` (`FORBIDDEN`) into `.notYourBooking` on every booking route;
  `lily/Features/Coaches/Implementations/RemotePackRepository.swift:RemotePackRepository.asPackRoute(_:)` turns
  it into `.notYourPack` on every pack route.
- `lily/Features/Coaches/Implementations/RemotePackRepository.swift:RemotePackRepository.request(_:)` fails as a
  booking request does (`.bookingRequestFailed`), the list and the single read as the bookings' own
  (`.bookingsUnavailable`), the four writes as `.packActionFailed`.
- `lily/Features/Coaches/Implementations/RemotePackRepository.swift:RemotePackRepository.packs(as:)` reads
  `{packs: [...]}` through `sendIfServed`: a backend that does not serve the path answers an empty list, logged
  once per read at warning under `.network` with the path and "no packs".

### The frame of a write

- `lily/Features/Coaches/Implementations/AnsweredWrite.swift:AnsweredWrite.run(_:landedWhen:_:)` answers `nil`
  at once for a guest, and `nil` with nothing kept when the caller signed out or changed while the write is out.
- The write goes through `WriteGate` (one `TRY_AGAIN` repeated, a failure logged and reported); a lost answer
  and a refusal that says the screen is stale are settled by `LostAnswer` reading the thing back
  (`lily/Features/Coaches/Implementations/AnsweredWrite.swift:AnsweredWrite.readBack`).
- Whatever the backend answers, directly or on the read-back, is kept, landed or refused; the caller gets it
  only when the write landed (`lily/Features/Coaches/Implementations/AnsweredWrite.swift:AnsweredWrite.keep`).
- `isOwn` is true only when the write's own sending answered and the answer shows what the write meant
  (`intent`); a thing read back says how it stands and not which write made it so
  (`lily/Features/Coaches/Implementations/AnsweredWrite.swift:AnsweredWrite.keep`).
- `lily/Features/Coaches/Implementations/AnsweredWrite.swift:AnsweredWrite.lost` runs when nothing came back
  after a failure that leaves the outcome unknown, a cancellation among them.

### Booking writes

- `lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.request(_:)` goes through
  `CreateFlow` under `clientBookingId`; `.network` and `.bookingRequestFailed` leave the outcome unknown and are
  settled by looking the booking up; the booking found counts as this request only when the caller booked it and
  it carries what the request asks (`BookingRequest.describes`).
- A booking found under the id that is the caller's with other details is the one that stands: the caller is
  told `.bookingAlreadyRequested`, a warning mentions "earlier sending", and the bookings are reloaded
  (`lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.requestFlow(for:by:noting:)`).
- A refused request records a change for `.slotUnavailable`, `.offerChanged`, `.offerNotFound`,
  `.coachNotFound`, `.packNotFound`, `.packNotActive`, `.packExhausted`, `.network` and `.bookingRequestFailed`,
  so the grid, the coach and the packs behind it are read again
  (`lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.noteRefusal(_:)`).
- A request whose look failed, or whose sending is cancelled, puts its id in `unsettled`; so does any other
  write that ends lost. The next booking answered under such an id does not move a pack's count
  (`lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.unsettled`).
- Every other write runs in `AnsweredWrite` through
  `lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.write(_:_:landedWhen:repeatedAs:_:)`;
  the booking is read back after `.network`, `.bookingActionFailed`, `.reviewFailed`, the write's
  `repeatRefusal`, and every refusal of `saysTheBookingMoved`
  (`lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.bookingReadBack(of:repeatRefusal:onFresh:)`).
- A write lands by the booking it leaves, not by the answer's arrival: a cancel when the booking is cancelled by
  the caller's side (`lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.cancel(_:)`); an
  approval when it is approved; a decline when it is declined.
- `lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.approve(_:message:)` sends the
  trimmed message or none; an approval answered at another start is one the booker confirmed first by taking the
  proposed time, and is logged at warning as "overtaken".
- `lily/Features/Coaches/Implementations/BookingWriter+SessionChanges.swift:BookingWriter.propose(_:startsAt:)`
  lands when the booking carries this start as this side's proposal; `.proposalExists` is its repeat refusal, so
  a proposal sent twice is told from one that is refused by the booking read back.
- `lily/Features/Coaches/Implementations/BookingWriter+SessionChanges.swift:BookingWriter.acceptProposal(_:)`
  and
  `lily/Features/Coaches/Implementations/BookingWriter+SessionChanges.swift:BookingWriter.declineProposal(_:)`
  name the id of the proposal the passed booking carries; the accept lands when the session stands approved at
  the proposed start with no proposal left, the decline when no proposal is left and the start is unchanged.
- `lily/Features/Coaches/Implementations/BookingWriter+SessionChanges.swift:BookingWriter.withdrawProposal(_:)`
  lands when no proposal is left; a booking that stands at another start is logged at warning as "overtaken",
  and the caller gets that booking.
- `lily/Features/Coaches/Implementations/BookingWriter+SessionChanges.swift:BookingWriter.saveNotes(_:_:)` lands
  when the booking's notes carry the draft's words,
  `lily/Features/Coaches/Implementations/BookingWriter+SessionChanges.swift:BookingWriter.removeNotes(_:)` when
  it carries none; the log says "written", "edited" or "removed", never the words.
- `lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.review(_:_:)` answers whether the
  review is posted; the booking kept is the one read back, or the passed one marked reviewed.
- `lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.keep(_:from:for:sentAfter:)` puts a
  booking the caller booked into `BookingsStore.apply` (which tells the siblings) and records a change on
  `ChangeTracker` for any other.
- A pack's count moves (`PacksStore.countSession`) only for a booking the write's own sending answered, with no
  earlier write on it unsettled; any other booking leaves the pack to its next read, logged at debug under
  `.cache`
  (`lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.keep(_:from:for:sentAfter:)`).
- `lily/Features/Coaches/Implementations/BookingWriter.swift:AppError.isBookingRefusal` lists the refusals a
  booking write expects (logged at warning, not error); `.contentRejected` among them is a link in a request's
  note or a review's text, never the words of an approval's message or of a session's notes, which are stored
  as written;
  `lily/Features/Coaches/Implementations/BookingWriter.swift:AppError.saysTheBookingMoved` is
  `.bookingNotPending`, `.bookingStarted`, `.bookingNotActive`, `.reviewNotAllowed`, `.coachNotFound`,
  `.proposalExists`, `.proposalNotFound` and `.bookingNotEnded`.
- The key events are logged at info under `.coaches` with ids only, and tests pin them by count plus fragment:
  "cancelled by the", "approved with a message", "approved without a message", "declined", "Review posted for
  booking", "New time proposed for booking", "moved to its proposed time", "keeps its time", "Notes of booking"
  (`lily/Features/Coaches/Implementations/BookingWriter+SessionChanges.swift:BookingWriter`).
- `lily/Features/Coaches/Implementations/CoachSideBookingWriter.swift:CoachSideBookingWriter` keeps an answer in
  `CoachSideAnswers` at the change counter's value only when the caller is the booking's coach; a request and a
  review pass through unkept, and a refused write keeps nothing.

### Pack writes

- `lily/Features/Coaches/Implementations/PackWriter.swift:PackWriter.request(_:)` goes through `CreateFlow`
  under `clientPackId`; `.network` and `.bookingRequestFailed` leave the outcome unknown and are settled by
  looking the pack up, which counts as the caller's own by its booker alone.
- A refused pack request records a change for `.offerChanged`, `.offerNotFound`, `.coachNotFound`, `.network`
  and `.bookingRequestFailed`, and reloads the booker's packs quietly for `.packIDReused` and
  `.tooManyPackRequests`: the refusal is on the popup and a failed read does not take its place
  (`lily/Features/Coaches/Implementations/PackWriter.swift:PackWriter.noteRefusal(_:)`).
- The four other writes run in `AnsweredWrite`; the pack is read back after `.network`, `.packActionFailed` and
  the refusals of `lily/Features/Coaches/Implementations/PackWriter.swift:AppError.saysThePackMoved`
  (`.packNotPending`, `.packNotActive`).
- A write lands by the pack's status: `.active` for an approval, `.declined`, `.cancelled` for a withdrawal,
  `.closed` (`lily/Features/Coaches/Implementations/PackWriter.swift:PackWriter.close(_:)`); a close answered
  without `closedBy` is a pack the backend ended by itself and is logged as "had ended already".
- Every pack the backend answers goes to `PacksStore.apply`, which records the change the sibling screens reload
  on; a write refused with `.packNotFound` records the change itself and logs "is gone"
  (`lily/Features/Coaches/Implementations/PackWriter.swift:PackWriter.write(_:_:landedWhen:_:)`).

### The word gate

- `lily/Features/Coaches/Implementations/BookingWordGate.swift:BookingWordGate.standing(of:about:in:)` holds the
  copy against the stay the word is given in, read before the first await: a copy from an earlier stay is read
  again through the holder; no copy afterwards is `.gone`; a copy still older is `.unread`; else `.stands` or
  `.moved` by `Booking.standsAs(_:about:)`.
- `lily/Features/Coaches/Implementations/BookingWordGate.swift:BookingWordGate.asksAgain(toCancel:after:at:)`
  answers true only when the fresh booking can still be cancelled and its status changed; the same status
  reports `AppError.tryAgain` to the popup; a booking that cannot be cancelled is dropped. Each outcome is one
  warning under `.coaches`.

### Caches and device hints

- `lily/Features/Coaches/Implementations/InMemoryCoachCache.swift:InMemoryCoachCache.store(_:)` keeps at most
  `AppConfig.Coaches.pageCacheLimit` coaches; the least recently stored leaves first and takes its area name
  along.
- `lily/Features/Coaches/Implementations/InMemoryCoachCache.swift:InMemoryCoachCache.areaName(of:)` answers a
  name only for the coordinate it is stored for, and
  `lily/Features/Coaches/Implementations/InMemoryCoachCache.swift:InMemoryCoachCache.store(areaName:of:)` keeps
  none for a coach the cache does not hold.
- `lily/Features/Coaches/Implementations/InMemoryCoachCache.swift:InMemoryCoachCache.sessionDidEnd()` clears
  everything, so the next caller's pages start from their own reads.
- `lily/Features/Coaches/Implementations/CoachPreloader.swift:CoachPreloader.preload(coachesOf:)` asks nothing
  for a guest, and only for a coach the cache lacks, whose account is not gone, whose request is not out and did
  not fail this session; at most `AppConfig.Coaches.pagePreloadLimit` requests are out at a time, and what finds
  no room waits for the next list.
- An answer is dropped when its caller signed out, when anything of coaches changes while it is out (the coach
  is then asked for once more), and when a page stored the coach meanwhile
  (`lily/Features/Coaches/Implementations/CoachPreloader.swift:CoachPreloader.ask(for:by:at:)`).
- A failed fetch is not tried again this session and reaches no popup; `.coachNotFound` is logged at warning,
  anything else at error, both mentioning "fetched ahead"
  (`lily/Features/Coaches/Implementations/CoachPreloader.swift:CoachPreloader.ask(for:by:at:)`).
- `lily/Features/Coaches/Implementations/CoachPreloader.swift:CoachPreloader.sessionDidEnd()` cancels what is
  out and forgets the failures; a cancelled fetch leaves the table of requests alone.
- `lily/Features/Coaches/Implementations/UserDefaultsCoachFilterStore.swift:UserDefaultsCoachFilterStore.load()`
  reads `PersistedCoachFilter` JSON under `AppConfig.Storage.Keys.coachFilter`; a value that no longer decodes
  reads as none, logged at warning ("could not be read"); the criteria themselves are never logged.
- `lily/Features/Coaches/Implementations/SnapshotCoachDoorHints.swift:SnapshotCoachDoorHints.isCardPutAway(for:)`
  reads one small file per caller under `AppConfig.Lists.coachDoorSnapshot`, a guest's included; the snapshots
  are swept with the session and keep nothing in a mock run.
- `lily/Features/Coaches/Implementations/SnapshotPackRequestLedger.swift:SnapshotPackRequestLedger.request(coachID:offer:pack:)`
  hands out a kept id only for the same coach, offer, length, count and price, and only while the caller's packs
  do not hold the pack under it as anything but a request that waits; otherwise the id is spent and the request
  is a new one.
- `lily/Features/Coaches/Implementations/SnapshotPackRequestLedger.swift:SnapshotPackRequestLedger.keep(_:)`
  keeps the newest `AppConfig.Coaches.keptPackRequests` entries under `AppConfig.Lists.packRequestsSnapshot`,
  one per ask, and nothing for a guest.

### The mock world: what it mirrors

- The mock is one instance behind the four protocols, so a request holds its time on the coach's slots, an
  approval moves the coach's count, a review moves the rating and a session booked from a pack is one fewer left
  in it (`lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository`).
- The caller is `MockCoachFixtures.callerMarker` in every stored row and whoever `identity` names on the way
  out, so one set of fixtures serves any mock sign-in
  (`lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.read(_:asOwner:)`).
- Everything but the four anonymous reads refuses a guest first with `.sessionExpired`, the backend's 401
  (`lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.requireCaller()`).
- A bare `400` of the backend reads as the route's fallback error, as the remote repository reads it: days
  outside `AppConfig.Coaches.daysPerRequestRange` are `.coachesUnavailable` for slots, `.bookingsUnavailable`
  for move slots and `.scheduleUnavailable` for the schedule
  (`lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.slots(coachID:offerID:from:days:)`).
- Not mirrored: the reserved names and the link rule, blocks, a suspended coach, and for packs the notices and
  the conversation's rows. No text is refused for its words, here as on the backend.
- `lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.coaches(near:type:)`
  answers listed coaches only, nearest first around a position (the newer coach first on a tie) and newest first
  without one, at most `AppConfig.Coaches.listLimit`.
- `lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.read(_:asOwner:)` gives
  `nextFreeAt` for the shortest offer (none while paused), the general hours and the usual invitation to the
  owner alone, and the avatar from the mock's bucket.
- `lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.slots(coachID:offerID:from:days:)`
  follows `SlotCalendar` over the hours, the overrides and the half hours every booking holds, a standing
  proposal's included; a paused coach's starts are all taken; then `.coachNotFound`, `.offerNotFound`.
- `lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository.reviews(coachID:cursor:)`
  pages by `AppConfig.Coaches.reviewsPageSize`; the cursor is the id of the last review of the page before.
- `lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.request(_:)`
  judges in the backend's order: a stored id first (the caller's own with the same details is the stored
  booking, with other details `.bookingAlreadyRequested`, another person's id `.bookingRequestFailed`), a note
  over its length (`.bookingRequestFailed`), the coach (`.coachNotFound`, a paused one included), the offer
  (`.offerNotFound`), the offer as the caller saw it (`.offerChanged`), oneself (`.cannotBookSelf`), the pack,
  the start (`.slotUnavailable`), `AppConfig.Coaches.maxPendingPerBooker` waiting requests (`.bookingLimit`),
  `AppConfig.Coaches.maxRequestsPerDay` within a day (`.rateLimited` with the wait).
- A replay compares the start the booking is first asked for, which a session that moved to a proposed time
  still keeps
  (`lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.replay(of:for:)`).
- `lily/Features/Coaches/Implementations/MockCoachRepository+PackRules.swift:MockCoachRepository.claimedPack(for:of:readAt:)`
  refuses in the backend's order: not the caller's pack with this coach, or lapsed (`.packNotFound`); not
  running (`.packNotActive`); of another offer (`.packNotFound`); of another length (`.offerChanged`); a session
  taken after the request read the pack (`.tryAgain`); none left (`.packExhausted`).
- `lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.bookings(as:)`
  answers by start from `AppConfig.Coaches.bookingsLookback` onwards; the coach's side needs a coach
  (`.coachNotFound`); a request declined or withdrawn before an answer leaves the lists
  `AppConfig.Coaches.requestRetention` later and is `.bookingNotFound` from then on.
- `lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.party(to:)` is
  `.bookingNotFound` for anyone but the two parties.
- `lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.read(_:as:)`
  judges expiry and review eligibility on the read, and counts `sessionsTogether` as the pair's earlier approved
  sessions that ended.
- `lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.approve(id:message:)`
  refuses a message over `AppConfig.Coaches.invitationLimit` code points with `.bookingActionFailed` before the
  booking is looked at; then the coach alone (`.notYourBooking`), a repeat of the same answer answered again,
  `.bookingNotPending`, `.bookingStarted`; the message is kept with the approval that lands and a repeat keeps
  nothing more.
- `lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.cancel(id:)`
  answers a cancelled booking again; a declined or expired one is `.bookingNotActive`; a started one
  `.bookingStarted`; a cancelled confirmed session takes one from the coach's count.
- `lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.review(bookingID:_:)`
  is the booker's alone (`.notYourBooking`); a repeat answers the stored review; an invalid draft is
  `.reviewFailed`; a session that may not be reviewed `.reviewNotAllowed`; one review per person and coach is
  counted and listed, the newest, which takes the earlier one's place and stars.
- `lily/Features/Coaches/Implementations/MockCoachRepository+SessionChanges.swift:MockCoachRepository.propose(id:startsAt:)`
  judges in order: the booker of a request (`.notYourBooking`), a booking that is over (`.bookingNotActive`) or
  started (`.bookingStarted`), a proposal standing (`.proposalExists`), a start that is the session's own, not
  ahead or beyond the horizon (`.bookingActionFailed`), `AppConfig.Coaches.maxProposalsPerDay` per booking and
  side within a day (`.rateLimited`), then the calendar: a coach who is gone (`.slotUnavailable`), a start off
  the grid (`.bookingActionFailed`), a start outside the hours or held by someone else (`.slotUnavailable`).
- `lily/Features/Coaches/Implementations/MockCoachRepository+SessionChanges.swift:MockCoachRepository.acceptProposal(id:proposalID:)`
  is the other side's (`.notYourBooking` for the proposer); a named proposal that is not the standing one is
  `.proposalNotFound`; with none on the booking, a repeat by the side that took the last one answers the booking
  again, a booking that is over is `.bookingNotActive` and anything else `.proposalNotFound`; accepting approves
  a request and counts it for the coach.
- `lily/Features/Coaches/Implementations/MockCoachRepository+SessionChanges.swift:MockCoachRepository.declineProposal(id:proposalID:)`
  and
  `lily/Features/Coaches/Implementations/MockCoachRepository+SessionChanges.swift:MockCoachRepository.withdrawProposal(id:)`
  answer the booking again when no proposal stands; the wrong side is `.notYourBooking`; a decline that names
  another proposal is `.proposalNotFound`.
- `lily/Features/Coaches/Implementations/MockCoachRepository+SessionChanges.swift:MockCoachRepository.saveNotes(id:_:)`
  judges the draft first (`.bookingActionFailed`), then the coach alone (`.notYourBooking`), a confirmed session
  whose booker's account stands (`.bookingNotActive`), one that ended (`.bookingNotEnded`); the same two texts
  change nothing.
- `lily/Features/Coaches/Implementations/MockCoachRepository+SessionChanges.swift:MockCoachRepository.removeNotes(id:)`
  is the coach's alone, however the booking stands, and answers a booking without notes as it is.
- `lily/Features/Coaches/Implementations/MockCoachRepository+MoveSlots.swift:MockCoachRepository.moveSlots(bookingID:from:days:)`
  lists the coach's starts for the booking's own length, paused or not; a start is free when the booking can
  still be cancelled, the start is not its own, lies ahead inside the horizon and nobody holds it: the booking's
  own half hours do not count, its standing proposal's do.
- `lily/Features/Coaches/Implementations/MockCoachRepository+MyCoach.swift:MockCoachRepository.save(_:)` refuses
  a draft with issues, invalid packs or no spot (`.coachUpdateFailed`), an account still under the default name
  (`.displayNameRequired`, in a world built with profiles), and an offer a pack holds that is removed or given
  another length (`.offerHasPacks`); it keeps the rating, the counts and the usual invitation.
- `lily/Features/Coaches/Implementations/MockCoachRepository+MyCoach.swift:MockCoachRepository.setHours(_:on:)`
  refuses more than `AppConfig.Coaches.maxOverrideIntervals` intervals, an invalid one, a date in the past or
  beyond `AppConfig.Coaches.bookingHorizon` with `.availabilityUpdateFailed`, and never touches a booking.
- `lily/Features/Coaches/Implementations/MockCoachRepository+MyCoach.swift:MockCoachRepository.saveInvitation(_:)`
  refuses a text over `AppConfig.Coaches.invitationLimit` with `.coachUpdateFailed` before it matters whether
  the caller is a coach, then `.coachNotFound`; a blank text clears.
- `lily/Features/Coaches/Implementations/MockCoachRepository+Packs.swift:MockCoachRepository.request(_:)` judges
  in order: a stored, unlapsed id first (the caller's own with the same details is the stored pack; anything
  else `.packIDReused`), the body (`AppConfig.Coaches.packSessionsRange`, a price above zero:
  `.bookingRequestFailed`), the coach (`.coachNotFound`), the offer (`.offerNotFound`), the pack as the offer
  lists it at the length the person saw (`.offerChanged`), oneself (`.cannotBookSelf`),
  `AppConfig.Coaches.pendingPacksLimit` waiting (`.tooManyPackRequests`),
  `AppConfig.Coaches.maxPackRequestsPerDay` within a day whatever became of them (`.rateLimited`).
- The coach alone answers a pack request and the person who asked alone withdraws it (`.notYourPack` otherwise);
  a repeat of an answer, a withdrawal or a close that landed answers the pack again; an answer or a withdrawal
  of a request that no longer waits is `.packNotPending`, a close of a pack that is not approved
  `.packNotActive`
  (`lily/Features/Coaches/Implementations/MockCoachRepository+Packs.swift:MockCoachRepository.close(coachID:id:)`).
- A pack's count is taken from its bookings on every read: confirmed ones whenever they are, and requests not
  yet started
  (`lily/Features/Coaches/Implementations/MockCoachRepository+PackRules.swift:MockCoachRepository.read(_:)`).
- A pack whose every session is a confirmed booking that has started is closed by the read that meets it, by
  nobody
  (`lily/Features/Coaches/Implementations/MockCoachRepository+PackRules.swift:MockCoachRepository.viewed(_:)`).
- A request declined or taken back keeps its row `AppConfig.Coaches.requestRetention`, a closed pack
  `AppConfig.Coaches.bookingsLookback`; a lapsed row is `.packNotFound` and its id is free again
  (`lily/Features/Coaches/Implementations/MockCoachRepository+PackRules.swift:MockCoachRepository.isLapsed(_:at:)`).
- `lily/Features/Coaches/Implementations/MockCoachRepository+PackRules.swift:MockCoachRepository.requireHeldOffersStay(in:)`:
  a waiting request, and an approved pack until every session of it is a confirmed booking that started, hold
  their offer against removal and against another length.
- `lily/Features/Coaches/Implementations/MockCoachRepository+Photos.swift:MockCoachRepository.requestPhotoUpload(_:)`
  needs no coach and refuses a size over `AppConfig.Media.coachPhotoMaxBytes` or `coachPhotoThumbnailMaxBytes`
  with `.photo(.tooLarge)`;
  `lily/Features/Coaches/Implementations/MockCoachRepository+Photos.swift:MockCoachRepository.addPhoto(_:)`
  answers a repeat as stored and refuses one more than `AppConfig.Media.coachPhotosMax` with
  `.photo(.limitReached)`;
  `lily/Features/Coaches/Implementations/MockCoachRepository+Photos.swift:MockCoachRepository.orderPhotos(_:)`
  refuses ids that are not exactly the coach's with `.tryAgain`;
  `lily/Features/Coaches/Implementations/MockCoachRepository+Photos.swift:MockCoachRepository.removePhoto(id:)`
  answers a missing photo as stored.
- `lily/Features/Coaches/Implementations/MockCoachFixtures.swift:MockCoachFixtures` dates everything relative to
  the clock it is given and places it around Berlin (`Europe/Berlin`, EUR), so a mock run shows realistic
  distances; a seed that names a missing coach or an offer the coach does not list makes no row.

## Side Effects

- Network: the remote repositories send the routes of `AppConfig.API.Paths` for coaches, the caller's coach,
  bookings and packs through `APIClient`
  (`lily/Features/Coaches/Implementations/RemoteBookingRepository.swift:RemoteBookingRepository`); the writers
  and the preloader reach the network only through the repository protocols.
- Disk: `UserDefaults` under `AppConfig.Storage.Keys.coachFilter`
  (`lily/Features/Coaches/Implementations/UserDefaultsCoachFilterStore.swift:UserDefaultsCoachFilterStore.save(_:)`);
  the session's snapshots under `AppConfig.Lists.coachDoorSnapshot` and `AppConfig.Lists.packRequestsSnapshot`
  (`lily/Features/Coaches/Implementations/SnapshotPackRequestLedger.swift:SnapshotPackRequestLedger.keep(_:)`).
- Popup: the writers report a failure to `ErrorCenter` once, through `WriteGate` or `CreateFlow`
  (`lily/Features/Coaches/Implementations/PackWriter.swift:PackWriter.gate(_:)`); the word gate reports
  `AppError.tryAgain` for a cancel whose booking moved in time
  (`lily/Features/Coaches/Implementations/BookingWordGate.swift:BookingWordGate.asksAgain(toCancel:after:at:)`).
- Other stores: `BookingsStore.apply` and `reload`, `PacksStore.apply`, `countSession` and
  `reload(as:quietly:)`, `ChangeTracker.recordChange`, `CoachSideAnswers.keep`, `CoachCache.store`
  (`lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.request(_:)`).
- Logs: key events at info under `.coaches`, expected refusals at warning, faults at error, cache traffic under
  `.cache`, the unserved packs path under `.network`; ids only, never a note, a message, a name or the notes'
  words (`lily/Features/Coaches/Implementations/PackWriter.swift:PackWriter.close(_:)`).
- Tasks: the preloader starts one unstructured task per coach it fetches and cancels them when the session ends
  (`lily/Features/Coaches/Implementations/CoachPreloader.swift:CoachPreloader.sessionDidEnd()`).
- The mock world keeps everything in memory, logs served reads at debug and writes at info, each line starting
  with "Mock", and suspends once (`Task.yield`) between reading a pack's version and writing a booking from it
  (`lily/Features/Coaches/Implementations/MockCoachRepository+PackRules.swift:MockCoachRepository.packVersionRead(for:)`).

## Verification

Run `./scripts/ci.sh unit`. Suites, under `lilyTests/Coaches/` unless a folder is named:

- Remote repositories: `RemoteCoachRepositoryTests.swift`, `RemoteCoachVenueTests.swift`,
  `SessionChangeRequestTests.swift`, `ApproveInviteRequestTests.swift`, `PackRoutesTests.swift`,
  `CoachPhotoWritesTests.swift`, `CoachRequestCountTests.swift`, `lilyTests/Networking/HourLongWaitTests.swift`.
- Booking writes: `BookingWriterTests.swift`, `BookingWriterProposalTests.swift`,
  `BookingWriterNotesTests.swift`, `BookingWriterInvitationTests.swift`, `BookingWriterPackTests.swift`,
  `BookingWriterPackCountTests.swift`, `BookingWriterPackReplayTests.swift`,
  `BookingWriterStaleAnswerTests.swift`, `BookingRefusalTests.swift`, `CoachSideAnswersTests.swift`.
- Pack writes: `PackWriterTests.swift`, `PackWriterOutcomeTests.swift`, `PackRequestRepeatTests.swift`.
- The word gate: `BookingWordGateTests.swift`.
- Caches and hints: `CoachCacheTests.swift`, `CoachPageAreaTests.swift`, `CoachPreloaderTests.swift`,
  `CoachPreloaderInFlightTests.swift`, `CoachFilterTests.swift`, `CoachDoorHintsTests.swift`.
- The mock world: `MockCoachRepositoryTests.swift`, `MockBookingRulesTests.swift`, `MockRequestCapsTests.swift`,
  `MockCoachBackendCapsTests.swift`, `MockReviewRulesTests.swift`, `MockInvitationRulesTests.swift`,
  `MockProposalRulesTests.swift`, `MockProposalAnswerTests.swift`, `MockProposalNamedAnswerTests.swift`,
  `MockNotesRulesTests.swift`, `MockMoveSlotsTests.swift`, `MockPackRulesTests.swift`,
  `MockPackBackendRulesTests.swift`, `MockPackSessionTests.swift`, `MockOfferPacksTests.swift`,
  `MockLapseRulesTests.swift`, `MockCoachVenueTests.swift`, `MockCoachFixtureTests.swift`,
  `MockPackFixtureTests.swift`, `MockSessionChangeFixtureTests.swift`,
  `lilyTests/Inbox/MockCoachingNoticesTests.swift`.
- Wiring: `lilyTests/App/AppDependenciesCoachTests.swift`, `AppDependenciesPackTests.swift`,
  `AppDependenciesPlayerPackTests.swift`.
- UI, over the mock world: `lilyUITests/LilyCoachesTests.swift`, `LilyCoachBookingTests.swift`,
  `LilyCoachSessionsTests.swift`, `LilyCoachingTests.swift`, `LilyCoachSetupTests.swift`.
