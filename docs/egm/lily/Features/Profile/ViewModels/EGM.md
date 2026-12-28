# Profile ViewModels

Source: `lily/Features/Profile/ViewModels/`

## Overview

`ProfileFieldViewModel<Draft: ProfileFieldDraft>`, the one editor model behind the shared `DraftScreen`
(`lily/Core/UI/Components`; the editors are pages pushed inside the profile sheet since 2026-12-03, `DraftSheet`s
before) for both texts of the caller's profile, as `DisplayNameViewModel` (`ProfileFieldViewModel<DisplayNameDraft>`)
and `AboutViewModel` (`ProfileFieldViewModel<AboutDraft>`): one draft, Save for a changed valid text, the store's
write of the field as the write, the backend's answer as the new value. A refusal reaches the popup and keeps the
draft for a repeat; a cancellation stays quiet. `ProfileField` names the field and routes to the store.
`DeleteAccountViewModel` (2026-11-07) is the delete flow's state machine behind `DeleteAccountScreen`
(`DeleteAccountSheet` until 2026-12-03): the advisory plan, the confirm, the inverted-check poll and the one-time
acknowledgment. `ActivityViewModel` (2026-11-25) loads the caller's own history for `ActivityScreen`: the started
games (`EventScope.past`) and the completed tournaments out of `.mine`. `NotificationsViewModel` (2026-11-26) is the
Notifications screen's state: the system permission re-read on demand and the per-kind mutes, each flip re-registering
the device.

## Interface

