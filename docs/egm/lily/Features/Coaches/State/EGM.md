# Coaches: State

Source: `lily/Features/Coaches/State/`

## Overview

The two app-lifetime stores of the Coaches feature (2026-12-06), each `@Observable`, a `SessionObserver`, and held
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
backend refuses for want of one is a state the screens lead on from.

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

## Interface

- `[lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore]`: `final class MyBookingsStore: BookingsStore,
  SessionObserver`. `init(repository:identity:changes:errorCenter:logger:now:)`. `private(set) var bookings`;
  `isLoading`, `loadFailed`, `hasLoaded`, `listState`; `booking(id:)`, `bookingToReview(coachID:)`,
  `loadIfStale()`, `reload()`, `apply(_:)`, `sessionDidEnd()`.
- `[lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore]`: `final class MyCoachStore: CoachProfileStore,
  SessionObserver`. `init(repository:identity:changes:errorCenter:logger:snapshots:tryAgainDelay:now:)`.
  `private(set) var coach`; `isCoach`, `isLoading`, `loadFailed`, `hasLoaded`; `loadIfStale()`, `reload()`,
  `markStale()` (2026-12-08, slice Y7), `create(_:after:) -> CoachSaveOutcome` (2026-12-07, slice Y6a, as
  `create(_:)`; since 2026-12-08, slice Y7, it takes `after prepare: () async -> Bool`),
  `save(_:) -> CoachSaveOutcome` (both answered `Coach?` until slice Y7;
  `lily/Features/Coaches/Models/CoachSaveOutcome.swift:CoachSaveOutcome`), `setHours(_:on:) -> Bool`,
  `resetHours(on:) -> Bool`, `sessionDidEnd()`. The protocol's extension adds
  `[lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore.offersBecomingCoach]`
  (`offersBecomingCoach(signedIn: Bool) -> Bool`, 2026-12-07, slice Y6a), computed from this store's `hasLoaded`,
  `loadFailed` and `isCoach`.
- `[lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt]` (2026-12-07, slice Y5): `@Observable final class
  ReviewPrompt: SessionObserver`. `init(bookings: any BookingsStore, identity: any IdentityProvider, snapshots: any
  ListSnapshotStore, probe: any PresentationProbing, raisesPrompt: Bool = true, logger: any Logging, sleep:
  @escaping Sleep = systemSleep)`. `var presented: Booking?` (settable: the shell's `sheet(item:)` binds it and
  clears it on dismissal); `candidateID: String?`; `open(_ booking: Booking)`, `offerWhenFree(shellIsUp: Bool)
  async`, `lower()` (2026-12-07, slice Y6a), `sessionDidEnd()`.

## Invariants

- `[lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.loadIfStale]`: a guest is cleared and asked
  nothing. Otherwise the list is fetched when it was never loaded, is older than the lists' TTL, belongs to another
  caller, or the change counter moved since the last load; one request at a time; a failure is reported to the
  shared popup and keeps what is shown; an answer for a caller who is no longer signed in is dropped (`StoreLoader`).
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
  becomes `nil`, `hasLoaded` true, nothing is reported. A failed load is reported and keeps the coach shown.
  Since 2026-12-08 (slice Y7) the store reads on what can change the caller's coach and on nothing else. A guest
  is cleared and asked nothing. Otherwise the coach is fetched when it was never loaded, is older than the
  lists' TTL (`AppConfig.Lists.staleAfter`), belongs to another caller, or the private `ownChanges` counter
  moved since the last load (`markStale()`). The coach-changes counter is not among the reasons any more: a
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
  repeat), built for each write by the private `writeGate(_:)` since 2026-12-08 (slice Y7). When the outcome is
  unknown (`.network`, `.coachUpdateFailed`) the coach is read back and the save counts as landed when
  `CoachDraft.matches` it. Landed: the coach is kept, the snapshot written and `.stored(coach)` answered. Since
  slice Y7 the loader is acknowledged for the `ownChanges` version read before the save was sent
  (`StoreLoader.acknowledge(version:)`): the answer is the whole coach as the backend held it then, so it stands
  for every change recorded until that moment, a `markStale()` the store never read included, and a change
  recorded while the save was out is still read by the next `loadIfStale`. The coach-changes counter is then
  bumped for the lists and the coach's page behind; this store does not listen to it, so its own save costs it
  no read. (From slice Y6a to slice Y7 the store bumped the shared counter and acknowledged it through
  `acknowledge(version:after:)`, as `MyBookingsStore.apply` does.) Not landed: the popup has the failure, and
  the answer is `.nameRequired` when the failure was `AppError.displayNameRequired` (the backend's
  `DISPLAY_NAME_REQUIRED`: the account is still under its default name) and `.notStored` for any other; a
  refusal is not read back. A guest gets `.notStored` and nothing is sent. The caller changed meanwhile:
  `.notStored`, the answer dropped. (Until slice Y7 the answer was the coach, or `nil`.)
