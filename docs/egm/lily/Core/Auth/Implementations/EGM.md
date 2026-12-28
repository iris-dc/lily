# Auth Implementations

Source: `lily/Core/Auth/Implementations/`

## Overview

The concrete types behind the Auth interfaces. `AmplifyCognitoClient` is the only file in the app that sees Amplify's
types; `CognitoAuthService` turns the pool's answers into `AppError`s and keeps the signed-in user in the `SessionStore`;
`UserDefaultsSessionStore` is that store; `MockAuthService` stands in for Cognito in previews, UI tests and the
simulator; `SessionIdentityProvider` answers who the app acts for; `JWTClaims` reads `exp` off a token;
`AmplifyConfigurationBuilder` builds the plug-in JSON from `AppConfig.Cognito` instead of a generated
`amplifyconfiguration.json`. The classes are main-actor isolated by the target's default; the enums are `nonisolated`.

## Interface

- `AmplifyCognitoClient: CognitoClient` (`lily/Core/Auth/Implementations/AmplifyCognitoClient.swift:AmplifyCognitoClient`):
  `init(logger: any Logging)`; every protocol member first awaits `ready()` (one shared static `Task` that adds
  `AWSCognitoAuthPlugin` and calls `Amplify.configure`), then runs the Amplify call inside `mapped` (every member but
  `signOut()`, which maps only a `.failed` result through `CognitoClientError`), which rethrows as
  `CognitoClientError`. `freshAccessToken()` passes `AuthFetchSessionRequest.Options(forceRefresh: true)`.
  Since 2026-12-23: `resetPassword(email:languageCode:)`, `confirmResetPassword(email:code:newPassword:)`,
  `signOutEverywhere()`; internal statics `step(of: AuthSignInStep) -> CognitoSignInStep` (was private) and
  `failure(of: AWSCognitoSignOutResult?, everywhere: Bool) -> CognitoClientError?`; and the table between Amplify's
  errors and the app's is `CognitoClientError.init(amplify: any Error)` in a `nonisolated extension` of the same
  file (a `private extension` with `init(_:)` before), so a test reaches each of its rows.
- `AmplifyConfigurationBuilder` (`lily/Core/Auth/Implementations/AmplifyConfigurationBuilder.swift:AmplifyConfigurationBuilder`):
  `pluginKey = "awsCognitoAuthPlugin"`, `authenticationFlow = "USER_SRP_AUTH"`,
  `cognitoPluginJSON(userPoolId:appClientId:region:) throws -> Data` (defaults from `AppConfig.Cognito`; keys
  `CognitoUserPool.Default` and `Auth.Default.authenticationFlowType`, sorted).