- `enum ProfileField { displayName, bio }` `[lily/Features/Profile/ViewModels/ProfileFieldViewModel.swift:ProfileField]`:
  `current(in: ProfileStore) -> String?` (`store.displayName` / `store.bio`), `write(_:through:) async throws -> Profile`
  (`store.rename(to:)` / `store.updateBio(to:)`), `expects(_ refusal: AppError) -> Bool`
  `[lily/Features/Profile/ViewModels/ProfileFieldViewModel.swift:ProfileField.expects]`, `logSubject` ("Display
  name" / "About").
- `@Observable final class ProfileFieldViewModel<Draft: ProfileFieldDraft>: DraftSubmitting`
  `[lily/Features/Profile/ViewModels/ProfileFieldViewModel.swift:ProfileFieldViewModel]`:
  `init(field: ProfileField, store: ProfileStore, errorCenter: ErrorCenter, logger: any Logging)`; `var draft: Draft`,
  `private(set) var isSubmitting`, `private(set) var isDone`, `private(set) var isRefusedAsSuspended`
  `[lily/Features/Profile/ViewModels/ProfileFieldViewModel.swift:isRefusedAsSuspended]`, `issues: [Draft.Issue]`,
  `canSubmit`; `prepare() async`, `submit() async`.
- `@Observable final class DeleteAccountViewModel`
  `[lily/Features/Profile/ViewModels/DeleteAccountViewModel.swift:DeleteAccountViewModel]` (2026-11-07, the deletion
  contract): `init(repository: any MeRepository, session: any AccountDeletionSession, errorCenter: ErrorCenter,
  logger: any Logging, sleep: Sleep = systemSleep)`; state `plan: DeletionPlan?`, `isLoadingPlan` (no view reads
  it since 2026-12-10, when the summary's spinner left; `prepare()` still guards its one load on it), `isDeleting`,
  `isDeleted`, derived `isLocked` (`isDeleting || isDeleted`), `stage: Stage` (2026-12-10: `nonisolated enum Stage:
  Hashable, Sendable { summary, deleting, deleted }`, what the page draws and fades between — `deleted` once
  `isDeleted`, else `deleting` while `isDeleting`, else `summary`, so a refusal before the claim returns it to
  `summary`; `DeleteAccountViewModelTests.confirmLocksPollsUntilLandedAndWaitsForTheAcknowledgment` and
  `aRefusalBeforeTheClaimBacksTheFlowOut` pin it) and `summaryRows` (`nonisolated static
  rows(for: DeletionPlan?) -> [DeletionConsequence]`, one `AppBranding.DeleteAccount` plural row per non-zero count in
  the plan's field order, zero-count rows dropped — the relocation contract's pinned rendering rule; the always-true
  messages sentence is the view's); `prepare() async`, `confirmDeletion() async`, `acknowledge() async`.
- `nonisolated struct DeletionConsequence: Equatable, Identifiable`
  `[lily/Features/Profile/ViewModels/DeleteAccountViewModel.swift:DeletionConsequence]` (2026-11-08, owner
  correction, the styled consequences list): `kind: Kind` (`groupsTransferring | groupsDeleted | eventsCancelled |
  entriesWithdrawn | tournamentsCancelled | messages`), `text: String`, `id = kind` — the summary's row model;
  `messages` is the unconditional sentence `DeleteAccountScreen` appends itself.
- `typealias DisplayNameViewModel = ProfileFieldViewModel<DisplayNameDraft>` and
  `typealias AboutViewModel = ProfileFieldViewModel<AboutDraft>`, each with a convenience
  `init(store:errorCenter:logger:)` fixing the field `[lily/Features/Profile/ViewModels/ProfileFieldViewModel.swift:DisplayNameViewModel]`,
  `[lily/Features/Profile/ViewModels/ProfileFieldViewModel.swift:AboutViewModel]`.

- `@Observable final class ActivityViewModel`
  `[lily/Features/Profile/ViewModels/ActivityViewModel.swift:ActivityViewModel]` (2026-11-25):
  `init(events: any EventRepository, tournaments: any TournamentRepository, errorCenter: ErrorCenter,
  logger: any Logging)` (two more parameters since 2026-12-13, `sessions:` and `now:`; see that date at the end
  of this section); `enum State { loading, loaded(Activity), failed }`, `nonisolated struct Activity
  { events: [EventSummary], tournaments: [TournamentSummary] }`, `private(set) var state`, `var activity: Activity?`;
  `phase: LoadPhase` ([Changes](../../../Core/Changes/EGM.md); `.waiting`, `.arrived` or `.failed`, never
  `.gone`; 2026-12-10: the state without the lists it carries, what the screen's `arrivalFade(on:)` is keyed by,
  so a reload or a fold is no new phase; `ActivityViewModelTests.thePhaseFollowsTheStateWithoutTheLists` reads
  it while the reload's request is held, and `aReloadKeepsTheHistory` the history the same way);
  `load() async`; `moment: Date` (the view model's clock, the moment a game's row says "Ended" or "Started"
  by); `visibleGames` / `visibleTournaments`, `hasMoreGames` / `hasMoreTournaments`,
  `canShowLessGames` / `canShowLessTournaments`, `showMoreGames()` / `showMoreTournaments()`,
  `showLessGames()` / `showLessTournaments()` and the counts behind them (2026-11-25, the fold; the way back
  2026-11-26).

- `@Observable final class NotificationsViewModel`
  `[lily/Features/Profile/ViewModels/NotificationsViewModel.swift:NotificationsViewModel]` (2026-11-26):
  `init(registrar: any PushRegistrar, preferences: NotificationPreferences, optIn: any PushOptIn,
  pushSync: any PushSyncing, logger: any Logging)`; `private(set) var authorization: PushAuthorization?`,
  `private(set) var syncTask: Task<Void, Never>?`; `refresh() async`, `enable() async`, `isEnabled(_:)`,
  `set(_:enabled:)`.
- **2026-12-13, the finished coach sessions.** `ActivityViewModel.init(events: any EventRepository,
  tournaments: any TournamentRepository, sessions: (any SessionHistoryReading)? = nil, errorCenter: ErrorCenter,
  logger: any Logging, now: @escaping () -> Date = { .now })`; `var sessions: [ActivitySession]`,
  `visibleSessions`, `hasMoreSessions`, `canShowLessSessions`, `showMoreSessions()`, `showLessSessions()`; `func
  open(_ session: ActivitySession) async`
  [`lily/Features/Profile/ViewModels/ActivityViewModel.swift:ActivityViewModel.sessions`, `ActivityViewModel.open(_:)`]. The
  public counts `visibleGamesCount` and `visibleTournamentsCount` are gone: three private `ListFold`s
  (`docs/egm/lily/Core/UI/Layout/EGM.md`) hold what each section shows.
- `@Observable final class ProfilePhotoModel` (2026-12-22)
  `[lily/Features/Profile/ViewModels/ProfilePhotoModel.swift:ProfilePhotoModel]`:
  `init(store: ProfileStore, photos: PhotoDependencies, errorCenter: ErrorCenter, logger: any Logging)`;
  `enum Phase: Equatable { case idle, uploading(Double), removing }`; `private(set) var phase: Phase`,
  `private(set) var picked: Data?` (the picture picked and not yet framed), `photo: RemotePhoto?` (the store's),
  `displayName: String?`, `isBusy: Bool`, `uploadShare: Double?`, `standInPick: Data?`, `offersCamera: Bool`;
  `func pick(_ data: Data)`, `func reportUnreadablePick()`, `func reportFailedPick()`,
  `func use(crop: CGRect) async`, `func remove() async`. `PhotoDependencies` is the composition root's
  (`lily/App/AppDependencies+Photos.swift`).

- **2026-12-25** (LF-01, XB-01, LF-02, XA-01, XB-02, LF-03). `DeleteAccountViewModel.init(repository:session:subscription:
  errorCenter:logger:sleep:)` takes `subscription: (any SubscriptionBillingReading)? = nil`;
  `subscriptionWarning: SubscriptionBilling`; `manageSubscription() async`; `DeletionConsequence.Kind` gains
  `bookingsCancelled` (`lily/Features/Profile/ViewModels/DeleteAccountViewModel.swift:DeleteAccountViewModel`).
- **2026-12-26.** `[lily/Features/Profile/ViewModels/ActivityViewModel.swift:ActivityViewModel.readMoreGamesIfShown]`:
  `func readMoreGamesIfShown() async`.

## Invariants

- The draft starts from the store's value of the field, or empty while it is unknown; `prepare()` loads the store and
  refills the field once the value is known only while the draft still equals the text it opened with, so an edit
  (an emptied bio included, which clears it) is never overwritten
  `[lily/Features/Profile/ViewModels/ProfileFieldViewModel.swift:prepare]`.
- `canSubmit` is `!isSubmitting && draft.isValid && draft.trimmedText != (field.current(in: store) ?? "")`: the
  comparison reads the store when judged, so a text typed before a slow load answered counts as unchanged once the load
  shows the same text, anything valid may be saved while the value is unknown (the write does not need the read), and
  an emptied field over a written bio is a change (it clears) while an empty field over no bio is none
  `[lily/Features/Profile/ViewModels/ProfileFieldViewModel.swift:canSubmit]`.
- `submit()` returns at once unless `canSubmit`; it sends `draft.trimmedText` through `field.write(_:through:)`, sets
  `isDone` on the answer, reports every other failure to `ErrorCenter` with one log line, and a cancellation neither
  logs nor reports `[lily/Features/Profile/ViewModels/ProfileFieldViewModel.swift:submit]`.
- The failure's line is "<subject> update failed: <error>", at warning for a refusal the field's editor expects
  and at error for anything else. A field expects what any write may be refused with (`isRefusalOfAnyWrite`: a
  used-up allowance, a reserved name or a link); the bio also expects `.accountSuspended`, since the backend refuses a
  suspended account's bio while its rename stays allowed, so a rename refused as suspended is a fault
  `[lily/Features/Profile/ViewModels/ProfileFieldViewModel.swift:ProfileField.expects]`.
- `isRefusedAsSuspended` turns true when a save is refused as `.accountSuspended` and false when a save lands; a
  failure of another kind leaves it as it is. The app learns of a suspension from that refusal alone
  `[lily/Features/Profile/ViewModels/ProfileFieldViewModel.swift:isRefusedAsSuspended]`.

- `ActivityViewModel.load()` fetches `.past` events and `.mine` tournaments together (`async let`), reduces them off
  the actor to summaries — games sorted latest start first; tournaments filtered to `.completed` (a cancelled one is
  no history, as on a profile's shared lists) and sorted the same — and reports any failure to `ErrorCenter` with an
  error log; a history already loaded stays through a failed reload, a cancellation neither logs nor reports, and the
  open is logged once per instance (`"Activity opened"`, `.events`) (since 2026-12-13 the finished coach
  sessions are read beside the two lists; see that date at the end of this section)
  `[lily/Features/Profile/ViewModels/ActivityViewModel.swift:load]`,
  `[lily/Features/Profile/ViewModels/ActivityViewModel.swift:reduce]`.
- The past games come a page at a time. `load()` reads the first page and runs again on the retry and on every
  return from a page a row opened (the screen's task). A history that holds its first page alone takes the
  page as it reads now, with its cursor. Once `readMoreGamesIfShown()` has read a later page, a reload renews
  the first page in place: its games replace the held ones of the same id, a game that began since is added,
  every other held game stays and the cursor stands, so the reader keeps the pages read and the place in the
  list; a failed reload keeps all of it
  `[lily/Features/Profile/ViewModels/ActivityViewModel.swift:load]`,
  `[lily/Features/Profile/ViewModels/ActivityViewModel.swift:readMoreGamesIfShown]`.
- The sections open folded: `visibleGames` / `visibleTournaments` are the reduced lists' prefixes at the visible
  counts (seeded `AppConfig.Activity.visibleBatch` = 5; each section's count is a private `ListFold` since
  2026-12-13, with the same behaviour), `hasMore*` compares the full count, `showMore*()` grows a
  count by one batch, and `showLess*()` folds it back to one (`canShowLess*` while grown, 2026-11-26); the counts live
  for the screen instance, so a reload keeps what was revealed
  `[lily/Features/Profile/ViewModels/ActivityViewModel.swift:visibleGames]`.
- `NotificationsViewModel.set(_:enabled:)` drops a repeat of the current value (a settling `Toggle` binding never
  syncs twice), else persists through `NotificationPreferences`, logs at info under `.push` ("<wire> muted" /
  "enabled") and starts `syncTask` over `PushSyncing.sync()`, so the backend's device row learns before the next
  sweep; `enable()` runs the opt-in once and re-reads the status
  `[lily/Features/Profile/ViewModels/NotificationsViewModel.swift:set]`.
- `DeleteAccountViewModel`: `prepare()` loads the plan once and only while unlocked; a failure reports the popup and
  leaves `plan` nil, blocking nothing (the preview is advisory and must never stand between the caller and erasure) —
  except locked or landed (`DeletionSettle.isLanded`), which reports nothing and logs at debug: the account-deleted
  teardown re-instantiates the sheet's content, whose fresh `.task` re-runs `prepare()` against the dead session, and
  its 401 must never raise the "Session expired" popup over the signed-out landing (the design's client end path
  suppresses it) `[lily/Features/Profile/ViewModels/DeleteAccountViewModel.swift:prepare]`. `confirmDeletion()`
  is turned away while locked; it locks, calls `session.beginAccountDeletion()` (racing 401s end nothing under the
  locked page), sends `deleteAccount()`, then polls `me()` every `AppConfig.AccountDeletion.pollInterval` until
  `DeletionSettle.isLanded` says the deletion landed — an answering read means the job runs, any other failure settles
  on a later read, so the loop never gives up; a landed `deleteAccount()` refusal (the post-completion 401) lands at
  once with zero polls. A refusal before the claim unlocks, calls `cancelAccountDeletion()` and reports the popup.
  `acknowledge()` does nothing until `isDeleted` and is the only caller of `session.endDeletedSession()` — the
  relocation contract's pinned teardown order
  `[lily/Features/Profile/ViewModels/DeleteAccountViewModel.swift:confirmDeletion]`.
- **2026-12-13, the sessions beside the lists.** `sessions` is `sessionHistory?.sessions(now: now()) ?? []`,
  read off the lists behind it each time, so a booking that changes elsewhere shows as it stands; with no
  reader (a build without coaches) it is empty and nothing of coaches is read. They are not part of `State`:
  `Activity` still holds the games and the tournaments alone, and `phase` is unchanged
  [`lily/Features/Profile/ViewModels/ActivityViewModel.swift:ActivityViewModel.sessions`].
- **2026-12-13, one wait, one retry.** `load()` starts the two lists and the sessions' read together. If a
  list fails, that failure is told and the load ends there (a sessions failure beside it is never told: one
  popup). If the lists answered and a history was already on screen, they are applied at once, whatever
  becomes of the sessions' read; a first load shows nothing until the sessions' read has ended too, so its
  one retry reads everything. A failure of the sessions' read is told like a list's: logged at warning under
  the category of what was read (`.events` for the lists, `.coaches` for the sessions), `state = .failed`
  only while nothing is on screen, and reported to `ErrorCenter` once; a cancelled read is quiet and leaves
  the screen as it was [`lily/Features/Profile/ViewModels/ActivityViewModel.swift:ActivityViewModel.load()`,
  `ActivityViewModel.fail(_:reading:under:)`].
- **2026-12-13.** The three sections fold alike: `ListFold(batch: AppConfig.Activity.visibleBatch)`, open
  from the start, a batch more per "Show more", the first batch again on "Show less"; the folds live for the
  screen instance. `open(_:)` forwards to the reader and does nothing without one
  [`lily/Features/Profile/ViewModels/ActivityViewModel.swift:ActivityViewModel.visibleSessions`, `ActivityViewModel.open(_:)`].
- `ProfilePhotoModel` (2026-12-22). `use(crop:)` does nothing while the model is busy or without a pick (a
  second "Use photo" finds the model busy). It prepares the pick as a profile photo cut to `crop` (`PhotoSpec.avatar`),
  sends it with the store's ticket (`PhotoSender`), and names the upload to `ProfileStore.setPhoto(uploadID:)`;
  the photo the answer carries is kept for the loader under its new addresses, so the device that set it never
  downloads it, and the prepared files are discarded whatever came of it. `phase` is `.uploading(share)` from the
  first moment to the last, the share following the upload, and `.idle` again however it ended; a share that
  lands after the upload ended changes nothing, so it never locks the page again. The pick stays until the
  upload is over and is cleared with the phase, however it ended: the framing page still draws it while it
  slides away. A failure is
  logged and reported and the photo on screen stays as it was; the pick is gone and is picked again; a
  cancellation is quiet. `remove()` does nothing while busy or without a photo; otherwise `phase` is `.removing`
  around `ProfileStore.removePhoto()`, a failure reported the same way. `reportUnreadablePick()` drops the pick
  and reports `.photo(.notAPicture)`; `reportFailedPick()` reports the same for a pick whose bytes never came.
  `standInPick` asks the root's stand-in for another picture at every read, so it is read at the tap and not
  while drawing; it is `nil` outside a mock run with `-mock-attachment-picker`. `offersCamera` is
  `CameraPicker.isAvailable`
  `[lily/Features/Profile/ViewModels/ProfilePhotoModel.swift:ProfilePhotoModel.use(crop:)]`,
  `[lily/Features/Profile/ViewModels/ProfilePhotoModel.swift:ProfilePhotoModel.remove()]`,
  `[lily/Features/Profile/ViewModels/ProfilePhotoModel.swift:ProfilePhotoModel.standInPick]`.

- **2026-12-25.** `confirmDeletion()` says "deleted" on the backend's word alone: `.alreadyDeleted` from the request
  settles at once, `.claimed` starts the poll, where `DeletionSettle.isLanded` decides as before. A
  `.sessionExpired` from the request claims nothing: the page unlocks, `cancelAccountDeletion()` then
  `endExpiredSession()` are called, no popup is raised by the flow and one warning is logged ("Account deletion
  not asked"). This supersedes "a 401 instead means a completed job and settles at once"
  (`DeleteAccountViewModel.swift:DeleteAccountViewModel.confirmDeletion`).
- **2026-12-25.** A request that fails with `DeletionSettle.leavesClaimUnknown` is sent again after
  `AppConfig.AccountDeletion.pollInterval`, the page locked throughout, until it is answered or
  `AppConfig.AccountDeletion.requestAttempts` requests went out; then the last failure backs the flow out with
  its popup. Each repeat logs one warning ("request N left its outcome unknown"). A cancellation between two
  attempts backs out silently (`DeleteAccountViewModel.swift:DeleteAccountViewModel.claimDeletion`).
- **2026-12-25.** `rows(for:)` answers a sixth row, `bookingsCancelled`, after the tournaments' and before the view's
  messages sentence, dropped at zero like the others.
- **2026-12-25.** `prepare()` reads the preview and `subscription?.readBilling()` side by side; neither waits for or
  fails the other, and past the confirm neither is read. `subscriptionWarning` is `subscription?.billing`, `.none`
  without one; `manageSubscription()` reports a failure of `manage()` to the popup.
- **2026-12-26.** `load()` reads the first page of past games (`EventRepository.page(of: .past, after: nil)`) and
  keeps its cursor. `hasMoreGames` is true while games are folded away or, with the fold open to its end, while a
  cursor is held. `showMoreGames()` grows the fold and then reads the next page only once every game held is shown;
  repeats go by id; a failed page keeps the history, the offer and the cursor.

- **2026-12-26 (part 11).** `DeletionConsequence.Kind.packsClosed`: `rows(for:)` answers a seventh row after the
  bookings row for a non-zero `DeletionPlan.packsClosed`, worded by `AppBranding.DeleteAccount.packsClosed(_:)`
  [`lily/Features/Profile/ViewModels/DeleteAccountViewModel.swift:rows(for:)`].

## Side Effects

- `ProfileStore.loadIfNeeded()` and `rename(to:)` or `updateBio(to:)` (and through them the profile routes);
  `ErrorCenter.report(_:)` on a failure; one `.auth` line "<subject> update failed: <error>" ("Display name update
  failed", "About update failed"; the error, never the text), at warning for a refusal the field expects, else at
  error `[lily/Features/Profile/ViewModels/ProfileFieldViewModel.swift:ProfileFieldViewModel]`.
- `DeleteAccountViewModel`: `GET /api/me/deletion-plan`, `DELETE /api/me` and the `GET /api/me` poll through
  `MeRepository`; `session.beginAccountDeletion()` / `cancelAccountDeletion()` / `endDeletedSession()`;
  `ErrorCenter.report(_:)` on a plan failure or a pre-claim refusal. `.auth` logs, pinned as count plus fragment:
  info "Account deletion requested" and "Account deletion landed after <n> polls", warning "Deletion plan load
  failed", error "Account deletion request failed", debug "Account deletion poll unsettled", "Account deletion
  poll cancelled" and "Deletion plan load found the session ended" (a landed or locked plan load, never reported)
  `[lily/Features/Profile/ViewModels/DeleteAccountViewModel.swift:DeleteAccountViewModel]`.
- **2026-12-13.** `ActivityViewModel.load()` also calls `SessionHistoryReading.load()` (what that reads is in
  [Implementations](../Implementations/EGM.md)); a failure of it logs `Loading the history's sessions failed:
  <error>` at warning under `.coaches` and reports once to `ErrorCenter`. `open(_:)` navigates through the
  reader [`lily/Features/Profile/ViewModels/ActivityViewModel.swift:ActivityViewModel.load()`].
- **2026-12-22.** `ProfilePhotoModel`: the preparer's two temporary files (made and discarded), the ticket route,
  two presigned PUTs and the avatar routes through the store, two files copied into the photo cache by the
  loader, and `ErrorCenter.report(_:)` on a failure. Logging under `.auth`: "Profile photo update failed:
  <error>", at warning for a refusal the page expects (`PhotoFailure.isExpected`: a picture over its cap, one
  that is no picture, photos switched off, no place left) and at error for a fault; error "Profile photo removal
  failed: <error>"; warning "Picked profile photo could not be read" and "Picking a profile photo gave no
  picture"; the error is named, never an address, and a cancellation writes no line
  `[lily/Features/Profile/ViewModels/ProfilePhotoModel.swift:ProfilePhotoModel.use(crop:)]`.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Profile/DisplayNameViewModelTests.swift`,
  `lilyTests/Profile/AboutViewModelTests.swift` — with a suspended account's refused bio, its taking down and a
  later failure of another kind —, `lilyTests/Profile/DeleteAccountViewModelTests.swift` — the summary
  rule, the poll, the teardown order over a spy `AccountDeletionSession`); the pages end to end:
  `LilyProfileTests.testChoosingADisplayNameOnProfileShowsIt`, `testWritingAboutYouOnProfileShowsIt` and
  `LilySettingsTests.testDeletingTheAccountWalksToTheSignedOutLanding` in `./scripts/ci.sh ui`.
- **2026-12-13.** `lilyTests/Profile/ActivityViewModelSessionsTests.swift` (suite
  `ActivityViewModelSessionsTests`, over `FakeSessionHistory`): `theSessionsAreReadWithTheListsAndShownAsTheyStandNow`,
  `withoutCoachesThereAreNoSessions`, `aFailedReadOfTheSessionsIsToldAndRetriedLikeTheLists`,
  `aReloadThatFailsOnTheSessionsKeepsTheListsThatAnswered`, `aFailedListBesideFailedSessionsIsToldOnce`,
  `aCancelledReadOfTheSessionsIsQuiet`, `theSessionsFoldLikeTheOtherSections`,
  `aRowOpensItsSessionThroughTheHistory`, `theLinkRowNamesTheSessionsOnlyInABuildWithCoaches`. The older
  `ActivityViewModelTests` hold as they were.
- `ProfilePhotoModel` (2026-12-22), `lilyTests/Profile/ProfilePhotoModelTests.swift`, over `FakePhotoPreparer`,
  `FakePhotoUploader` and `FakePhotoLoader` (`lilyTests/Support/PhotoDoubles.swift`):
  `aFramedPickBecomesTheCallersPhoto`, `theUploadsShareIsShownWhileItRuns`,
  `aFailedUploadIsReportedAndLeavesNoPhoto`, `aPickThatIsNoPictureIsReported`, `nothingIsUsedWithoutAPick`,
  `removingAsksTheStoreOnlyWhileThereIsAPhoto` and `aFailedRemovalIsReportedAndThePhotoStays`. On a simulator:
  `lilyUITests/LilyProfileTests+Photo.swift` (`testAProfilePhotoIsFramedSetAndRemoved`). Not pinned: that the
  pick is still held while the upload runs (the suite reads it before and after), and the warning level of the
  update's line for an expected refusal (the one line a test counts is a fault's, at error).

- **2026-12-24.** `DisplayNameViewModelTests.theHoursRenamesUsedUpIsShownAndLoggedAsAWarning`.

- **2026-12-25.** `DeleteAccountRequestTests` (new), `DeleteAccountSubscriptionTests` (new), `DeleteAccountSessionTests`
  (new, `lilyTests/App`: the flow over the real client, the real Cognito service and the root's session
  controller), `DeleteAccountViewModelTests` (`theSummaryDropsZeroCountRowsAndNothingElse`,
  `aRefusalBeforeTheClaimBacksTheFlowOut`, `aReplayThatFindsTheJobCompletedLandsWithoutAPoll`).
- `ActivityPagingTests` (7: `aReloadKeepsThePagesReadAndRenewsTheFirst`,
  `aReloadOfTheFirstPageAloneTakesItAsItReadsNow` and `aFailedReloadKeepsThePagesRead` among them).
- **2026-12-26**: `lilyTests/Profile/DisplayNameViewModelTests.swift`, `lilyTests/Profile/AboutViewModelTests.swift`
  (a refused text is one warning and no error).
- 2026-12-26 (part 11): `DeleteAccountViewModelTests.thePacksTheDeletionClosesHaveTheirRow`, `prepareLoadsTheAdvisoryPlanOnce` (six rows).

### The follow-up after the merge, 2026-12-26 (part 11)

- `DeleteAccountViewModel`'s locked wait reads the deletion's state after
  `AppConfig.AccountDeletion.pollWait(after:)` of the reads already made (2, 4, 8, 16, then 30 s apart for
  good), no longer every `pollInterval`; the delete request's own repeats keep `pollInterval`
  [`lily/Features/Profile/ViewModels/DeleteAccountViewModel.swift:DeleteAccountViewModel.poll`]. Tests (unrun):
  `lilyTests/Profile/DeleteAccountPollPaceTests.swift` (2).
