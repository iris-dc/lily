# Auth Models

Source: `lily/Core/Auth/Models/`

## Overview

Framework-free value types for the session: who is signed in, how they authenticate, what survives a relaunch, and the
outcomes `SessionController` answers to the sign-in form. All are `nonisolated`, `Hashable` and `Sendable`; the persisted
ones are `Codable`. No tokens live here: Cognito's stay in Amplify's keychain (2026-12-25: `AccessToken` carries one
from the token read to the request that sends it, and is never stored or described).

## Interface

- `AuthUser` (`lily/Core/Auth/Models/AuthUser.swift:AuthUser`): `Codable, Hashable, Identifiable, Sendable`; `id: String`
  (the Cognito `sub`) and `email: String?`, nothing else: the name other players see is the backend profile's
  (`ProfileStore`, `lily/Features/Profile/State`), chosen by the user, never derived from the email.
- `AuthSession` (`lily/Core/Auth/Models/AuthSession.swift:AuthSession`): `Codable` struct wrapping `user: AuthUser`.
- `StoredSession` (`lily/Core/Auth/Models/AuthSession.swift:StoredSession`): `Codable` enum `.guest`,
  `.signedIn(AuthSession)`, `.signingOut`.
- `EmailCredentials` (`lily/Core/Auth/Models/AuthProvider.swift:EmailCredentials`): `email`, `password`.
- `AuthProvider` (`lily/Core/Auth/Models/AuthProvider.swift:AuthProvider`): `.apple`, `.google`, `.email(EmailCredentials)`;
  nested `Kind: String, Sendable` (`apple`, `google`, `email`) with `displayName` (`"Apple"`, `"Google"`,
  `localized("Email")`); `var kind: Kind`.
- `SessionState` (`lily/Core/Auth/Models/SessionState.swift:SessionState`): `.signedOut`, `.guest`, `.signedIn(AuthUser)`;
  `user: AuthUser?`, `isSignedIn: Bool`, `showsShell: Bool`.
- `SignUpOutcome` (`lily/Core/Auth/Models/SignUpOutcome.swift:SignUpOutcome`): `.signedUp`, `.confirmationRequired`.
- `EmailAuthResult` (`lily/Core/Auth/Models/EmailAuthResult.swift:EmailAuthResult`): `.signedIn`, `.confirmationRequired`, `.failed`;
  since 2026-12-23 `.accountExists`, a sign-up's answer alone (`.unconfirmedAccountExists`, of the same date, was
  removed 2026-12-24 with the claim path).
- `PasswordResetOutcome` (`lily/Core/Auth/Models/PasswordResetOutcome.swift:PasswordResetOutcome`, 2026-12-23):
  `.signedIn`, `.resetWithoutSignIn`, `.failed`.
- `ConfirmOutcome` (`lily/Core/Auth/Models/ConfirmOutcome.swift:ConfirmOutcome`): `.signedIn`, `.confirmedButSignInFailed`, `.failed`.
- `CodeResendOutcome` (`lily/Core/Auth/Models/CodeResendOutcome.swift:CodeResendOutcome`, 2026-12-24): `.sent`,
  `.alreadyConfirmed`, `.failed`.
- `AuthMail` (`lily/Core/Auth/Models/AuthMail.swift:AuthMail`, 2026-12-24): `.confirmation`, `.passwordReset`;
  `SentAuthMail` (`AuthMail.swift:SentAuthMail`): `Hashable`; `kind: AuthMail`, `address: String` (as the pool
  reads it: trimmed, lower-cased): a mail the pool was asked for, the key under which the session keeps when.
- `AuthRequest` (`lily/Core/Auth/Models/AuthRequest.swift:AuthRequest`, 2026-12-24): `nonisolated struct`,
  `Hashable, Sendable, CustomStringConvertible`; `step: Step` (`signIn`, `signUp`, `confirmation`, `resend`,
  `resetRequest`, `newPassword`; raw values are the words a log line uses), `provider: AuthProvider.Kind`, and
  privately what was typed; built by `signIn(_: AuthProvider)`, `signUp(_: EmailCredentials)`,
  `confirmation(_: EmailCredentials, code:)`, `resend(email:)`, `resetRequest(email:)`,
  `newPassword(_: EmailCredentials, code:)`; `var unansweredError: AppError`.
  `AuthFlight` (`AuthRequest.swift:AuthFlight`): `id: UUID`, `request: AuthRequest`,
  `work: Task<any Sendable, Never>`.
- `SessionEnding` (`lily/Core/Auth/Models/SessionEnding.swift:SessionEnding`, 2026-12-24): `Hashable, Sendable`;
  `.userSignedOut(account: String?)`, `.accountDeleted(account: String?)`, `.unasked`.
- `SignOutVerdict` (`lily/Core/Auth/Models/SignOutVerdict.swift:SignOutVerdict`, 2026-12-24): `Equatable, Sendable`;
  `.complete`, `.partial(globalRefusal: CognitoClientError?)`, `.failed(CognitoClientError)`, `.unreadable`;
  `failure(everywhere: Bool) -> CognitoClientError?`.
