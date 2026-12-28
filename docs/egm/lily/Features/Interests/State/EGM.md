# Interests State

Source: `lily/Features/Interests/State/`

## Overview

`InterestsPrompt`, the one place that decides whether the interests page is due: once, for an account that
registered on this device (2026-12-02), and only at a moment the shell is not in use, because the
page empties the tabs under it and one raised mid-session would take a creation wizard's draft or a typed message
with them. An account that existed and signs in is never asked, whatever its profile says: the "Interests" card on
Profile is how it says what it is into. There are two such moments. A registration on the landing: the landing stays
up (`holdsLanding`) while the profile is read, for at most `AppConfig.Interests.entryCheckDeadline`, and then gives
way to the page, when the backend says never answered, or to the shell, never to the shell and then the page. A
launch into the session of an account that registered here and has not closed the page yet (it registered as a guest
inside the shell, its check failed or outlasted the deadline, or the app went before an answer): the page is the
first frame. That such an account is still to be asked is kept on the device with the session's snapshots (a `Bool`
in the `ListSnapshotStore` under `AppConfig.Interests.pendingSnapshot`, per user), a hint: lost, the account is not
asked. Who is asked is the session controller's word (the sign-in that completes a registration,
`SessionObserver.sessionDidSignIn(overShell:isNewAccount:)`); whether there is still something to ask is the
profile's. The prompt holds no answer of its own: the answer is `ProfileStore`'s
([`../../Profile/State/EGM.md`](../../Profile/State/EGM.md)), the page goes as soon as that store holds one, and
closing the page is final, whether or not a skip's write landed. It
is built by the composition root (`lily/App/AppDependencies.swift`, `interestsPrompt`, inside its `init`, over the
root's `listSnapshots`), registered as a `SessionObserver`, told of sign-ins by `SessionController`, refreshed by
`ShellSync` and read by `AppRootView` (`holdsLanding` keeps the landing, `isDue` draws the page) and by
`ShellCommands` (`coversShell`).

## Interface

- `@Observable final class InterestsPrompt: SessionObserver`
  `[lily/Features/Interests/State/InterestsPrompt.swift:InterestsPrompt]`:
  `init(profile: ProfileStore, identity: any IdentityProvider, snapshots: any ListSnapshotStore, logger: any Logging,
  sleep: @escaping Sleep = systemSleep)`;
  `private(set) var holdsLanding: Bool` (a registration on the landing whose check is out), `var isDue: Bool` and
  `var coversShell: Bool` (both computed); `sessionDidSignIn(overShell:isNewAccount:)`, `refresh() async`,
  `settle()`, `sessionDidEnd()`; private `isAsking` (the page was raised and has not been closed),
  `entryCheck: Task<Void, Never>?` (the check a registration on the landing started), `entryGeneration` (counts
  registrations on the landing and session ends), `check(_:generation:)`, and the pending snapshot's
  `isPending(_:)`, `setPending(_:for:)` and `pendingKey(for:)`
  (`ListSnapshotKey(list: AppConfig.Interests.pendingSnapshot, userID:)`).

## Invariants

- `isDue` is `isAsking && profile.interests == nil`: the page was raised and the profile still has no answer. An
  answer saved anywhere (the editor on Profile writes through the same store) takes the page away without the prompt
  being told. `coversShell` is `isDue || holdsLanding`: the shell is out of reach, under the page or not yet shown
  `[lily/Features/Interests/State/InterestsPrompt.swift:isDue]`,
  `[lily/Features/Interests/State/InterestsPrompt.swift:coversShell]`.
- Only an account that registered on this device is asked (2026-12-02). The page is raised in two places only, and
  both follow a registration:
  - `init` raises it at once when a user is signed in, the pending snapshot for that user reads true and the store
    holds no answer (`profile.interests == nil`: the profile snapshot `ProfileStore` starts from has none, or there
    is no snapshot): the first frame of a launch into a cached session, on the device's word. With the flag set and
    an answer on the device it saves the flag as false instead and raises nothing; without the flag it returns
    before it reads the profile, so a profile without an answer raises nothing by itself
    `[lily/Features/Interests/State/InterestsPrompt.swift:InterestsPrompt.init]`;
  - the check a registration on the landing starts raises it when, once the read answered within the deadline,
    `profile.isLoaded && profile.interests == nil`: the backend's answer for the signed-in user, never a snapshot
    `[lily/Features/Interests/State/InterestsPrompt.swift:check]`,
    `[lily/Features/Profile/State/ProfileStore.swift:isLoaded]`.
- `sessionDidSignIn(overShell:isNewAccount:)` does nothing unless `isNewAccount` and a user is current: an account
  that existed is not held, not read and not marked, on the landing or inside the shell. For a new account it first
  saves the pending snapshot as true for the user. Inside the shell (`overShell`) it then only logs and leaves the
  page to the next launch: a guest in the middle of something is never interrupted, and nothing is read. On the
  landing it sets `holdsLanding`, bumps `entryGeneration` and starts one `entryCheck` task for the user, in the turn
  the session state changes, so the root never renders the signed-in state without the hold
  `[lily/Features/Interests/State/InterestsPrompt.swift:sessionDidSignIn]`. `sessionDidRestore()` is left at the
  protocol's default: a session the pool restores raises nothing
  `[lily/Core/Auth/Interfaces/SessionObserver.swift:SessionObserver]`.
- `check(_:generation:)` waits for `profile.loadIfNeeded()` for at most `AppConfig.Interests.entryCheckDeadline`
  (3 s, `Deadline.within` over the injected `sleep`). Whatever the outcome, a check whose generation is still
  current lowers `holdsLanding` and clears `entryCheck`, so the landing gives way; what follows is decided on the
  backend's answer alone. An answer that holds interests, the answer none included, saves the pending snapshot as
  false: the shell follows and nothing is left for the next launch. One that says never answered raises the page,
  and the snapshot stays until the page closes. A read that fails or outlasts the deadline (`!profile.isLoaded`)
  asks nothing now, since the page could not save either, and leaves the snapshot, so the next launch asks on its
  first frame; the read itself is the store's and goes on past the deadline. A check that outlived its session (a
  sign-out or a later registration on the landing moved `entryGeneration`) decides nothing and writes nothing
  `[lily/Features/Interests/State/InterestsPrompt.swift:check]`,
  `[lily/Core/Concurrency/Deadline.swift:Deadline.within]`.
