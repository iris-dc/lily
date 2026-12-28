> The contract of `lily/Features/Coaches/State` as it stood on 2026-12-26: an append-only history kept for its reasons and dates; superseded entries are NOT marked reliably.
> The present contract is `docs/egm/lily/Features/Coaches/State/EGM.md`.

# Coaches: State

Source: `lily/Features/Coaches/State/`

## Overview

The two app-lifetime stores of the Coaches feature (2026-12-06; three since 2026-12-12, Phase 4, with
`MyPacksStore`, see the last paragraph of this section), each `@Observable`, a `SessionObserver`, and held
by `CoachDependencies` in the composition root (`lily/App/AppDependencies+Coaches.swift`). `MyBookingsStore` is the
one source of the caller's bookings as the person who booked: My sessions, the review prompt and "Write a review"
on a coach's page all read it. `MyCoachStore` is the one source of the caller's own coach: whether the Coaching
segment shows, and what the profile, offers and hours editors edit. Screens depend on the protocols
`BookingsStore` and `CoachProfileStore` ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)). Both load through
`StoreLoader` (`lily/Core/Changes`). `MyBookingsStore` is judged against the coach-changes counter, the one
`ChangeTracker` the feature shares. Since 2026-12-08 (slice Y7) `MyCoachStore` is judged against a counter of its
own (`ownChanges`), which only what changes the caller's own coach moves: it still tells the shared counter of
its writes, for the lists and pages behind, and no longer listens to it, so a booking somebody asks for, answers,
cancels or reviews costs no read of the caller's coach (until slice Y7 both stores were judged against the
shared counter). The same slice made a save answer how it ended (`CoachSaveOutcome`,
[`../Models/EGM.md`](../Models/EGM.md)): a coach is listed under the account's display name, and a save the
backend refuses for want of one is a state the screens lead on from. Since 2026-12-11 (Phase 2) `MyCoachStore`
has one more write, the text the coach usually sends with an approval (`saveInvitation(_:)`, in
`MyCoachStore+Invitation.swift`, the store's one extension file; two since 2026-12-18, the fixes before the merge, with
`MyCoachStore+Hours.swift`). That text is on the caller's own coach and
shows on the coach's own screens alone, so it is the one write the store does not tell the shared counter of:
it moves `ownChanges` and the store's coach, and no list or page of coaches reads again for it.

Since slice Y5 (2026-12-07, reviews and notifications) a third app-lifetime model lives here: `ReviewPrompt`, the
one presentation of the review sheet. The shell presents `CoachReviewSheet` while its `presented` is set
(`lily/Features/Shell/Views/MainTabView.swift`, [`../../Shell/Views/EGM.md`](../../Shell/Views/EGM.md)), and the
sheet is reached three ways: "Rate" in My sessions and "Write a review" on a coach's page name their session
(`open(_:)`), and the prompt raises it by itself for a finished session nobody asked the caller about on this
device (`offerWhenFree(shellIsUp:)`). It is `@Observable` and a `SessionObserver` like the stores, is used as the
concrete type (there is no protocol for it), and reads `BookingsStore`, `IdentityProvider`, `ListSnapshotStore`
and `PresentationProbing` ([`../../../Core/UI/Interfaces/EGM.md`](../../../Core/UI/Interfaces/EGM.md)) behind
their protocols. Since 2026-12-07 (slice Y6a) the sheet also goes down by `lower()`, which the composition root
hands to `AppNavigation.lowersReviewSheet`, so every route that lowers the profile sheet lowers the review
(`lily/Core/Navigation/AppNavigation.swift:AppNavigation.lowerShellSheets`).

