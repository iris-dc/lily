# Auth

Source: `lily/Core/Auth/`

## Overview

The session state machine. `SessionController` owns `SessionState` (`signedOut`, `guest`, `signedIn`) and is the one
place that mutates it: it starts from the cached choice in `SessionStore`, so the first frame shows the right screen with
no network answer awaited; verifies that cache against the pool once per process in `restore()`; holds the single
in-flight authentication slot; runs the sign-out protocol (observers' last word, with a caller's preparation
beside it since 2026-12-04, then store and state, then the pool);
and reports failures through `ErrorCenter`. The email sign-up and confirmation steps live in the `+EmailConfirmation`
extension; the account-deleted end and its stand-down in `+AccountDeletion`; the password reset in
`+PasswordReset` (2026-12-23; the claim of an address signed up before was removed 2026-12-24); and what an
attempt does once the pool has answered (the sign-in, the undoing of one that landed late, the levelled report,
the pause between two mails) in `+Attempts` (2026-12-24). The slot itself is in `+Slot` (2026-12-24): one request
of the email form is on its way to the pool at a time, a step waits for its answer under a deadline, a repeat
of the request still out joins it, and one given up while it waited its turn is never sent. Children: the
protocols in `Interfaces/`,
the value types in `Models/`, the Cognito, mock and store
implementations in `Implementations/`.

## Interface

