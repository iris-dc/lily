# SignIn: ViewModels

Source: `lily/Features/SignIn/ViewModels/`

## Overview

Two observable view models for the sign-in sheet. `SignInViewModel` drives the provider buttons and the push into the
email form, owning the in-flight provider sign-in so the options page can cancel it when it disappears (covered by the
email form or gone with its sheet; `SignInOptionsScreen` owns the model since 2026-12-03). `EmailSignInViewModel`
holds the email, password and code fields and the mode (sign in, sign up, confirm; since 2026-12-23 also the
password reset's step; the code step of an address that was signed up before, of the same date, was removed
2026-12-24), validates them, and
submits through the `SessionController`. Neither reports errors or logs: the session does both. Both are main-actor
isolated by the app target's default; `EmailAuthMode` is `nonisolated` data.

Files: `lily/Features/SignIn/ViewModels/SignInViewModel.swift`,
`lily/Features/SignIn/ViewModels/EmailSignInViewModel.swift`.

## Interface

- `[SignInViewModel.swift:SignInViewModel]`: `@Observable final class SignInViewModel`; `var isEmailFormPresented =
  false`; `private(set) var signInTask: Task<Void, Never>?`; `init(session: SessionController)`;
  `var authenticatingProvider: AuthProvider.Kind?` = `session.authenticatingProvider`; `var isBusy: Bool` =
  `authenticatingProvider != nil`; `func signInWithApple()`, `func signInWithGoogle()`, `func presentEmailForm()`,
  `func cancel()`; `private func signIn(with provider: AuthProvider)`.
- `[EmailSignInViewModel.swift:EmailAuthMode]`: `nonisolated enum EmailAuthMode: Hashable, Sendable` with cases
  `signIn`, `signUp`, `confirm`; `var title: String` (`AppBranding.signInSheetTitle` / `signUpSheetTitle` /
  `confirmEmailTitle`), `var submitLabel: String` (`AppBranding.signInAction` / `signUpAction` / `confirmAction`),
  `var toggleLabel: String` (`AppBranding.signUpPrompt` / `signInPrompt` / `backToSignInAction`), `var toggled:
  EmailAuthMode` = `self == .signIn ? .signUp : .signIn`.
- `[EmailSignInViewModel.swift:EmailSignInViewModel]`: `@Observable final class EmailSignInViewModel`; `var email`,
  `var password`, `var code: String` (all `""`); `var mode: EmailAuthMode = .signIn`; `private(set) var isSubmitting`,
  `private(set) var isResending: Bool`; `private(set) var submitTask: Task<Void, Never>?`; `init(session:
  SessionController)`.
- `[EmailSignInViewModel.swift:EmailSignInViewModel.canSubmit]`: `var isBusy: Bool` = `isSubmitting || isResending`;
  `var canSubmit: Bool`; `var subtitle: String` (`AppBranding.confirmEmailSubtitle(email:)` in confirm, else
  `AppBranding.emailSignInSubtitle`); `var passwordHint: String` = `AppBranding.passwordHint(minimumLength:
  AppConfig.Auth.minimumPasswordLength)`.
- `[EmailSignInViewModel.swift:EmailSignInViewModel.submit]`: `func toggleMode()`, `func submit()`, `func resendCode()`,
  `func cancel()`; private `returnToSignIn()`, `trimmedEmail`, `isCodeComplete`, `authenticate() async`,
  `enterConfirmationIfNeeded(_ result: EmailAuthResult)` (renamed `follow(_:for:)` 2026-12-23, below).