Since 2026-12-11 a fourth model lives here, and it is not app-lifetime: `CoachDoor`, the ways into coaching on
the Coaches root and what an ask at one of them comes to. The Coaches tab makes one from the composition root
(`lily/App/AppDependencies+CoachDoors.swift:AppDependencies.makeCoachDoor`) and keeps it as its own state, above
the identity of the tab's stack and above both hosts of the flow ([`../Views/EGM.md`](../Views/EGM.md),
`CoachesTab`), so neither a landing that replaces the stack nor a width-class change makes another door or
another flow. It holds what the tab presents over itself (`sheet`, a `CoachesSheet`: the become-a-coach flow or
a guest's sign-in sheet), the flow's model, an ask that could not be answered at once, and where the door
stands on Find (`placement`, a `CoachDoorPlacement`: the card, the quiet row, or nothing;
[`../Models/EGM.md`](../Models/EGM.md)). Three doors lead to it: Find's card, Find's quiet row, and the
profile's row, whose ask arrives through the navigation (`AppNavigation.requestCoachWizard()`,
`takeCoachWizard()`; [`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)). It is `@Observable`,
no `SessionObserver` (it asks the identity who the caller is each time), is used as the concrete type, and
reads `IdentityProvider`, `CoachProfileStore`, `CoachDoorHints` ([`../Interfaces/EGM.md`](../Interfaces/EGM.md))
and `PresentationProbing` behind their protocols and `AppNavigation` as the type it is. Until 2026-12-11 the
root view held the sheet and the flow itself (`CoachesView`'s `presentedSheet`, `wizardModel`, `becomeCoach()`
and `wizardDismissed()`, all removed 2026-12-11); a landing that replaces the stack makes the root again, and
the flow has to outlive it.

Since 2026-12-12 (Phase 3) a fifth model lives here, app-lifetime again: `CoachAnswerLedger`, the bookings a
write just answered for the caller as their coach. The Coaching pane reads its list itself and keeps it in no
store ([`../ViewModels/EGM.md`](../ViewModels/EGM.md), `CoachingDashboardViewModel`), so until Phase 3 a write made
on another screen reached the pane only through the coach-changes counter and a second read of the list. The
ledger keeps the latest answer per booking, each with the count the coach-changes counter stood at once its write
had landed, and the pane draws such an answer in place of the older copy its list holds until the list is read
again. It is `@Observable` and a `SessionObserver` like the stores, is held by `CoachDependencies` as
`coachAnswers`, and is read behind the protocol `CoachSideAnswers` ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)).
One writer fills it: `CoachSideBookingWriter` ([`../Implementations/EGM.md`](../Implementations/EGM.md)), the
`BookingWriting` every screen writes through, for a booking whose coach the caller is. It makes no request,
reads no store and changes no counter.

Since 2026-12-12 (Phase 4, session packs) a sixth model lives here, the feature's third app-lifetime store:
`MyPacksStore`, the one source of the caller's packs, with two sides. The `.booker` side holds the packs the
caller asked coaches for (My sessions' "My packs", a coach's page, the booking page and the request sheet); the
`.coach` side holds the packs asked of the caller as a coach (the Coaching pane's "To answer" and "Packs", the
count in the pane's title). Each side is one list and one `StoreLoader` over `GET /api/me/packs?role=booker|coach`
(`PackRepository.packs(as:)`), judged against the coach-changes counter the bookings store is judged against, so
a session booked from a pack or cancelled anywhere, and any notice, makes both sides stale: what a pack has left
is the backend's count of its bookings, and the store never derives it from the bookings it does not hold. Two
things reach it without a read: a pack write's answer (`apply(_:)`, from `PackWriter`) and a booking write's
answer (`countSession(_:was:recordedAfter:)`, from `BookingWriter`; superseded 2026-12-18, the fixes before the merge:
`countSession(_:was:sentAfter:recordedAfter:)`, called only for a write known to be its own doing and counted only on a
side no list answer replaced since), which moves the count of the pack that
session came from at once ([`../Implementations/EGM.md`](../Implementations/EGM.md)). A read may be quiet
(`quietly: true`): its failure is logged and kept, and told by that side's next read that is not quiet
(`lily/Core/Changes/StoreLoader.swift:StoreLoader`, [`../../../Core/Changes/EGM.md`](../../../Core/Changes/EGM.md)).
It is `@Observable` and a `SessionObserver`, is made in `CoachDependencies.init`
(`lily/App/AppDependencies+Coaches.swift`), held and handed out by `PackDependencies`
(`lily/App/AppDependencies+Packs.swift:AppDependencies.myPacks`, whose `sessionObservers` is how it is told of
the session's end), and is read behind the protocol `PacksStore` ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)).
Nothing of it is kept on the device, as the bookings are not. The same phase gave `MyCoachStore` one more
consequence of a save: a save refused because a pack holds an offer (`.offerHasPacks`) is an answer the store
expects, and it marks everything of coaches changed so that the packs asked of the coach are read again.

The corrections round (2026-12-13) gave `MyBookingsStore` and `MyCoachStore` the quiet reads the packs store
has: `loadIfStale(quietly:)` and `reload(quietly:)`, for a reader that stands beside a screen showing
something else and tells its own failures. Profile's Activity is that reader (past coach sessions, the
owner's point 13); every other caller reads aloud, as before.
The last wave of that round (2026-12-15) gave both stores `takeUntoldFailure()`: the reader that told a
failure itself takes it from the store, so the store's next aloud read does not tell it again.

The improvements round (2026-12-16; `docs/notes/coaches.md`, same date) put one more app-lifetime model here:
`RequestSheetHost`, the one presentation of a request's sheet for the Coaches tab, generic over what stands on
it (`RequestSheetStanding`, [`../Interfaces/EGM.md`](../Interfaces/EGM.md)). `CoachDependencies` holds two,
`SessionRequestSheetHost` for a session's request and `PackRequestSheetHost` for "Get a pack", both made in
`lily/App/AppDependencies+CoachRequest.swift` and both among its `sessionObservers`, and `CoachesTab` presents
their sheets from above the tab's stack ([`../Views/EGM.md`](../Views/EGM.md)). The owner: "When I book a
session and press 'Done' it teleports me to the 'My sessions' window instead of smoothly hiding the panel";
asked where they should be after Done, they chose My sessions, uncovered by the panel leaving. So a request that
went through leads the caller on under its sheet, and Done and a swipe are from then on the sheet's leaving
alone. The host reads no store, makes no request and keeps nothing on the device.

The fixes before the merge (2026-12-18; `docs/notes/coaches.md`, the section of that date) changed five of the models
here and added none. One file is new, `MyCoachStore+Hours.swift`, which holds the hours writes the own-coach store had
in its main file. `MyBookingsStore` holds each copy with the stay of the app it was asked for in (`AppStays`,
[`../../../Core/Changes/EGM.md`](../../../Core/Changes/EGM.md)) and reads one booking again where the caller's word on
it asks (`BookingHolding`, `BookingWordGating`, [`../Interfaces/EGM.md`](../Interfaces/EGM.md)): what happens to a
booking while the app is in the background reaches no screen by a notice, and a cancel given on a copy from before the
app's last return called off a session the coach had confirmed meanwhile. `MyCoachStore` counts its own save as a
change and drops a read's answer that was asked before a change made here: a read that left before a save and answered
after it put the coach as it was back into the store and onto the device. `MyPacksStore` counts the list answers each
side took in, so a booking's write moves a pack's count only on a list no answer replaced since the write was sent: the
packs' lists are read apart from the bookings', and a session a list already counted was counted a second time.
`RequestSheetHost` remembers each request whose sheet yielded by itself, under the request's own id, until it is
answered or comes to nothing: the one slot it had was taken by a second sheet that yielded and emptied by any sheet
raised, so the first request's answer led the caller on after all. `CoachDoor` asks the navigation's one answer whether
the Coaches root is what the tabs show.

Photos (2026-12-22; `docs/notes/photos.md`) added one file and changed one line of another.
`MyCoachStore+Photos.swift` makes the own-coach store the writer of the coach's photos (`CoachPhotoWriting`,
[`../Interfaces/EGM.md`](../Interfaces/EGM.md)): the ticket, and the add, the order and the removal, each of which
answers the whole coach, which becomes the store's and the device's, while the lists and the coach's page behind
reload. A lost answer is read off the own coach. In `MyCoachStore.swift` `tryAgainDelay` is internal where it was
private, for that file.

## Interface

- `[lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore]`: `final class MyBookingsStore: BookingsStore,
  SessionObserver`. `init(repository:identity:changes:errorCenter:logger:now:)` (superseded 2026-12-18, the fixes
  before the merge: `init(repository:identity:changes:stays:errorCenter:logger:now:)`, and `copy(of:)` and `read(_:)`
  joined the members; the entry of that date). `private(set) var bookings`;
  `isLoading`, `loadFailed`, `hasLoaded`, `listState`; `booking(id:)`, `bookingToReview(coachID:)`,
  `loadIfStale()`, `reload()`, `apply(_:)`, `sessionDidEnd()`. Since 2026-12-13 the two reads the class
  implements are `loadIfStale(quietly: Bool) async` and `reload(quietly: Bool) async`; the parameterless
  pair is the protocol's extension, a read aloud ([`../Interfaces/EGM.md`](../Interfaces/EGM.md))
  [`lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.loadIfStale(quietly:)`,
  `lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.reload(quietly:)`].
- `[lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore]`: `final class MyCoachStore: CoachProfileStore,
  SessionObserver`. `init(repository:identity:changes:errorCenter:logger:snapshots:tryAgainDelay:now:)`.
  `private(set) var coach`; `isCoach`, `isLoading`, `loadFailed`, `hasLoaded`; `loadIfStale()`, `reload()`
  (since 2026-12-13 the class implements `loadIfStale(quietly: Bool) async` and `reload(quietly: Bool)
  async`, and the parameterless pair is the protocol's extension, a read aloud:
  `lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.loadIfStale(quietly:)`),
  `markStale()` (2026-12-08, slice Y7), `create(_:after:) -> CoachSaveOutcome` (2026-12-07, slice Y6a, as
  `create(_:)`; since 2026-12-08, slice Y7, it takes `after prepare: () async -> Bool`),
  `save(_:) -> CoachSaveOutcome` (both answered `Coach?` until slice Y7;
  `lily/Features/Coaches/Models/CoachSaveOutcome.swift:CoachSaveOutcome`), `setHours(_:on:) -> Bool`, `resetHours(on:)
  -> Bool` (both declared in `MyCoachStore+Hours.swift` since 2026-12-18, the fixes before the merge),
  `sessionDidEnd()`. Since 2026-12-11 (Phase 2) `saveInvitation(_ text: String?)
  async -> Bool`, declared in an extension file
  (`[lily/Features/Coaches/State/MyCoachStore+Invitation.swift:MyCoachStore.saveInvitation]`); for that file
  the store's `loader`, `repository`, `identity`, `ownChanges` and `logger` are internal (they were private until then;
  since 2026-12-18, the fixes before the merge, `changes` is internal too, for `MyCoachStore+Hours.swift`), and so are
  `keep(_ loaded: Coach?, for userID: String)` and the gate's maker, which gained a
  parameter: `writeGate(_ note: @escaping (AppError?) -> Void = { _ in }, expecting isExpected: @escaping
  (AppError) -> Bool = { $0 == .displayNameRequired }) -> WriteGate` (it was the private `writeGate(_:)`; since
  2026-12-12, Phase 4, the default expects `.offerHasPacks` as well, see below). The
  protocol's extension adds
  `[lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore.offersBecomingCoach]`
  (`offersBecomingCoach(signedIn: Bool) -> Bool`, 2026-12-07, slice Y6a), computed from this store's `hasLoaded`,
  `loadFailed` and `isCoach`. Since 2026-12-11 a second extension, declared in `Models/`, adds
  `[lily/Features/Coaches/Models/CoachProfileRow.swift:CoachProfileStore.profileRow]` (`var profileRow:
  CoachProfileRow?`), computed from `isCoach` and that rule.
- `[lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt]` (2026-12-07, slice Y5): `@Observable final class
  ReviewPrompt: SessionObserver`. `init(bookings: any BookingsStore, identity: any IdentityProvider, snapshots: any
  ListSnapshotStore, probe: any PresentationProbing, raisesPrompt: Bool = true, logger: any Logging, sleep:
  @escaping Sleep = systemSleep)`. `var presented: Booking?` (settable: the shell's `sheet(item:)` binds it and
  clears it on dismissal); `candidateID: String?`; `open(_ booking: Booking)`, `offerWhenFree(shellIsUp: Bool)
  async`, `lower()` (2026-12-07, slice Y6a), `sessionDidEnd()`.
- `[lily/Features/Coaches/State/CoachDoor.swift:CoachDoor]` (2026-12-11): `@Observable final class CoachDoor`.
  `init(identity: any IdentityProvider, store: any CoachProfileStore, navigation: AppNavigation, hints: any
  CoachDoorHints, probe: any PresentationProbing, logger: any Logging, sleep: @escaping Sleep = systemSleep,
  makeWizard: @escaping @MainActor () -> CoachWizardModel)`. `var sheet: CoachesSheet?` (settable: the tab's
  `wizardPresenter(item:)` binds it and clears it on dismissal); `private(set) var wizard: CoachWizardModel?`;
  `private(set) var ask: Ask?`; `occasion: Occasion`; `placement: CoachDoorPlacement`; `recall()`, `open()`,
  `putCardAway()`, `sheetDismissed()`, `settle()`. Nested: `nonisolated enum Ask: Hashable, Sendable`
  (`signIn`, `answer`) and `nonisolated struct Occasion: Hashable, Sendable` (`userID`, `isCoach`, `hasAnswer`,
  `readFailed`, `hasLeftRoot`, `isAskedFromElsewhere`). `deinit` cancels the wait for the backend's answer.
- `[lily/Features/Coaches/State/CoachAnswerLedger.swift:CoachAnswerLedger]` (2026-12-12, Phase 3): `@Observable
  final class CoachAnswerLedger: CoachSideAnswers, SessionObserver`. `init(logger: any Logging)`.
  `answer(to bookingID: String, after version: Int) -> Booking?`, `keep(_ booking: Booking, at version: Int)`,
  `sessionDidEnd()`. Its entries (a booking and the count it was kept at, by booking id) are private; nothing is
  read from it but through `answer(to:after:)`.
- `[lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore]` (2026-12-12, Phase 4): `@Observable final class
  MyPacksStore: PacksStore, SessionObserver`. `init(repository: any PackRepository, identity: any
  IdentityProvider, changes: ChangeTracker, errorCenter: ErrorCenter, logger: any Logging, now: @escaping () ->
  Date = { .now })`. Every member takes the side as a `BookingRole`: `packs(as:) -> [SessionPack]`,
  `listState(as:) -> ListState`, `isLoading(as:)`, `loadFailed(as:)`, `hasLoaded(as:)`; `pack(id:) ->
  SessionPack?`; `bookablePack(coachID:offerID:) -> SessionPack?`; `loadIfStale(as:quietly:) async`,
  `reload(as:quietly:) async` (the protocol's extension adds both without `quietly`, which read aloud:
  `lily/Features/Coaches/Interfaces/PacksStore.swift:PacksStore.loadIfStale`); `apply(_ pack: SessionPack)`;
  `countSession(_ booking: Booking, was before: Booking?, recordedAfter previous: Int)` (superseded 2026-12-18, the
  fixes before the merge: `countSession(_ booking: Booking, was before: Booking?, sentAfter answers: Int, recordedAfter
  previous: Int)`, beside the new `listAnswers(as:)`); `sessionDidEnd()`. The
  two lists (`packsBySide`) and the two loaders are private; the loaders' nouns, which their log lines carry,
  are `packs asked for` (the booker's side) and `packs to coach` (the coach's).
- `[lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.save]` (2026-12-12, Phase 4): the signature is
  unchanged. A refusal of `.offerHasPacks` still answers `.notStored`, and before it does the store records one
  change on the coach-changes counter (the private `showWhatHoldsTheOffer()`); the gate's default `isExpected`
  is now `{ $0 == .displayNameRequired || $0 == .offerHasPacks }`
  (`lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.writeGate`).
- `[lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.loadIfStale(quietly:)]` (2026-12-13,
  the corrections round): the two stores' reads take `quietly: Bool`, as `MyPacksStore`'s do since Phase 4:
  `MyBookingsStore.loadIfStale(quietly:)` and `reload(quietly:)`, `MyCoachStore.loadIfStale(quietly:)` and
  `reload(quietly:)`. Each hands `quietly` to its `StoreLoader`
  (`lily/Core/Changes/StoreLoader.swift:StoreLoader.loadIfStale`) and does nothing else with it; the guest's
  clearing and `MyCoachStore`'s snapshot for a caller who signed in later are as they were. No other member
  of either store changed in this round
  [`lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.reload(quietly:)`,
  `lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.loadIfStale(quietly:)`,
  `lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.reload(quietly:)`].
- `[lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.takeUntoldFailure]` (2026-12-15, the
  last wave): `@discardableResult func takeUntoldFailure() -> (any Error)?` on `MyBookingsStore` and, with
  the same signature, on `MyCoachStore`, each the protocol's new requirement
  ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)) and each one line over the store's loader,
  `loader.takeUntoldFailure()`
  [`lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.takeUntoldFailure`].
- `[lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost]` (2026-12-16, the improvements round:
  the request's sheet): `@Observable final class RequestSheetHost<Standing: RequestSheetStanding>:
  SessionObserver`. `init(logger: any Logging, sleep: @escaping Sleep = systemSleep, frame: @escaping @MainActor
  () async -> Void = nextFrame, leadsOnUnderSheet: @escaping @MainActor (SentRequest) -> Void, leadsOn:
  @escaping @MainActor (SentRequest) -> Void)`: `leadsOnUnderSheet` takes the caller to where their request
  waits with this sheet left standing, `leadsOn` does so with no sheet of the host's up, and `frame` is the next
  frame the screen draws (`lily/Core/UI/Layout/FrameAfter.swift:nextFrame`). Observed: `private(set) var
  presented: Standing?`, what the sheet is up for (the tab presents the sheet while it is set), and
  `private(set) var sent: Standing.Sent?`, what the sheet says once its request went through. Computed `isHeld:
  Bool`. `@discardableResult func raise(_ standing: Standing) -> Bool`, `func takeDown(unsent id: Standing.ID)`,
  `func say(_ sent: Standing.Sent, of standing: Standing)`, `func leadOn(sheetDownFor id: Standing.ID, named
  name: String, showing request: SentRequest)`, `func finish()`, `func dismissed()`, `func yield()`, `func
  sheetGone()` and `func sessionDidEnd()`. Private and unobserved: `hasLedOn`, `owed: (name: String, request:
  SentRequest)?`, `yielded: Standing?` (superseded 2026-12-18, the fixes before the merge: `yielded: [Standing.ID:
  Standing]`, and the host gained `forget(yielded:)`), `isOver`, the tasks `growth` and `leaving`, and the functions
  `close(yielding:)` and `leadOnUnderSheet()`
  [`lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.init`,
  `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.presented`,
  `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.sent`,
  `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.isHeld`].
- `[lily/Features/Coaches/State/RequestSheetHost+Sessions.swift:SessionRequestStanding]` (2026-12-16, the
  improvements round: the request's sheet): `struct SessionRequestStanding: RequestSheetStanding`, a session's
  request on the tab's sheet: `let request: BookingRequest` (as it stood when the sheet was raised for it) and
  `let form: CoachScheduleViewModel` (the page's model its form is filled on); `id` is `request.clientBookingId`
  (superseded 2026-12-18, the fixes before the merge: `request.id`, the id the request was first given), `logName` is
  "request <clientBookingId>", and `Sent` is `RequestSentModel`.
  `typealias SessionRequestSheetHost = RequestSheetHost<SessionRequestStanding>`. `extension RequestSheetHost:
  RequestSheetRaising where Standing == SessionRequestStanding`: `raise(_ request: BookingRequest, on form:
  CoachScheduleViewModel) -> Bool`, `takeDown(_ request: BookingRequest)`, `say(_ sent: RequestSentModel, of
  request: BookingRequest, on form: CoachScheduleViewModel)` and `leadOn(with booking: Booking)` (superseded
  2026-12-18, the fixes before the merge: `leadOn(with booking: Booking, of request: BookingRequest)`, and
  `cameToNothing(_ request: BookingRequest)` beside it)
  [`lily/Features/Coaches/State/RequestSheetHost+Sessions.swift:SessionRequestSheetHost`,
  `lily/Features/Coaches/State/RequestSheetHost+Sessions.swift:RequestSheetHost.raise(_:on:)`].
- `[lily/Features/Coaches/State/RequestSheetHost+Packs.swift:PackRequestSheetHost]` (2026-12-16, the
  improvements round: the request's sheet): `typealias PackRequestSheetHost =
  RequestSheetHost<PackRequestViewModel>`: what stands on the sheet of "Get a pack" is the request's own model.
  `extension RequestSheetHost: PackSheetRaising where Standing == PackRequestViewModel`: the protocol's
  `say(_:of:)` is the host's own, and the extension adds `func takeDown(outdatedBy fresh: Coach?)` and `func
  takeDown(goneCoach id: String)`, which the coach's page calls ([`../Views/EGM.md`](../Views/EGM.md))
  [`lily/Features/Coaches/State/RequestSheetHost+Packs.swift:RequestSheetHost.takeDown(outdatedBy:)`,
  `lily/Features/Coaches/State/RequestSheetHost+Packs.swift:RequestSheetHost.takeDown(goneCoach:)`].
- `[lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore]` (2026-12-18, the fixes before the merge):
  `init(repository: any BookingRepository, identity: any IdentityProvider, changes: ChangeTracker, stays: AppStays,
  errorCenter: ErrorCenter, logger: any Logging, now: @escaping () -> Date = { .now })`; `stays` is the app's count of
  its times in the background (`lily/Core/Changes/AppStays.swift:AppStays`), handed in by `CoachDependencies.init`
  (`lily/App/AppDependencies+Coaches.swift`). `BookingsStore` now inherits `BookingHolding`
  ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)), so the class has `func copy(of bookingID: String) -> BookingCopy?`
  and `func read(_ bookingID: String) async`. Private: `stamps: BookingStamps` (the stay each copy was read in),
  `reread: BookingReread` (made in `init` over the store's repository, identity, popup and logger;
  [`../Services/EGM.md`](../Services/EGM.md)) and `stays`; `fetchMine()` answers a `BookingsRead` (the list with the
  stay it was asked for in) and `applyMine(_:)` takes one (`BookingCopy`, `BookingStamps` and `BookingsRead` are in
  [`../Models/EGM.md`](../Models/EGM.md))
  [`lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.copy(of:)`,
  `lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.read(_:)`,
  `lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.fetchMine`].
- `[lily/Features/Coaches/State/MyCoachStore+Hours.swift:MyCoachStore.setHours]` (2026-12-18, the fixes before the
  merge): a second extension file of the store. `setHours(_ hours: [HoursInterval], on day: CalendarDay) async -> Bool`
  and `resetHours(on day: CalendarDay) async -> Bool` moved there unchanged, with the private `HoursWrite` and
  `writeHours(_:on:_:)`; for that file `changes`, the coach-changes counter, is internal (it was private). In the main
  file a private `struct Answer` (`coach: Coach?`, `askedAt: Int`) is what `fetchMine()` answers and `applyMine(_:)`
  takes; no signature another type calls changed
  [`lily/Features/Coaches/State/MyCoachStore+Hours.swift:MyCoachStore.resetHours`,
  `lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.changes`,
  `lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.fetchMine`,
  `lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.applyMine`].
- `[lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.countSession]` (2026-12-18, the fixes before the
  merge): `func listAnswers(as role: BookingRole) -> Int` and `func countSession(_ booking: Booking, was before:
  Booking?, sentAfter answers: Int, recordedAfter previous: Int)` (it was `countSession(_:was:recordedAfter:)`), both
  the protocol's ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)). Private and unobserved: `answersBySide:
  [BookingRole: Int]` [`lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.listAnswers(as:)`].
- `[lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.forget(yielded:)]` (2026-12-18, the fixes
  before the merge): `func forget(yielded id: Standing.ID)`. The private, unobserved `yielded` is `[Standing.ID:
  Standing]` (it was one `Standing?`). No other member's signature changed.
- `[lily/Features/Coaches/State/RequestSheetHost+Sessions.swift:SessionRequestStanding]` (2026-12-18, the fixes before
  the merge): `id` is `request.id`, the id the request was first given
  (`lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.id`), which stays when the request goes out under
  another `clientBookingId`; `logName` is still "request <clientBookingId>". The conformance to `RequestSheetRaising`
  has `leadOn(with booking: Booking, of request: BookingRequest)` in the place of `leadOn(with:)`, and the new
  `cameToNothing(_ request: BookingRequest)`; `takeDown(_ request: BookingRequest)` takes the sheet down by
  `request.id` [`lily/Features/Coaches/State/RequestSheetHost+Sessions.swift:SessionRequestStanding.id`,
  `lily/Features/Coaches/State/RequestSheetHost+Sessions.swift:RequestSheetHost.leadOn(with:of:)`,
  `lily/Features/Coaches/State/RequestSheetHost+Sessions.swift:RequestSheetHost.cameToNothing`].
- `[lily/Features/Coaches/State/RequestSheetHost+Packs.swift:RequestSheetHost.cameToNothing]` (2026-12-18, the fixes
  before the merge): the conformance to `PackSheetRaising` has `cameToNothing(_ request: PackRequestViewModel)`, the
  protocol's new requirement.
- `[lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.isOnRoot]` (2026-12-18, the fixes before the merge): nothing
  of the door's interface changed. The private `isOnRoot` reads `navigation.showsCoachesRoot &&
  !navigation.isProfilePresented` (`lily/Core/Navigation/AppNavigation+Place.swift:AppNavigation.showsCoachesRoot`),
  where it spelled the tab and the empty path out itself.
- `[lily/Features/Coaches/State/MyCoachStore+Photos.swift:MyCoachStore]` (2026-12-22, photos): `extension MyCoachStore:
  CoachPhotoWriting`. `func requestPhotoUpload(_ request: PhotoUploadRequest) async throws -> PhotoUploadTicket`,
  `func addPhoto(uploadID: String, width: Int, height: Int, quietly: Bool) async -> Result<CoachPhoto, AppError>`,
  `func orderPhotos(_ ids: [String]) async -> Bool`, `func removePhoto(id: String) async -> Bool`; private
  `writePhotos(_:quietly:landed:send:)`, which answers `Result<Coach, AppError>`, and `leavesPhotosUnknown(_:)`. The composition root hands the store out as
  `coachPhotoWriter` (`lily/App/AppDependencies+CoachPhotos.swift`).

## Invariants

- `[lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.loadIfStale]`: a guest is cleared and asked
  nothing. Otherwise the list is fetched when it was never loaded, is older than the lists' TTL, belongs to another
  caller, or the change counter moved since the last load; one request at a time; a failure is reported to the
  shared popup and keeps what is shown (since 2026-12-13 only where the read is not quiet: the last bullet
  of this section); an answer for a caller who is no longer signed in is dropped (`StoreLoader`).
- `[lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.apply]`: a booking the caller did not make is
  left out. One they made replaces the row of its id or is inserted where its start belongs (by start, the id
  settling a tie: the backend's order); the change counter is bumped for the sibling screens and acknowledged, so
  this store does not reload on its own write. Since 2026-12-07 (slice Y6a) the acknowledgement is
  `StoreLoader.acknowledge(version:after:)` with the counter as it stood before the bump: the store counts as
  current only when it was current before, so a change recorded earlier that it has not read yet (a notice's
  bump, a write of the coach's side) is still read by the next `loadIfStale`.
- `[lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.bookingToReview]`: the first booking with
  that coach, by start, whose `canReview` the backend set; the store never judges eligibility itself.
  (`firstToReview`, the same without a coach, was removed 2026-12-07: the prompt has to leave out what it already
  asked about, so it reads `bookings` itself.)
- `[lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.init]`: starts from the snapshot of the caller the
  identity names at that moment, if any; `loadIfStale` picks the snapshot up for a caller who signed in later. The
  snapshot is a first-frame hint under `ListSnapshotKey(list: AppConfig.Lists.myCoachSnapshot, userID:)`: one
  caller never sees another's, and the load still runs and decides.
- `[lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.loadIfStale]`: "no coach" is an answer: `coach`
  becomes `nil`, `hasLoaded` true, nothing is reported. A failed load is reported and keeps the coach shown
  (since 2026-12-13 only where the read is not quiet: the last bullet of this section).
  Since 2026-12-08 (slice Y7) the store reads on what can change the caller's coach and on nothing else. A guest
  is cleared and asked nothing. Otherwise the coach is fetched when it was never loaded, is older than the
  lists' TTL (`AppConfig.Lists.staleAfter`), belongs to another caller, or the store's own `ownChanges` counter
  (private until 2026-12-11, Phase 2, internal since, for the store's extension file) moved since the last load
  (`markStale()`). Since 2026-12-11 (Phase 2) a landed write of the usual invitation moves that counter too and
  acknowledges its own bump, so it makes a store that was current no staler and costs a read only where a load
  was out when it landed (`saveInvitation`, below). The coach-changes counter is not among the reasons any more: a
  booking somebody asks for, answers, cancels or reviews, and a booking notice that arrives in the inbox, move
  that counter and cost no `GET /api/me/coach`. "No coach" is held as long as any other answer: asked for once
  per freshness window, not again after every change to bookings (the one caller that asks again sooner is a
  coach's notice opened over that answer, by `reload()`: [`../Services/EGM.md`](../Services/EGM.md)).
- `[lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.markStale]` (2026-12-08, slice Y7): the caller's
  coach changed where this store did not get the answer. The one caller is the profile's rename, since a coach
  is listed under the account's name: the composition root sets `ProfileStore.onRenamed` to it
  (`lily/App/AppDependencies+Coaches.swift:AppDependencies.wireBookingNotices`). While the store holds a coach
  it bumps `ownChanges`, so the next `loadIfStale` asks, and writes one debug line. It reads nothing itself (a
  save that follows a rename brings the answer) and does not bump the coach-changes counter, so no list is told
  before the coach itself was read. While `coach` is `nil` (someone who is no coach, a guest, before any answer
  or snapshot) it does nothing and logs nothing.
- `[lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.save]`: runs through `WriteGate` (one `TRY_AGAIN`
  repeat), built for each write by `writeGate(_:expecting:)` (since 2026-12-11, Phase 2; the private
  `writeGate(_:)` from 2026-12-08, slice Y7, until then). When the outcome is
  unknown (`.network`, `.coachUpdateFailed`) the coach is read back and the save counts as landed when
  `CoachDraft.matches` it (since 2026-12-13 `matches` judges the spot by what a save keeps of it,
  `CoachDraft.isStored(_:as:)`: a venue's very spot, and without a venue any spot within the grain the
  backend rounds an area's spot to, so a save without a venue whose answer was lost is recognised though
  the coach read back carries the spot coarser; the store's code did not change,
  [`../Models/EGM.md`](../Models/EGM.md)). Landed: the coach is kept, the snapshot written and
  `.stored(coach)` answered. Since
  2026-12-11 (Phase 2) the coach carries the usual invitation, which a save neither sends nor judges (it has a
  route of its own, and `CoachDraft.matches` does not look at it): what is kept is the answer's
  `invitationText`, not the one the store held, so a text changed on another device arrives with the answer and
  one removed there goes with it. Since
  slice Y7 the loader is acknowledged for the `ownChanges` version read before the save was sent
  (`StoreLoader.acknowledge(version:)`): the answer is the whole coach as the backend held it then, so it stands
  for every change recorded until that moment, a `markStale()` the store never read included, and a change
  recorded while the save was out is still read by the next `loadIfStale`. The coach-changes counter is then
  bumped for the lists and the coach's page behind; this store does not listen to it, so its own save costs it no read
  (since 2026-12-18, the fixes before the merge, the save also counts as a change of the store's own, so a read that
  was out across it runs once more: the entries of that date at the end of this section). (From slice Y6a to slice Y7
  the store bumped the shared counter and acknowledged it through
  `acknowledge(version:after:)`, as `MyBookingsStore.apply` does.) Not landed: the popup has the failure, and
  the answer is `.nameRequired` when the failure was `AppError.displayNameRequired` (the backend's
  `DISPLAY_NAME_REQUIRED`: the account is still under its default name) and `.notStored` for any other; a
  refusal is not read back. A guest gets `.notStored` and nothing is sent. The caller changed meanwhile:
  `.notStored`, the answer dropped. (Until slice Y7 the answer was the coach, or `nil`.)
- `[lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.writeGate]` (2026-12-08, slice Y7): the frame of
  one write, of the coach or of a date's hours and, since 2026-12-11 (Phase 2), of the usual invitation. A
  failure is handed to the caller's `note` and reported to
  `ErrorCenter`, in that order, which is how `save` learns which refusal it was; `isExpected` names
  `.displayNameRequired` alone, so the gate logs that refusal at warning (a state the screens show) and every
  other failure at error. The hours writes pass no `note`. Since 2026-12-11 (Phase 2) what a write expects is
  a parameter, `writeGate(_:expecting:)`, whose default is that one refusal: the save and the hours writes
  pass none and are logged as before; the usual invitation's write passes no `note` and expects
  `.contentRejected` and `.coachNotFound`, which are then the failures logged at warning (and
  `.displayNameRequired`, which that route does not answer, is not among them).
- `[lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.create]` (2026-12-07, slice Y6a): the
  become-a-coach flow's write. A guest gets `.notStored` and nothing is asked. Otherwise the own coach is read
  first, always (`StoreLoader.reload`, whatever the snapshot or an earlier answer said), and only "no coach"
  makes it a create: a read that failed returns `.notStored` with a warning line and the read's failure on the
  popup; a caller who turns out to be a coach returns `.existing(coach)` with a warning line and no popup,
  `coach` then holds the stored coach, and nothing was sent, so a stored profile is never replaced and no offer
  gets a new id. Since 2026-12-08 (slice Y7) the caller's `prepare` runs next, between that answer and the
  save, and for nobody else: the flow writes the account's name there, which must not happen for someone who
  is a coach already or whose coach could not be read. `prepare` answering `false` ends the create as
  `.notStored` with nothing sent and no line of the store's; whoever refused reported why. Only then
  `save(_:)` runs, with its rules above, and its answer is the create's: `.stored`, `.nameRequired` or
  `.notStored`. (`nil` stood for every answer but the first until slice Y7; within slice Y7 a caller who was a
  coach already was `.notStored` too until `.existing` was added, and `create` took the draft alone.)
- `[lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore.offersBecomingCoach]` (2026-12-07,
  slice Y6a): true for a guest (who signs in first), and for a signed-in caller only when `hasLoaded`, not
  `loadFailed` and not `isCoach`. While the own-coach read is out or failed the way in is not offered: the caller
  may be a coach this device has not heard of.
- `[lily/Features/Coaches/State/MyCoachStore+Hours.swift:MyCoachStore.setHours]` (since 2026-12-18, the fixes before the
  merge, in `lily/Features/Coaches/State/MyCoachStore+Hours.swift`, the rule unchanged): a lost answer (`.network`,
  `.availabilityUpdateFailed`) is settled by reading that one date's schedule: landed when the date is overridden
  with the same merged hours. `resetHours` is landed when the date is no longer overridden. A landed write bumps
  the coach-changes counter, which is how the siblings learn that the slots behind the date changed. Since
  2026-12-08 (slice Y7) it costs this store no read: `ownChanges` does not move, and the coach the store holds
  stands until it is stale by the rules of `loadIfStale` (until slice Y7 the store listened to the shared
  counter and refetched the coach at its next `loadIfStale`). The coach holds no per-date hours, so nothing is
  kept here.
- `[lily/Features/Coaches/State/MyCoachStore+Invitation.swift:MyCoachStore.saveInvitation]` (2026-12-11,
  Phase 2): keeps the text the coach usually sends with an approval. A guest, and a caller the store holds no
  coach for, get `false`: nothing is sent, reported or logged. The text is trimmed, and a blank one or none
  reads as none, which clears what is stored; the repository is handed the trimmed text or `nil`
  (`MyCoachRepository.saveInvitation(_:)`), and the store judges no length (`AppConfig.Coaches.invitationLimit`
  is the sheet's and the backend's to hold). The write runs through the store's gate: one `TRY_AGAIN` repeat;
  when the outcome is unknown (`.network`, or `.coachUpdateFailed`, the route's fallback) the own coach is read
  back (`MyCoachRepository.coach()`) and the write counts as landed when that coach's `invitationText` is the
  text that was sent, a read-back that finds no coach counting as not landed. A refusal is not read back:
  `.contentRejected` (the word filter) and `.coachNotFound` (the backend no longer has the coach) are reported
  to the popup like any failure and are the two the gate logs at warning.
- `[lily/Features/Coaches/State/MyCoachStore+Invitation.swift:MyCoachStore.saveInvitation]` (2026-12-11,
  Phase 2), what a write that landed changes and what it leaves alone. The store's coach becomes the coach it
  held, or the one read back where there was a read-back, with the text set
  (`Coach.settingInvitationText(_:)`, [`../Models/EGM.md`](../Models/EGM.md)); the snapshot is written, so the
  next launch opens on it; `true` is answered. The write itself changes nothing else of the coach. `ownChanges`
  is bumped and the bump acknowledged (`StoreLoader.acknowledge(version:after:)`): a store that was current
  stays current and its next `loadIfStale` asks nothing; one that was not stays stale; and a read of the own
  coach that was out while the write landed, which may have left before it and answer after it with the coach
  as it was, finds the counter moved and runs once more, so the old text is not the last word in the store or
  in the snapshot. The coach-changes counter is not bumped: the usual invitation shows nowhere but on the
  coach's own screens, so no list or page of coaches is told. Not landed: `false`, the failure on the popup,
  and the coach as the store held it (a coach read back by a write that did not land is not kept; after
  `.coachNotFound` the store still holds its coach until a load says otherwise). For a caller who changed
  meanwhile the answer is dropped and `false` answered.
- `[lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.sessionDidEnd]` and
  `[lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.sessionDidEnd]`: clear the state and reset the
  loader. The snapshot file is swept with the session by `ListSnapshotStore`, not here.
- `[lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt.candidateID]` (2026-12-07, slice Y5): the id of the
  session the prompt would ask about, `nil` when there is none. There is a candidate only when all of these hold:
  `raisesPrompt` (false in a mock run that did not launch with `-mock-review-prompt` and, since 2026-12-07, slice
  Y6a, in a build whose Coaches tab is not shown: the composition root passes `repositories.raisesReviewPrompt &&
  navigation.shows(.coaches)`), no review is presented, the caller's bookings have loaded
  (`BookingsStore.hasLoaded`), and someone is signed in. It is then the first of `BookingsStore.bookings`, by
  start, with `canReview` whose id is neither held back (`heldBack`, see `show`) nor in the caller's asked list.
  The prompt filters the list itself; eligibility stays the backend's `canReview`. The order of the two filters
  matters (2026-12-07, slice Y6a): the bookings are searched first, and the asked list is read from the device
  only when a reviewable session that is not held back exists, because the shell's body asks on every pass and
  most callers have none. (Until slice Y6a a flag `hasPromptedThisLaunch` also had to be clear; it is gone.)
- `[lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt.offerWhenFree]` (2026-12-07): never over another
  presentation. With `shellIsUp` and a candidate it asks the probe whether anything is presented; when nothing is,
  it raises the sheet. Otherwise it waits `AppConfig.Coaches.reviewPromptWait` (one second) and looks again,
  `AppConfig.Coaches.reviewPromptLooks` (five) looks at most, the candidate judged anew at each; after the last
  look it gives up with a debug line, and nothing counts as asked, so the next occasion looks again. A wait that
  is cancelled (the shell's task restarts when the occasion moves) ends the run and raises nothing. `shellIsUp`
  false (under the landing and the interests page) returns at once.
- `[lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt.show]` (private; the rule is of 2026-12-07 and was
  `raise`'s alone until 2026-12-08): the sheet going up is the asking, whoever put it up, the prompt (`raise`,
  which is `show` and the info line) or the caller (`open`): once
  per booking, per user, on this device, whatever the answer ("Not now", a swipe and a posted review all leave the
  session asked about). The once-only rule beside it belongs to the signed-in session, not to the launch
  (2026-12-07, slice Y6a; it was a per-process flag that a sign-out did not reset, so a second account in the
  same launch was never prompted): a showing sets the private `heldBack` to the ids of every booking that can be
  reviewed at that moment, the shown one included, so the sessions that were waiting beside it are not asked
  about one after the other; they wait for the next launch or sign-in. A session that becomes reviewable later
  is not held back and is asked about in the same launch. `heldBack` is kept in memory only and is emptied by
  `sessionDidEnd`, so whoever signs in next is asked about their own session. The asked ids are kept as a sorted
  `[String]` under `ListSnapshotKey(list: AppConfig.Lists.askedReviewsSnapshot, userID:)`
  (`coach-reviews-asked`): one caller never inherits another's, and the list is swept with the session's
  snapshots, so a sign-out forgets what was asked.
  Each showing first cuts the stored list to the bookings that can still be reviewed, so it never outgrows the
  caller's bookings. Without a signed-in caller nothing is recorded and the sheet still goes up; the prompt has
  no candidate then, so only `open` can meet that.
- `[lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt.open]` (2026-12-07): "Rate" and "Write a review"
  open the sheet for the session they name whether or not the prompt asked about it, never over a review that is
  already up (a second `open` is dropped). Since 2026-12-08 the session then counts as asked about and the
  sessions reviewable beside it are held back, as after a raise (`show`). Until then `open` touched neither the
  asked list nor `heldBack`, so closing a sheet opened for a session the prompt had not asked about yet (it had
  given up under another presentation) left that session the candidate, and the prompt raised the sheet once
  more a moment after "Not now". It does not consult the probe.
- `[lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt.lower]` (2026-12-07, slice Y6a): a screen is being
  shown under or beside the shell's sheets (a page pushed on Home or Chats, a conversation or the inbox selected,
  a landing on Coaches, an invite link's sheet), so the review goes down as the profile sheet does: `presented`
  becomes `nil` and one info line is written. With no review up it does nothing and logs nothing. The asked list
  and `heldBack` are not touched: the session stays asked about.
- `[lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt.sessionDidEnd]` (2026-12-07): clears `presented`,
  so a review sheet does not outlive the session, and since slice Y6a empties `heldBack`. The asked list is not
  touched here (`ListSnapshotStore` sweeps it).
- `[lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.placement]` (2026-12-11): how Find offers the door.
  `.hidden` unless `CoachProfileStore.offersBecomingCoach(signedIn:)` holds for the caller (a guest, or a
  signed-in caller the backend answered is no coach; never a coach, never while that read is out or failed) and
  the device was asked what it kept for them (`recall()`); then `.row` when the caller put the card away, on
  this door or on this device before, else `.card`. Reading it reads no file, so Find draws from it freely, and
  a card that was put away never shows for a frame: before `recall()` nothing is offered at all.
- `[lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.recall]` (2026-12-11): reads
  `CoachDoorHints.isCardPutAway(for:)` for the caller the identity names and keeps the answer with that caller:
  once per door and caller, so a second call for the same caller reads nothing, and a caller who signed in or
  out since is read anew (a guest's answer is not the account's). Run by the tab as it appears and whenever
  `occasion` changes, before `settle()`.
- `[lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.putCardAway]` (2026-12-11): "Not now". The caller, a
  guest being one, joins the door's own observed set, so Find redraws with the row at once; the hint is stored
  for them (`CoachDoorHints.putCardAway(for:)`) and one info line is written. For a caller whose card is put
  away already it does nothing. Nothing brings the card back but a hint that is gone (the session's end, a
  fresh start).
- `[lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.open]` (2026-12-11): a tap on the door, or an ask
  taken from elsewhere. Over a sheet of the door's that is up nothing opens and nothing is lost (one debug
  line). A guest gets the sign-in sheet, and the ask is kept as `.signIn`. A signed-in caller's ask is answered
  by what the own-coach store knows (private `answer()`): a coach is shown the Coaching pane
  (`AppNavigation.coachesSegment = .coaching`) and never the flow, since a door drawn before the caller's coach
  answered may still be tapped; after a failed read nobody knows, so nothing opens and a warning says so; a
  caller the backend answered is no coach gets the flow, a new `CoachWizardModel` from `makeWizard` and `sheet
  = .wizard`; and while that read is out the ask is kept as `.answer`. The door starts no read: the root's
  loads do ([`../Views/EGM.md`](../Views/EGM.md)).
- `[lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.sheetDismissed]` (2026-12-11): the tab's presenter
  reports a real dismissal. With a flow up, the flow's close is booked with the flow
  (`CoachWizardModel.noteClosed()`, the abandoned line once and never after a save) and the model is let go,
  so the next tap makes a new flow. Otherwise the sheet was the sign-in: closed without a sign-in the ask goes
  with it; closed by a sign-in the ask is kept (one info line) and answered as above, at once when the backend
  has answered meanwhile. The door's own sheet going is not asked of the windows.
- `[lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.settle]` (2026-12-11): run by the tab as it appears
  and whenever `occasion` changes. First an ask made elsewhere is taken, once
  (`AppNavigation.takeCoachWizard()`), and answered as a tap. Then an ask that waits for the backend's answer
  (`.answer`) is settled: it is dropped when the caller is no longer signed in or no longer looks at the
  Coaches root (another tab, a page pushed on the tab's path, the profile sheet over it); when the answer
  would open something (a coach's pane, or the flow for a caller answered "no coach") and the windows show
  another presentation (`PresentationProbing.isPresenting`: the filter, a question on a pane, the review), it
  is dropped as well, for good; otherwise it is answered. The windows are asked only once the answer is in, so
  a sheet that came and went while the read was out is no obstacle, and a failed read is logged as a failed
  read wherever the caller stands. An ask kept as `.signIn` is left alone until its sheet is dismissed, so the
  flow never opens over the sign-in sheet.
- `[lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.occasion]` (2026-12-11): everything a kept ask and an
  ask from elsewhere are judged by, as one `Hashable` value the tab watches: the caller's id, whether they are
  a coach, whether the backend answered, whether that read failed, whether an ask from elsewhere waits
  (`AppNavigation.pendingCoachWizard`), and `hasLeftRoot`, which is true only while an ask waits for the
  answer and the caller is off the root; where the caller stands is not watched otherwise, so ordinary
  navigation settles nothing.
- `[lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.boundTheWait]` (private, 2026-12-11): the wait for
  the backend's answer has an end. An ask that becomes `.answer` starts one task that sleeps
  `AppConfig.Coaches.doorAskWait` (five seconds, `lily/Config/AppConfig+CoachDoors.swift`) through the injected
  `Sleep` and then drops the ask, so the flow opens by itself only for someone who has just asked; an answer
  that comes later opens nothing, and the door stays where it was for a tap. The wait runs from the ask:
  settling again while the read is out starts no other, since only a change of `ask` starts or ends one. Any
  such change cancels the task, `deinit` cancels it, and the task holds the door weakly, so a door that goes
  leaves no wait behind.
- `[lily/Features/Coaches/State/CoachAnswerLedger.swift:CoachAnswerLedger.keep]` (2026-12-12, Phase 3): one
  entry per booking id, the booking and the `version` it is kept at; a later `keep` of the same booking
  replaces the earlier one, whatever the two counts are, so the latest answer is the one kept. The ledger
  judges nothing about the booking: whose it is and whether the write landed are its caller's to decide.
  `CoachSideBookingWriter` keeps an answer only when the write answered a booking and the caller is that
  booking's coach (`Booking.role(of:)`), at the coach-changes counter's count after the write
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)); a booking the caller booked goes to
  `MyBookingsStore` as before and never here, and a write that was refused keeps nothing new. Logged at debug
  under `.cache`, the booking's id only: `Booking <id> kept as its coach's write answered it; the Coaching pane
  shows it at once`.
- `[lily/Features/Coaches/State/CoachAnswerLedger.swift:CoachAnswerLedger.answer]` (2026-12-12, Phase 3): the
  kept booking only when its count is greater than `version`, the count the asker's list was read at; `nil`
  for a booking nothing is kept for and for one kept at that count or below, since a list read at the write's
  count holds the write already. So a kept answer is a hint with an end: it stands in for a list's copy only
  until that list is read again at a count that is not below the answer's, and the list read is then the newer
  word, whatever is still kept. Entries are not removed when they are overtaken: they stay until the session
  ends, one per booking the caller's writes answered as its coach.
- `[lily/Features/Coaches/State/CoachAnswerLedger.swift:CoachAnswerLedger.sessionDidEnd]` (2026-12-12, Phase
  3): every entry is dropped, so the next caller on the device is shown nothing a previous one's write
  answered. Logged at debug under `.cache`: `Answers kept for the coach's side dropped on sign-out`. The ledger
  is among `CoachDependencies.sessionObservers` (`lily/App/AppDependencies+Coaches.swift`), which is how it is
  told.
- `[lily/Features/Coaches/State/CoachAnswerLedger.swift:CoachAnswerLedger]` (2026-12-12, Phase 3): the class is
  `@Observable` and `entries` is a tracked property, so a view that asked `answer(to:after:)` while drawing
  draws again when an answer is kept: the pane and the count in its title follow a write made on another
  screen without a read. Nothing is written to disk, and the ledger does not outlive the process.
- `[lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.loadIfStale]` (2026-12-12, Phase 4): one side at
  a time, each on its own loader, so a read of one side never reads or reports for the other. A guest is
  asked nothing and both sides are cleared (lists emptied, loaders reset, so `hasLoaded` is false again); a
  side this build cannot name (`BookingRole.unknown`) has no loader, holds nothing and asks nothing. Otherwise
  the side is fetched when it was never loaded, is older than `AppConfig.Lists.staleAfter`, belongs to another
  caller, or the coach-changes counter moved since its last load; one request at a time per side; an answer
  for a caller who is no longer signed in is dropped; a failure keeps what is shown, sets `loadFailed(as:)`
  for that side alone and is reported to the shared popup, unless the read is quiet (`StoreLoader`).
  `reload(as:quietly:)` is the same without the freshness question: it always asks.
- `[lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.loadIfStale]` (2026-12-12, Phase 4): the quiet
  read. With `quietly: true` a failure is logged at error, shown as failed and reported to nobody; it is kept
  by that side's loader and told once by the side's next read that is not quiet, also while the loader waits
  out its cooldown after the failure and asks nothing; a quiet read that answers leaves nothing to tell; the
  other side's reads tell nothing of it. Who reads quietly is the caller's choice: a read that feeds a count
  or stands beside a screen that shows something else (the Coaches root's preload of the coach's side,
  `lily/Features/Coaches/Views/CoachesView.swift`; the Coaching pane's reads beside its bookings,
  `lily/Features/Coaches/ViewModels/CoachingPaneReads.swift`; the booking page's read of the booker's side,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Pack.swift`; `PackWriter`'s read after a refusal).
  My sessions' section and pull-to-refresh read aloud ([`../ViewModels/EGM.md`](../ViewModels/EGM.md),
  [`../Services/EGM.md`](../Services/EGM.md)).
- `[lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.fetch]` (2026-12-12, Phase 4): the coach's side
  of someone who is no coach is an answer, not a failure. `AppError.coachNotFound` thrown by
  `PackRepository.packs(as: .coach)` is read as no packs (`hasLoaded`, an empty list, no popup, one debug
  line); the same error on the booker's side is a failure like any other. A backend that has no packs route
  yet never reaches the store as an error: the repository answers an empty list for it
  ([`../Implementations/EGM.md`](../Implementations/EGM.md), `RemotePackRepository`).
- `[lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.packs]` (2026-12-12, Phase 4): a side is the
  list as the backend answered it, newest first, in place whole on every load (`place`): a pack the answer
  no longer carries (kept past its retention, or gone with its coach) leaves with the read. The store filters
  nothing by status: requests waiting, approved packs and ended ones the backend still lists are all held,
  and what a screen lists of them is the screen's rule ([`../Models/EGM.md`](../Models/EGM.md), `MyPackListing`,
  `CoachingPacks`). `pack(id:)` looks on both sides. `listState(as:)` is `.loading` before the side's first
  answer and failure, then content, empty or failed with nothing to show.
- `[lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.bookablePack]` (2026-12-12, Phase 4): among the
  booker's side, the packs of that coach and that offer a session can be booked from (`SessionPack.canBook`:
  `active` with `remaining > 0`), and of those the oldest (the last in the backend's order,
  `SessionPack.listsBefore`), so one pack is used up before the next is begun; `nil` when there is none. A
  pack that was closed with sessions left, one still waiting and one used up give nothing, however old. This
  one rule answers every asker, so "Book a session" on the card of a newer pack of the same offer books from
  the older one (`docs/notes/coaches.md`, Phase 4, Known gaps).
- `[lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.apply]` (2026-12-12, Phase 4): a pack the
  caller is no party to (`SessionPack.role(of:)` answers `nil`; a guest included) is left out with one debug
  line and nothing is recorded. One they are party to replaces the row of its id on their side or is inserted
  where its age belongs (newest first, two of one instant by their ids: the backend's order); then the
  coach-changes counter is bumped for the sibling screens and that side's loader acknowledged with
  `StoreLoader.acknowledge(version:after:)` and the counter as it stood before the bump: the side counts as
  current only when it was current before, so a change it had not read yet is still read by its next
  `loadIfStale`. The other side is not acknowledged, so a pack written on one side costs the other one read.
- `[lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.countSession]` (2026-12-12, Phase 4): the count
  follows the booking as the backend counts it. The pack is found on the side the caller holds the booking
  (`Booking.role(of:)`), by the booking's `packId` and its coach (`SessionPack.holds`); a booking of no pack,
  a pack that side does not hold, a guest and an unnamed side change nothing and acknowledge nothing, so the
  side is left to its next read. Whether the session counts is `Booking.holdsTime(now:)` at the store's clock
  (a confirmed session whenever it is, a request until its start); whether it counted before is the same
  question of `before`, and only when `before` names the same pack (`nil` counts as not). When the two differ
  `used` moves by one (`SessionPack.counting(used:)`, which keeps `used` at nothing or above and `remaining`
  between nothing and `sessions`); when they agree nothing moves. Either way the side is then acknowledged (superseded
  2026-12-18, the fixes before the merge: only on a side that took in no list answer since the write was sent; any
  other is counted nothing and acknowledged nothing, the entry of that date) for
  the one change from `previous` to the counter's present value: the writer recorded that change for this
  very booking, and a read off the backend's index just after the write could still miss it and put the old
  count back; a change the side had not read before `previous` is still owed a read. The store records no
  change itself here.
- `[lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.sessionDidEnd]` (2026-12-12, Phase 4): both
  sides are emptied and both loaders reset (a failure nobody was told of is forgotten with them), so the next
  caller on the device sees nothing of the previous one's packs and is asked for anew.
- `[lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.save]` (2026-12-12, Phase 4): a save the backend
  refuses with `OFFER_HAS_PACKS` (`AppError.offerHasPacks`: it would remove an offer, or change the length of
  one, that a waiting request or a running pack names) keeps the coach as it was, answers `.notStored`, is
  reported to the shared popup by the gate, and is logged at warning, not error, as a refusal the screen
  expects. Before answering, the store records one change on the coach-changes counter: the request or the
  pack that holds the offer may have arrived since the Coaching pane last read, and the refusal's copy tells
  the coach to answer or close it (`lily/Core/Errors/ErrorMessageMapper+Coaches.swift`, "This offer has
  packs"), which is done on that pane, so the packs asked of the coach are stale and read again. No other
  refusal records a change. The store does not read the packs itself and holds no reference to their store.
- `[lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.loadIfStale(quietly:)]` (2026-12-13,
  the corrections round): which reads of the caller's bookings and of the caller's own coach are quiet. A
  read made `quietly`, beside a screen that shows something else or tells its own failures, is logged as any
  read is (a failure at error) and reports nothing: the store reads as failed (`loadFailed`), the failure
  is kept by the loader, and the next read that is not quiet tells it, once, also while the loader still
  waits to ask again, unless a read answered first, which leaves nothing to tell (since 2026-12-15 also
  unless the screen that read quietly took it, `takeUntoldFailure()`: the item of that date at the end of
  this section). `reload(quietly:)` always
  asks the backend, also inside the loader's wait after a failed load (`AppConfig.Lists.retryAfterFailure`),
  quiet or aloud; aloud it tells its own failure once and no older one beside it. A read aloud is what
  every caller that shows the content makes (the protocols' `loadIfStale()` and `reload()`), so nothing
  those callers see changed. The one quiet reader of these two stores is Profile's
  Activity (`lily/Features/Profile/Implementations/SessionHistoryReader.swift:SessionHistoryReader.load`,
  [`../../Profile/Implementations/EGM.md`](../../Profile/Implementations/EGM.md)): it reads the bookings by
  the store's rules and quietly, and the own coach quietly while the store has no answer of this session;
  where a list has never answered for the caller it asks again at once with `reload(quietly: true)` and
  tells the failure itself, so one failure is one popup (until 2026-12-15 only until the store's next aloud
  read, which told the kept failure a second time; since then the reader takes it). A guest is still cleared and asked nothing by
  either read, and `MyCoachStore`'s "no coach" is still an answer
  [`lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.reload(quietly:)`,
  `lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.loadIfStale(quietly:)`,
  `lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.reload(quietly:)`].
- `[lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.takeUntoldFailure]` (2026-12-15, the
  last wave): a failure a quiet read kept is told at most once, by whoever tells it first. The screen that
  read quietly and tells what the failure means itself takes it from the store; no later read, quiet or
  aloud, then tells it. Before this wave Activity told a failed read of the caller's bookings, or of
  whether they are a coach, in its own popup, and the store still held the failure, so the next read aloud
  (the Coaches tab's, a pull-to-refresh) raised a second popup for the one failure (N2 of
  `LAST-FIX-BRIEF.md`). What is handed over is the loader's to decide: only a failure kept for the signed-in
  caller, once, and `nil` where none is kept or where a read aloud has told it already
  (`StoreLoader.takeUntoldFailure()`, [`../../../Core/Changes/EGM.md`](../../../Core/Changes/EGM.md)).
  Taking the failure changes nothing else: the store still reads as failed (`loadFailed`) until a read
  answers, and the loader's wait after a failure stands. The one caller is `SessionHistoryReader`, which
  takes the bookings' failure where it throws for an unread list and the own coach's where it cannot tell
  whether the caller is a coach or cannot read the sessions given behind it
  ([`../../Profile/Implementations/EGM.md`](../../Profile/Implementations/EGM.md))
  [`lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.takeUntoldFailure`,
  `lily/Features/Profile/Implementations/SessionHistoryReader.swift:SessionHistoryReader.load()`].
- (2026-12-15, the last wave) A second quiet reader of `MyCoachStore`: the read the notice opener makes
  behind a landing that is no news is `loadIfStale(quietly: true)` now, since the page that just opened
  tells its own failed read and the coach's is the Coaching pane's to tell (one popup, not two;
  [`../Services/EGM.md`](../Services/EGM.md), same date)
  [`lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.land`].
- `[lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.raise]` (2026-12-16, the improvements
  round: the request's sheet): one sheet stands at a time on a host. `raise(_:)` with a sheet up writes one
  warning, changes nothing and answers `false`; else it forgets what the last sheet said and owed (`sent`, `hasLedOn`,
  `owed`, `yielded`, `isOver`; superseded 2026-12-18, the fixes before the merge for `yielded`: a sheet raised forgets
  only what yielded under its own id, the entry of that date), sets `presented` and answers `true`. So what one sheet
  owed is never
  paid by the next, and a host raised again after a session's end serves the next caller. `takeDown(unsent:)`
  clears `presented` only while nothing was sent and the ids match: a page takes down the form it raised, never
  another's and never a sheet that says "Request sent"; the standing is told nothing, since the page that takes
  its sheet down knows. While `presented` is set, and while `yielded` is, the host holds what stands on the
  sheet, and through a session's standing the page's model: a page the landing took off the stack lives until
  its sheet is down [`lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.takeDown(unsent:)`].
- `[lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.say]` (2026-12-16, the improvements
  round: the request's sheet): a request that went through leads the caller on under its sheet, once the sheet
  stands whole. For the standing whose sheet is up, `say(_:of:)` sets `sent` (the sheet turns into "Request
  sent") and starts `growth`: one wait of `DesignTokens.Duration.requestSheetGrowth` (0.7 s,
  `lily/Config/DesignTokens+Coaches.swift`), then `leadOnUnderSheet()`, which runs `leadsOnUnderSheet` with
  `presented.sentRequest(of: sent)` once (`hasLedOn`). The wait is by the clock, with room to spare over the
  system's growth of a session request's sheet from half to whole (the token's own note: filmed at 0.66 s from
  the answer), since a landing made sooner would show its work in the growth. For any other standing, or with no
  sheet up, `say` is `leadOn(sheetDownFor:named:showing:)`. Why under the sheet: it is presented from above the
  tab's stack, outside what the landing replaces, so the stack is replaced out of sight and the sheet's leaving
  uncovers the request in place; until 2026-12-16 the sheet hung from the schedule page and the landing waited
  until it had gone ([`../ViewModels/EGM.md`](../ViewModels/EGM.md), the superseded bullets of 2026-12-14). On a
  regular width the form sheet does not cover the page under it, which then changes beside the sheet, dimmed:
  the same order holds there
  [`lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.leadOnUnderSheet`].
- `[lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.finish]` (2026-12-16, the improvements
  round: the request's sheet): Done on "Request sent", and the drag that ends that page. Nothing unless `sent`
  and `presented` are set; nothing while `isHeld` (`presented.holdsSheet(saying: sent)`: something written on
  the sent page is on its way, so its outcome is told on the sheet it was written on); nothing while an early
  Done's frame is out (`leaving`), so a second tap is dropped. Once the caller was led on, `finish()` is the
  sheet's leaving alone, `close(yielding: false)`. Before that it leads on first, under the sheet, and takes the
  sheet down one drawn frame later (`frame()`): a stack replaced in the update that clears a sheet's item is
  drawn by the sheet's closing, the black screen of 2026-12-14. `dismissed()` is the system's word that it took
  the sheet down (Cancel, a swipe, a drag that ended "Request sent"), and is `close(yielding: false)` too
  [`lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.dismissed`,
  `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.isHeld`].
- `[lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.close]` (2026-12-16, the improvements
  round: the request's sheet): what a closing leaves. `presented` is cleared and both tasks are cancelled. A
  form, nothing sent: the standing is told `sheetClosedUnsent()`, and is remembered as `yielded` when it closed
  for a screen shown under it, since its request may be out. A sent page: one info line; where the caller was
  led on already, nothing more; else, yielding, the standing is told `ledNowhere()`, and not yielding (a swipe
  before the sheet stood whole) the landing is owed (`owed`: the log's name and the `SentRequest`). `sent`
  outlives the close, until the next `raise` or the session's end: the system may say a sheet has gone while its
  last strip is on the screen, and a sheet that leaves says to the end what it said.
- `[lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.sheetGone]` (2026-12-16, the
  improvements round: the request's sheet): the view's word that the sheet has gone from the screen (the sheet's
  `onDismiss`, [`../Views/EGM.md`](../Views/EGM.md)). With no sheet up again and a landing owed, it takes
  `owed`, writes one info line and runs `leadsOn` in a `Task` of its own: the landing is one turn after the
  call, never within the update in which the system cleared the sheet's item and said it had gone (after a swipe
  both come in one update). Every other call does nothing. `owed` is taken when it is used, and cleared by the
  next `raise` and by the session's end.
- `[lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.yield]` (2026-12-16, the improvements
  round: the request's sheet): a sheet that yields leads nowhere. `yield()` is for a screen shown under or
  beside the sheet (a notification's page, an invite link's sheet); the composition root has the navigation call
  it for both hosts wherever the shell's sheets are lowered (`lily/App/AppDependencies+CoachRequest.swift`).
  With no sheet up it does nothing; else one info line and `close(yielding: true)`. The caller goes where that
  screen is. A form's request that is out is answered into the lists alone, and a refusal is told as ever, by
  the writer; a sent page whose caller was not yet led on tells what the request was made on (`ledNowhere()`),
  which stands again; one whose caller was led on tells nothing, the page being the one they left.
- `[lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.leadOn(sheetDownFor:named:showing:)]`
  (2026-12-16, the improvements round: the request's sheet): a request that went through with its sheet down.
  Three cases, asked in this order. The session the sheet was last raised in has ended (`isOver`): one info line
  and nobody is led. The sheet had yielded with this request still to answer (`yielded` has the id): `yielded` is
  cleared (since 2026-12-18, the fixes before the merge, that id's entry alone is taken out), one info line, and the
  standing is told `ledNowhere()`. Any other (the page took the sheet down:
  the start was taken, the offer changed, the coach is gone): one info line and `leadsOn(request)` at once. For
  a session's request the id is the booking's, the one its request went out under (`leadOn(with:)`, below; superseded
  2026-12-18, the fixes before the merge: the id is the request's own, `BookingRequest.id`, which stays when the
  request goes out under another, `leadOn(with:of:)`).
- `[lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.sessionDidEnd]` (2026-12-16, the
  improvements round: the request's sheet): the sheet goes with the session. Both tasks are cancelled,
  `presented`, `sent`, `owed`, `yielded` and `hasLedOn` are cleared, and `isOver` is set until the next `raise`:
  an answer that comes after the session's end moves nobody, on a shell that has no caller.
- `[lily/Features/Coaches/State/RequestSheetHost+Sessions.swift:SessionRequestStanding]` (2026-12-16, the
  improvements round: the request's sheet): what a session's request tells its page. `sheetClosedUnsent()` is
  `form.requestSheetClosed()` (the page keeps the request for the next Continue on the same session),
  `ledNowhere()` is `form.requestLedNowhere()` (the page stands again and reads anew; superseded 2026-12-18, the fixes
  before the merge: `form.requestLedNowhere(after: request)`), `holdsSheet(saying:)` is
  `sent.isSending` (a first message written on the sent page is on its way) and `sentRequest(of:)` is
  `.session(id: sent.booking.id)`. The conformance to `RequestSheetRaising` makes a standing from the request
  and the page at each call: `raise`, `say` (which finds the sheet by the request's `clientBookingId`),
  `takeDown(_:)` (by the same id) and `leadOn(with:)`, which is `leadOn(sheetDownFor: booking.id, named: "request
  <id>", showing: .session(id: booking.id))` (superseded 2026-12-18, the fixes before the merge: the sheet is found by
  the request's own `id`, and `leadOn(with:of:)` is `leadOn(sheetDownFor: request.id, …)`; the entry of that date)
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md))
  [`lily/Features/Coaches/State/RequestSheetHost+Sessions.swift:SessionRequestStanding.sheetClosedUnsent`,
  `lily/Features/Coaches/State/RequestSheetHost+Sessions.swift:SessionRequestStanding.ledNowhere`,
  `lily/Features/Coaches/State/RequestSheetHost+Sessions.swift:SessionRequestStanding.holdsSheet(saying:)`,
  `lily/Features/Coaches/State/RequestSheetHost+Sessions.swift:RequestSheetHost.leadOn(with:)`; since 2026-12-18
  `RequestSheetHost.leadOn(with:of:)`].
- `[lily/Features/Coaches/State/RequestSheetHost+Packs.swift:RequestSheetHost.takeDown(outdatedBy:)]`
  (2026-12-16, the improvements round: the request's sheet): "Get a pack" goes down with what it asks for.
  `takeDown(outdatedBy:)` takes the form down when its model says that the coach, as their page now reads them,
  no longer offers it (`PackRequestViewModel.isOutdated(by:)`: `false` for another coach than the sheet's, and
  once the request went through); `takeDown(goneCoach:)` when the page of the coach the pack is asked of closes
  itself, its coach gone, and for no other coach's page. Both go through `takeDown(unsent:)`: a sheet that says
  the request was sent stays, to lead on
  [`lily/Features/Coaches/State/RequestSheetHost+Packs.swift:RequestSheetHost.takeDown(goneCoach:)`].
- `[lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.copy(of:)]` (2026-12-18, the fixes before the
  merge): every copy has an age, the stay of the app it was asked for in. A list's answer stamps all its bookings with
  the stay the list was asked for in, noted before the request is sent (`fetchMine`), so a list asked for before the
  app left and answered after its return is a copy of the earlier stay; it forgets the stamps of single bookings. A
  write's answer (`apply`) stamps its booking with the stay it is placed in, and a booking read again with the stay its
  read was asked in. `copy(of:)` answers the booking with that stay, and `nil` for one the store does not hold; the
  session's end forgets the stamps with the list. Nothing is read for a return of the app: the store reads its list by
  the rules it had, and one booking only where a word on it asks
  (`lily/Features/Coaches/Implementations/BookingWordGate.swift:BookingWordGate.standing`). Before this round a copy
  had no age: after an absence shorter than the lists' TTL a cancel was judged against the copy from before it and sent
  [`lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.applyMine`,
  `lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.apply`].
- `[lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.read(_:)]` (2026-12-18, the fixes before the
  merge): one booking read again for a word on it, aloud
  (`lily/Features/Coaches/Services/BookingReread.swift:BookingReread.read`: `GET /api/bookings/{id}`), never the list.
  An answer that differs from the copy held is placed as a write's answer is (`apply`: a change recorded for the
  sibling screens and acknowledged), and is stamped only when the store then holds it, so a booking the store left out
  stays as old as it was. The same booking only becomes a copy of the stay the read was asked in, and no change is
  recorded. A booking the backend no longer has for the caller leaves the list and one change is recorded, which the
  store does not acknowledge, so its next `loadIfStale` reads the list. With no answer to go by (the read failed, which
  was reported; it was cancelled; the caller is a guest, or left meanwhile) nothing changes: the copy stays as old as
  it was, and the gate then writes nothing on it.
- `[lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.save]` (2026-12-18, the fixes before the merge): a save
  is a change of the store's own. After the answer is kept and the loader acknowledged for the `ownChanges` version
  read before the save was sent, the store records one change on `ownChanges` and acknowledges it with
  `acknowledge(version:after:)`. A store that was current stays current, so its own save still costs no read; a
  `markStale()` recorded while the save was out is still owed one; and a read of the own coach that was out across the
  save finds the counter moved, so the loader runs it once more. The coach-changes counter is bumped after that, as
  before.
- `[lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.applyMine]` (private, 2026-12-18, the fixes before the
  merge): an answer asked before a change made here is never put over it. `fetchMine()` notes `ownChanges.version` as
  it asks; `applyMine(_:)` drops an answer whose `askedAt` is no longer the counter's value, with one debug line, and
  keeps nothing of it, in the store or in the snapshot on the device. That holds for whatever moves `ownChanges` while
  a read is out: a save, a write of the usual invitation, `markStale()`. The loader saw the counter move and reads once
  more; what the store holds stands meanwhile, and stands if that read fails, which is told as any failed read is.
  Before this round the loader applied the old answer first and then repeated: until the repeat answered every screen
  drew the coach as it was before the save and an editor opened then started from it, and when the repeat failed the
  old coach stayed in the store and on the device
  [`lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.fetchMine`].
- `[lily/Features/Coaches/State/MyCoachStore+Hours.swift:MyCoachStore.setHours]` (2026-12-18, the fixes before the
  merge): the hours writes are as the `setHours` entry above says; only their file changed. `writeHours` records its
  change on the coach-changes counter and leaves `ownChanges` alone, so an hours write still costs the store no read
  and drops no read's answer [`lily/Features/Coaches/State/MyCoachStore+Hours.swift:MyCoachStore.writeHours`].
- `[lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.countSession]` (2026-12-18, the fixes before the
  merge): a pack's count moves with a booking only on a list that no answer replaced since the booking's write was
  sent. `listAnswers(as:)` is how many list answers the side has taken in (`place` adds one for each; a sign-out does
  not reset it, since the count is only ever compared), and a writer notes it before it sends. `countSession` finds the
  side and the pack as before; when the side's count of answers is no longer `answers` it writes one debug line, counts
  nothing and acknowledges nothing, so the side owes a read for the change the writer recorded: the list taken in
  meanwhile may hold the session already, or not yet, and the store cannot tell. Else the rule of the Phase 4 entry
  above holds. The writer calls it only for a booking its own sending answered, with no earlier write on that booking
  left unanswered; any other booking it leaves to the side's next read
  ([`../Implementations/EGM.md`](../Implementations/EGM.md), `BookingWriter.keep`). Before this round a booking
  answered again, or answered while the packs were read, was counted on top of a list that had it
  [`lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.listAnswers(as:)`,
  `lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.place`].
- `[lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.forget(yielded:)]` (2026-12-18, the fixes
  before the merge): each request that is out with its sheet yielded is remembered by itself. A form that closes for a
  screen shown under it is kept in `yielded` under its id (`close(yielding: true)`). (Since the same day, after the
  last review: only while its request is out, `standing.isOut`; the entry so dated.) A sheet raised for another
  request leaves those entries alone: `raise` takes out only the entry of the id it is raised for, the same request on
  its sheet again. `leadOn(sheetDownFor:named:showing:)` takes out the entry of the request that went through and
  tells that standing `ledNowhere()`. `forget(yielded:)` takes out the entry of a request that came to nothing
  (refused, or never sent), so the host lets go of what stood on that sheet and, for a session's request, of the
  page's model. The session's end empties it. Before this round `yielded` was one slot: a second request that yielded
  while the first was out took it, and a sheet raised for another request emptied it, so the first request's answer
  found nothing and led the caller on, over the sheet that stood by then; and a yielded request that was refused kept
  its page's model until the same id was raised again or the session ended
  [`lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.raise`,
  `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.close`,
  `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.leadOn(sheetDownFor:named:showing:)`].
- `[lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.close(yielding:)]` (2026-12-18, after the last
  review of the fixes before the merge): the host keeps a form that yields only while its request is out
  (`RequestSheetStanding.isOut`, [`../Interfaces/EGM.md`](../Interfaces/EGM.md): for a session's request the page's
  `isRequesting`, for a pack's the model's own). A form that yields with nothing out is owed no answer: it is told
  that it closed unsent, as on Cancel, and the host keeps nothing of it, nor, for a session's request, of the page's
  model. Kept regardless, such a form stayed in `yielded` until the same id was raised again or the session ended: no
  answer and no refusal would ever come to take it out
  [`lily/Features/Coaches/State/RequestSheetHost+Sessions.swift:SessionRequestStanding.isOut`].
- `[lily/Features/Coaches/State/RequestSheetHost+Sessions.swift:SessionRequestStanding.id]` (2026-12-18, the fixes
  before the merge): a session's request is named on its sheet by the id it was first given, whatever id it goes out
  under. A request whose earlier sending the backend holds as ended is asked anew under another `clientBookingId`
  (`BookingRequest.askedAnew()`, [`../ViewModels/EGM.md`](../ViewModels/EGM.md)) and is still the same sheet's: `say`,
  `takeDown(_:)`, `leadOn(with:of:)` and `cameToNothing(_:)` all go by `request.id`. `leadOn(with:of:)` is
  `leadOn(sheetDownFor: request.id, named: "request <booking.id>", showing: .session(id: booking.id))`: the log and the
  landing name the booking, the sheet is found by the request. `ledNowhere()` is `form.requestLedNowhere(after:
  request)`: the page stands again and lets go of its chosen start only where that is still the one this request asked
  for. `cameToNothing(_:)` is `forget(yielded: request.id)`; the page calls it for a request that was refused and for
  one whose sheet went down before it was sent
  [`lily/Features/Coaches/State/RequestSheetHost+Sessions.swift:SessionRequestStanding.ledNowhere`,
  `lily/Features/Coaches/State/RequestSheetHost+Sessions.swift:RequestSheetHost.leadOn(with:of:)`,
  `lily/Features/Coaches/State/RequestSheetHost+Sessions.swift:RequestSheetHost.cameToNothing`].
- `[lily/Features/Coaches/State/RequestSheetHost+Packs.swift:RequestSheetHost.cameToNothing]` (2026-12-18, the fixes
  before the merge): for "Get a pack" `cameToNothing(_:)` is `forget(yielded: request.id)` too, called by the request's
  model when its sending ended with no pack, or with one that has ended
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- `[lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.isOnRoot]` (private, 2026-12-18, the fixes before the merge):
  the rule is the one it was (the Coaches tab selected, nothing on its stack, the profile sheet not over it); the first
  two are now `AppNavigation.showsCoachesRoot`, the one answer for every screen that asks whether the root is what the
  tabs show, and the profile sheet stays the door's own condition.
- `[lily/Features/Coaches/State/MyCoachStore+Photos.swift:MyCoachStore.writePhotos]` (private, 2026-12-22, photos): one
  write of the photos, the frame the add, the order and the removal share. It answers the coach as the backend
  holds it, or what refused the write. A guest writes nothing and is answered `.sessionExpired` (`false` from an
  order or a removal). The write goes through a `WriteGate`, which repeats one `TRY_AGAIN` (two devices
  ordering at once) and reports a failure to the shared popup; the refusals the screen expects (those
  `PhotoFailure.isExpected` names, `.photo(.notFound)` and `.coachNotFound`) are logged at warning and a fault at
  error, on the quiet gate as on the other. Asked `quietly`, the gate reports to nobody: the caller tells of the lot.
  Either gate hands the refusal to the write, which answers it; a write that failed with nothing to name it (an
  answer dropped for a caller who signed out meanwhile among them) answers `.photo(.updateFailed)`. A failure
  that leaves the outcome unknown (`.network`, and
  the routes' fallbacks `.photo(.uploadFailed)` and `.photo(.updateFailed)`) is settled by reading the own coach
  back (`LostAnswer` over `repository.coach()`): the add landed when the coach holds a photo under the upload's
  id, the order when the photos stand in the order asked, the removal when the photo is gone; a write found
  landed is not reported. An answer for a caller who signed out meanwhile is dropped. What lands becomes the
  store's coach and its snapshot. Like a save, the answer is current for everything recorded until the write was
  sent (the loader is told so, by the version read before the write), and it counts as a change of the store's
  own: a read of the own coach that was out
  meanwhile is dropped and runs once more, and the coach-changes counter is bumped, so a coach's page and Find
  show the photos [`lily/Features/Coaches/State/MyCoachStore+Photos.swift:MyCoachStore.leavesPhotosUnknown`,
  `lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.writeGate`, `MyCoachStore.keep(_:for:)`].
- `[lily/Features/Coaches/State/MyCoachStore+Photos.swift:MyCoachStore.addPhoto(uploadID:width:height:quietly:)]`
  (2026-12-22, photos): answers the stored photo whose id is the upload's, off the coach the write answered or
  the read-back found; the refusal when the write did not land; and `.photo(.notFound)` when it landed and the
  coach answered holds no photo under that id. `orderPhotos` and `removePhoto` answer whether theirs
  did. An order refused with `.tryAgain` after its one repeat means the set changed under it (another device, a
  photo that landed meanwhile): the store marks itself stale and reads the coach again, quietly, so the next try
  is made over what the coach holds now
  [`lily/Features/Coaches/State/MyCoachStore+Photos.swift:MyCoachStore.orderPhotos(_:)`]. `requestPhotoUpload`
  passes to the repository and changes nothing the store holds: a ticket works before
  the caller is a coach.

## Side Effects

- Network, through the injected repositories: `MyBookingsStore` calls `BookingRepository.bookings(as: .booker)` (since
  2026-12-18, the fixes before the merge, also `booking(id:)`, for one booking read again before a word on it: the
  entry of that date);
  `MyCoachStore` calls `MyCoachRepository.coach()`, `save(_:)`, `setHours(_:on:)`, `resetHours(on:)` and, to settle
  a lost hours write, `schedule(from:days: 1)`. `MyCoachStore.create` costs one `coach()` read before its save,
  and no save at all when that read fails or answers a coach, or (slice Y7) when its `prepare` answers
  `false`; `prepare`, the caller's own work, runs only after a read that answered "no coach". Since 2026-12-08
  (slice Y7) a bump of the coach-changes counter costs `MyCoachStore` no request, and neither does
  `markStale()` until the next `loadIfStale`. Since 2026-12-11 (Phase 2) `MyCoachStore.saveInvitation` calls
  `MyCoachRepository.saveInvitation(_:)` (once, or twice around a `TRY_AGAIN`), `coach()` once more only to
  settle an answer that was lost, and nothing for a guest or for someone the store holds no coach for; a write
  that landed costs no read afterwards unless a load of the own coach was out when it landed, which then runs
  once more.
- Disk: `MyCoachStore` writes and reads one snapshot through the injected `ListSnapshotStore` (since
  2026-12-11, Phase 2, a landed write of the usual invitation writes it too, the text with the coach);
  `ReviewPrompt`
  (2026-12-07) reads the caller's asked list when the candidate is judged and a reviewable session that is not
  held back exists (not otherwise, since slice Y6a), and reads and writes it whenever the sheet goes up (a raise
  and, since 2026-12-08, `open`), through the same kind of store.
- `ReviewPrompt` makes no request and reports nothing to `ErrorCenter`; it reads the windows through the injected
  probe (`lily/Core/UI/Layout/WindowPresentationProbe.swift:WindowPresentationProbe` in the app) and sleeps
  through the injected `Sleep` between looks.
- `ChangeTracker.recordChange()` on the coach-changes counter: `MyBookingsStore.apply`, a landed `MyCoachStore.save`
  and a landed hours write (since 2026-12-18, the fixes before the merge, also `MyBookingsStore.read(_:)` for a booking
  read again that moved or is gone). `MyCoachStore.markStale()` (2026-12-08, slice Y7) bumps the
  store's own `ownChanges` alone, which nothing outside the store reads (private until 2026-12-11, Phase 2;
  internal since, for the store's extension file). Since 2026-12-11 (Phase 2) a landed
  `MyCoachStore.saveInvitation` bumps `ownChanges` too, and not the coach-changes counter (since 2026-12-18, the fixes
  before the merge, a landed `save` bumps `ownChanges` as well, beside the coach-changes counter).
- `ErrorCenter`: load failures (through `StoreLoader`) and write failures (through `WriteGate`), a save refused
  as `.displayNameRequired` among them and, since 2026-12-11 (Phase 2), a usual invitation refused as
  `.contentRejected` or `.coachNotFound`.
- Log lines, category `.coaches` unless noted, ids only: `Loaded N bookings`; `Loaded the caller's coach` or `The
  caller is no coach`; `Coach profile created for user <id> (N offers, listed|paused)` or `Coach profile saved ...`;
  `Hours of <date> set (N intervals)`; `Hours of <date> reset to the general ones`; at warning (2026-12-07, slice
  Y6a) `Coach profile not created: whether the caller is a coach could not be read` and `Coach profile not
  created: the caller is a coach already; nothing was sent`; at debug under `.cache`:
  `Booking <id> placed in the caller's bookings; sibling screens invalidated`, `Booking <id> is not the caller's
  own; left out of their bookings`, `Bookings cleared on sign-out`, `The caller's coach cleared on sign-out`, `Coach
  profile answer for a previous caller dropped` (a save answered after the caller changed,
  `IdentityProvider.isStillCaller`) and, since 2026-12-08 (slice Y7), `The caller's coach changed elsewhere;
  marked stale`.
  `StoreLoader` and `WriteGate` add their own lines with the nouns `bookings` and `the caller's coach`; the
  gate's `Saving the coach profile of user <id> failed: <error>` is at warning for `.displayNameRequired` and at
  error for any other failure (slice Y7; every failed save was at error before).
  The usual invitation (2026-12-11, Phase 2), ids only and never the text: at info `Usual invitation saved for
  user <id>` or `Usual invitation cleared for user <id>`; the gate's `Saving the usual invitation of user <id>
  failed: <error>` at warning for `.contentRejected` and `.coachNotFound` and at error for any other failure;
  `LostRace`'s and `LostAnswer`'s lines under the same name (`... lost a race; retrying once`, `... outcome
  unknown (<error>); reading back`, `... landed despite <error>; nothing to report`); and at debug under
  `.cache` `Usual invitation answer for a previous caller dropped`.
  `ReviewPrompt` (2026-12-07), under `.coaches`: at info `Review prompt raised for booking <id>`, `Review of
  booking <id> opened` and (slice Y6a) `Review of booking <id> lowered for a screen shown under it`; at debug
  `Review prompt held back: something else is presented`.
- `CoachDoor` (2026-12-11) makes no request, records no change and reports nothing to `ErrorCenter`; the
  own-coach read it waits for is the store's. Disk, through the injected `CoachDoorHints`: one read per door
  and caller (`recall()`), one write per "Not now". Navigation: it sets `AppNavigation.coachesSegment` to
  `.coaching` for a coach who asked, clears `pendingCoachWizard` by taking it, and reads `selectedTab`, `coachesPath`
  and `isProfilePresented` (since 2026-12-18, the fixes before the merge, the first two through
  `AppNavigation.showsCoachesRoot`). It reads the windows through the injected probe
  (`WindowPresentationProbe` in the app), only for an ask whose answer is in. It makes one `CoachWizardModel`
  per presentation of the flow through `makeWizard` (whose init logs the flow's begin) and books its close.
  One unstructured `Task` at most, the wait, sleeping through the injected `Sleep`. Log lines, ids never:
  under `.auth` at info `Sign-in asked for to become a coach`; under `.coaches` at info `Become-a-coach card
  put away`, `Become-a-coach ask kept through the sign-in` and `Become-a-coach ask dropped: <reason>` (`the
  sign-in was closed`, `the caller moved on before the answer`, `something else is presented`, `no answer in
  time`), at warning `Become-a-coach ask dropped: whether the caller is a coach could not be read`, at debug
  `Become-a-coach ask dropped: a sheet is already up`.
- `CoachAnswerLedger` (2026-12-12, Phase 3) makes no request, reads and writes no disk, records no change on any
  counter and reports nothing to `ErrorCenter`: it holds bookings in memory until the session ends. Log lines,
  both at debug under `.cache`, the booking's id and nothing else of it: `Booking <id> kept as its coach's write
  answered it; the Coaching pane shows it at once` (one per `keep`) and `Answers kept for the coach's side
  dropped on sign-out` (one per `sessionDidEnd`, also when nothing was kept).
- `MyPacksStore` (2026-12-12, Phase 4). Network, through the injected `PackRepository` and nothing else:
  `packs(as:)` for the side asked, one request at a time per side, with one more when the coach-changes
  counter moved while the request was out (`StoreLoader.reload`); no request for a guest or an unnamed side;
  `apply`, `countSession`, `pack(id:)` and `bookablePack` ask nothing. Disk: none. `ErrorCenter`: a failed
  read that is not quiet, once; a quiet one's failure when that side is next read aloud, once; nothing from
  `apply` or `countSession`. `ChangeTracker.recordChange()` on the coach-changes counter: once per `apply` of
  a pack the caller is party to, and never from `countSession` or a load. Log lines, ids and counts only:
  under `.coaches` at info `Loaded <n> packs as the <booker|coach>`, at debug `The caller is no coach: no packs
  on the coach's side`, and the loader's own under the nouns `packs asked for` and `packs to coach` (at error
  `Loading <noun> failed: <error>`); under `.cache` at debug `Pack <id> placed in the caller's packs; sibling
  screens invalidated`, `Pack <id> is not the caller's own; left out of their packs`, `Pack <id> counts one
  session more with booking <id>` (or `fewer`), `Packs cleared on sign-out`, and the loader's freshness
  lines.
- `MyCoachStore.save` refused with `.offerHasPacks` (2026-12-12, Phase 4): one `ChangeTracker.recordChange()`
  on the coach-changes counter (the list in the fourth bullet above is the one before Phase 4: this is the
  one refused write that records a change), the popup through the gate, and one line at info under
  `.coaches`: `A pack holds an offer of the caller's coach; the packs asked of them are read again`; the
  gate's own `Saving the coach profile ... failed` line is at warning for it. No request of the store's own
  follows.
- `[lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.loadIfStale(quietly:)]` (2026-12-13,
  the corrections round): a quiet read makes the same request as a read aloud (`BookingRepository.bookings(as:
  .booker)`, `MyCoachRepository.coach()`) and writes the same log lines, a failure at error under `.coaches`;
  what it leaves out is `ErrorCenter.report`, which the next read aloud makes for it, once, without a
  request of its own while the loader waits. `reload(quietly:)` costs one request whenever it is called
  for a signed-in caller, the wait after a failure notwithstanding. Nothing new is stored, no change is
  recorded and no line is added by either store.
- `[lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.takeUntoldFailure]` (2026-12-15, the
  last wave): no request, no report and no change recorded by either store; the loader writes one debug
  line under the store's category when it hands a failure over ("The failure a quiet load of … kept was
  taken by the screen that tells it", `lily/Core/Changes/StoreLoader.swift:StoreLoader.takeUntoldFailure`),
  and none when there is nothing to hand over.
- `[lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost]` (2026-12-16, the improvements round:
  the request's sheet): no network, no disk, no change recorded on any counter and nothing reported to
  `ErrorCenter`. Its effects are the two closures it was made with, `leadsOnUnderSheet` and `leadsOn` (in the
  app the landing on My sessions made for the request, with the sheets left standing and without animation, or
  as any landing there: `lily/App/AppDependencies+CoachRequest.swift`), at most one of them, once, per request
  that went through, and neither for a request whose sheet yielded or whose session ended; the calls on what
  stands on the sheet (`sheetClosedUnsent()`, `ledNowhere()`, `holdsSheet(saying:)`, `sentRequest(of:)`), which
  for a session's request reach the schedule page's model; the tasks `growth` (one `sleep` of
  `requestSheetGrowth`) and `leaving` (one `frame()`), both cancelled when the sheet closes and when the session
  ends; and one unstructured `Task` per owed landing in `sheetGone()`, which runs `leadsOn` in the next turn
  [`lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.say`,
  `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.finish`,
  `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.sheetGone`].
- `[lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.close]` (2026-12-16, the improvements
  round: the request's sheet): log lines, all under `.coaches`, naming the request by its `logName` alone
  ("request <id>" or "pack request <id>"). Warning: `No sheet raised for <name>: that of <name> stands`. Info:
  `Leading on under the sheet of <name>`; `The sent page of <name> closed`; `The sheet of <name> has gone;
  leading on`; `The sheet of <name> lowered for a screen shown under it`; `The sheet of <name> was down when it
  went through; leading on`; `The sheet of <name> had yielded to another screen when it went through; leading
  nowhere`; `The session had ended when <name> went through; leading nowhere`. The suites pin them by fragments.
  The lines the schedule page and the pack's model wrote for a closing sheet until 2026-12-16 are gone
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md))
  [`lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.raise`,
  `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.leadOnUnderSheet`,
  `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.yield`,
  `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.leadOn(sheetDownFor:named:showing:)`].
- `[lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.read(_:)]` (2026-12-18, the fixes before the
  merge): network, one `BookingRepository.booking(id:)` per call for a signed-in caller and none for a guest.
  `ErrorCenter`: a failed read is reported once by `BookingReread`, not for a cancellation and not for a caller who
  left. `ChangeTracker.recordChange()` on the coach-changes counter: once for an answer that differs (through `apply`)
  and once for a booking that is gone; none for the same booking or for no answer. Disk: none. Log lines, the booking's
  id only, written by `BookingReread`: under `.coaches` at info `Read booking <id> again for the word on it`, at
  warning `Booking <id> is gone; its list drops it`, at error `Reading booking <id> again failed: <error>`; under
  `.cache` at debug `Booking read again for a previous caller dropped`. A placed answer adds `apply`'s own debug line.
  `copy(of:)` asks nothing and writes nothing.
- `[lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.save]` (2026-12-18, the fixes before the merge): a
  landed save records one change on `ownChanges` beside the one on the coach-changes counter. It costs no request by
  itself; a read of the own coach that was out across it costs one more `MyCoachRepository.coach()`. A dropped answer
  writes no snapshot and one line at debug under `.cache`: `An answer for the caller's coach was asked before a change
  made here; dropped` [`lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.applyMine`].
- `[lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.countSession]` (2026-12-18, the fixes before the
  merge): on a side that took in a list since the write was sent, no request, no change and no acknowledgement, and one
  line at debug under `.cache`: `Pack <id> was read while booking <id> was written; left to the next read`. The read
  that side then owes is its next `loadIfStale(as:)`. `listAnswers(as:)` asks nothing and writes nothing.
- `[lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.forget(yielded:)]` (2026-12-18, the fixes
  before the merge): no log line and no effect but letting go of what stood on a yielded sheet. An entry of `yielded`
  holds its standing, and for a session's request the page's model, from the yield until the request is answered, comes
  to nothing or the session ends. The lines of `leadOn(sheetDownFor:named:showing:)` are as they were; for a session's
  request the name in them is "request <booking.id>".
- `[lily/Features/Coaches/State/MyCoachStore+Photos.swift:MyCoachStore.writePhotos]` (2026-12-22, photos). Network,
  through `MyCoachRepository`: the ticket, `addPhoto`, `orderPhotos` or `removePhoto`, once or twice (a race), and
  `coach()` on a read-back and once more after an order the set changed under. The snapshot is saved with every write that landed, and `ownChanges` and `changes`
  record one change each. Logs under `.coaches`, ids and counts only: info `<what> landed for user <id> (<n>
  photos)`, where `<what>` is `Adding photo <uploadId>`, `Ordering <n> photos` or `Removing photo <id>`; the gate's
  `<what> of user <id> failed: <error>` at warning or error; `LostAnswer`'s lines (`outcome unknown`, `Reading
  back after`, `landed despite`); and the drop of an answer for a previous caller, named `Coach photos answer`. A
  failure goes to `ErrorCenter` unless the write was asked quietly.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root): `MyBookingsStoreTests`, `MyCoachStoreTests`,
  `MyCoachStoreFreshnessTests` (2026-12-08, slice Y7), `MyCoachStoreInvitationTests` (2026-12-11, Phase 2), and
  `AppDependenciesCoachTests.signingOutClearsTheCoachStores` for the session's end through the composition root.
- The stores' Y6a rules (2026-12-07): `CoachesFreshStampTests`
  (`theBookingsStoreStillReadsAChangeRecordedBeforeItsOwnWrite`) for `acknowledge(version:after:)`, which of
  the two stores only `MyBookingsStore` uses since slice Y7 (the own-coach store's test of it was replaced by
  the Y7 one below);
  `CoachWizardGuardTests` over a real `MyCoachStore` for `create(_:after:)` and the way in
  (`aFlowBegunBeforeTheOwnCoachAnsweredNeverReplacesTheStoredProfile`, `aFlowWhoseOwnCoachReadFailsSendsNothing`,
  `theWayIntoCoachingIsOfferedOnlyOnceTheBackendSaidNoCoach`, `someoneWhoIsNoCoachIsCreated`), the first now
  expecting `.existing` with the stored coach, nothing saved and the account not renamed, the second
  `.notStored`.
- The own-coach store's Y7 rules (2026-12-08), under the same command. What it reads on:
  `MyCoachStoreFreshnessTests` in `lilyTests/Coaches/MyCoachStoreFreshnessTests.swift`
  (`aCoachIsLoadedOncePerTTLAndNotForAChangeToBookings`, `noCoachIsRememberedForTheFreshnessWindow`,
  `aChangeMadeElsewhereToTheCallersCoachIsReadAtTheNextOccasion`: `markStale()` reads nothing at once, leaves
  the coach-changes counter at 0, costs one read at the next `loadIfStale` and nothing for someone who is no
  coach) and `CoachRequestCountTests` in `lilyTests/Coaches/CoachRequestCountTests.swift`, which counts the
  requests at the API client under the remote repositories
  (`aBookersWritesNeverAskForTheCallersOwnCoachAgain`: a request, a cancel and a review are three changes and
  one `GET /api/me/coach`; `noCoachIsAskedForOncePerFreshnessWindow`). The save's acknowledgement:
  `CoachesFreshStampTests.theOwnCoachStoreIsCurrentAfterItsSaveButForAChangeRecordedWhileItWasOut` (a
  `markStale()` before the save costs no read after it; one made while the save is held costs one). The
  outcome: `MyCoachStoreFreshnessTests.aSaveRefusedForWantOfANameSaysSo` (`.nameRequired` from `save` and from
  `create`, the popup's `.displayNameRequired`, one "Saving the coach profile ... failed" line at warning and
  none at error); in `MyCoachStoreTests`, `aSaveRepeatsALostRaceAndReportsARefusal` (`.notStored` for another
  refusal, its line at error), `aSaveWhoseAnswerWasLostIsReadBack` (`.notStored` when the read-back shows the
  save did not land) and `savingCreatesTheCoachAndTellsTheSiblings` (`.stored`, the shared counter at 1, no
  reload after its own save). The order of a create:
  `MyCoachStoreFreshnessTests.aCreateRunsItsPreparationOnlyForSomeoneWhoIsNoCoach` (a `prepare` that answers
  `false` ran once, after one read, and ends in `.notStored` with nothing saved; one that answers `true` is
  followed by the save; a third create, for the coach that now exists, answers `.existing` and runs neither).
  The rename's wiring through the composition root:
  `MockCoachNameTests.aRenameOnProfileReachesTheOwnCoachStore` in `lilyTests/Coaches/CoachNameTests.swift`
  (`ProfileStore.onRenamed` is set and called once by a rename, and the coach-changes counter stays at 0); no
  test counts the read that follows it through the composition root. That an hours write costs the store no
  read: `MyCoachStoreFreshnessTests.anHoursWriteCostsNoReadOfTheCoach` (a set and a reset bump the shared
  counter twice, and the next `loadIfStale` asks nothing).
- The usual invitation (2026-12-11, Phase 2), under the same command: `MyCoachStoreInvitationTests` in
  `lilyTests/Coaches/MyCoachStoreInvitationTests.swift`, over `CoachHarness` and its `FakeMyCoachRepository`
  (`lilyTests/Support/CoachDoubles.swift`; the fake's `saveInvitation` is in
  `lilyTests/Support/ApproveInviteDoubles.swift`). `theUsualTextIsSavedTrimmedAndTheCoachKeptInStep` (the
  repository is handed the trimmed text and the store's coach carries it; the next `loadIfStale` asks nothing;
  the coach-changes counter stays at 0; a store made anew starts from the snapshot with the text; one info line
  mentioning `Usual invitation saved` and the user's id, and no line with the text), `aBlankTextClearsIt`
  (`nil` handed over, one line mentioning `Usual invitation cleared`),
  `aSaveRepeatsALostRaceAndReportsARefusal` (two sends around a `TRY_AGAIN`; `.contentRejected` on the popup
  with the coach as it was, one line mentioning `Saving the usual invitation` and `failed` at warning and none
  at error), `aSaveWhoseAnswerWasLostIsReadBack` (after `.network` the read-back lands it, with one `landed
  despite` line and no popup; after `.coachUpdateFailed` the read-back shows the old text, the failure is
  reported and the coach stays as it was), `aCoachTheBackendNoLongerHasIsReported` (`.coachNotFound` on the
  popup, no read-back, its line at warning), `nothingIsSentForSomeoneWhoIsNoCoachOrForAGuest` (nothing sent,
  nothing reported), `aReadThatWasOutWhileTheTextWasSavedRunsOnceMore` (over `EarlyReadMyCoachRepository`,
  `lilyTests/Support/ApproveInviteDoubles.swift`, whose read answers what the backend held when it was asked,
  however late: the reload that was held is followed by one more read, the store and the snapshot keep the
  text just saved, and the next `loadIfStale` asks nothing) and `aProfileSaveKeepsTheUsualTextItsAnswerCarries`
  (a profile save keeps the answer's text, one changed elsewhere and one removed). Not pinned by a test: that a
  store which was stale before the write stays stale after it (the suite's stores are current when they
  write), the dropped answer of a caller who changed meanwhile, that the coach stands after `.coachNotFound`,
  and the error level of a failure the write does not expect (the `.coachUpdateFailed` above is reported, its
  line's level not asserted). The sheet that calls it: `ApproveInviteViewModelTests`
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)), over `SpyCoachProfileStore`. As rendered, against the mock
  world, where the store is the real one over the mock repository (`./scripts/ci.sh ui`):
  `LilyCoachingTests.testATextOfTheCoachsOwnIsKeptForTheNextInvitation`
  (`lilyUITests/LilyCoachingTests+ApproveInvite.swift`).
- `ReviewPrompt` (2026-12-07): `ReviewPromptTests` in `lilyTests/Coaches/ReviewPromptTests.swift` over
  `SpyBookingsStore`, `InMemoryListSnapshotStore`, `FakePresentationProbe` and `HeldSleep`
  (`theFirstFinishedSessionIsAskedAboutOnceTheShellIsUp`, `itAsksOncePerSessionAndOncePerLaunch`,
  `nothingIsAskedBeforeTheBookingsAreInOrOfAGuestOrWhenSwitchedOff`, `itWaitsForAnotherPresentationToGo`,
  `itGivesUpAfterAFewLooksAndAsksOnTheNextOccasion`, `aCancelledWaitRaisesNothing`,
  `rateAndWriteAReviewOpenTheSheetForTheirSession`, `theAskedSessionsAreTheCallersAndGoWithTheSession`,
  `theAskedListKeepsOnlyWhatCanStillBeReviewed`); through the composition root
  `AppDependenciesCoachNoticeTests.theMockRaisesThePromptOnlyWhenAskedTo`. The per-session rule (2026-12-07, slice
  Y6a): `ReviewPromptSessionTests` in `lilyTests/Coaches/ReviewPromptSessionTests.swift`
  (`aSecondAccountInTheSameLaunchIsAskedAboutItsOwnSession`,
  `aSessionThatEndedSinceThePromptIsAskedAboutInTheSameLaunch`,
  `theSessionsThatWereWaitingAreNotAskedAboutInARow`); that a sheet opened by hand is the asking too
  (2026-12-08), in the same suite: `aSessionOpenedByHandIsNotAskedAboutAgain` (closed, it leaves no candidate
  and nothing is raised, and the next launch asks about the session that waited beside it) and
  `aSessionOpenedByHandAfterThePromptStaysAskedAbout` (both ids are in the stored list and the next launch has
  no candidate); `lower()` through the navigation:
  `AppNavigationCoachesTests.aReviewThatIsUpGoesDownForAScreenShownUnderIt` and
  `everyRouteThatLowersTheProfileSheetLowersTheReview`. The switch `raisesPrompt` itself is pinned by
  `ReviewPromptTests.nothingIsAskedBeforeTheBookingsAreInOrOfAGuestOrWhenSwitchedOff`; that the composition root
  turns it off in a build without the Coaches tab is pinned by no test (`CoachesFlagTests` covers the other
  flag-off paths), and neither is the asked list not being read when nothing is reviewable.
- Run: `./scripts/ci.sh ui` (or `-only-testing:lilyUITests/LilyCoachReviewTests`): the prompt and the sheet as
  rendered, under `-mock-review-prompt`
  (`LilyCoachReviewTests.testThePromptAsksOnceAndAPostedReviewShowsOnTheCoachsPage`).
- `CoachDoor` (2026-12-11), under `./scripts/ci.sh unit`, three suites in `lilyTests/Coaches/` over
  `CoachDoorHarness` (`lilyTests/Support/CoachDoorDoubles.swift`: `FakeIdentityProvider`, `SpyCoachProfileStore`,
  a real `AppNavigation` on the Coaches root, `FakeCoachDoorHints`, `FakePresentationProbe`, `HeldSleep`, and
  the flows the door made). A tap and a kept ask, `CoachDoorTests`: `aCallerWhoIsNoCoachGetsTheFlow`,
  `aCoachIsShownTheirPaneInstead`, `nothingOpensOverASheetThatIsUp`,
  `closingTheFlowBooksItsCloseAndTheNextTapMakesANewFlow`,
  `aGuestsAskIsKeptThroughTheSignInAndOpensTheFlowOnceTheBackendAnswered`,
  `anAnswerThatCameBeforeTheSheetWentOpensTheFlowAsItGoes`, `aGuestWhoTurnsOutToBeACoachLandsOnTheirPane`,
  `theAskIsDroppedWhenTheSignInSheetIsClosed`, `theAskIsDroppedWhenTheBackendsAnswerFails`,
  `theAskIsDroppedWhenTheCallerLeavesTheRootBeforeTheAnswer` (another tab, a pushed page, the profile),
  `theAskIsDroppedWhenTheSessionEndsBeforeTheAnswer`, `anAskMadeOnTheProfileIsTakenOnceAndOpensTheFlow`,
  `anAskMadeElsewhereShowsACoachTheirPane` and `theOccasionMovesWithEverythingAnAskIsJudgedBy`. The placement,
  `CoachDoorPlacementTests`: `theDoorIsTheCardUntilItIsPutAwayAndTheRowFromThenOn` (one "card put away" line
  for two calls; a later door reads the hint once per caller), `drawingTheDoorReadsNothingFromTheDevice`,
  `theHintIsEachCallersOwn` and `theDoorIsOfferedOnlyOnceTheBackendSaidNoCoach`. The windows and the wait,
  `CoachDoorWaitTests`: `anAnswerThatFindsSomethingElsePresentedOpensNothing` (for a coach and for someone who
  is none), `aPresentationThatWentBeforeTheAnswerIsNoObstacle`,
  `aFailedReadIsLoggedAsSuchUnderAnotherPresentation`, `theDoorsOwnSheetGoingIsNoObstacle`,
  `anAskWaitsForTheAnswerOnlySoLong`, `anAnswerInTimeEndsTheWait`, `settlingAgainDoesNotProlongTheWait` (one
  sleep of `AppConfig.Coaches.doorAskWait` requested), `anAskThatIsDroppedEndsItsWaitAndTheNextWaitsAnew` and
  `aDoorThatGoesTakesItsWaitWithIt`. The hints behind it: `CoachDoorHintsTests`
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)), which also pins `CoachProfileStore.profileRow`
  (`theProfilesRowFollowsWhatTheBackendSaidOfTheCaller`). Through the composition root and the navigation:
  `AppNavigationCoachesTests` in `lilyTests/Navigation/AppNavigationCoachesTests.swift`
  (`askingForTheCoachFlowLandsOnFindAndIsTakenOnce`, `theAskGoesWithTheSessionAndABuildWithoutTheTabTakesNone`,
  `anAskMadeOnTheProfileWaitsForTheSheetToHaveGone`, `anAskMadeOnTheProfileIsDroppedWhenTheSessionEndsMeanwhile`,
  `theAskOpensTheFlowForACallerWhoIsNoCoachAndThePaneForACoach`). No unit test drives the tab's
  `onChange(of: door.occasion)` itself: the suites call `recall()` and `settle()` as the tab does.
- The doors as rendered (2026-12-11), `./scripts/ci.sh ui`:
  `LilyCoachesTests.testTheCoachesTabOpensWithCoachesAndTheWayIntoCoaching`,
  `testNotNowPutsTheCardAwayForTheRowUnderTheList` and
  `testAGuestWhoSignsInAtTheDoorGoesStraightOnIntoTheFlow`; the profile's row,
  `LilyProfileTests.testTheCoachingRowOnProfileStartsTheCoachFlow`
  (`lilyUITests/LilyProfileTests+Coaching.swift`); and the flow behind the door,
  `LilyCoachingTests.testBecomingACoachLandsOnCoaching` (since 2026-12-18, the fixes before the merge,
  `LilyCoachSetupTests.testBecomingACoachLandsOnCoaching`: the coach UI classes were split). The five-second wait is
  not walked on a simulator:
  the mock's own-coach read answers at once.
- `CoachAnswerLedger` (2026-12-12, Phase 3), under `./scripts/ci.sh unit`: `CoachSideAnswersTests` in
  `lilyTests/Coaches/CoachSideAnswersTests.swift`, four tests over `CoachingDashboardHarness`
  (`lilyTests/Support/CoachingHarness.swift`: a real ledger, and `screensWriter`, a `CoachSideBookingWriter`
  over the harness's booking writer). The ledger by itself: `anAnswerIsNewerOnlyThanAListReadBeforeItsWrite`
  (kept at 3, the booking is answered after 2 and not after 3 or 4, and a booking nothing is kept for answers
  `nil`; a second `keep` at 5 is the one answered; `sessionDidEnd()` leaves nothing). What fills it:
  `theScreensWriterKeepsWhatItAnswersForTheCoachsSideAlone` (an approval of a booking the caller coaches is
  kept; a cancel of one the caller booked is not and goes to their bookings; a refused cancel leaves the
  earlier answer). What reads it: `aPanesOwnWriteShowsOnceAndALaterReadIsTheNewerWord` (the pane's approval
  shows with one list read in all, and a list read after a later change shows what came after, whatever is
  kept) and `anAnswerAtAnotherStartStandsWhereThatStartBelongs` (an accepted new time moves the session behind
  the one it now starts after, with no second read); the writer and the pane are documented in
  [`../Implementations/EGM.md`](../Implementations/EGM.md) and [`../ViewModels/EGM.md`](../ViewModels/EGM.md).
  Not pinned by a test: the two log lines, that the ledger is among the composition root's session observers
  (`AppDependenciesCoachTests.signingOutClearsTheCoachStores` looks at the two stores only), and the redraw
  that observation brings. No UI test returns to the Coaching pane after a write made on a session's page to
  look at the row it left there:
  `LilyCoachingTests.testTheCoachProposesANewTimeFromASessionsPageAndWaitsForTheAnswer`
  (`lilyUITests/LilyCoachingTests+NewTime.swift`) and the notes walks
  (`lilyUITests/LilyCoachingTests+Notes.swift`) end on the session's page.
- `MyPacksStore` (2026-12-12, Phase 4), under `./scripts/ci.sh unit`: `MyPacksStoreTests` in
  `lilyTests/Coaches/MyPacksStoreTests.swift`, fourteen tests over `PackHarness`
  (`lilyTests/Support/PackDoubles.swift`: a real store over `FakePackRepository`, a real `ChangeTracker`,
  `FakeIdentityProvider`, `SpyLogger`). Loading: `eachSideLoadsOncePerTTLAndOnItsOwn` (newest first, the other
  side `.loading` until its own read, one info line mentioning `Loaded 2 packs` and `booker`, the booker's
  side alone asked again after `AppConfig.Lists.staleAfter`), `aChangeAnywhereOrAnotherCallerMakesASideStale`,
  `aFailedLoadIsReportedAndKeepsWhatIsShown` (the popup once, the other side not failed, one error line
  mentioning `packs` and `failed`), `aQuietReadKeepsItsFailureForTheSidesNextReader` (two quiet failures, no
  popup, two error lines mentioning `packs asked for`; the coach's side tells nothing; the booker's next read
  aloud tells it once and asks nothing while it waits), `aQuietReadThatAnswersLeavesNothingToTell`,
  `aGuestHasNoPacksAndIsAskedNothing`, `someoneWhoIsNoCoachHasNoPacksOnTheCoachsSide` (`.coachNotFound` is an
  empty coach's side and a failure on the booker's), `anUnnamedSideHoldsNothing`. Writes' answers:
  `aWritesAnswerIsTakenInPlaceOnItsSide` (inserted by age, replaced in place, the counter at one per answer,
  no read of the side that took it and one of the other side's change),
  `packsOfOneInstantStandInTheOrderOfTheirIds`, `aStrangersPackIsLeftOut`,
  `anAnswerDoesNotMarkASideFreshOverAChangeItNeverLoaded`. The rest:
  `theBookablePackIsTheOldestWithASessionLeft` and `theSessionsEndClearsBothSides`.
- `MyPacksStore.countSession` (2026-12-12, Phase 4), under the same command, through the real `BookingWriter`:
  `BookingWriterPackCountTests` in `lilyTests/Coaches/BookingWriterPackCountTests.swift`
  (`aSessionAskedFromAPackIsOneFewerLeftAtOnce`, `aChangeMadeElsewhereStillEarnsARead`,
  `aSessionTheListsReadWhileTheRequestWasOutIsNotCountedTwice`, `aCancelledSessionIsBackInThePack`,
  `theCoachsAnswersMoveTheClientsPack`, `aRefusedWriteThatReadTheBookingBackMovesTheCountToo` (superseded 2026-12-18,
  the fixes before the merge: re-pinned as `aRefusedWriteThatReadTheBookingBackLeavesThePackToItsNextRead`, a booking
  read back moves no count),
  `aSessionOfNoPackTheSideHoldsLeavesThePacksToTheirNextRead` and, on the store alone,
  `aSessionCountsAsTheBackendCountsIt`: a request whose start has passed counts neither before nor after, and
  a guest's store moves nothing); the writer's side is in
  [`../Implementations/EGM.md`](../Implementations/EGM.md). Through the composition root:
  `lilyTests/App/AppDependenciesPackTests.swift`, `AppDependenciesPlayerPackTests.swift` and
  `AppDependenciesCoachPackTests.swift` ([`../../../App/EGM.md`](../../../App/EGM.md)).
- `MyCoachStore` and a pack that holds an offer (2026-12-12, Phase 4), under the same command:
  `MyCoachStoreTests.aSaveAPackRefusedHasThePacksReadAgain` in `lilyTests/Coaches/MyCoachStoreTests.swift`
  (`.notStored`, `.offerHasPacks` on the popup, the counter at 1, one info line mentioning `pack holds an
  offer` and `read again`, a real `MyPacksStore` on the same counter asks for the coach's side again, the
  coach as it was; a save refused as `.contentRejected` leaves the counter at 1).
- Not pinned by a test (Phase 4): the level of the gate's line for `.offerHasPacks` (warning, read from
  `MyCoachStore.writeGate`); the debug lines of `MyPacksStore`; that `countSession` leaves `used` and
  `remaining` within the pack's bounds through the store (`SessionPack.counting(used:)` is pinned in
  [`../Models/EGM.md`](../Models/EGM.md)); that `MyPacksStore` is among the composition root's session
  observers (`theSessionsEndClearsBothSides` calls `sessionDidEnd()` itself). On the coach's side a pack's
  count can be one off when the packs are read between the backend's commit of a booking and its answer; the
  next read heals it, and no test holds that window open (`docs/notes/coaches.md`, Phase 4, Known gaps). (Superseded
  2026-12-18, the fixes before the merge: a side that took in a list while the write was out is counted nothing and
  reads again, which `BookingWriterPackReplayTests` holds open on the booker's side; the entry of that date.)
- Phase 4 as run (2026-12-12): after the review's fixes of that evening nothing could be run on a simulator
  (`xcodebuild` had lost the simulator service system-wide; `docs/notes/build-test-and-simulator.md`, same
  date). The tree compiles for all three targets and lints; the unit and UI numbers of the suites named in the
  Phase 4 bullets above are owed after a reboot. The packs as rendered are walked by
  `lilyUITests/LilyCoachBookingTests+Packs.swift`, `+PackCards.swift`, `LilyCoachesTests+Packs.swift` and
  `LilyCoachingTests+Packs.swift` (since 2026-12-18, the fixes before the merge, `LilyCoachSetupTests+Packs.swift`),
  `+PackCards.swift` ([`../Views/EGM.md`](../Views/EGM.md)), over the real
  store and the mock repository.
- The corrections round (2026-12-13), under `./scripts/ci.sh unit`; this entry names what pins each fact
  and claims no run. `MyBookingsStoreTests` (`lilyTests/Coaches/MyBookingsStoreTests.swift`):
  `aQuietReadKeepsItsFailureForTheNextReader` (two quiet reads across a change: two requests, two error
  lines mentioning `bookings` and `failed`, no popup; the next read aloud tells it once and asks nothing
  while the loader waits), `aReloadAsksInsideTheWaitAfterAFailureQuietlyOrAloud` and
  `aQuietReadThatAnswersLeavesNothingToTell`. `MyCoachStoreTests`
  (`lilyTests/Coaches/MyCoachStoreTests.swift`): `aQuietReadReportsNothingAndAQuietReloadAsksInsideTheWait`
  (told once by the next read aloud, counted by the popup's `Presenting error` line) and
  `aLostAnswerOfASaveWithoutAVenueIsRecognisedAsLanded` (the read-back's spot within the grain). The quiet
  reader as wired: `SessionHistoryReaderTests`, `SessionHistoryUnreadTests` and
  `ActivitySessionsRetryTests` under `lilyTests/Profile`, and `AppDependenciesActivityTests`
  ([`../../Profile/Implementations/EGM.md`](../../Profile/Implementations/EGM.md)). The loader's own rule is
  `StoreLoaderQuietTests`' ([`../../../Core/Changes/EGM.md`](../../../Core/Changes/EGM.md)). Not pinned
  on these stores: a read aloud that joins a quiet read while it is out (the loader's suite has it,
  `aCallThatJoinsAQuietLoadTellsItsFailure`). On screen: `lilyUITests/LilyProfileTests+Sessions.swift`
  (`testActivityListsTheFinishedSessionsAndARowOpensTheSessionsPage`,
  `testACoachsActivityAlsoListsTheSessionsTheyGave`), which walk no failed read.
- The last wave (2026-12-15), under `./scripts/ci.sh unit`; this entry names what pins each fact and claims
  no run. `takeUntoldFailure()` is pinned at the loader, `StoreLoaderQuietTests`
  (`aFailureTheAskingScreenTookIsToldByNoLaterCall`: handed over once, and a failure a read aloud told is
  spent; `nothingIsTakenThatIsNotKeptForTheCaller`; `lilyTests/Changes/StoreLoaderQuietTests.swift`), and
  through its one caller over these two stores, `ActivitySessionsRetryTests`
  (`tryAgainAsksForTheCallersBookingsInsideTheWaitAfterAFailure`,
  `aFailedReadOfTheOwnCoachRaisesOnePopupAndTheRetryAsksAgain`: one popup, the screen's, never the store's
  before it nor the store's after it) and `SessionHistoryReaderTests.aFailureThrownIsTakenFromTheStoreThatKeptIt`
  (over `SpyBookingsStore` and `SpyCoachProfileStore`). The opener's quiet read behind a landing:
  `BookingNoticeOpenerReadTests.whatIsNoNewsLandsBeforeTheCoachIsReadAndNewsAfter` (one quiet load counted
  on the double). Not pinned on these stores: neither `MyBookingsStoreTests` nor `MyCoachStoreTests` calls
  the store's own `takeUntoldFailure()`.
- The request's sheet (2026-12-16, the improvements round), under `./scripts/ci.sh unit`; this entry names what
  pins each fact and claims no run and no numbers.
  - `RequestSheetHostTests` (`lilyTests/Coaches/RequestSheetHostTests.swift`, nine tests over
    `CoachScheduleHarness`, whose page raises a real `SessionRequestSheetHost`; the wait for the sheet to stand
    whole and an early Done's frame are held by the harness, and the two closures record what they were handed):
    `aFormClosedUnsentIsToldToItsPage` (the page keeps the request and raises it again),
    `aRequestThatWentThroughLeadsOnUnderItsSheetOnceItStandsWhole` (one wait of `requestSheetGrowth`, nothing
    led before it, then `.session(id:)` under a sheet that stays, one line mentioning `Leading on under the
    sheet of request`), `doneIsThenTheSheetsLeavingAlone` (two taps, `sent` kept past the sheet's going, one
    `sent page of request … closed` line, no `has gone; leading on`),
    `doneBeforeTheSheetStoodWholeLeadsOnFirstAndClosesAFrameLater` (the landing at the tap, the sheet still up,
    a second tap dropped, the sheet down after the frame), `aSwipeBeforeTheSheetStoodWholeLeadsOnOnceItHasGone`
    (not within the call that says so, once, one `has gone` line),
    `aSwipeAfterTheCallerWasLedOnLeadsNowhereElse`, `aScreenShownUnderTheSheetLowersIt` (a form kept for the
    next Continue, a sent page leading nowhere, two `lowered for a screen shown under it` lines and none with no
    sheet up), `aSecondRequestStandsOnTheSameSheet` and `theSheetGoesWithTheSession`.
  - `RequestSheetYieldTests` (`lilyTests/Coaches/RequestSheetYieldTests.swift`, six, ten since 2026-12-18, the fixes
    before the merge, the same harness):
    `aRequestAnsweredAfterItsSheetYieldedLeadsNowhereAndItsPageStandsAgain` (one `had yielded to another screen`
    line), `aRefusalAfterItsSheetYieldedIsStillToldOnce` (one popup, nobody led),
    `aSentPageThatYieldsBeforeTheCallerWasLedOnLeavesAPageThatWorks`,
    `aSentPageThatYieldsAfterTheCallerWasLedOnTellsItsPageNothing`, `anAnswerAfterTheSessionEndedLandsNobody`
    (one `session had ended when request … went through` line) and `whatASheetOwedIsNotPaidByTheNext`.
    `CoachScheduleLandingTests` (three) pins a request that went through with its sheet down leading on at once,
    and a request the sheet cannot be raised for being let go, with the one warning
    ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
  - `PackSheetHostTests` (`lilyTests/Coaches/PackSheetHostTests.swift`, eleven tests over `PlayerPackHarness`,
    which holds a real `PackRequestSheetHost`): `aFormClosedUnsentLeadsNowhere`,
    `aRequestThatWentThroughLeadsOnUnderItsSheetOnceItSaysSo`, `doneIsThenTheSheetsLeavingAlone`,
    `doneBeforeTheSentPageStoodLeadsOnFirstAndClosesAFrameLater`,
    `aSwipeBeforeTheSentPageStoodLeadsOnOnceTheSheetHasGone`, `aSwipeAfterTheCallerWasLedOnLeadsNowhereElse`,
    `aScreenShownUnderTheSheetLowersIt`, `aSecondRequestStandsOnTheSameSheet`,
    `aRequestAnsweredAfterItsSheetYieldedLeadsNowhere` (the pack waits in the caller's packs all the same),
    `aFormGoesDownWithItsCoachsPage` (`takeDown(goneCoach:)`: another coach's page takes nothing down, a sheet
    that says the request was sent stays) and `theSheetGoesWithTheSession`. `takeDown(outdatedBy:)` is called in
    `PackRequestViewModelTests.anOfferThatChangedClosesTheSheetOnceTheCoachIsReadAgain`.
  - Outside this directory: that a sheet the system takes down is told to its host, and that raising and
    lowering a sheet runs no body of the view it hangs from, in `RequestSheetPresenterTests`
    ([`../Views/EGM.md`](../Views/EGM.md)); the hosts as the composition root wires them, in
    `AppNavigationRequestSheetTests` (`lilyTests/Navigation`: every route that lowers the shell's sheets lowers
    the request's, the landing alone lowers nothing, the navigation and the hosts go away together) and in
    `lilyTests/App`, `AppDependenciesRequestSentTests` (`theCallerIsLedOnUnderASheetThatStays`,
    `aSwipeBeforeTheSheetStoodWholeLandsOnceItHasGone`, `aNoticeTappedWhileTheRequestsSheetStandsLowersIt`) and
    `AppDependenciesPlayerPackTests.aNoticeTappedWhileGetAPackStandsLowersIt`. On screen (`./scripts/ci.sh ui`):
    the walks `passRequestSent` and `passPackRequestSent` assert My sessions under the sheet before Done and the
    request's card hittable after it.
  - Of the corrections round's tests on the schedule page, three were removed with what they pinned there
    (`CoachScheduleLandingTests.aSwipeDownOnRequestSentLeadsOnToo`,
    `aSheetRaisedAgainBeforeTheFirstHadGoneIsNotForgotten`,
    `aRequestThatWentThroughWhileItsSheetWasLeavingLeadsOnOnceItHasGone`): a swipe on the sent page and a sheet
    raised after another are this host's cases now, in the suites above.
  - Not pinned by a unit test: that 0.7 s outlasts the system's growth of the sheet, and that one frame is
    enough for the landing to be drawn before the sheet goes; both were filmed on a simulator (the round's films
    and their numbers: `docs/notes/coaches.md`). Known and left, for the phone, where nothing of this was seen
    yet: a Done tapped while the landing's work runs (about 0.6 s on the simulator) waits for it; after a swipe
    the sheet's top stands 0.15 to 0.39 s at the foot of the screen, the system ending the drag in one
    main-thread turn before its finishing animation; on a regular width the page behind the form sheet changes
    in one frame, dimmed; VoiceOver and the keyboard shortcuts under the sheet were not checked; and the raising
    interfaces still name the two view models.
- The fixes before the merge (2026-12-18), under `./scripts/ci.sh unit`; this entry names what pins each fact and
  claims no run and no numbers. The gate is the merge gate of 2026-12-18.
  - `MyBookingsStoreRereadTests` (`lilyTests/Coaches/MyBookingsStoreRereadTests.swift`, the real store of
    `CoachHarness` over its `AppStays`): `aCopyCarriesTheStayItsListWasAskedForIn` (a list asked for before the app
    left is a copy of that stay whenever it answers), `aBookingReadAgainUnchangedIsNoNewsAndIsOfThisStay` (one booking
    looked up, not the list; the others as old as they were; the counter unmoved),
    `aBookingReadAgainChangedTakesItsPlaceAndTheSiblingScreensAreTold` (one change, and no read of the list for it),
    `aBookingThatCannotBeReadStaysAsOldAsItWasAndThePopupSaysWhy` (the popup, one error line mentioning the id and
    `again failed`), `aBookingTheBackendNoLongerHasLeavesTheList` (one change, one warning mentioning `gone`),
    `aWritesAnswerIsACopyOfTheStayItLandedIn` and `aBookingReadForACallerWhoLeftIsDropped` (on `BookingReread` itself:
    `.unanswered`, one debug line mentioning `Booking read again` and `previous caller`). The rule that asks for the
    read is pinned in `BookingWordGateTests` ([`../Implementations/EGM.md`](../Implementations/EGM.md)), and My
    sessions' cancel through this store in the view model's suites ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
  - `MyCoachStoreFreshnessTests` (`lilyTests/Coaches/MyCoachStoreFreshnessTests.swift`), over
    `EarlyReadMyCoachRepository`, whose read answers what the backend held when it was asked:
    `anAnswerAskedBeforeASaveIsNeverPutOverIt` (while the repeated read is held the store and a store made anew from
    the snapshot show the saved headline; three reads in all; one debug line mentioning `asked before a change made
    here` and `dropped`; current from then on), `theSavedCoachStandsWhenTheRepeatedReadFails` (the saved coach in the
    store and on the device, `loadFailed`, the failure on the popup) and
    `aSaveCostsNoReadUnlessTheCoachChangedElsewhereMeanwhile` (its own save costs no read; a `markStale()` made while
    the save was held costs one). The hours writes after their move are pinned by the tests that pinned them:
    `MyCoachStoreTests.aDatesHoursAreSetAndResetAndALostAnswerIsReadBack`, `anHoursWriteThatDidNotLandIsReported` and
    `MyCoachStoreFreshnessTests.anHoursWriteCostsNoReadOfTheCoach`. New in `MyCoachStoreTests`:
    `aLostAnswerOfAnAreaMovedIntoTheCellBesideIsNotTakenForLanded`, the store's side of the grain rule
    ([`../../../Core/Location/Models/EGM.md`](../../../Core/Location/Models/EGM.md)).
  - `MyPacksStore.countSession`, through the real `BookingWriter`: `BookingWriterPackReplayTests`
    (`lilyTests/Coaches/BookingWriterPackReplayTests.swift`:
    `aRequestAnsweredAgainAfterThePacksWereReadIsNotCountedTwice`,
    `aListTakenInWhileTheRequestWasOutIsNotCountedOnTopOf`, `aCancelAnsweredAsTheOtherSideLeftItGivesNothingBackTwice`,
    `aCancelAnsweredAgainAfterNobodyLearntItsOutcomeGivesNothingBackTwice`) and the re-pinned
    `BookingWriterPackCountTests` (`aRefusedWriteThatReadTheBookingBackLeavesThePackToItsNextRead` in the place of
    `aRefusedWriteThatReadTheBookingBackMovesTheCountToo`; `aSessionCountsAsTheBackendCountsIt` calls the store with
    `listAnswers(as:)` as it stands).
  - `RequestSheetYieldTests` (`lilyTests/Coaches/RequestSheetYieldTests.swift`, ten), four of them new:
    `noSecondRequestIsBegunWhileTheFirstIsOut` (the page's rule, [`../ViewModels/EGM.md`](../ViewModels/EGM.md)),
    `aYieldedRequestsAnswerLeavesAnotherPagesSheetAlone` (a sheet raised for another page's request stands when the
    first request's answer comes, and nobody is led), `twoRequestsThatYieldedAreEachOwedTheirOwnAnswer` (two `had
    yielded to another screen` lines, nobody led) and `aYieldedRequestThatIsRefusedIsLetGo` (the popup once, and the
    page's model is released). Since the same day, after the last review: `aFormThatYieldsWithNothingOutIsLetGo`, in
    `RequestSheetYieldTests` for a session's request (the page's model is released) and in `PackSheetHostTests` for a
    pack's.
  - `CoachDoor`: no test changed. The root rule is pinned as it was, by
    `CoachDoorTests.theAskIsDroppedWhenTheCallerLeavesTheRootBeforeTheAnswer` (another tab, a pushed page, the
    profile).
  - Not pinned by a unit test: the debug line of a count left to the next read; that `listAnswers(as:)` outlives a
    sign-out; that a booking found gone leaves the store owing a read of its list; that a read out across `markStale()`
    is dropped the way one out across a save is; and `cameToNothing(_:)` on the pack's host (`PackSheetHostTests`
    yields with a request that then goes through, never one that is refused).
  - On screen (`./scripts/ci.sh ui`): the round added no walk of these stores. The coach UI classes were split for the
    CI shards, with no test renamed: `LilyCoachSetupTests` took the becoming, hours, offer, packs, share, sports and
    venue walks of `LilyCoachingTests`, and `LilyCoachSessionsTests` the My sessions and session-page walks of
    `LilyCoachBookingTests`; the two citations above that the move touched say so
    ([`../Views/EGM.md`](../Views/EGM.md), the entry of this date, has the whole map).
- **2026-12-22, photos.** `lilyTests/Coaches/CoachPhotoWritesTests.swift`, suite `CoachPhotoWritesTests`:
  `anAddedPhotoIsTheStoresAndTheListsReload` (the stored photo answered, the store's coach, the payload, one
  change on the coach-changes counter, the snapshot a second store starts from, and one info line mentioning
  `Adding photo b`, `landed` and `2 photos`), `anOrderAndARemovalAnswerWhetherTheyLanded`, `aLostAnswerIsReadBack`
  (a lost connection after the add: the photo answered, no popup, one `landed despite`),
  `aRaceIsTriedOnceMoreAndARefusalReported` (a `TRY_AGAIN` on an order sent twice; `.photo(.limitReached)`
  answered and on the popup with one warning mentioning `Adding photo c` and `failed`),
  `anOrderOverAChangedSetReadsTheCoachAgain` (two `TRY_AGAIN`s: not landed, one more load, `.tryAgain` on the
  popup), `aQuietAddReportsNothing` (`.photo(.notFound)` answered, no popup) and
  `nothingIsWrittenForAGuest` (`.sessionExpired` answered, nothing sent). Through the model: `lilyTests/Coaches/CoachPhotosModelTests.swift`, which hands
  `CoachPhotosModel` the real store. Not pinned: a lost answer of an order or a removal, an answer that arrives
  for a caller who signed out meanwhile, and a read of the own coach that was out while a photo was written.