- `[lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.writeGate]` (2026-12-08, slice Y7): the frame of
  one write, of the coach or of a date's hours. A failure is handed to the caller's `note` and reported to
  `ErrorCenter`, in that order, which is how `save` learns which refusal it was; `isExpected` names
  `.displayNameRequired` alone, so the gate logs that refusal at warning (a state the screens show) and every
  other failure at error. The hours writes pass no `note`.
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
- `[lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.setHours]`: a lost answer (`.network`,
  `.availabilityUpdateFailed`) is settled by reading that one date's schedule: landed when the date is overridden
  with the same merged hours. `resetHours` is landed when the date is no longer overridden. A landed write bumps
  the coach-changes counter, which is how the siblings learn that the slots behind the date changed. Since
  2026-12-08 (slice Y7) it costs this store no read: `ownChanges` does not move, and the coach the store holds
  stands until it is stale by the rules of `loadIfStale` (until slice Y7 the store listened to the shared
  counter and refetched the coach at its next `loadIfStale`). The coach holds no per-date hours, so nothing is
  kept here.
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

## Side Effects

- Network, through the injected repositories: `MyBookingsStore` calls `BookingRepository.bookings(as: .booker)`;
  `MyCoachStore` calls `MyCoachRepository.coach()`, `save(_:)`, `setHours(_:on:)`, `resetHours(on:)` and, to settle
  a lost hours write, `schedule(from:days: 1)`. `MyCoachStore.create` costs one `coach()` read before its save,
  and no save at all when that read fails or answers a coach, or (slice Y7) when its `prepare` answers
  `false`; `prepare`, the caller's own work, runs only after a read that answered "no coach". Since 2026-12-08
  (slice Y7) a bump of the coach-changes counter costs `MyCoachStore` no request, and neither does
  `markStale()` until the next `loadIfStale`.
- Disk: `MyCoachStore` writes and reads one snapshot through the injected `ListSnapshotStore`; `ReviewPrompt`
  (2026-12-07) reads the caller's asked list when the candidate is judged and a reviewable session that is not
  held back exists (not otherwise, since slice Y6a), and reads and writes it whenever the sheet goes up (a raise
  and, since 2026-12-08, `open`), through the same kind of store.
- `ReviewPrompt` makes no request and reports nothing to `ErrorCenter`; it reads the windows through the injected
  probe (`lily/Core/UI/Layout/WindowPresentationProbe.swift:WindowPresentationProbe` in the app) and sleeps
  through the injected `Sleep` between looks.
- `ChangeTracker.recordChange()` on the coach-changes counter: `MyBookingsStore.apply`, a landed
  `MyCoachStore.save` and a landed hours write. `MyCoachStore.markStale()` (2026-12-08, slice Y7) bumps the
  store's private `ownChanges` alone, which nothing else reads.
- `ErrorCenter`: load failures (through `StoreLoader`) and write failures (through `WriteGate`), a save refused
  as `.displayNameRequired` among them.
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
  `ReviewPrompt` (2026-12-07), under `.coaches`: at info `Review prompt raised for booking <id>`, `Review of
  booking <id> opened` and (slice Y6a) `Review of booking <id> lowered for a screen shown under it`; at debug
  `Review prompt held back: something else is presented`.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root): `MyBookingsStoreTests`, `MyCoachStoreTests`,
  `MyCoachStoreFreshnessTests` (2026-12-08, slice Y7), and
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