- `AccessToken` (`lily/Core/Auth/Models/AccessToken.swift:AccessToken`, 2026-12-25): `nonisolated enum`,
  `Hashable, Sendable, CustomStringConvertible`; `.token(String)`, `.unavailable`, `.noSession`;
  `value: String?`; `description: String`.

## Invariants

- A session stored before the name moved to the backend profile still carries a `displayName` key, which `AuthUser`'s
  synthesized decoder ignores, so the cached sign-in survives the change (`AuthUser.swift:AuthUser`).
- `SessionState.isSignedIn` is true only for `.signedIn`, the one state that may ask for user-scoped content or write;
  `showsShell` is true for `.guest` and `.signedIn`, false for `.signedOut` (`SessionState.swift:SessionState`).
- `StoredSession.signingOut` marks a sign-out the pool has not confirmed: saved before Amplify is asked, cleared once
  it answered, so a process killed in between finishes the sign-out on the next launch (`AuthSession.swift:StoredSession`).
- `AuthProvider.Kind` is the credential-free identity of a provider, safe to log and display; `EmailCredentials`, which
  holds the password, is not (`AuthProvider.swift:Kind`).
- `EmailAuthResult.confirmationRequired` is not a failure and shows no popup (the form switches to the code step);
  `ConfirmOutcome.confirmedButSignInFailed` means the pool accepted the code and only the sign-in after it failed, so a
  second confirm (refused by Cognito as not authorized) is never offered (`EmailAuthResult.swift`, `ConfirmOutcome.swift`;
  enforced in [the parent](../EGM.md)).
- `EmailAuthResult.accountExists` (2026-12-23, reworded 2026-12-24): the address has an account already,
  confirmed or not (the app is not told which and does not ask); the popup said so and the form returns to
  sign-in, where the password can be reset (`EmailAuthResult.swift`).
- `CodeResendOutcome.alreadyConfirmed` (2026-12-24): nothing is left to confirm, because an earlier confirmation
  landed and its answer was lost; the popup said so and the form returns to sign-in with its fields kept
  (`CodeResendOutcome.swift`). `AuthMail` tells the two mails the pool sends for the form apart, because each has
  its own pause (`AppConfig.Auth.mailPause`; [the parent](../EGM.md)).
- `AuthRequest` (2026-12-24): two requests are equal exactly when their step, their provider and everything
  typed for them are, the address compared as the pool reads it (trimmed, lower-cased) and a password or a code
  as typed; a provider other than email has nothing typed. `description` is the step alone, so a request put
  into a log line cannot carry an address, a password or a code. `unansweredError` is
  `.recovery(.resetUnanswered)` for `newPassword` and `.authTimedOut` for every other step
  (`AuthRequest.swift`; what the session does with a request is in [the parent](../EGM.md)).
- `SessionEnding` (2026-12-24): why a session ends at the pool. `account` is the address of the user whose
  session it was, named by the caller because the stored session is gone by then; `nil` when unknown, which
  settles nothing (`SessionEnding.swift`; what each case does to an owed sign-out everywhere is in
  [Implementations](../Implementations/EGM.md)).
- `SignOutVerdict.failure(everywhere:)` (2026-12-24; review B 5): `.failed(error)` is `error` either way;
  `.partial(globalRefusal: refusal?)` is `refusal` for a sign-out everywhere and no failure for a sign-out of this
  device (the session on the device ended either way); `.partial(globalRefusal: nil)` and `.complete` are no
  failure; `.unreadable` (a result that is not Cognito's) is `.other("The sign-out's result could not be read")`
  for a sign-out everywhere, because it is no proof that every session ended, and no failure otherwise
  (`SignOutVerdict.swift`; built from Amplify's result in [Implementations](../Implementations/EGM.md)).
- `PasswordResetOutcome.resetWithoutSignIn`: the pool took the new password (the code
  is spent, a second submit would be refused) and nobody was signed in, because the sign-in after it failed and
  showed its popup or the form was gone; the form returns to sign-in with the new password kept
  (`PasswordResetOutcome.swift`; enforced in [the parent](../EGM.md)). (2026-12-25: a form that went away while
  the request was out is no longer told this outcome; its caller hears `.failed` at once, see the parent.)
- `AccessToken` (2026-12-25): what a token read answers. `.token` is the token to send; `.unavailable` says the
  pool could not be asked or did not answer as itself (no route to it, a limit, a fault of its own or of
  Amplify's), which says nothing of the session; `.noSession` says the pool holds no session it will give a token
  for (nobody is signed in there, or it refused to refresh), which for a signed-in user is the session's end.
  `value` is the token or `nil`. `description` never holds the token (`"a token"`, `"unavailable"`,
  `"no session"`), so an answer written into a log line or a test failure gives nothing away
  (`AccessToken.swift:AccessToken`; who answers which in [Implementations](../Implementations/EGM.md)).

## Side Effects

- `AuthProvider.Kind.displayName` reads copy through `localized(_:)` (`lily/Core/Localization/Localized.swift`). No other I/O.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the suites live under `lilyTests/Auth`).