- The way back into an account (2026-12-23; review findings LG1-01, XD-18, LG1-04), all in
  `EmailSignInViewModel.swift`:
  - `EmailAuthMode` gains `resetPassword` (the reset's code and a new password): `title`
    `AppBranding.PasswordReset.title`, `submitLabel` `AppBranding.PasswordReset.submitAction`, `toggleLabel`
    `AppBranding.backToSignInAction`; `toggled` sends it to `.signIn`.
  - What a step's page holds, for the form to draw by (`[EmailSignInViewModel.swift:EmailAuthMode]`):
    `asksForEmail` (sign in, sign up), `asksForPassword` (those two and `resetPassword`), `asksForCode` (the two
    code steps, `confirm` and `resetPassword`), `choosesPassword` (sign up and `resetPassword`: the hint shows, the field offers a new password;
    since the screens were drawn the same day the flag decides the field's content type alone, and the rule shows
    under every password field, the sign-in's too, whose submit waits for it as well),
    `offersPasswordReset` (sign in alone: the step that carries "Forgot password?").
  - `EmailSignInViewModel`: `private(set) var isRequestingReset: Bool`; `isBusy` =
    `isSubmitting || isResending || isRequestingReset`; `var passwordPlaceholder: String`
    (`AppBranding.PasswordReset.newPasswordPlaceholder` on the reset step, else
    `AppBranding.passwordFieldPlaceholder`); `func requestPasswordReset()`; `subtitle` reads
    `AppBranding.PasswordReset.subtitle(email:)` on `resetPassword`. Private: `codeEmail`, `stepEmail`,
    `enterCodeStep(_:for:)`, `leaveCodeStep(for:)`, `follow(_ result: EmailAuthResult, for address: String)`.
  - For the screens (2026-12-23, the same day): `[EmailSignInViewModel.swift:EmailSignInViewModel.holdsThePage]`,
    `var holdsThePage: Bool`, and `[EmailSignInViewModel.swift:EmailSignInViewModel.missingCodeHelp]`,
    `var missingCodeHelp: String?` (`AppBranding.PasswordReset.missingCodeHelp` or `nil`).
- 2026-12-24 (the claim path removed; reviews B and C), all in `EmailSignInViewModel.swift`:
  - Removed: `EmailAuthMode.confirmExisting`, `resetFollowsConfirmation`, the two subtitles that went with them
    and the call to `session.confirmExistingAccount`; nothing in this contract describes them any more.
  - `EmailAuthMode` gains `var showsAgreement: Bool` (sign up alone: the step under which the documents it agrees
    to are named; review C 14) and `var mail: AuthMail` (`.passwordReset` on the reset step, else `.confirmation`).
  - `EmailSignInViewModel` gains `var resendFreeAt: Date?`, `var canResend: Bool`, `var resendLabel: String`
    (review B 9); `passwordHint` reads the password typed (review B 3).

## Invariants

- `[SignInViewModel.swift:SignInViewModel.signIn(with:)]`: a new provider sign-in cancels the previous `signInTask`
  before starting; `cancel()` cancels and clears it, so nothing finishes signing in after the sheet is gone.
- `[SignInViewModel.swift:SignInViewModel.isBusy]`: busy state is read from the session
  (`session.authenticatingProvider`), not kept locally.
- `[EmailSignInViewModel.swift:EmailSignInViewModel.canSubmit]`: `false` while `isBusy`; in `.signIn` and `.signUp` it
  requires `CredentialsValidator.isValidEmail(email) && CredentialsValidator.isValidPassword(password)`; in `.confirm`
  it requires `isCodeComplete`, i.e. `code.count == AppConfig.Cognito.confirmationCodeLength && code.allSatisfy(\.isNumber)`.
- `[EmailSignInViewModel.swift:EmailSignInViewModel.submit]`: `guard canSubmit else { return }` (the keyboard's return
  key can reach it with the button disabled); `isSubmitting` is set before the task and reset by `defer` inside it.
- `[EmailSignInViewModel.swift:EmailSignInViewModel.resendCode]`: `guard !isBusy, mode == .confirm else { return }`;
  `isResending` bracketed the same way.
- `[EmailSignInViewModel.swift:EmailSignInViewModel.authenticate]`: the email is sent trimmed (`email.trimmed`), the
  password as typed; `.signIn` → `session.signIn(withEmail: EmailCredentials)`, `.signUp` → `session.signUp(email:
  password:)`, both moving to `.confirm` on `EmailAuthResult.confirmationRequired`; `.confirm` →
  `session.confirmSignUp(email:code:password:)`, returning to `.signIn` (code cleared, email and password kept) on
  `.confirmedButSignInFailed`.
- `[EmailSignInViewModel.swift:EmailSignInViewModel.toggleMode]`: always clears `code`; from `.confirm` the toggle goes
  back to `.signIn` (`toggled`), never to `.signUp`.
- `[EmailSignInViewModel.swift:EmailAuthMode]`: `nonisolated` and `Sendable`; the view models' mutable state is
  main-actor only.
- The reset (2026-12-23):
  - `[EmailSignInViewModel.swift:EmailSignInViewModel.requestPasswordReset]`: `guard !isBusy,
    mode.offersPasswordReset`; asks `session.requestPasswordReset(email:)` for the trimmed address in the email
    field, `isRequestingReset` bracketing the task; on `true` the password tried so far is cleared (the field is
    the new password's from there) and the reset step is entered for that address; on `false` nothing changes (the
    session showed why, an address that is no address included: the action is never disabled for want of one).
  - `[EmailSignInViewModel.swift:EmailSignInViewModel.canSubmit]`: `resetPassword` requires `isCodeComplete &&
    CredentialsValidator.isValidPassword(password)`, the rule sign-up holds a password to.
  - `[EmailSignInViewModel.swift:EmailSignInViewModel.authenticate]`: a sign-up answered `.accountExists` returns
    to `.signIn` with email and password kept (the session's popup said the address has an account);
    `resetPassword` → `session.confirmPasswordReset(email:code:newPassword:)`, returning to `.signIn` (code
    cleared, the new password kept) on `.resetWithoutSignIn`, staying with its fields on `.failed`.
  - `[EmailSignInViewModel.swift:EmailSignInViewModel.resendCode]`: `guard canResend, mode.asksForCode`; on
    `resetPassword` it asks `session.requestPasswordReset(email:)`, on `confirm`
    `session.resendConfirmationCode(email:)`.
  - A code step keeps the address it was entered with (`codeEmail`, set by `enterCodeStep(_:for:)`, dropped by
    `leaveCodeStep(for:)`): its calls and its subtitle read `stepEmail`, which is that address on a code step
    (the email field when the mode was set from outside) and the trimmed email field otherwise. This holds for
    `.confirm` too since this date. `enterCodeStep` clears `code`, so the reset's code is never the
    confirmation's.
  - `[EmailSignInViewModel.swift:EmailSignInViewModel.holdsThePage]`: `isBusy && mode.asksForCode`. While a
    submit or a resend is out on either code step the page lets nobody leave (the view refuses the
    swipe and disables its back button and "Back to sign in"): the pool's answer changes the account whatever
    becomes of the form. `false` through a credential step's calls, the request for a reset included, which is
    still the sign-in step's.
  - `[EmailSignInViewModel.swift:EmailSignInViewModel.missingCodeHelp]`: not `nil` exactly when `mode ==
    .resetPassword`: the reset step says what to do when no code comes (the pool mails one only to a confirmed
    address and answers "sent" for every other).
- 2026-12-24, the claim path removed and the reviews' fixes:
  - `[EmailSignInViewModel.swift:EmailSignInViewModel.follow]`: a sign-up answered `.accountExists` returns to
    `.signIn` with email and password kept (the session's one popup said the address has an account, in words true
    of a confirmed account and of one never confirmed); `.confirmationRequired` enters `.confirm`. There is no
    other answer to follow.
  - `[EmailSignInViewModel.swift:EmailSignInViewModel.toggleMode]`: from `resetPassword` it clears `password` as
    well as the code (review C 7): a new password typed there and never set is no account's, and the sign-in step
    must not offer it. `returnToSignIn()` after `.resetWithoutSignIn` keeps it, the pool having taken it; the way
    back from `.confirm` keeps the password the sign-up was made with.
  - `[EmailSignInViewModel.swift:EmailSignInViewModel.resendFreeAt]`: on a code step,
    `session.nextMailDate(mode.mail, to: stepEmail)`, the moment the step's code may be asked for again, `nil`
    when it may now; `canResend` is `!isBusy && resendFreeAt == nil`; `resendLabel` is
    `AppBranding.resendCodeAction`, or `resendCodeAction(inSeconds:)` with
    `session.secondsBeforeNextMail` while the pause runs. The pause is the session's
    (`docs/egm/lily/Core/Auth/EGM.md`), so it outlives the form.
  - `[EmailSignInViewModel.swift:EmailSignInViewModel.resendCode]`: `guard canResend, mode.asksForCode`; on the
    confirmation's step a resend answered `.alreadyConfirmed` returns to `.signIn` with the fields kept (review B
    7: an earlier confirmation landed, the popup said so, one tap on Sign in finishes).
  - `[EmailSignInViewModel.swift:EmailSignInViewModel.requestPasswordReset]`: unchanged here; within the pause
    the session asks the pool for nothing and answers `true`, so the step opens on the code already mailed, its
    resend held.
  - `[EmailSignInViewModel.swift:EmailSignInViewModel.passwordHint]`: by `CredentialsValidator.passwordFault(in:
    password)`: `AppBranding.passwordEdgeSpaceHint` for white space at an end,
    `passwordTooLongHint(maximumLength:)` for one over the pool's longest, else the length's line; so a submit the
    rule disables always says why.
  - The deadline is the session's: a call not answered in time ends `isBusy` (and with it `holdsThePage`) when
    `authenticating` gives the slot back, 20 s after the tap, with the session's popup ("Taking longer than
    usual"). The request stays out (`docs/egm/lily/Core/Auth/EGM.md`, the slot): the same submit again joins it
    and is shown its answer; a late sign-in still signs in while the user stays on the step; `toggleMode()` and
    `cancel()` drop its answer.
  - Leaving a step, or changing what it holds, drops the request (2026-12-25, part 2 of the 2026-12-22 review's
    fixes; the final look's should-fix 4). `[EmailSignInViewModel.swift:EmailSignInViewModel.toggleMode]` calls
    `cancel()` first: a submit, a resend or a "Forgot password?" still waited for is cancelled, which gives the
    session's slot back at once and drops the request's answer (before, a request the form still waited for
    was left out and undropped, and a sign-in could land on the sign-up step a minute later).
    `email`, `password` and `code` each call `session.dropUnansweredAttempt()` from `didSet` when the value
    differs from the one before (`[EmailSignInViewModel.swift:EmailSignInViewModel.fieldChanged]`): once the
    form was released at its deadline, the request still out answers for what stood there before. A field
    written with the value it holds drops nothing; a request the form still waits for is kept (the session's
    rule). An answer to a submit that was given up moves the form nowhere: `follow`, the two returns to sign-in
    after a code step and the opening of the reset step all stand down when their task is cancelled.

## Side Effects

- `[SignInViewModel.swift:SignInViewModel.signIn(with:)]`: spawns `Task { await session.signIn(with: provider) }` and
  keeps it in `signInTask`.
- `[EmailSignInViewModel.swift:EmailSignInViewModel.submit]`, `[EmailSignInViewModel.swift:EmailSignInViewModel.resendCode]`:
  spawn a `Task` kept in `submitTask` that calls `session.signIn(withEmail:)`, `session.signUp(email:password:)`,
  `session.confirmSignUp(email:code:password:)` or `session.resendConfirmationCode(email:)` (Cognito through the
  session); since 2026-12-23 also `session.confirmPasswordReset(email:code:newPassword:)` and, from `resendCode`
  and `requestPasswordReset`, `session.requestPasswordReset(email:)`.
- `[EmailSignInViewModel.swift:EmailSignInViewModel.toggleMode]` and
  `[EmailSignInViewModel.swift:EmailSignInViewModel.cancel]` call `session.dropUnansweredAttempt()`: a request
  the form was released from at its deadline, still on its way, has its answer dropped once its step is left or
  the form goes away. (2026-12-25: `toggleMode()` reaches it through `cancel()`, which cancels `submitTask`
  first; the three fields' `didSet` call it too.)
- No logging, disk, `UserDefaults` or direct `ErrorCenter` calls; the session reports failures to the popup.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites are
  `lilyTests/SignIn/SignInViewModelsTests.swift` and `lilyTests/SignIn/EmailSignInViewModelConfirmReturnTests.swift`;
  the reset's steps are `lilyTests/SignIn/EmailSignInViewModelResetTests.swift`, the existing account's and what
  each step holds `lilyTests/SignIn/EmailSignInViewModelExistingAccountTests.swift`, both 2026-12-23 and not yet run
  when written: the simulator service was down, `docs/notes/build-test-and-simulator.md`, same date).
  2026-12-24: `EmailSignInViewModelExistingAccountTests.swift` is deleted with the claim path; in its place
  `lilyTests/SignIn/EmailSignInViewModelStepsTests.swift` (the taken address back on sign-in with one popup; the
  pause: held and counted, free after it, "Forgot password?" within it opening the step without a second mail,
  one address's and one mail's own, none after a failed resend; a resend and a code for an account confirmed
  already; the new password dropped on the way back and the sign-up's kept; the rule line by the password typed;
  what each step holds). `EmailSignInViewModelPageTests.swift` holds the deadline: a code step not answered in
  time is released with `.recovery(.resetUnanswered)` and its fields kept; an answer after it still signs in a
  user who stayed on the step; a second submit while the request is out joins it (the code is sent once); after
  `toggleMode()` or `cancel()` the answer moves nothing and signs nobody in.
  2026-12-25 (part 2): `lilyTests/SignIn/EmailSignInViewModelLeftStepTests.swift`, the form over the real
  session and service with a scripted pool (`PoolSessionHarness`): the step switched while the form waits (the
  form free at once, the slot and its deadline given back, the late sign-in undone, `signIn, signOut` at the
  pool), the step switched while a reset is asked (no code step opened, the password kept), the address, the
  password or the code changed after the release (the request dropped; the confirmation's sign-in never
  starts), a change while the form still waits and a field written with what it holds (nothing dropped).
- The screens were drawn the same day as the view model's steps (2026-12-23): [Views](../Views/EGM.md).
  `holdsThePage`, `missingCodeHelp` and the subtitles' wording are held by
  `lilyTests/SignIn/EmailSignInViewModelPageTests.swift`, in the `EmailSignInViewModelTests` suite.

- **2026-12-26, the low bucket (T3).** A sign-in refused as unconfirmed enters the code step and asks the pool for
  a new code once (`session.resendConfirmationCode`, which keeps the pause after a mail); an account confirmed
  meanwhile returns to sign-in. The form is busy for that request
  [`lily/Features/SignIn/ViewModels/EmailSignInViewModel.swift:EmailSignInViewModel.mailFreshCode(to:)`]. Tests
  (unrun): `EmailSignInViewModelTests.anUnconfirmedSignInAsksForAFreshCode`,
  `.anUnconfirmedSignInOfAnAccountConfirmedMeanwhileReturnsToSignIn`.
