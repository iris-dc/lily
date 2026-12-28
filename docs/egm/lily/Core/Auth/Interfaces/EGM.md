# Auth Interfaces

Source: `lily/Core/Auth/Interfaces/`

## Overview

The protocols and framework-free value types that `SessionController` (the parent directory) and the rest of the app
depend on for authentication, so `CognitoAuthService` and `MockAuthService` are interchangeable and nothing outside
`Implementations/` imports Amplify. `CognitoClient` is the thin seam over Amplify; `AuthService` is the app-facing
boundary; `AuthTokenProvider`, `SessionExpiryReporter`, `IdentityProvider`, `SessionObserver` and `SessionStore` are the
small roles other layers read the session through. The protocols are main-actor isolated by the target's default; the value types are
`nonisolated` and `Sendable`.

## Interface

- `AuthService` (`lily/Core/Auth/Interfaces/AuthService.swift:AuthService`): `restoreSession() async throws -> AuthSession?`,
  `signIn(with: AuthProvider) async throws -> AuthSession`, `signUp(email:password:) async throws -> SignUpOutcome`,
  `confirmSignUp(email:code:) async throws`, `resendConfirmationCode(email:) async throws`,
  `signOut(_ ending: SessionEnding) async throws` (2026-12-24; `signOut()` before);
  since 2026-12-23 `resetPassword(email:) async throws` and
  `confirmResetPassword(email:code:newPassword:) async throws`.
