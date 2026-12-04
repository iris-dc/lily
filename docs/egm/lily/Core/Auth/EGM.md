# Auth

Source: `lily/Core/Auth/`

## Overview

The session state machine. `SessionController` owns `SessionState` (`signedOut`, `guest`, `signedIn`) and is the one
place that mutates it: it starts from the cached choice in `SessionStore`, so the first frame shows the right screen with
no network answer awaited; verifies that cache against the pool once per process in `restore()`; holds the single
in-flight authentication slot; runs the sign-out protocol (observers' last word, with a caller's preparation
beside it since 2026-12-04, then store and state, then the pool);
and reports failures through `ErrorCenter`. The email sign-up and confirmation steps live in the `+EmailConfirmation`
extension; the account-deleted end and its stand-down in `+AccountDeletion`. Children: the protocols in `Interfaces/`,
the value types in `Models/`, the Cognito, mock and store
implementations in `Implementations/`.

## Interface

- `SessionController` (`lily/Core/Auth/SessionController.swift:SessionController`): `@Observable final class`, main-actor.
  `init(authService: any AuthService, sessionStore: any SessionStore, errorCenter: ErrorCenter, logger: any Logging)`.
  Observable read-only state: `state: SessionState`, `authenticatingProvider: AuthProvider.Kind?`. Exposed
  dependencies: `authService`, `logger`.