- `CognitoAuthService: AuthService, AuthTokenProvider, SessionExpiryReporter` (`lily/Core/Auth/Implementations/CognitoAuthService.swift:CognitoAuthService`):
  `init(client: any CognitoClient, store: any SessionStore, languageCode: @escaping () -> String, logger: any Logging, now: @escaping () -> Date = Date.init)` (`languageCode` is the app's language, required; `now`, 2026-12-24, dates an owed sign-out everywhere);
  `var onSessionExpired: () -> Void = {}`. Since 2026-12-24 in three files: the service
  (`CognitoAuthService.swift`), the ending of earlier sessions a reset owes
  (`CognitoAuthService+OwedSignOut.swift`: `endEarlierSessions(email:password:)`,
  `@discardableResult payOwedSignOut(of:_:) async -> Bool`, `settleOwedSignOut(at ending: SessionEnding) async`,
  `owesSignOutEverywhere(_:) -> Bool`, `signOutEverywhereOwedSince(_:) -> Date?`,
  `noteSignOutEverywhereOwed(by:)`, `restoreSignOutEverywhereOwed(by:since:)`), and what the pool's refusals mean per call
  (`CognitoClientError+AppError.swift`, a `nonisolated extension CognitoClientError`: `appError`, `signUpError`,
  `confirmationError`, `resendError`, `confirmResetError`, `passwordResetError`, and since 2026-12-25
  `provesNoPasswordWasSet: Bool`; they were a `private extension`
  of the service's file). `client`, `store`, `logger`, `now`, `mapped(as:_:)` and `signOutOfPool(after:)` are
  internal for the second file. Since 2026-12-25 (part 2) a fourth file, `CognitoAuthService+Token.swift`, holds
  the conformance to `AuthTokenProvider`: `accessToken() async -> AccessToken`,
  `freshAccessToken() async -> AccessToken`, `reportTokenRefusedByBackend()`; `hasReportedExpiry` is internal
  for it.
- `JWTClaims` (`lily/Core/Auth/Implementations/JWTClaims.swift:JWTClaims`): `static expiration(of token: String) -> Date?`
  (second segment base64url-decoded, its `exp` claim; `nil` when the token is not a JWT with one).
- `MockAuthBehavior` (`lily/Core/Auth/Implementations/MockAuthService.swift:MockAuthBehavior`): `.succeed`, `.fail(AppError)`,
  `.requireConfirmation(code: String)`. `MockAuthService: AuthService` (`MockAuthService.swift:MockAuthService`):
  `init(behavior: MockAuthBehavior = .succeed, delay: Duration = AppConfig.Auth.mockSignInDelay, store: any SessionStore, userIDOverride: String? = nil, sleep: @escaping Sleep = systemSleep)`.
  `MockUsers` (`MockAuthService.swift:MockUsers`): `user(for: AuthProvider) -> AuthUser`, `user(withID:) -> AuthUser`.
  Since 2026-12-23 the mock implements `resetPassword(email:)` and `confirmResetPassword(email:code:newPassword:)`
  and knows the address `AppConfig.Auth.mockTakenEmail` (`lily/Config/AppConfig+MockAuth.swift`;
  `mockUnconfirmedEmail` was removed 2026-12-24 with the claim path).
- `SessionIdentityProvider: IdentityProvider` (`lily/Core/Auth/Implementations/SessionIdentityProvider.swift:SessionIdentityProvider`):
  `weak var session: SessionController?`; `currentUserID` is `session?.state.user?.id` (linked by the composition root
  after the API client is built).
- `UserDefaultsSessionStore: SessionStore` (`lily/Core/Auth/Implementations/UserDefaultsSessionStore.swift:UserDefaultsSessionStore`):
  `init(defaults: UserDefaults = .standard, logger: any Logging)`; JSON-encodes `StoredSession` under
  `AppConfig.Storage.Keys.storedSession` and, since 2026-12-24, the owed sign-outs (`[String: Date]`, a digest of
  an address to the time) under `AppConfig.Storage.Keys.owedSignOuts`.
- `final class UserDefaultsInstallRecord: InstallRecord` (2026-12-25): `init(defaults: UserDefaults, isProtectedDataAvailable: @escaping () -> Bool, logger: any Logging)`;
  the note is the Bool under `AppConfig.Storage.Keys.installHasRun`
  [`lily/Core/Auth/Implementations/UserDefaultsInstallRecord.swift:UserDefaultsInstallRecord`].
- `CognitoAuthService.init` since 2026-12-25 takes `install: any InstallRecord` after `store`, stored as
  `let install` [`lily/Core/Auth/Implementations/CognitoAuthService.swift:CognitoAuthService`].

## Invariants

- Amplify is configured once per process: `AmplifyCognitoClient.ready()` creates the static `configuring` task on the
  first call, never at construction (the composition root builds the client in unit tests too, where nothing may reach
  Amplify); a configuration failure surfaces as `CognitoClientError.other("Amplify configuration failed: ...")`.
- `AmplifyCognitoClient.signIn` signs a stale Amplify session out first (Amplify answers `invalidState` otherwise);
  `step(of:)` puts only the case name of an unhandled `AuthSignInStep` into `.otherStep`, never its associated values
  (the code's delivery destination). `signOut()` throws only on `.failed`; `.partial` is accepted and logged.
- The table between Amplify's errors and the app's
  (`AmplifyCognitoClient.swift:CognitoClientError.init(amplify:)`): an `AuthError.notAuthorized` whose
  description holds `AppConfig.Cognito.disabledAccountMark` is `.userDisabled` (the pool refuses a switched-off
  account under the same error as a wrong password; the description is compared, never kept or logged), any
  other `AuthError.notAuthorized` is `.notAuthorized`; `.sessionExpired` and `.signedOut` are `.sessionExpired`;
  a `URLError` anywhere is `.network`; `AWSCognitoAuthError` `userNotFound`, `userNotConfirmed`,
  `usernameExists`/`aliasExists`, `invalidPassword`, `invalidParameter`, `codeMismatch`, `codeExpired`,
  `limitExceeded`, `limitExceededException`, `requestLimitExceeded` and `failedAttemptsLimitExceeded` (all four
  `limitExceeded`) and `network` are their namesakes; a request the pool's web ACL refused is `.limitExceeded`;
  what no row names is `.other(kind)`, so the pool's own text, which can quote the value it refused, reaches no
  log. The pool conditions are named by a private static `named(_:)`, `nil` for the rest.
- `signOut()` and `signOutEverywhere()` share one private
  `signOut(everywhere:)`, which passes `AuthSignOutRequest.Options(globalSignOut:)` and reads the result through
  `failure(of:everywhere:)`: `.failed` is the mapped error either way; a `.partial` is no failure for a sign-out of
  this device (logged `Cognito sign-out completed locally only`), and for a sign-out everywhere it is the mapped
  error of its `globalSignOutError` when it carries one (the pool did not end the sessions) and no failure when it
  does not (only the device's own token was left unrevoked, which the pool's sign-out had ended already).
- `AmplifyCognitoClient.resetPassword` sends the client metadata `[AppConfig.Cognito.localeMetadataKey:
  languageCode]` through `AWSAuthResetPasswordOptions(metadata:)`, as the sign-up and the resend do, so the pool's
  Custom Message trigger mails the reset's code in the app's language; `confirmResetPassword` sends none
  (`AmplifyCognitoClient.swift`).
- `CognitoAuthService` and the reset (2026-12-23; `CognitoAuthService.swift`):
  - `mapped(as:_:)` takes what the pool's refusals mean on the call, `\.appError` by default. `confirmSignUp` reads
    them through `confirmationError` (`.notAuthorized` is `AppError.recovery(.alreadyConfirmed)`, the rest the
    shared table), `resendConfirmationCode` through `resendError` (`.invalidParameter` is
    `.recovery(.alreadyConfirmed)`, the rest the shared table), the two reset calls through `passwordResetError`.
  - `passwordResetError`: `.codeMismatch` and `.userNotFound` to `.invalidConfirmationCode` (an address without an
    account reads as a code that did not match, as the pool itself answers it under
    `preventUserExistenceErrors`); `.codeExpired` to `.recovery(.codeExpired)`; `.invalidPassword` to
    `.recovery(.passwordNotAccepted)`; `.limitExceeded` to `.tooManyAttempts`; `.network` unchanged; everything
    else (`.notAuthorized`, `.userNotConfirmed`, `.usernameExists`, `.invalidParameter`, `.sessionExpired`,
    `.other`) to `.recovery(.resetFailed)`.
  - `resetPassword(email:)` answers normally when the client throws `.userNotFound` or `.invalidParameter` (info
    `Password reset asked of an address the pool mails no code to; answered as sent`): the pool answers "sent"
    for an address without an account, or without a confirmed one, while `preventUserExistenceErrors` is on, and
    this keeps the answer the same should it ever name them, so the call tells nobody which addresses are
    registered.
  - `confirmResetPassword(email:code:newPassword:)` first sets the password
    (`client.confirmResetPassword`, a refusal thrown and nothing more done), then `endEarlierSessions`: the pool
    keeps the refresh tokens it issued before a reset, so it signs in once with the new password
    (`client.signIn`) and signs out everywhere (`client.signOutEverywhere`), which ends every earlier session and
    leaves nobody signed in on the device; the store is not touched and the caller's own sign-in follows. It
    never throws: the password is set either way. Success logs info `Earlier sessions ended after the password
    reset`; a sign-in that failed or stopped at another step, or a sign-out the pool refused, logs warning
    `Earlier sessions not ended after the password reset: ...` and, when something threw, is followed by the
    compensating `signOutOfPool(after:)` so the pool holds no session the app knows nothing of. An access token
    issued before the reset stays good until it expires (the pool's token lifetime); only the refresh tokens end.
- What the pool's refusals mean to the app (`CognitoClientError+AppError.swift:appError`): `.notAuthorized`,
  `.userNotFound` and `.invalidPassword` are `.invalidCredentials`; `.userDisabled` is
  `.recovery(.accountDisabled)`, at a sign-in, a sign-up, a confirm and a resend alike; `.userNotConfirmed` is
  `.emailNotConfirmed`; `.usernameExists` is `.emailTaken`; `.codeMismatch` is `.invalidConfirmationCode`;
  `.codeExpired` is `.recovery(.codeExpired)`; `.limitExceeded` is `.tooManyAttempts`; `.network` and
  `.sessionExpired` are themselves; `.invalidParameter` and `.other` are `.authFailed(provider: .email)`, the
  first logged by `mapped` as warning `Cognito call failed: the pool refused a parameter`, its kind and never
  the pool's text, and left out where the call reads the refusal as `.recovery(.alreadyConfirmed)` (a resend's
  answer, not a failure). Both reset calls read `.userDisabled` as `.recovery(.accountDisabled)` too
  (`passwordResetError`, `confirmResetError`), and it never proves that no password was set
  (`provesNoPasswordWasSet` is false for it).
- `MockAuthService` and the reset (2026-12-23; `MockAuthService.swift`): `resetPassword` answers as sent for any
  address. `confirmResetPassword` throws `.recovery(.codeExpired)` for `AppConfig.Auth.mockExpiredCode`,
  `.invalidConfirmationCode` for any code but the one it mails (the behaviour's code under
  `.requireConfirmation(code:)`, else `AppConfig.Auth.mockConfirmationCode`),
  `.recovery(.passwordNotAccepted)` for a password `CredentialsValidator` refuses;
  otherwise it keeps the new password for that address (in memory, whatever the address's case), and from then
  on `signIn` throws `AppError.invalidCredentials` for any other password of it. `mockTakenEmail`: `signUp` throws `.emailTaken`, `resendConfirmationCode` and
  `confirmSignUp` throw `.recovery(.alreadyConfirmed)`, `signIn` answers as for any address.
  `AppConfig.Auth.mockDisabledEmail` is a switched-off account: `signIn` (before its password is looked at) and
  `resetPassword` throw `.recovery(.accountDisabled)`, `signUp` throws `.emailTaken`
  (`MockAuthService.swift:MockAuthService`). `.fail(error)` fails every call first.
- **2026-12-24: the reviews' fixes** (reviews B and C of the password reset; each bullet replaces what the
  2026-12-23 bullets above say of the same thing).
  - The ending of earlier sessions is owed until it lands (review B must-fix 2;
    `CognitoAuthService+OwedSignOut.swift`). `confirmResetPassword` writes the debt before the pool is asked
    (`noteSignOutEverywhereOwed(by:)`: the store's `[digest: date]`, the digest a SHA-256 of the address
    trimmed and lower-cased, so no address is written for it), because the request may land and its answer be
    lost: the SDK repeats a request that timed out, and the repeat of one that landed is told the code has
    expired. The debt is taken back only when the pool's refusal proves no password was set
    (`CognitoClientError.provesNoPasswordWasSet`: `.codeMismatch`, `.userNotFound`, `.invalidPassword`,
    `.invalidParameter`, `.limitExceeded`; without `.limitExceeded` since 2026-12-25, part 2: a limit depends on
    the time and on earlier attempts, so it can turn away the SDK's repeat of a request that landed, and it
    keeps the debt like every unknown outcome), and then to what the account owed before the request
    (`restoreSignOutEverywhereOwed(by:since:)` with `signOutEverywhereOwedSince(_:)` read first): an older debt
    stays with the date it began, none is left where none stood. `.network`, `.codeExpired` and every failure
    whose outcome is unknown keep it, and so does a process killed while the request is out; a debt kept in
    vain costs one sign-out everywhere at the account's next sign-in or sign-out here (2026-12-25, the final
    look's must-fix). After the pool took the password the attempt to end the sessions is skipped
    when its task was cancelled meanwhile (a request whose answer the session dropped). `endEarlierSessions`
    signs in and calls `payOwedSignOut`, which strikes the debt only when `client.signOutEverywhere()` returned.
    The debt is paid only where the user loses nothing by it (the third look, the same day): right after the
    reset (`endEarlierSessions`); by `signIn(with:)` for that address after a sign-in that ended `.done`
    (sign-out everywhere, then the sign-in again; a failed attempt keeps the debt and the user is still signed
    in by the second sign-in); and by `signOut(.userSignedOut(account:))`, the user's own sign-out, for the
    account the caller names (sign-out everywhere first, then the plain sign-out: `settleOwedSignOut(at:)`).
    The account is named by the caller because `SessionController` has cleared the stored session by the time
    the pool is told; nothing reads it from the store. `signOut(.accountDeleted(account:))` strikes the debt
    without a request (the backend ends a deleted account's sessions itself); `signOut(.unasked)` (an expired
    session, a sign-in undone) leaves it. `restoreSession()` never pays: it would end the session the user is
    in, without a word, at every launch the pool refused. A debt older than
    `AppConfig.Cognito.refreshTokenLifetime` (30 days, rose's `refreshTokenDays`) is dropped when read: the
    pool has ended those sessions itself. `SessionStore.clear()` does not drop a debt, so a sign-out the pool
    refused leaves the digest on the signed-out device until it is paid, struck or 30 days old. The digest is
    an unsalted SHA-256 of the trimmed, lower-cased address with the time the debt began: no address and no
    user id in clear, but a pseudonym that whoever knows an address can check. A sign-out everywhere also ends
    the sessions the account opened on other devices after the reset (the pool ends all of an account's
    sessions or none). What a reset does not end: an access token issued before the sign-out everywhere landed
    is good at Laurel until it expires, at most an hour.
  - Per-call readings (review B 3; `CognitoClientError+AppError.swift`): `signUp` reads through `signUpError`
    (`.invalidParameter` is `.invalidCredentials`, "Check your details", not a failed sign-in);
    `confirmResetPassword` through `confirmResetError` (`.invalidParameter` is `.recovery(.passwordNotAccepted)`:
    the pool refuses a password with white space at an end, or over 256 characters, before its policy, and the
    code is not spent); `resetPassword` keeps `passwordResetError`.
  - `resetPassword(email:)`: the two refusals answered as sent tell nothing of which addresses are registered;
    a limit, and an account in a state the pool does not reset (`.notAuthorized`), are still refused as
    themselves (review B 10: the sentence above claimed more).
  - `AmplifyCognitoClient` (review B 5 and 6, review C must-fix 1). `failure(of:everywhere:)` reads the
    partial result by label (`globalSignOutError:`) into a `SignOutVerdict` ([Models](../Models/EGM.md)), whose
    `failure(everywhere:)` decides on plain values; a result that is not Cognito's fails a sign-out everywhere
    (`.other`) and no other. `CognitoClientError.init(amplify:)` names a request the pool's web ACL refused
    (`AuthError.service` whose recovery suggestion contains `AppConfig.Cognito.webACLRefusalMark`, the only thing
    Amplify gives it) as `.limitExceeded`. `configure()` builds the plug-in with
    `AWSCognitoNetworkPreferences(maxRetryCount: AppConfig.Cognito.maxRetryCount, timeoutIntervalForRequest:
    AppConfig.Cognito.hostedUIRequestTimeout)`. What Amplify 2.61.0 does with the two (read in its sources,
    `docs/notes/auth-and-backend.md`, 2026-12-24, the third look): the retry count reaches the user pool's
    client (`RetryStrategyOptions(maxRetriesBase: 1)`: two tries instead of three); the timeout reaches only a
    Hosted UI's own URL session, which the app does not have, so it bounds no call to the pool. A pool call
    that gets no answer ends by URLSession's own 60 s, is retried once (a timeout is transient to the SDK), and
    hears no cancellation: Amplify runs every auth call on a serial queue of its own. Nothing in the app
    states a shorter bound.
  - `MockAuthService` (review B 8; the claim path's address removed). It holds, in memory for the process:
    `passwords` (by address, of a sign-up that was asked for a code and those a reset set; an address with one
    is signed in by no other, an address without by any), `awaitingConfirmation` (addresses signed up under
    `.requireConfirmation` whose code was never entered) and `resetCodesOut` (addresses a reset's code is out
    for). `signUp` throws `.emailTaken` for `mockTakenEmail` and for an address it holds a password for, and under
    `.requireConfirmation` records the password and the wait. `signIn` throws `.invalidCredentials` for a wrong
    password and `.emailNotConfirmed` for the right one of an address still waiting. `confirmSignUp` and
    `resendConfirmationCode` throw `.recovery(.alreadyConfirmed)` for an address that needs no code any more (the
    taken one, or one with a password that is not waiting); a confirmation ends the wait. `resetPassword` answers
    as sent for any address and puts a code out for all but one still waiting. `confirmResetPassword`, in the
    pool's order: `.recovery(.codeExpired)` for `mockExpiredCode`, `.invalidConfirmationCode` for any code but the
    mailed one, `.recovery(.codeExpired)` for the mailed code with none out (never asked for, or spent),
    `.recovery(.passwordNotAccepted)` for a password `CredentialsValidator` refuses (nothing spent); then the code
    is spent and the password kept. `AppConfig.Auth.mockStalledCode` on either code step is a pool behind a
    stalled connection as Amplify leaves one: the call sleeps `AppConfig.Auth.mockStall` (120 s) on the
    injected `Sleep` in a task of its own, so its caller's cancellation does not end it, and then throws
    `.network`. `signOut(_:)` takes the ending and ignores it.
  - `UserDefaultsSessionStore.loadOwedSignOuts()` discards a value that no longer decodes (a warning under
    `.cache`); `saveOwedSignOuts(_:)` removes the key for an empty set.
- `CognitoAuthService.restoreSession()` in order: no pool session drops a cached `.signedIn` or `.signingOut` (a `.guest`
  stands) and returns `nil`; a `.signingOut` marker or a `.guest` beside a pool session signs the pool out and returns
  `nil`; a token check failing with `AppError.sessionExpired` clears a cached `.signedIn`, signs the pool out and returns
  `nil`, while any other failure (offline) keeps the session for the backend's 401 to decide; then a cached `.signedIn`
  is returned without a round trip, a `.signingOut` found after the token check answers `nil` (the sign-out in flight
  owns the marker), and the user is loaded and cached only over an empty store or a guest choice.
- `CognitoAuthService.signIn(with:)` throws `AppError.providerUnavailable(provider:)` for `.apple` and `.google`,
  `AppError.emailNotConfirmed` on `.confirmationRequired`, `AppError.authFailed(provider: .email)` on `.otherStep`.
  `loadAndCacheSession` signs the pool out again when the user cannot be read, so pool and app never disagree.
- `CognitoAuthService.signOut(_ ending: SessionEnding)` saves `.signingOut` before asking the client, settles
  what the account owes by the ending (`settleOwedSignOut(at:)`, below) and clears the marker only when it is
  still there afterwards: a guest choice or a new sign-in stored meanwhile stands.
- `CognitoAuthService.token(_:_:)` (behind `accessToken()` and `freshAccessToken()`) never throws; a fetch failing with
  `CognitoClientError.sessionExpired` fires `onSessionExpired` once per run of such failures and a fetch that returns
  (a token or `nil`) arms it again; `.network`, `.other` and a `nil` answer never fire it.
  (Superseded 2026-12-25, findings LG1-02 and LG1-03; `CognitoAuthService+Token.swift:token`.) The read answers
  an `AccessToken`: `.token` for a token, which arms the report again; `.noSession` for a fetch failing with
  `CognitoClientError.sessionExpired` and for a fetch that returns `nil` (the pool holds no session), each
  firing `onSessionExpired` unless it already fired since the last token; `.unavailable` for every other
  failure (`.network`, `.limitExceeded`, `.other` and the rest), which fires nothing.
  `reportTokenRefusedByBackend()` fires `onSessionExpired` under the same once-until-a-token rule
  (`CognitoAuthService+Token.swift:reportExpiryOnce`).
- `CognitoAuthService.mapped` logs an `.other(description)` at warning before rethrowing it as `AppError`; `token(_:_:)`
  stays outside `mapped`, so a token failure is logged once.
- `CognitoClientError.appError` is in `CognitoClientError+AppError.swift`; its rows are the entry "What the
  pool's refusals mean to the app" above.
- `MockAuthService` (its reset and its two addresses, 2026-12-23, are above): `signUp` throws `AppError.invalidCredentials` unless `CredentialsValidator` (`lily/Core/Validation`)
  accepts both fields; `.requireConfirmation(code:)` makes sign-up answer `.confirmationRequired` and `confirmSignUp`
  throw `AppError.invalidConfirmationCode` for any other code; `.fail(error)` throws after the simulated delay.
  `MockUsers.opaqueID` is a SHA-256 prefix of the lower-cased email, so a user id never embeds the address.
- `UserDefaultsSessionStore.load()` removes a value that no longer decodes and returns `nil`. `JWTClaims` does not
  verify the token: the backend and AppSync do.
- A fresh install starts signed out (2026-12-25, XE-15). `restoreSession()` judges before the pool is asked:
  `install.isFirstRun && store.load() == nil`. When the pool then holds a session and the store is still
  empty, `markSessionOfAnEarlierInstall()` saves `.signingOut` (info "Ending a pool session an earlier install
  left in the keychain: a fresh install starts signed out") and the marker path of `endsLeftoverPoolSession()`
  signs the pool out and clears the marker, or keeps it for the next launch when the pool refuses.
  `install.noteRun()` is called once the pool has answered (after the marker where there is one), never when
  `isSignedIn()` throws. A stored session choice (a cached user, a guest, a marker) is never a fresh install,
  whatever the note says: that is an update, or a choice made while the pool was asked
  [`lily/Core/Auth/Implementations/CognitoAuthService.swift:CognitoAuthService.restoreSession()`,
  `CognitoAuthService.swift:CognitoAuthService.markSessionOfAnEarlierInstall()`].
- `UserDefaultsInstallRecord` (2026-12-25): `isFirstRun` is false while `isProtectedDataAvailable()` is false
  (info "The install's note is not read: ...") and otherwise whether the note is unset; `noteRun()` writes the
  note once, only while protected data is available (info "First run of this install noted")
  [`lily/Core/Auth/Implementations/UserDefaultsInstallRecord.swift:UserDefaultsInstallRecord.isFirstRun`].

## Side Effects

- Network: `Amplify.Auth.fetchAuthSession`, `getCurrentUser`, `fetchUserAttributes`, `signIn`, `signUp` (with
  `AuthUserAttribute(.email)` and client metadata `[AppConfig.Cognito.localeMetadataKey: languageCode]`),
  `confirmSignUp`, `resendSignUpCode`, `signOut` (`AmplifyCognitoClient.swift`); Amplify keeps the tokens in its keychain.
  Since 2026-12-23 also `resetPassword(for:options:)`, `confirmResetPassword(for:with:confirmationCode:)` and
  `signOut(options:)` with `globalSignOut: true`; one reset through `CognitoAuthService` is the pool's
  ConfirmForgotPassword, one SRP sign-in and one global sign-out, before the caller's own sign-in.
- Process-wide: `Amplify.add(plugin:)` and `Amplify.configure(...)` once (`AmplifyCognitoClient.configure`).
- UserDefaults: `UserDefaultsSessionStore` sets and removes `AppConfig.Storage.Keys.storedSession`;
  `CognitoAuthService` saves `.signedIn` and `.signingOut` and clears through it; `MockAuthService` saves `.signedIn` on
  sign-in and clears on sign-out.
- Logging under `.auth` (`AmplifyCognitoClient.swift`, `CognitoAuthService.swift`): info for a stale-session sign-out and
  each restore decision (dropped cache, finished sign-out, guest choice ending a pool session, kept session); warning for
  a locally-only sign-out, an unsupported sign-in step, a missing token, an expired refresh token, a failed user load or
  compensating sign-out, `Cognito call failed: <description>` for an `.other` client error; info for a `.signingOut`
  marker found after the token check (`its marker stands`). `onSessionExpired` is called from `token(_:_:)`
  (2026-12-25: and from `reportTokenRefusedByBackend()`, both through `reportExpiryOnce()`; the token read's
  warnings are `No <kind>: the pool has no session` and `No <kind>: <error>`, the report's
  `The backend refused a token the pool had just refreshed: the session is over`). Under `.cache` (`UserDefaultsSessionStore.swift`): debug hit, miss and invalidated; warning for
  an unreadable value; error for a failed encode.
- Timers: `MockAuthService.simulateNetwork` awaits the injected `Sleep` for `delay` when it is above zero; the
  stalled code's call awaits it for `AppConfig.Auth.mockStall` (2026-12-24).
- 2026-12-24: UserDefaults also holds `AppConfig.Storage.Keys.owedSignOuts`, written by `CognitoAuthService`
  through the store. Network: one more `signOut(options:)` with `globalSignOut: true` and one more sign-in at
  the sign-in of an account that owes the ending, and that sign-out before the plain one at the user's own
  sign-out of it; nothing at a launch. Logging under `.auth`: info `Earlier sessions ended <occasion>`; warning
  `Earlier sessions not ended <occasion>, the ending stays owed: <error>`; info `Earlier sessions no longer owed
  an ending: the account was deleted`. The occasions are `after the password reset`, `at a sign-in` and `at a
  sign-out`; no line carries the address.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the suites live under `lilyTests/Auth`).
- A switched-off account: `lilyTests/Auth/DisabledAccountTests.swift` (the pool's words tell it from a wrong
  password, the row of every call, the copy, the popup once with a warning line, the mock's address, the reset
  request); the UI walk `lilyUITests/LilySignInTests+SwitchedOffAccount.swift`.
- 2026-12-23 (review findings LG1-07 and LT1-02): `lilyTests/Auth/AmplifyErrorMappingTests.swift` imports
  `Amplify` and `AWSCognitoAuthPlugin` through the app it is hosted in and holds the table to its rows with errors
  built by hand (no configured Amplify is needed): each named pool condition, the two that end a session and
  `notAuthorized`, the unnamed errors with Amplify's description, a `URLError` at either level, a foreign error by
  its type's name, `step(of:)` for the steps the app names and for ones carrying a delivery destination, and
  `failure(of:everywhere:)` for every result that can be built outside the plug-in (a partial result carrying the
  pool's refusal of a sign-out everywhere cannot: its error's initialiser is internal, so that row is read in the
  code alone). `CognitoAuthServiceResetTests.swift` and `MockAuthServiceResetTests.swift` hold the service's and the
  mock's reset rules. **Not run when written; run 2026-12-23 after the reboot: green in the hosted run of 5,778 tests, the bundle loading
  Amplify's symbols from its host** (the simulator service was down,
  `docs/notes/build-test-and-simulator.md`, same date): the three files compile and the test bundle links against
  the app with Amplify's symbols resolved; that the hosted bundle loads them at run time is what the first unit
  run shows.
- 2026-12-24 (reviews B and C): `lilyTests/Auth/CognitoAuthServiceOwedSignOutTests.swift` (the debt written
  without the address and before the ending is tried; the next sign-in's `signIn, signOutEverywhere, signIn` and
  a plain one after; an attempt that fails again; the address whatever its case; another account's and a refused
  sign-in try nothing; a launch that leaves the owing session and the debt alone and asks the pool for nothing;
  the user's sign-out of the owing account, with the store already cleared too; another account's sign-out; an
  end the user did not ask for; a deleted account's mark struck without a request; the debt's lapse; no address
  in a line), and through the controller as the app runs it
  `lilyTests/Auth/SessionControllerOwedSignOutTests.swift` (`PoolSessionHarness`: `SessionController` over this
  service, `FakeCognitoClient` and one store) and, 2026-12-25, `SessionControllerLostResetTests.swift` on the
  same harness (a reset that fails as `.network`, `.codeExpired` or an unreadable failure leaves the debt, and
  the sign-in that follows is `signIn, signOutEverywhere, signIn`; a mismatched code, a refused password or
  parameter, an unknown address and a limit leave none; a mismatched code leaves an older debt with the date it
  began; the debt is on the device while the request is still out; no address or password in a line);
  `SignOutVerdictTests` and the web ACL's row in `AmplifyErrorMappingTests.swift` (the partial result with the
  pool's refusal is tested on plain values now, where it could only be read before);
  `MockAuthServiceResetTests.swift` (the code spent on use, a reset nobody asked for, a refused password that
  spends nothing, the stalled code, a sign-up left at its code); `UserDefaultsSessionStoreTests` (the owed set
  kept through `clear()`). Run with the step's unit run (`docs/notes/build-test-and-simulator.md`, 2026-12-24).
- 2026-12-25 (part 2 of the 2026-12-22 review's fixes): `lilyTests/Auth/CognitoAuthServiceTokenTests.swift`
  (the token tests, moved out of `CognitoAuthServiceTests.swift`: a token, a forced refresh, a refused refresh
  as `.noSession` reported once until a token comes back, `.network`, `.limitExceeded`, `.other` and
  `.notAuthorized` as `.unavailable` with no report, a pool without a session as `.noSession` reported once,
  a refreshed token the backend refused reported once, no description holding a token), and end to end
  `lilyTests/App/SignedInRequestTokenTests.swift` over `lilyTests/Support/PoolBackedRoot.swift` (the root over
  this service and a scripted pool, with the real API client on a stubbed backend).
  `SessionControllerLostResetTests.swift`: a limit is now among the outcomes that keep the debt, and a refused
  reset of one account leaves another account's debt with its date.
- A fresh install (2026-12-25), under `./scripts/ci.sh unit`: `lilyTests/Auth/FreshInstallTests.swift`,
  thirteen tests over `CognitoAuthServiceTests.Harness` and `PoolSessionHarness` with `FakeInstallRecord`
  (`lilyTests/Support/AuthDoubles.swift`): `aFreshInstallOverAKeptSessionStartsSignedOutAndEndsThatSession`,
  `anUpdateOverASignedInAppKeepsItsSession`, `aRestoredDeviceKeepsItsSession`,
  `anInstallThatRanBeforeStillCompletesASignInCutShort`, `aKeptSessionThePoolCouldNotEndIsEndedByTheNextLaunch`,
  `aFirstRunThePoolCouldNotAnswerIsStillAFirstRun`, `aDeviceThatCannotBeReadIsNeverTakenForAFreshInstall`,
  `aFreshInstallWithNothingInTheKeychainNotesItsRun`, `aSignInMadeWhileThePoolIsAskedStands`,
  `aFreshInstallShowsTheLandingAndRestoresNobody`, `theNoteIsWrittenOnceAndReadByTheNextLaunch`,
  `nothingIsReadOrWrittenWhileTheDeviceIsLocked`, `theRootReadsTheNoteFromItsOwnDefaults`. Not run on a device
  or against the real pool.

- **2026-12-26, the low bucket (T3).** `CognitoClientError(amplify:)`: what no row names is `.other(kind)`, the kind
  being Amplify's case name ("service", "validation", "configuration", "invalidState", "unknown") and, where one
  rides along, ": <the pool's condition>" or ": <the underlying error's type>"; `errorDescription` is never kept
  (for a service error it is the pool's message, which quotes the refused value). The log line "Cognito call
  failed: <kind>" follows [`lily/Core/Auth/Implementations/AmplifyCognitoClient.swift:CognitoClientError.init(amplify:)`,
  `lily/Core/Auth/Implementations/CognitoAuthService.swift:CognitoAuthService.mapped(as:_:)`]. `MockAuthService`
  (debug builds only, with `MockAuthBehavior`; `MockUsers` stays): `signOut` saves `.signingOut` first and clears
  only while it still stands, `restoreSession` clears a marker left by a sign-out that failed
  [`lily/Core/Auth/Implementations/MockAuthService.swift:MockAuthService.signOut(_:)`]. Tests (unrun):
  `AmplifyErrorMappingTests` (three changed, one new), `CognitoAuthServiceTests.anUnnamedPoolFailureIsLoggedWithItsKind`,
  `MockAuthServiceTests.aGuestChoiceMadeWhileTheMockSignsOutIsKept`, `.aFailedSignOutLeavesAMarkerTheNextRestoreClears`.

### The follow-up after the merge, 2026-12-26 (part 11)

- `MockAuthService`, `MockAuthBehavior` and `MockUsers` (one file) are built into debug builds alone (`#if DEBUG`), like the launch arguments that ask for the mock world; `ci.sh lint` refuses a `Mock*.swift` file or a `#Preview` outside one
  [`lily/Core/Auth/Implementations/MockAuthService.swift:MockUsers`].
