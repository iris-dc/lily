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
  (`store.rename(to:)` / `store.updateBio(to:)`), `logSubject` ("Display name" / "About").
- `@Observable final class ProfileFieldViewModel<Draft: ProfileFieldDraft>: DraftSubmitting`
  `[lily/Features/Profile/ViewModels/ProfileFieldViewModel.swift:ProfileFieldViewModel]`:
  `init(field: ProfileField, store: ProfileStore, errorCenter: ErrorCenter, logger: any Logging)`; `var draft: Draft`,
  `private(set) var isSubmitting`, `private(set) var isDone`, `issues: [Draft.Issue]`, `canSubmit`; `prepare() async`,
  `submit() async`.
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
  `load() async`; `visibleGames` / `visibleTournaments`, `hasMoreGames` / `hasMoreTournaments`,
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
  `isDone` on the answer, reports every other failure to `ErrorCenter` with an error log, and a cancellation neither
  logs nor reports `[lily/Features/Profile/ViewModels/ProfileFieldViewModel.swift:submit]`.

- `ActivityViewModel.load()` fetches `.past` events and `.mine` tournaments together (`async let`), reduces them off
  the actor to summaries — games sorted latest start first; tournaments filtered to `.completed` (a cancelled one is
  no history, as on a profile's shared lists) and sorted the same — and reports any failure to `ErrorCenter` with an
  error log; a history already loaded stays through a failed reload, a cancellation neither logs nor reports, and the
  open is logged once per instance (`"Activity opened"`, `.events`) (since 2026-12-13 the finished coach
  sessions are read beside the two lists; see that date at the end of this section)
  `[lily/Features/Profile/ViewModels/ActivityViewModel.swift:load]`,
  `[lily/Features/Profile/ViewModels/ActivityViewModel.swift:reduce]`.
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

- **2026-12-24.** `ProfileFieldViewModel.submit` logs "<subject> update failed" at warning when the failure is
  `.rateLimited` (the hour's renames used up), else at error
  [`lily/Features/Profile/ViewModels/ProfileFieldViewModel.swift:ProfileFieldViewModel.submit`].

## Side Effects

- `ProfileStore.loadIfNeeded()` and `rename(to:)` or `updateBio(to:)` (and through them the profile routes);
  `ErrorCenter.report(_:)` on a failure; an `.auth` error log "<subject> update failed" ("Display name update failed",
  "About update failed"; the error, never the text)
  `[lily/Features/Profile/ViewModels/ProfileFieldViewModel.swift:ProfileFieldViewModel]`.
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
  `lilyTests/Profile/AboutViewModelTests.swift`, `lilyTests/Profile/DeleteAccountViewModelTests.swift` — the summary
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