- `refresh()` first waits for a registration's check that is out, so the sync run that called it sees the check's
  answer before it loads anything. Then, only while a page is up that the backend has not confirmed
  (`isAsking && !profile.isLoaded`: a first-frame page), it starts the profile read in an unstructured task and
  returns without waiting: that read confirms or drops the page. In every other case it starts nothing, so an
  account that is not being asked (a guest, an account that existed, a registration inside the shell, a check that
  failed or timed out, a page already closed, an answer already on the device) costs no profile request here
  (2026-12-02). It never raises the page itself
  `[lily/Features/Interests/State/InterestsPrompt.swift:refresh]`.
- A first-frame page stands on the device's word: a read that fails leaves it up (a later `refresh()` starts the
  read again while it is), and the backend's answer takes it away only when it holds one (the account answered
  elsewhere) `[lily/Features/Interests/State/InterestsPrompt.swift:isDue]`,
  `[lily/Features/Interests/State/InterestsPrompt.swift:refresh]`.
- `settle()`, the page closed or gone, does nothing unless the page was raised; it lowers it and saves the pending
  snapshot as false for the current user, so closing the page is final (2026-12-02): a skip whose write was lost, or
  a page the profile's answer took away, is not asked again, in this session or on a later launch, though the
  profile may still hold no answer `[lily/Features/Interests/State/InterestsPrompt.swift:settle]`.
- `sessionDidEnd()` lowers the page and `holdsLanding`, clears `entryCheck` and bumps
  `entryGeneration`: a sign-out takes the page away with the session that was asked, lets the landing go at once
  when a check is still out, and makes that check's late answer raise nothing. It writes nothing: the pending
  snapshot goes with the session's snapshots, which their store sweeps as a session observer of its own, so an
  account that signs out before it closed the page signs in again as one that existed and is not asked
  `[lily/Features/Interests/State/InterestsPrompt.swift:sessionDidEnd]`,
  `[lily/Core/Changes/Implementations/FileListSnapshotStore.swift:FileListSnapshotStore.sessionDidEnd]`.
- The pending snapshot is a hint, never the truth: a `Bool` under
  `ListSnapshotKey(list: AppConfig.Interests.pendingSnapshot, userID:)` ("interests-pending", one per user), read
  once, in `init`, a miss reading as false. Whatever loses the snapshots loses it (the session's end, a purge of the
  caches, a format sweep, `-reset-session`), and the account is then not asked. The root of a mock run keeps no
  snapshots (`NoOpListSnapshotStore`), so there only a registration on the landing raises the page
  `[lily/Features/Interests/State/InterestsPrompt.swift:isPending]`,
  `[lily/Features/Interests/State/InterestsPrompt.swift:setPending]` (gone by 2026-12-26: the flag is
  `PendingEntryFlag` of `Core/Changes`, kept with the snapshots, read as `pending.isPending(_:)` and written by
  `pending.set(_:for:)`),
  `[lily/Features/Interests/State/InterestsPrompt.swift:pendingKey]` (gone by 2026-12-26: `PendingEntryFlag` names its
  list, `AppConfig.Interests.pendingSnapshot`),
  `[lily/Config/AppConfig+Interests.swift:pendingSnapshot]`,
  `[lily/App/AppDependencies+Shell.swift:makeListSnapshotStore]`.