- `SessionController` (`lily/Core/Auth/SessionController.swift:SessionController`): `@Observable final class`, main-actor.
  `init(authService: any AuthService, sessionStore: any SessionStore, errorCenter: ErrorCenter, logger: any Logging,
  sleep: @escaping Sleep = systemSleep, now: @escaping () -> Date = Date.init)` (2026-12-24: `sleep` is what an
  attempt's deadline waits on, `now` the clock the pause between mails is read from).
  Observable state: `state: SessionState` (read-only), `authenticatingProvider: AuthProvider.Kind?` (set by the
  slot's file alone), `mailsAsked: [SentAuthMail: Date]` (2026-12-24), `isSigningOut: Bool` (set by
  `holdingSignOutSlot` alone; the slot's file reads it when it makes a flight). Not observed, for the extensions:
  `flight: AuthFlight?` (`id`, `request`, `work`, `waitsItsTurn`), `sentFlight: UUID?`, `unheardSignUp: String?`
  (2026-12-24). Exposed dependencies:
  `authService`, `sessionStore`, `errorCenter`, `logger`, `sleep`, `now`.
- Methods (`SessionController.swift`): `restore() async`; `@discardableResult signIn(with: AuthProvider) async -> Bool`;
  `signIn(withEmail: EmailCredentials) async -> EmailAuthResult`; `continueAsGuest()`;
  `addObserver(_: any SessionObserver)`; `signOut(after preparation: (() async -> Void)? = nil) async`
  (2026-12-04; `signOut()` before: `preparation` is the caller's own, a sheet to lower, run beside the observers'
  last word); `endExpiredSession() async`; `beginAccountDeletion()`,
  `cancelAccountDeletion()` and `endDeletedSession() async` (`SessionController+AccountDeletion.swift`, which also
  declares the `AccountDeletionSession` conformance the delete flow's view model holds — [Interfaces](./Interfaces/EGM.md));
  `signOutOfPool(_ ending: SessionEnding) async` (2026-12-24: the controller names why the session ends and
  whose it was); `adoptSignIn(of: AuthUser, by: AuthProvider)` (2026-12-24); `var registeredEmail: String?`
  (2026-12-02; read and cleared by `takeRegistration(completedBy: AuthProvider) -> Bool` in the
  `+EmailConfirmation` extension).
- Extension (`lily/Core/Auth/SessionController+Slot.swift`, 2026-12-24): `authenticating<Outcome: Sendable>(_
  request: AuthRequest, busy: Outcome, _ attempt: @escaping () async -> Outcome) async -> Outcome`;
  `dropUnansweredAttempt()`; `giveUpAttemptStillOut()`; `var answerIsHeard: Bool`. In the main file, for the
  slot: `signOutInFlightEnds() async`.
- Extension (`lily/Core/Auth/SessionController+Attempts.swift`, 2026-12-24; the first two moved from the main file):
  `performSignIn(with: AuthProvider) async -> EmailAuthResult`;
  `@discardableResult report(_ error: any Error, during step: String, fallback: AppError = .unknown) -> EmailAuthResult`;
  `nextMailDate(_ kind: AuthMail, to address: String) -> Date?`;
  `secondsBeforeNextMail(_ kind: AuthMail, to address: String) -> Int?`; `noteMail(_ kind: AuthMail, to address:
  String)`; `forgetMail(_ kind: AuthMail, to address: String)`; `static mailbox(_ address: String) -> String`.
- Extension (`lily/Core/Auth/SessionController+EmailConfirmation.swift`), all three `@discardableResult`:
  `signUp(email:password:) async -> EmailAuthResult`; `confirmSignUp(email:code:password:) async -> ConfirmOutcome`;
  `resendConfirmationCode(email:) async -> CodeResendOutcome` (2026-12-24; it answered `Bool`).
- Extension (`lily/Core/Auth/SessionController+PasswordReset.swift`, 2026-12-23):
  `@discardableResult requestPasswordReset(email:) async -> Bool`;
  `confirmPasswordReset(email:code:newPassword:) async -> PasswordResetOutcome`. Removed 2026-12-24:
  `settleTakenEmail(_:)` and `confirmExistingAccount(email:code:)`.
- Children: [Interfaces](./Interfaces/EGM.md), [Models](./Models/EGM.md), [Implementations](./Implementations/EGM.md).

- **2026-12-26.** `SessionStore.loadOwedDeviceSweeps() -> [String: Date]` and `saveOwedDeviceSweeps(_:)`
  [`lily/Core/Auth/Interfaces/SessionStore.swift:SessionStore`]; `CognitoAuthService` conforms to
  `DeviceSweepDebts` and has `noteDeviceSweepOwed(by address: String)`
  [`lily/Core/Auth/Implementations/CognitoAuthService+DeviceSweep.swift:CognitoAuthService`].

## Invariants

- Initial state from the cache (`SessionController.swift:state(cached:)`): `.signedIn(session)` gives `.signedIn(user)`,
  `.guest` gives `.guest`, `.signingOut` or nothing gives `.signedOut` (the pool is told on `restore()`).
- `restore()` runs `verifyCachedSession` once per process; a later call awaits the same `restoreCheck` task. A check
  that throws (offline) keeps the cache; a refresh token the pool refuses mid-run reaches `endExpiredSession()` through
  `SessionExpiryReporter.onSessionExpired`, wired by the composition root (`lily/App/AppDependencies+Session.swift`). If
  `state` changed during the check the answer is dropped, and a `.guest` chosen meanwhile is
  saved again (the service writes the store while it checks). An answer that arrives while a sign-out is in
  flight is dropped too (a debug line, `A sign-out is running`): it signs nobody in, and the sign-out ends at
  the pool whatever session the check found. Otherwise: the same user is verified; a pool session the
  cache missed or disagrees with sets `.signedIn` and tells observers `sessionDidRestore()`; no pool session over a cached `.signedIn`
  runs `endLocalSession()`; no pool session otherwise changes nothing (`SessionController.swift:verifyCachedSession`).
- One authentication at a time (`SessionController.swift:authenticating`): while `authenticatingProvider` is set another
  attempt returns `busy` with no popup. `signUp`, `confirmSignUp`, `resendConfirmationCode` (2026-12-24) and the two
  reset steps hold the slot for their whole flow.
- One request to the pool at a time, and a deadline on the wait for it (2026-12-24; review C must-fix 1, the
  third look's must-fix 2 and 3, finding LG1-05). Amplify 2.61.0 runs every auth call on a serial queue of its
  own and hears no cancellation, and a pool call that gets no answer ends only by URLSession's 60 s, tried
  twice ([Implementations](./Implementations/EGM.md)); nothing the app does ends a call that has left. So
  `authenticating` takes an `AuthRequest` (the step and what was typed) and keeps the request that has not
  ended (`flight`), and:
  - **One caller holds the slot** (`authenticatingProvider`); a second is answered `busy` without a popup.
  - **A request equal to the one still out joins it** (`flightToJoin`): the pool is not asked again, the caller
    waits for that answer under a deadline of its own and is told it. The address is compared as the pool reads
    it (trimmed, lower-cased); anything else typed differently is another request.
  - **A different request waits its turn** (`launch`): its task first awaits the one still out, whose answer it
    drops (the task is cancelled), so the pool is never asked two things at once and the undoing of a late
    sign-in never meets a newer one. It then awaits a sign-out in flight (`signOutInFlightEnds()`), the pool's
    part included: nothing is asked of the pool while a session is being ended, and the wait counts against the
    step's deadline like the wait for its turn. A flight made behind either is marked
    (`AuthFlight.waitsItsTurn`: an earlier flight had not ended, or `isSigningOut`).
  - **A request given up while it waited its turn is never sent**: after that wait the task looks at its own
    cancellation before the attempt starts (an info line, `never sent`). Given up means: its deadline passed
    while it waited (`release` cancels it), its caller went away, or its step was left.
  - **The deadline** of an answer is `AppConfig.Auth.stepDeadline(for:)`: 20 s for the email form's steps, their
    follow-up requests included; none for a provider that opens a sheet of its own, once the pool is asked. The
    wait for a turn is held to the same 20 s (`AppConfig.Auth.stepDeadline`) whatever the provider: a
    provider's flight that `waitsItsTurn` sets the timer too, and when it fires the flight is released only if
    it has not been sent (`sentFlight != flight.id`), never to be sent; one that was sent is waited for to its
    end. A provider's request with nothing ahead of it sets no timer (`answers(_:)`). Past it the slot is given back, one
    popup says the answer is taking long (`AuthRequest.unansweredError`: `.authTimedOut`, or
    `.recovery(.resetUnanswered)` for a new password, which adds what to do if the pool took it), a warning
    line names the step and whether the request stays out or was never sent, and the caller hears `busy`. No
    sentence or constant of the app states a bound on the request itself.
  - **A request the pool was asked stays out past the deadline and its answer still counts** while the user
    stays on the step: a sign-in signs in, a refusal is shown, a mail is noted. What only the form could act
    on (a code step to open) is not acted on; the same tap again does it, by joining or by asking anew.
  - **Leaving the step drops the answer**: `dropUnansweredAttempt()` cancels a request nobody is waiting on
    (called by the form's `toggleMode()` and `cancel()` and by `continueAsGuest()`; a request a caller waits
    on is that caller's and is left alone). A caller that is cancelled (a form that went away) cancels its
    request through a cancellation handler; if the pool never answers either, the deadline still gives the
    slot back, with an info line and no popup
    (superseded 2026-12-25, the next two points).
  - **A caller that went away gives the slot back at once** (2026-12-25, part 2; the final look's should-fix
    3): the wait is a race of three, the request ended, the deadline passed, the caller was cancelled
    (`answers`: an `AsyncStream` whose iteration ends with the waiting task), where it heard no cancellation
    and a form closed mid-call kept the slot until the deadline, so the next tap was answered `busy` without a
    word. The caller hears `busy` and an info line (`given up with its form`), never the request's later
    outcome; the request stays out, cancelled, and the next request waits its turn behind it as before. A
    provider's sheet, which has no deadline, is released the same way. `Deadline` is not used by the slot any
    more and is unchanged.
  - **An answer in the deadline's own turn is the caller's** (2026-12-25, part 2; should-fix 7, first point):
    after the wait `authenticating` asks whether the flight has ended (`hasEnded`: it is no longer the
    session's, and only the slot's holder starts one); if so the caller is handed the request's outcome, no
    "taking long" popup is put over the answer's own and nothing is logged as never sent.
  - **The form drops what it left** (2026-12-25, part 2; should-fix 4): `EmailSignInViewModel.toggleMode()`
    cancels its running submit, so a step switched mid-call frees the slot and drops the request, and a field
    changed after the form was released drops the request still out
    ([SignIn](../../Features/SignIn/EGM.md)).
  (`SessionController+Slot.swift:authenticating`, `launch`, `flightToJoin`, `release`, `dropUnansweredAttempt`,
  `answers`, `hasEnded`).
- What a dropped request's answer comes to (2026-12-24): nothing on the screen. `performSignIn` does not start
  once its task is cancelled; a sign-in the pool answered after that is undone (`authService.signOut(.unasked)`,
  a warning line with the user id) and answers `.failed`, the state untouched and no observer told. The store is
  then what the service's sign-in and sign-out left, with two exceptions that follow the present state, not a
  snapshot: a guest choice made meanwhile is written back, and the marker of a sign-out that failed stays for the
  next launch to finish. `report` logs any failure of a cancelled task at info and shows nothing;
  `confirmPasswordReset` signs nobody in after a reset whose answer was dropped
  (`SessionController+Attempts.swift:performSignIn`, `SessionController+Attempts.swift:undoLateSignIn`,
  `SessionController+Attempts.swift:report`).
- The user's own sign-up, unheard (2026-12-24, the third look 6). `unheardSignUp` holds the address (as the pool
  reads it) of a sign-up whose answer the form did not hear: the answer came with no caller waiting or after the
  request was dropped (`answerIsHeard` false), or the request was lost on its way (`.network`). A sign-up for
  that address the pool refuses as taken goes on to `performSignIn` with the password typed, which leads the
  user's own unconfirmed account to its code step (`.confirmationRequired`) and is only wrong for any other
  password; `registeredEmail` is set, so a sign-in that lands is told as the new account. An answer the form
  heard clears it. Any other taken address is the one popup and `.accountExists`
  (`SessionController+EmailConfirmation.swift:performSignUp`).
- The pause between two mails (2026-12-24; review B 9, the third look 9). The session keeps when the pool was
  last asked for each mail, by kind and address (`mailsAsked`: `SentAuthMail` is the kind, `AuthMail.confirmation`
  or `.passwordReset`, and the address trimmed and lower-cased), so asking for another address's mail does not
  free the first; entries past their pause are dropped when the next is noted. `noteMail` is called when a
  sign-up answered "confirmation required", a resend was sent, and a reset was asked; `forgetMail` when a code
  of that kind for that address was taken (a confirmation that landed, a reset the pool took), so the next
  request is a new one. Until `AppConfig.Auth.mailPause` (30 s) has passed, `nextMailDate` and
  `secondsBeforeNextMail` answer for that kind and address: `resendConfirmationCode` is then turned away (a debug
  line, `.failed`), and `requestPasswordReset` asks nothing and answers `true` (an info line: the code asked for
  a moment ago stands, and the form opens its step). Both ask before the slot is taken and again inside the
  attempt, once the request's turn has come: a mail noted while it waited counts. A mail that could not be asked
  for starts no pause. The pause lives in the session, not the form, so leaving the form and coming back does
  not end it
  (`SessionController+Attempts.swift:nextMailDate`, `SessionController+EmailConfirmation.swift:resendConfirmationCode`,
  `SessionController+PasswordReset.swift:requestPasswordReset`).
- One sign-out at a time (`SessionController.swift:holdingSignOutSlot`, `isSigningOut`); a second caller does nothing.
- Nobody signs in while a sign-out runs (`SessionController.swift:holdingSignOutSlot`,
  `SessionController+Slot.swift:giveUpAttemptStillOut`, `launch`). As the slot is taken, a request still out is
  given up whether or not a caller waits for it (its task is cancelled, an info line, `a session is ending`):
  one still waiting its turn is never sent, and a sign-in the pool answers afterwards is undone
  (`undoLateSignIn`). A request asked for while the slot is held is sent once it is free; the waiters are
  continuations (`heldBySignOut`) resumed as the slot is given back. So `adoptSignIn` never runs between an
  end's last word and `sessionDidEnd()`, whoever signs in (another account, or the same person on the landing
  a sign-out drew), and the pool hears the sign-out before the next sign-in.
- Every last word is followed by the end (`SessionController.swift:settleEndedSession`): the only change of
  `state` an end's last word can meet is `continueAsGuest()` from `.signedOut`. That choice stands (the store
  and the state are left, a debug line, the pool is not told) and observers hear `sessionDidEnd()` all the
  same, so what an observer shut in its last word opens again.
- Sign-out order (`SessionController.swift:signOut(after:)`, `endLocalSession(after:)`): await every observer's
  `sessionWillEnd()` while still signed in; then `sessionStore.clear()`,
  `state = .signedOut`, `sessionDidEnd()` to observers; last `authService.signOut(.userSignedOut(account:))`, whose
  failure is only logged. The account is the ending user's address, read before the session is ended: the store
  is empty by the time the pool is told, and the service pays what that account still owes of a password reset
  by it ([Implementations](./Implementations/EGM.md); 2026-12-24, the third look's must-fix 1). When a
  choice to browse was made during the last word, `endLocalSession()` answers `false` and `signOut()` skips the pool.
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
- Expired session (`SessionController.swift:endExpiredSession`; 2026-12-25, part 2: reached when the pool
  refused to refresh the token, when the pool holds no session for the user, and when the backend refused the
  token the pool had just refreshed, all through `SessionExpiryReporter.onSessionExpired`; its warning reads
  `Session expired for user <id>: no token is to be had for it any more`): with nobody signed in nothing happens (debug line);
  otherwise, inside `holdingSignOutSlot`, `endLocalSession()`, then `AppError.sessionExpired` is reported unless it is
  already the current popup, then `authService.signOut(.unasked)` through the shared `signOutOfPool(_:)` (an expired
  session pays nothing of what its account owes: it cannot ask the pool for anything), whose failure is only
  logged. A report while a sign-out runs is turned away.
- Account deletion (the deletion contract; `SessionController+AccountDeletion.swift:endDeletedSession`): `beginAccountDeletion()` sets
  a stand-down under which `endExpiredSession()` ends nothing and shows no popup (the job's global sign-out makes
  racing 401s expected while the locked sheet is up; the flow owns the end); `cancelAccountDeletion()` lifts it.
  `endDeletedSession()` — the dedicated account-deleted end, run only by the flow's acknowledge tap — gives observers
  `sessionWillEndWithoutNetwork()` instead of the authenticated last word (no device DELETE, no stats flush), then
  clears the store, sets `.signedOut`, tells `sessionDidEnd()` and runs the pool sign-out as
  `.accountDeleted(account:)` (clearing local tokens, and striking what the account owed of a password reset
  without asking the pool: the backend ends a deleted account's sessions itself; refusal only logged); it reports
  nothing to `ErrorCenter` and always lifts the stand-down, with-nobody-signed-in
  included (a debug line). The end settles through the same `settleEndedSession` as a sign-out's. The three methods
  are the `AccountDeletionSession` protocol (2026-11-07), so `DeleteAccountViewModel` never names the concrete controller.
- `performSignIn` (through `adoptSignIn(of:by:)` since 2026-12-24): success reads `state.showsShell` before the
  change, sets `state = .signedIn` and, in the same
  turn, tells observers `sessionDidSignIn(overShell:isNewAccount:)`: `overShell` is what it read (true for a guest
  signing in inside the app, false on the landing; 2026-12-01), `isNewAccount` what
  `takeRegistration(completedBy:)` answered (2026-12-02), and nothing else (the name other players see is the backend
  profile's, `lily/Features/Profile/State`, chosen by the user; nothing is derived or synced here). Every sign-in
  goes through it (a provider's, the email form's, the one after a sign-up or its confirmation); a sign-in that
  fails or needs confirmation tells nobody, and a session the pool restores is told as `sessionDidRestore()`, never
  as a sign-in;
  `AppError.emailNotConfirmed` returns `.confirmationRequired` with no popup; anything else goes through `report`
  (`lily/Core/Auth/SessionController+Attempts.swift:performSignIn`, `lily/Core/Auth/SessionController.swift:adoptSignIn`).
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
  `lily/Core/Auth/SessionController+Attempts.swift:performSignIn`).
- `report` is the one reporter of every step. A cancellation (`AppError.isCancellation`, so a cancelled task
  counts whatever was thrown) is logged at info as `<step> cancelled` and shown nowhere. Otherwise the popup
  receives `AppError.wrapping(error)`, or `fallback` when that is `.unknown`, and the line's level is by what is
  shown: a refusal the form expects (`.invalidCredentials`, `.invalidConfirmationCode`, `.tooManyAttempts`,
  `.network`, `.providerUnavailable`, `.emailTaken`, and every `.recovery` but `.resetFailed`, so also
  `.recovery(.accountDisabled)`, the pool's refusal of a switched-off account at a sign-in or a reset request)
  at warning as `<step> refused: <error>`, anything else at error as `<step> failed: <error>`. Always `.failed`.
  The reset's steps pass `fallback: .recovery(.resetFailed)` (`SessionController+Attempts.swift:report`).
- `confirmSignUp` answers `.confirmedButSignInFailed` when the code was accepted but the sign-in after it did not land
  (that sign-in reported itself, so one popup), `.failed` when the confirmation itself failed. Since 2026-12-24
  (review B 7) a confirm refused as `.recovery(.alreadyConfirmed)` counts as confirmed and goes on to the sign-in:
  it is an earlier confirmation that landed and whose answer was lost
  (`SessionController+EmailConfirmation.swift:confirmSignUp`).
- `resendConfirmationCode` (2026-12-24) answers `.sent`, `.alreadyConfirmed` (the same lost answer met by the
  resend: the popup says the email is confirmed, and the form returns to sign-in) or `.failed`
  (`SessionController+EmailConfirmation.swift:resendConfirmationCode`).
- The password reset (2026-12-23; review findings LG1-01, LT2-19):
  - `requestPasswordReset(email:)` refuses an address `CredentialsValidator.isValidEmail` does not take before
    anything is sent: `AppError.recovery(.emailNeeded)` to the popup, a warning, `false`. Otherwise, holding the
    authentication slot, it asks `authService.resetPassword(email:)` and answers `true` once asked. `true` never
    says the address has an account: the service answers the same for one without
    (`SessionController+PasswordReset.swift:requestPasswordReset`).
  - `confirmPasswordReset(email:code:newPassword:)` holds the slot for the whole of it:
    `authService.confirmResetPassword`, then `performSignIn` with the new password. `.signedIn` when both landed;
    `.resetWithoutSignIn` when the pool took the password and nobody was signed in, because that sign-in failed (it
    reported itself, so one popup) or because the form was gone by then (`Task.isCancelled` after the pool's
    answer: no sign-in is tried, nothing is shown); `.failed` when the pool refused the reset, shown once
    (`SessionController+PasswordReset.swift:confirmPasswordReset`).
  - What each of four things comes to. A second submit while one is out is turned away by the slot with the busy
    answer (`false`, `.failed`) and no popup, before the service. A lost answer (`.network`) is shown as the
    network failure and nothing else changes; no password is tried on a guess: the pool's answer to a repeat
    decides (the same code sets the password if the first did not land; if it did, the code is spent and reads
    `.recovery(.codeExpired)`, and a new code sets the password again). A dismissed form: a failure that arrives
    after it is logged at info as cancelled and shown nowhere, a success signs nobody in. An expired code is
    `.recovery(.codeExpired)` in the popup, the step kept.
  - Failures of these steps go through `report(_:during:fallback:)` with `.recovery(.resetFailed)` as the
    fallback (2026-12-24; the levels are `report`'s, above).
- An address that has an account already (2026-12-24, the owner's decision; it replaces the claim path of
  2026-12-23, which is removed: review B must-fix 1). `signUp` refused as `AppError.emailTaken` reports
  `.emailTaken` once through `report` (a warning line, `Sign-up refused: emailTaken`) and answers
  `.accountExists`; a form gone by then hears nothing and the answer is `.failed`. Nothing else is asked of the
  pool: no confirmation code is resent, nothing is confirmed, no reset is asked, nobody is signed in. The app is
  not told whether the account was ever confirmed and does not ask; the popup's words are true of both
  (`docs/egm/lily/Core/Errors/EGM.md`). An unconfirmed account is removed by the pool's own clean-up (rose) within
  a day; until then its way in is its own password, which leads to its code step (`performSignIn`,
  `.confirmationRequired`), unchanged (`SessionController+EmailConfirmation.swift:signUp`).
- Observers are held weakly (`SessionController.swift:WeakSessionObserver`); dead entries are dropped on every
  `notifyObservers`. `continueAsGuest()` saves `.guest` before setting `state`, and is refused with a
  debug line while a user is signed in (2026-12-02: the landing stays up for an instant after a registration on it,
  and a guest entry then would write the guest choice over the new session)
  (`lily/Core/Auth/SessionController.swift:continueAsGuest`).
- A fresh install starts signed out (2026-12-25, review finding XE-15; the rule and its tests are the
  children's: [`Interfaces/EGM.md`](./Interfaces/EGM.md) for `InstallRecord`,
  [`Implementations/EGM.md`](./Implementations/EGM.md) for `CognitoAuthService.restoreSession()` and
  `UserDefaultsInstallRecord`). For the controller nothing changed: the service answers `nil`, the store reads
  `.signingOut` (signed out) until the pool confirmed, and no observer is told of a restore
  [`lily/Core/Auth/SessionController.swift:SessionController.verifyCachedSession()`];
  `FreshInstallTests.aFreshInstallShowsTheLandingAndRestoresNobody`.

- **2026-12-26.** `payOwedSignOut(of:_:)` notes a device sweep owed by the address whenever the pool took the sign-out
  everywhere, and never when it did not
  [`lily/Core/Auth/Implementations/CognitoAuthService+OwedSignOut.swift:CognitoAuthService.payOwedSignOut(of:_:)`].
  `owedDeviceSweep(of:)` and `settleDeviceSweep(of:endedAt:)` answer only for the user id of the stored
  signed-in session and find its debt by the digest of that session's email. `owedDeviceSweep(of:)` answers the
  time the debt was noted, which is the time the sessions ended and what the sweep sends as its reach, however
  long the debt stands; `settleDeviceSweep(of:endedAt:)` strikes the debt only when it was noted no later than
  the time the landed sweep named, so a sign-out everywhere noted while a sweep was out stays owed. A debt older
  than `AppConfig.Push.deviceRowLifetime` is dropped at the next read; `SessionStore.clear()` leaves the debts
  [`lily/Core/Auth/Implementations/CognitoAuthService+DeviceSweep.swift:CognitoAuthService.owedDeviceSweep(of:)`,
  `lily/Core/Auth/Implementations/CognitoAuthService+DeviceSweep.swift:CognitoAuthService.settleDeviceSweep(of:endedAt:)`].

## Side Effects

- `SessionStore`: `save(.guest)` in `continueAsGuest`, after a guest choice during the restore check and after
  undoing a sign-in that landed late for a guest (`SessionController+Attempts.swift:undoLateSignIn`); `clear()` in
  `endLocalSession` (`SessionController.swift`).
- `ErrorCenter.report(_:)` from `report(_:during:fallback:)`; `ErrorCenter.report(.sessionExpired)` from `endExpiredSession()`;
  since 2026-12-23, for `.recovery(.emailNeeded)`, from `requestPasswordReset(email:)`
  (`SessionController+PasswordReset.swift`); since 2026-12-24 `ErrorCenter.report(.authTimedOut)` or
  `.recovery(.resetUnanswered)` from `release(_:)` (`SessionController+Slot.swift`), once per deadline passed with
  its caller still there.
- Spawned tasks: `restoreCheck` (in `restore()`); the caller's preparation in `endLocalSession(after:)`
  (2026-12-04), spawned only when one is given and awaited before the end settles; since 2026-12-24, per request,
  its own task (`AuthFlight.work`, kept in `flight` until it has ended: it outlives its caller's wait when the
  pool was asked and has not answered, for about two minutes at most on the real pool), and per caller the three
  of `Deadline.within` (the waiter, the timer, the settler), ended with the answer or the deadline
  (2026-12-25, part 2: per caller two tasks of the slot's own, one that waits for the request and one that
  sleeps the deadline, both cancelled when the wait ends; the first lives until the request does).
- Observer callbacks: `sessionWillEnd()` (awaited), `sessionWillEndWithoutNetwork()` (awaited, the account-deleted end
  only), `sessionDidEnd()`, `sessionDidRestore()`, `sessionDidSignIn(overShell:isNewAccount:)`.
- Network through `authService` (`restoreSession`, `signIn`, `signUp`, `confirmSignUp`, `resendConfirmationCode`,
  `signOut`; since 2026-12-23 `resetPassword` and `confirmResetPassword`) only, one request of the form's at a
  time.
- Logging under `.auth`: sign-in started, succeeded (with user id) or needing confirmation, signed out, session
  restored, guest mode, sign-up and confirmation steps (info); session verified (debug); a cached session the pool
  has no session for dropped (warning); `Session expired for user <id>` (warning); busy slots, dropped answers and an
  expiry with nobody signed in (debug); a failed remote sign-out, a refused provider (warning); failed steps (error);
  the deletion stand-down beginning and ending (info), an expiry suppressed during it and a deleted end with nobody
  signed in (debug), `Account deleted for user <id>: the session ended` (info).
  Ids only, never credentials.
- Logging of the reset, the taken address, the deadline and the pause (2026-12-23, reworded 2026-12-24; no line
  carries the address, the code or a password): info `Password reset asked` (once per request the pool took),
  `Password reset confirmed` (once per reset the pool took), `Password reset confirmed, its sign-in did not land:
  the form returns to sign-in`, `Password reset landed after it was given up: nobody is signed in`, `Password
  reset not asked again: the last one was asked for a moment ago, its code stands`, `Email was confirmed already,
  going on to the sign-in`, `Sign-in <via> not started: its attempt was given up`, `Authentication via <kind>
  given up with its form`, `<step> cancelled`, and of the slot `The <step> request is still on its way: waiting
  for its answer, not asking again`, `The <step> request was given up while it waited its turn: never sent`,
  `The <step> request still out is dropped: its step was left`, `Sign-up refused as taken for an address signed
  up here unheard: going on to its sign-in` (the slot's steps are `sign-in`, `sign-up`, `confirmation`,
  `resend`, `reset request` and `new password`: an `AuthRequest` describes itself by its step alone, so what
  was typed cannot reach a line); debug `Ignored a resend: the last code was asked for a moment
  ago`; warning `Password reset not asked: no valid address to mail a code to`, `Authentication via <kind>
  released: no answer within the deadline, the <step> request stays out` (or `was never sent`), `Sign-in landed
  for user <id> after it was given up: signing out again`,
  `The sign-out after a sign-in that landed late failed: <error>`, `<step> refused: <error>`; error `<step>
  failed: <error>`. The steps are `Sign-in via <kind>`, `Sign-up`, `Confirmation`, `Resend`, `Password reset
  request` and `Password reset`. Removed 2026-12-24 with the claim path: `Sign-up found an account that never
  confirmed its address ...`, `Sign-up refused: the address has a confirmed account ...`, `Email confirmed for an
  account signed up before ...`, `Email confirmed after its form was dismissed ...`, `Sign-up refused: the address
  is taken, and whose it is could not be asked ...`, `The form that asked for the reset was dismissed meanwhile`.

- **2026-12-26.** `UserDefaults` under `AppConfig.Storage.Keys.owedDeviceSweeps`: JSON `[digest: Date]`, the key
  removed when empty; an unreadable value is discarded with a warning under `.cache`
  [`lily/Core/Auth/Implementations/UserDefaultsSessionStore.swift:UserDefaultsSessionStore.loadOwedDeviceSweeps()`].

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the suites live under `lilyTests/Auth`; which sign-ins are
  told as a new account's is `SessionObserverTests.aSignInThatCompletesARegistrationIsToldAsANewAccounts`; that a
  sign-out waits for both the last word and the caller's preparation is
  `SessionObserverTests.signOutEndsTheSessionOnceTheLastWordAndTheCallersPreparationAreBothDone`, 2026-12-04: with
  the last word said and the preparation held the state is still signed in, and releasing it ends the session
  with one `sessionDidEnd()`; that a second sign-out while one is in flight is turned away before its
  preparation is `SessionObserverTests.aSignOutTurnedAwayNeverRunsItsPreparation`, 2026-12-04).
- Nobody signs in inside a sign-out: `lilyTests/Auth/SessionControllerSignOutSlotTests.swift` (a sign-in asked
  for during a held last word is sent once the sign-out is over, for the same account and for another, each
  observer hearing the end with nobody signed in and the pool hearing the sign-out first; a request the pool was
  asked earlier signs nobody in when it answers inside the last word; one given up while it waited is never
  sent; a restore answer inside a sign-out is dropped; a choice to browse inside a last word stands and the end
  is still told). Over the mock composition root and the app's own observers:
  `lilyTests/App/AppDependenciesHandOverTests.swift` (the second account finds no cached room, no unread
  mark, no unsent bubble, no list of Home, Explore or Mine and no held invite link of the first, and the shell
  is built anew; the same person signing in again stays signed in and reads their rooms). The loader and the
  disk cache open again, after a sign-in asked for inside a last word and after a choice to browse made
  inside one: `lilyTests/Chat/AttachmentHandOverTests.swift`.
- The slot is held through the pool's part of a sign-out, the stretch a person can act in (the session has
  ended on the device, the landing takes touches): `lilyTests/Auth/SessionControllerPoolSignOutTests.swift`,
  over a `FakeAuthService` whose sign-out is parked at the pool (`holdsSignOut`). A sign-in asked for there is
  sent once the pool has answered, and also once it has refused; a second sign-out is turned away before its
  preparation and lets a waiting request through no sooner; the launch check's answer signs nobody in; the
  email form's sign-in past its deadline is given back with the popup and never sent, and the same tap again
  is sent once the pool has answered; Apple's and Google's the same
  (`aProviderSignInPastTheDeadlineBehindThePoolIsNeverSentAndTheNextTapIs`), while one sent after its turn
  outlasts the deadline and one with nothing ahead sets none. Over the mock composition root on such a pool:
  `AppDependenciesHandOverTests.anotherAccountSigningInWhileThePoolIsBeingToldFindsNothingOfTheFirst`
  (`lilyTests/App/AppDependenciesHandOverTests+Pool.swift`). Each of them fails when `signOut(after:)` tells
  the pool after `holdingSignOutSlot` has returned.
- The slot over the other ends and the other requests: `lilyTests/Auth/SessionControllerSlotEndsTests.swift`.
  A sign-in asked for while the pool is told of an expired session's end or a deleted account's, or inside the
  last word of the end the restore brings, is sent once that end is over; a sign-up, a confirmation, a new
  password and a reset's request still out when a sign-out begins are answered by the pool and sign nobody in;
  a request that wakes into a second sign-out goes on waiting, is given up by it and is never sent.
- Every store of the root at a hand-over: `lilyTests/App/AppDependenciesHandOverTests+Stores.swift` names
  twenty-seven (the chat's, the lists, Mine, the inbox, the profile, the account, the block list, the coaches'
  stores and caches, the packs, Premium with its card and welcome, the interests page, a tournament's page, the
  two invite links, the device registration and the list snapshots as files on disk), fills each for an account
  that registered here, and both hand-over tests find none holding anything when the end has been told and
  none once the second account is in. A push mute is the device's and stays.
- The reset and the taken address (2026-12-23; the taken address rewritten 2026-12-24):
  `lilyTests/Auth/SessionControllerPasswordResetTests.swift` (asking),
  `SessionControllerPasswordResetConfirmTests.swift` (confirming: the sign-in after it, the refusals, the expired
  code, the lost answer both ways, the second submit, the dismissed form) and
  `SessionControllerTakenAddressTests.swift` (one popup and `.accountExists`; nothing else asked of the pool; one
  warning line and none at error; a form that went hears nothing; and, over `MockAuthService`, the taken address,
  a sign-up left at its code refused like any taken one, and its own password leading to its code and in). The
  log lines are pinned by count plus fragment.
- The deadline (2026-12-24): `lilyTests/Auth/SessionControllerDeadlineTests.swift`, on `SessionHarness`, whose
  controller sleeps on a `HeldSleep` (`harness.deadline`) and reads a `DateClock` (`harness.clock`): a sign-in not
  answered in time releases the form with one popup, the slot back and the request still out; every step of the
  form does, the new password with its own popup; an answer in time leaves no timer behind; a provider's own
  sheet has no deadline; a sign-in, a refusal and a reset answered after the deadline still count while the user
  waits; after the step was left (or a guest choice made) the late sign-in is signed out again and signs nobody
  in, a late reset signs nobody in, a late failure raises nothing; leaving drops nothing a caller still waits on;
  a sign-in that lands after its form went is undone and says nothing; a deadline passed for a form that went
  raises no popup (that test left 2026-12-25: a form that went waits for no deadline, below).
- The caller that left and the deadline's own turn (2026-12-25, part 2):
  `lilyTests/Auth/SessionControllerLeftCallerTests.swift`, on `PoolSessionHarness`: a cancelled caller leaves
  the slot free, no deadline held and no popup while its request is still out; the next caller holds the slot,
  waits its turn and signs in after the first one's sign-in was undone (`signIn, signOut, signIn`); a
  provider's caller without a deadline gives the slot back too (`SessionHarness`); a refusal that lands in the
  turn the deadline passes keeps its own popup with nothing logged as unanswered or never sent, and a sign-in
  that lands in it is told to its caller. `SessionControllerPasswordResetConfirmTests
  .aResetThatLandedAfterItsFormWasDismissedSignsNobodyIn` holds that the caller that left hears `.failed`.
- The queue, over the real service (2026-12-24, the third look's must-fix 2 and 3):
  `lilyTests/Auth/SessionControllerRequestQueueTests.swift`, on `PoolSessionHarness` (`SessionController` over
  `CognitoAuthService`, a `FakeCognitoClient` that holds a call and answers it whatever became of its caller,
  and one `InMemorySessionStore`): each of the five steps given up while it waited behind a stalled sign-in
  never reaches the client; nor does a second sign-in, nor a step whose form went; a step that waited and was
  not given up is sent once the call before it ended; a repeat of the sign-in still out joins it and is shown
  its answer; a repeat of any step is not sent again; a repeat with another password is a new request, sent
  after the first is undone, and so is one with a corrected address (2026-12-25); the address retyped in another
  case is the same request; a reset request that
  waited behind its own twin asks for no second mail; no line carries what was typed.
- The owed sign-out through the controller (2026-12-24, the third look's must-fix 1, 5, 7, 8):
  `lilyTests/Auth/SessionControllerOwedSignOutTests.swift`, on `PoolSessionHarness`: the user's sign-out pays
  (`["signOutEverywhere", "signOut"]` at the client, the store cleared before, nothing owed after); a refused
  ending still signs out and stays owed; an account that owes nothing signs out plainly; an expired session
  leaves the debt; a deleted account's is struck without a request; a launch leaves the owing account signed in
  and owing; a sign-in undone leaves a guest choice made meanwhile in the store, leaves the marker when its
  sign-out failed (and the next launch finishes it), and leaves the store empty otherwise.
- The unheard sign-up and the pause per address (2026-12-24, the third look's 6 and 9):
  `SessionControllerTakenAddressTests` (a sign-up repeated after its answer came unheard, or after it was lost
  on its way, leads to its code step with no popup; another password is only wrong; another taken address is
  still the one popup; a sign-up the form heard is not remembered) and `SessionControllerConfirmationTests`
  (`theMailPauseIsEachAddressesOwn`, `aPauseThatHasPassedKeepsNothingOfItsAddress`). The pause in the form is
  walked through its view model (`lilyTests/SignIn/EmailSignInViewModelStepsTests.swift`).
  **The 2026-12-23 suites were not run when written**: the simulator service was down
  (`docs/notes/build-test-and-simulator.md`, 2026-12-23);
  they compile and link for the simulator, and the unit run is owed (run 2026-12-23 after the reboot: green in the hosted run of 5,778 tests).

- **2026-12-26**, under `./scripts/ci.sh unit`: `lilyTests/Auth/CognitoAuthServiceDeviceSweepTests.swift` (9) and
  `UserDefaultsSessionStoreTests.theOwedDeviceSweepsOutliveTheSessionAndStandApartFromTheOwedSignOuts`.