- Methods (`SessionController.swift`): `restore() async`; `@discardableResult signIn(with: AuthProvider) async -> Bool`;
  `signIn(withEmail: EmailCredentials) async -> EmailAuthResult`; `continueAsGuest()`;
  `addObserver(_: any SessionObserver)`; `signOut(after preparation: (() async -> Void)? = nil) async`
  (2026-12-04; `signOut()` before: `preparation` is the caller's own, a sheet to lower, run beside the observers'
  last word); `endExpiredSession() async`; `beginAccountDeletion()`,
  `cancelAccountDeletion()` and `endDeletedSession() async` (`SessionController+AccountDeletion.swift`, which also
  declares the `AccountDeletionSession` conformance the delete flow's view model holds — [Interfaces](./Interfaces/EGM.md));
  `authenticating<Outcome>(_ kind: AuthProvider.Kind, busy: Outcome, _ attempt: () async -> Outcome) async -> Outcome`;
  `performSignIn(with: AuthProvider) async -> EmailAuthResult`; `var registeredEmail: String?` (2026-12-02; read
  and cleared by `takeRegistration(completedBy: AuthProvider) -> Bool` in the `+EmailConfirmation` extension);
  `@discardableResult report(_ error: any Error, during step: String, fallback: AppError = .unknown) -> EmailAuthResult`.
- Extension (`lily/Core/Auth/SessionController+EmailConfirmation.swift`), all three `@discardableResult`:
  `signUp(email:password:) async -> EmailAuthResult`; `confirmSignUp(email:code:password:) async -> ConfirmOutcome`;
  `resendConfirmationCode(email:) async -> Bool`.
- Children: [Interfaces](./Interfaces/EGM.md), [Models](./Models/EGM.md), [Implementations](./Implementations/EGM.md).

## Invariants

- Initial state from the cache (`SessionController.swift:state(cached:)`): `.signedIn(session)` gives `.signedIn(user)`,
  `.guest` gives `.guest`, `.signingOut` or nothing gives `.signedOut` (the pool is told on `restore()`).
- `restore()` runs `verifyCachedSession` once per process; a later call awaits the same `restoreCheck` task. A check
  that throws (offline) keeps the cache; a refresh token the pool refuses mid-run reaches `endExpiredSession()` through
  `SessionExpiryReporter.onSessionExpired`, wired by the composition root (`lily/App/AppDependencies+Session.swift`). If
  `state` changed during the check the answer is dropped, and a `.guest` chosen meanwhile is
  saved again (the service writes the store while it checks). Otherwise: the same user is verified; a pool session the
  cache missed or disagrees with sets `.signedIn` and tells observers `sessionDidRestore()`; no pool session over a cached `.signedIn`
  runs `endLocalSession()`; no pool session otherwise changes nothing (`SessionController.swift:verifyCachedSession`).
- One authentication at a time (`SessionController.swift:authenticating`): while `authenticatingProvider` is set another
  attempt returns `busy` with no popup. `signUp` and `confirmSignUp` hold the slot for their whole flow.
- One sign-out at a time (`SessionController.swift:holdingSignOutSlot`, `isSigningOut`); a second caller does nothing.
- Sign-out order (`SessionController.swift:signOut(after:)`, `endLocalSession(after:)`): await every observer's
  `sessionWillEnd()` while still signed in; then, only if `state` is unchanged, `sessionStore.clear()`,
  `state = .signedOut`, `sessionDidEnd()` to observers; last `authService.signOut()`, whose failure is only logged. A
  sign-in that landed during the last word stands: `endLocalSession()` answers `false` and `signOut()` skips the pool.
- A caller's preparation (2026-12-04): `signOut(after:)` hands `preparation` to `endLocalSession(after:)`, which
  starts it in a `Task` before the last word (only when there is one), awaits `notifySessionWillEnd()` and then
  the task, and only then settles the end. The preparation and the last word run side by side and the session
  ends once both are done, so what shows the end waits for neither after the other; the sign-out slot is held
  throughout. A sign-out turned away by that slot (another one is in flight) never runs its preparation: what the
  first caller prepared, a cover over the shell, is the first one's to take back, and a caller learns whether it
  ran only from inside its own closure. Settings' Sign out
  passes a closure over `AppNavigation.leaveShell()` (the profile sheet lowered, the landing faded in over the
  shell), so the session ends out of sight (`docs/egm/lily/Core/Navigation/EGM.md`). `nil`, the default, is the
  sign-out as it was; `endExpiredSession()` and the restore's dropped session call `endLocalSession()` with none,
  and `endDeletedSession()` does not go through it
  (`SessionController.swift:signOut(after:)`, `SessionController.swift:endLocalSession(after:)`,
  `SessionController.swift:holdingSignOutSlot`).
- One notifier for the last word (2026-12-04): `notifySessionWillEnd(_ lastWord:)` gives each live observer its
  last word, one after another, in registration order; the default says `sessionWillEnd()`, and
  `endDeletedSession()` passes `{ await $0.sessionWillEndWithoutNetwork() }`. It replaced two notifiers, one per
  word, which kept the class under SwiftLint's 200-line type body
  (`SessionController.swift:notifySessionWillEnd(_:)`).
- Expired session (`SessionController.swift:endExpiredSession`): with nobody signed in nothing happens (debug line);
  otherwise, inside `holdingSignOutSlot`, `endLocalSession()`, then `AppError.sessionExpired` is reported unless it is
  already the current popup, then `authService.signOut()` through the shared `signOutOfPool()`, whose failure is only
  logged. A report while a sign-out runs is turned away; one whose session changed hands during the last word stands down.
- Account deletion (the deletion contract; `SessionController+AccountDeletion.swift:endDeletedSession`): `beginAccountDeletion()` sets
  a stand-down under which `endExpiredSession()` ends nothing and shows no popup (the job's global sign-out makes
  racing 401s expected while the locked sheet is up; the flow owns the end); `cancelAccountDeletion()` lifts it.
  `endDeletedSession()` — the dedicated account-deleted end, run only by the flow's acknowledge tap — gives observers
  `sessionWillEndWithoutNetwork()` instead of the authenticated last word (no device DELETE, no stats flush), then
  clears the store, sets `.signedOut`, tells `sessionDidEnd()` and runs the pool sign-out (clearing local tokens;
  refusal only logged); it reports nothing to `ErrorCenter` and always lifts the stand-down, with-nobody-signed-in
  included (a debug line). The changed-hands guard stands down like `endLocalSession`'s. The three methods
  are the `AccountDeletionSession` protocol (2026-11-07), so `DeleteAccountViewModel` never names the concrete controller.
- `performSignIn`: success reads `state.showsShell` before the change, sets `state = .signedIn` and, in the same
  turn, tells observers `sessionDidSignIn(overShell:isNewAccount:)`: `overShell` is what it read (true for a guest
  signing in inside the app, false on the landing; 2026-12-01), `isNewAccount` what
  `takeRegistration(completedBy:)` answered (2026-12-02), and nothing else (the name other players see is the backend
  profile's, `lily/Features/Profile/State`, chosen by the user; nothing is derived or synced here). Every sign-in
  goes through it (a provider's, the email form's, the one after a sign-up or its confirmation); a sign-in that
  fails or needs confirmation tells nobody, and a session the pool restores is told as `sessionDidRestore()`, never
  as a sign-in;
  `AppError.emailNotConfirmed` returns `.confirmationRequired` with no popup; anything else goes through `report`
  (`lily/Core/Auth/SessionController.swift:performSignIn`).
- A new account (2026-12-02) is one whose sign-in is the first to land for a registration made in this process.
  `signUp`, when the pool answers `.signedUp`, and `confirmSignUp`, once the code is accepted, keep the email in
  `registeredEmail`; `performSignIn` asks `takeRegistration(completedBy:)`, which answers true for an email sign-in
  with that email (trimmed, whatever its case) and forgets it, so the account is told as new once. The sign-in may
  be the one that follows the sign-up at once or the form's own after that one failed
  (`.confirmedButSignInFailed`); a provider's sign-in, another email's, and any sign-in after the process restarted
  are told as an account that existed
  (`lily/Core/Auth/SessionController+EmailConfirmation.swift:signUp`,
  `lily/Core/Auth/SessionController+EmailConfirmation.swift:confirmSignUp`,
  `lily/Core/Auth/SessionController+EmailConfirmation.swift:takeRegistration`,
  `lily/Core/Auth/SessionController.swift:performSignIn`).
- `report`: a `CancellationError` is logged at info and shown nowhere; `.providerUnavailable` logs at warning, other
  errors at error; the popup receives `AppError.wrapping(error)`, or `fallback` when that is `.unknown`; always `.failed`.
- `confirmSignUp` answers `.confirmedButSignInFailed` when the code was accepted but the sign-in after it did not land
  (that sign-in reported itself, so one popup), `.failed` when the confirmation itself failed
  (`SessionController+EmailConfirmation.swift:confirmSignUp`).
- Observers are held weakly (`SessionController.swift:WeakSessionObserver`); dead entries are dropped on every
  `notifyObservers`. `continueAsGuest()` saves `.guest` before setting `state`, and is refused with a
  debug line while a user is signed in (2026-12-02: the landing stays up for an instant after a registration on it,
  and a guest entry then would write the guest choice over the new session)
  (`lily/Core/Auth/SessionController.swift:continueAsGuest`).

## Side Effects

- `SessionStore`: `save(.guest)` in `continueAsGuest` and after a guest choice during the restore check; `clear()` in
  `endLocalSession` (`SessionController.swift`).
- `ErrorCenter.report(_:)` from `report(_:during:fallback:)`; `ErrorCenter.report(.sessionExpired)` from `endExpiredSession()`.
- Spawned tasks: `restoreCheck` (in `restore()`); the caller's preparation in `endLocalSession(after:)`
  (2026-12-04), spawned only when one is given and awaited before the end settles.
- Observer callbacks: `sessionWillEnd()` (awaited), `sessionWillEndWithoutNetwork()` (awaited, the account-deleted end
  only), `sessionDidEnd()`, `sessionDidRestore()`, `sessionDidSignIn(overShell:isNewAccount:)`.
- Network through `authService` (`restoreSession`, `signIn`, `signUp`, `confirmSignUp`, `resendConfirmationCode`,
  `signOut`) only.
- Logging under `.auth`: sign-in started, succeeded (with user id) or needing confirmation, signed out, session
  restored, guest mode, sign-up and confirmation steps (info); session verified (debug); a cached session the pool
  has no session for dropped (warning); `Session expired for user <id>` (warning); busy slots, dropped answers and an
  expiry with nobody signed in (debug); a failed remote sign-out, a refused provider (warning); failed steps (error);
  the deletion stand-down beginning and ending (info), an expiry suppressed during it and a deleted end with nobody
  signed in (debug), `Account deleted for user <id>: the session ended` (info).
  Ids only, never credentials.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the suites live under `lilyTests/Auth`; which sign-ins are
  told as a new account's is `SessionObserverTests.aSignInThatCompletesARegistrationIsToldAsANewAccounts`; that a
  sign-out waits for both the last word and the caller's preparation is
  `SessionObserverTests.signOutEndsTheSessionOnceTheLastWordAndTheCallersPreparationAreBothDone`, 2026-12-04: with
  the last word said and the preparation held the state is still signed in, and releasing it ends the session
  with one `sessionDidEnd()`; that a second sign-out while one is in flight is turned away before its
  preparation is `SessionObserverTests.aSignOutTurnedAwayNeverRunsItsPreparation`, 2026-12-04).