## Side Effects

- Network only through `ProfileStore.loadIfNeeded()` (`GET /api/profile`, joined with a load already running): once
  per registration on the landing, and from `refresh()` while a first-frame page is up and the profile is not loaded
  `[lily/Features/Interests/State/InterestsPrompt.swift:check]`,
  `[lily/Features/Interests/State/InterestsPrompt.swift:refresh]`.
- Tasks: one unstructured `entryCheck` per registration on the landing, never cancelled (a stale one is told apart
  by its generation); one unstructured read per `refresh()` that needs it; `Deadline.within`'s worker and timer, the
  timer on the injected `sleep` `[lily/Features/Interests/State/InterestsPrompt.swift:InterestsPrompt]`.
- Disk through the injected `ListSnapshotStore` only (the root's file store keeps it under `Caches/ListSnapshots/`
  as `interests-pending.<userID>.json`): one read in `init` when a user is signed in; true saved on a new account's
  sign-in; false saved when `init`, the flag set, or the check finds an answer in the profile, and on a `settle()`
  that closed the page while a user is signed in `[lily/Features/Interests/State/InterestsPrompt.swift:isPending]`,
  `[lily/Features/Interests/State/InterestsPrompt.swift:setPending]` (gone by 2026-12-26: the flag is
  `PendingEntryFlag` of `Core/Changes`, kept with the snapshots, read as `pending.isPending(_:)` and written by
  `pending.set(_:for:)`).
- Logging, ids only: `.auth` info "Interests not asked yet of user <id>, registered on this device; asking at
  launch" when `init` raises the page; `.auth` info "User <id> registered inside the app; the next launch asks the
  interests" for a new account's sign-in inside the shell; `.auth` info "Interests never answered by user <id>, who
  just registered; asking" when a registration's check raises it;
  `.auth` warning "Interests check for user <id> outlasted its deadline; the next launch asks"; `.auth` debug
  "Interests page closed" on a `settle()` that closed it; `.cache` debug "Interests check for an ended session
  dropped" for a check that outlived its session
  `[lily/Features/Interests/State/InterestsPrompt.swift:InterestsPrompt]`.

## Verification

- Run: `./scripts/ci.sh unit`: `lilyTests/Interests/InterestsPromptTests.swift`
  (`aRegistrationOnTheLandingHoldsItUntilTheBackendSaysNeverAnswered`, `anAccountThatExistedIsNeverAsked(overShell:)`,
  `aNewAccountThatAnsweredGoesStraightToTheShell(interests:)`,
  `aCheckThatOutlastsItsDeadlineAsksNothingNowAndTheNextLaunchAsks`, `aFailedCheckAsksNothingNowAndTheNextLaunchAsks`,
  `aRegistrationInsideTheShellIsNeverInterruptedAndTheNextLaunchAsks`,
  `aFirstFramePageIsConfirmedOrDroppedByTheBackend`, `anAnswerOnTheDeviceCostsNoRequest`,
  `anAnswerSavedElsewhereTakesThePageAway`, `aGuestIsNeverAskedAndCostsNoRequest`, `closingThePageIsFinal`,
  `aSignOutDuringTheCheckDropsItsAnswer`, `aSignOutTakesThePageAway`); the sync's use of the prompt in
  `lilyTests/Shell/ShellSyncInterestsTests.swift` (`aNewAccountSeesThePageBeforeEitherPermissionAlert`,
  `aSignInThatRaisesNoPageRunsAsUsual(isNewAccount:)`); the wiring, `-mock-interests` and the session observer in
  `lilyTests/App/AppDependenciesInterestsTests.swift`
  (`mockInterestsLeavesTheMockProfileUnansweredSoThePageIsDue`, `anAccountThatSignsInIsNotAsked`,
  `thePromptIsASessionObserver`); `isLoaded` in `lilyTests/Profile/ProfileStoreInterestsTests.swift`;
  the sign-in callback the prompt rides in `lilyTests/Auth/SessionObserverTests.swift`
  (`aSignInThatCompletesARegistrationIsToldAsANewAccounts`).
- Run: `./scripts/ci.sh ui` (`LilySignInTests.testANewAccountPicksItsInterestsAndFindsThemOnProfile` and
  `testSkippingTheInterestsPageLeavesThemToProfile` register through the email form;
  `testAnAccountThatExistedIsNotAskedItsInterests` signs in under `-mock-interests` and lands in the shell).

- **2026-12-26, the low bucket (T3).** `InterestsPrompt` keeps "registered here, not asked yet" through
  `PendingEntryFlag` (`lily/Core/Changes/PendingEntryFlag.swift`); nothing it does changed.