- `AuthTokenProvider` (`lily/Core/Auth/Interfaces/AuthTokenProvider.swift:AuthTokenProvider`): `accessToken() async -> String?`
  (the REST client's token, `nil` for a guest or when none can be produced) and `freshAccessToken() async -> String?`
  (refreshed at the pool even when still valid; the realtime connection only). Since 2026-12-25:
  `accessToken() async -> AccessToken`, `freshAccessToken() async -> AccessToken` (also asked by the REST client,
  once for a token the backend refused) and `reportTokenRefusedByBackend()`.
- `CognitoClient` (`lily/Core/Auth/Interfaces/CognitoClient.swift:CognitoClient`): `isSignedIn()`, `accessToken()`,
  `freshAccessToken()`, `currentUser() -> CognitoUser`, `fetchEmail() -> String?`,
  `signIn(username:password:) -> CognitoSignInStep`, `signUp(email:password:languageCode:) -> CognitoSignUpStep`,
  `confirmSignUp(email:code:)`, `resendCode(email:languageCode:)`, `signOut()`; all `async throws`. Since
  2026-12-23 also `resetPassword(email:languageCode:)` (the pool's forgot-password, which mails a code to a confirmed
  address, in the language given), `confirmResetPassword(email:code:newPassword:)` and `signOutEverywhere()` (ends
  every session of the signed-in user at the pool, this device's with them; throws unless the pool did).
- `CognitoUser` (`lily/Core/Auth/Interfaces/CognitoClient.swift:CognitoUser`): `nonisolated struct` with `sub` (the id the
  backend reads from the token) and `username` (the pool's own name, a UUID when the pool signs in by email alias).
- `CognitoSignInStep` (`lily/Core/Auth/Interfaces/CognitoClient.swift:CognitoSignInStep`): `.done`, `.confirmationRequired`,
  `.otherStep(String)` (a challenge the app does not handle, named for the log). `CognitoSignUpStep`
  (`CognitoClient.swift:CognitoSignUpStep`): `.done`, `.confirmationRequired`.
- `CognitoClientError` (`lily/Core/Auth/Interfaces/CognitoClient.swift:CognitoClientError`): `nonisolated enum: Error, Hashable,
  Sendable` with `.notAuthorized`, `.userDisabled` (the pool holds the account switched off, by a suspension or
  a deletion under way, and refuses it whatever the password), `.userNotFound`, `.userNotConfirmed`,
  `.usernameExists`, `.invalidPassword`, `.codeMismatch`, `.codeExpired`, `.limitExceeded`, `.invalidParameter`
  (the pool refused a value of the request; what it means depends on the call: a resend is answered so for an
  account that is confirmed already, a reset for one with no confirmed address to mail), `.network`,
  `.sessionExpired`, `.other(String)`.
- `IdentityProvider` (`lily/Core/Auth/Interfaces/IdentityProvider.swift:IdentityProvider`): `var currentUserID: String? { get }`
  (the Cognito `sub`, `nil` for guests); extension `isStillCaller(_ userID: String, orDrop what: String, logger: any Logging) -> Bool`.
- `SessionExpiryReporter` (`lily/Core/Auth/Interfaces/SessionExpiryReporter.swift:SessionExpiryReporter`): `AnyObject`
  protocol with `var onSessionExpired: () -> Void { get set }`.
- `SessionObserver` (`lily/Core/Auth/Interfaces/SessionObserver.swift:SessionObserver`): `AnyObject` protocol with
  `sessionWillEnd() async`, `sessionWillEndWithoutNetwork() async` (the account-deleted end: the backend's deletion
  job erased everything server-side and the tokens are dead, so an observer does only the local part of its last
  word), `sessionDidEnd()`, `sessionDidRestore()` and `sessionDidSignIn(overShell: Bool, isNewAccount: Bool)`
  (2026-12-01: a sign-in landed; `overShell` is whether the user was already inside the app as a guest, rather than
  on the landing; 2026-12-02: `isNewAccount` is whether it is the first sign-in of a registration made in this
  process, rather than one into an account that existed); the
  extension gives `sessionWillEnd`, `sessionDidRestore` and `sessionDidSignIn` empty
  defaults and forwards `sessionWillEndWithoutNetwork` to `sessionWillEnd` (right for an observer whose last word
  never touches the network; the network observers, `PushCoordinator` and `RemoteInteractionRecorder`, override it),
  so `sessionDidEnd` is the one member a conformer must write.
- `AccountDeletionSession` (`lily/Core/Auth/Interfaces/AccountDeletionSession.swift:AccountDeletionSession`):
  `AnyObject` protocol with `beginAccountDeletion()`, `cancelAccountDeletion()`, `endDeletedSession() async` — the
  session side of the delete-account flow (2026-11-07), implemented by `SessionController` in `+AccountDeletion`;
  `DeleteAccountViewModel` depends on it, never on the concrete controller. `endDeletedSession()` is called only by
  the acknowledgment's tap (the relocation contract's teardown order); `begin`/`cancel` bracket the flow.
- `SessionStore` (`lily/Core/Auth/Interfaces/SessionStore.swift:SessionStore`): `load() -> StoredSession?`,
  `save(_ session: StoredSession)`, `clear()`; since 2026-12-24 `loadOwedSignOuts() -> [String: Date]` and
  `saveOwedSignOuts(_ owed: [String: Date])`.
- The model types in these signatures (`AuthSession`, `StoredSession`, `AuthProvider`, `SignUpOutcome`) are described in
  [Models](../Models/EGM.md); the conformers in [Implementations](../Implementations/EGM.md).
- `protocol InstallRecord` (2026-12-25, review finding XE-15): `var isFirstRun: Bool { get }` (true when the
  device can be read and holds no note of an earlier run of this install; false whenever that cannot be told)
  and `func noteRun()` (notes that the install has run; writes nothing while the device cannot be read)
  [`lily/Core/Auth/Interfaces/InstallRecord.swift:InstallRecord`].

- **2026-12-25** (LF-01). `AccountDeletionSession.endExpiredSession() async`
  (`lily/Core/Auth/Interfaces/AccountDeletionSession.swift:AccountDeletionSession`), met by
  `SessionController.endExpiredSession()` as it stood.

## Invariants

- `AuthService.signIn(with:)` throws `AppError.emailNotConfirmed` for an account whose email was never confirmed, so the
  form can offer the code step (`AuthService.swift:AuthService`, the protocol's stated requirement).
- The service's refusals a caller acts on (2026-12-23; the protocol's stated requirements,
  `AuthService.swift:AuthService`): `signUp` throws `AppError.emailTaken` for an address that has an account,
  confirmed or not; `confirmSignUp` and `resendConfirmationCode` throw `AppError.recovery(.alreadyConfirmed)` for an
  account whose address is confirmed, and the resend mails a new code to one that never confirmed it;
  `resetPassword` answers an address without an account, or without a confirmed one, as sent, like one that has
  (2026-12-24: a limit, and an account in a state the pool does not reset, are still refused as themselves; the
  sentence said "the same whether or not the address has an account");
  `confirmResetPassword` sets the new password, tries to end the sessions the account had and signs nobody in
  (2026-12-24: an ending that did not land stays owed and is tried again at the account's next sign-in, where
  `signIn(with:)` ends them on the way, and at the user's own sign-out of it, never at a launch; 2026-12-25: a
  reset whose outcome is unknown, no answer, a spent code, a limit or a failure that cannot be read, owes it
  too), and throws
  `AppError.invalidConfirmationCode`, `.recovery(.codeExpired)` or `.recovery(.passwordNotAccepted)` for what the
  user can put right.
- `signOut(_ ending: SessionEnding)` (2026-12-24): ends the session at the pool; the caller says why and whose
  session it was, because its stored session is gone by then. `.userSignedOut(account:)` pays what that account
  owes, `.accountDeleted(account:)` strikes it without a request, `.unasked` leaves it
  (`AuthService.swift:AuthService`; the three in [Implementations](../Implementations/EGM.md)).
- The owed sign-outs (2026-12-24; `SessionStore.swift:SessionStore`): the accounts whose sessions everywhere are
  still to be ended after a password reset, each by a digest of its address (never the address) with the time
  the ending came to be owed, which is when the request that sets the new password left, not when the pool
  answered it. (2026-12-25: so a mark stands for a reset that may have landed, not only for one that did; an
  address whose new password was sent and never answered is marked too, for up to the 30 days.)
  They are kept beside the session, not in it: `clear()` leaves them, because an
  ending dropped unpaid would leave the old password's sessions alive. Who writes and settles them is in
  [Implementations](../Implementations/EGM.md).
- `AuthTokenProvider.accessToken()` never throws: without a token the request goes out bare and the backend's 401
  becomes `AppError.sessionExpired`; `freshAccessToken()` is for the realtime connection only, the REST client keeps
  `accessToken()`, which refreshes only an expired token (`AuthTokenProvider.swift:AuthTokenProvider`).
  (Superseded 2026-12-25, findings LG1-02 and LG1-03: neither read throws, and each answers an `AccessToken`
  that says why there is no token; a signed-in caller's request is sent only with one, so nothing goes out bare
  for a user. `freshAccessToken()` is asked by the realtime connection and, once per refused token, by the REST
  client; every other read is `accessToken()`. `reportTokenRefusedByBackend()` is the REST client's word that
  the backend refused a token the pool had just refreshed: the conformer reports the session as over, as it
  does a refresh the pool refuses. The client's side is in
  [Networking's implementations](../../Networking/Implementations/EGM.md).)
- `SessionExpiryReporter.onSessionExpired` is fired once per lost session, when the pool refused to refresh the token;
  the composition root decides what ends (`SessionExpiryReporter.swift:SessionExpiryReporter`). (2026-12-25: also
  when the pool holds no session at all for the user, and when the backend refused the token the pool had just
  refreshed; once per lost session all the same.)
- `IdentityProvider.isStillCaller` returns `false` once `currentUserID` differs from the id an answer was requested for:
  after a sign-out or a switch the answer belongs to whoever asked (`IdentityProvider.swift:isStillCaller`).
- `SessionObserver.sessionWillEnd()` runs while the user is still signed in, for a last request on their behalf;
  `sessionWillEndWithoutNetwork()` likewise, but on the account-deleted end, where nothing may go out on the dead
  account's behalf; `sessionDidEnd()` after the state ended; `sessionDidRestore()` and
  `sessionDidSignIn(overShell:isNewAccount:)`
  in the same turn as the state change, so nothing renders the state without them: the first for a user the launch's
  check against the pool signed in, the second for every sign-in the user made, with where it happened (the landing,
  or inside the app as a guest) and whether it completed a registration made here (true only for the sign-in that
  follows a sign-up the pool confirmed itself or the emailed code; a provider's sign-in and the email form's
  sign-in are an account that existed: `lily/Core/Auth/SessionController.swift:performSignIn`). `InterestsPrompt`
  (`lily/Features/Interests/State`) acts on a new account's only, and holds the landing on one made there
  (`SessionObserver.swift:SessionObserver`).
- `SessionStore` is a hint, never the source of truth (`SessionStore.swift:SessionStore`); `CognitoClientError` carries
  none of Amplify's types, so the service and its tests never import them (`CognitoClient.swift:CognitoClientError`).
- `SessionObserver.sessionDidRestore()` since 2026-12-25 is told only of a session an install that ran before
  had no cached user for (a sign-in cut short between the pool's answer and the user's read); a fresh install
  over a keychain that kept the last install's session is told nothing, since that session is ended
  [`lily/Core/Auth/Interfaces/SessionObserver.swift:SessionObserver.sessionDidRestore()`].

- **2026-12-25.** The delete flow calls `endExpiredSession()` only after `cancelAccountDeletion()`: while the flow
  stands, the session's own expiry report still stands down.

## Side Effects

- `IdentityProvider.isStillCaller` logs `"<what> for a previous caller dropped"` at debug under `.cache`
  (`IdentityProvider.swift:isStillCaller`). The protocols themselves perform no I/O.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the suites live under `lilyTests/Auth`).

- **2026-12-26, the low bucket (T3).** `CognitoUser` holds `sub` alone; the pool's user name was read nowhere
  [`lily/Core/Auth/Interfaces/CognitoClient.swift:CognitoUser`]. `CognitoClientError.other` carries a kind, never
  a description (the Implementations contract, this date).
