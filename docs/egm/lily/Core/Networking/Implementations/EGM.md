# Networking Implementations

Source: `lily/Core/Networking/Implementations/`

## Overview

The production `APIClient` over `URLSession` and the JSON conventions it shares with the backend. The client knows the
base URL, the two identity headers, the version header and the status-code rules, nothing else; mapping an
`APIError` to an `AppError` happens in `lily/Core/Networking/APIFailureMapping.swift` (`../EGM.md`).

## Interface

- `nonisolated enum APIJSONCoding`: `static func makeDecoder() -> JSONDecoder`,
  `static func makeEncoder() -> JSONEncoder`, `static func parseInstant(_ text: String) -> Date?`,
  `static func instantText(_ date: Date) -> String` (an instant as a query parameter carries it), and since
  2026-12-23 `static func decodeResponse<Value: Decodable>(_ type: Value.Type, from data: Data) throws -> (value: Value, dropped: [DroppedRow])`
  [`lily/Core/Networking/Implementations/APIJSONCoding.swift:APIJSONCoding`].
- `final class URLSessionAPIClient: APIClient` (main-actor):
  `init(session: URLSession = makeSession(), baseURL: URL = AppConfig.API.baseURL, identity: any IdentityProvider, tokenProvider: (any AuthTokenProvider)? = nil, sendsLocalUserHeader: Bool = AppConfig.API.sendsLocalUserHeader, appVersion: AppVersion = .current(), logger: any Logging)`;
  `static func makeSession() -> URLSession`;
  `func send<Response: Decodable>(_ request: APIRequest<Response>) async throws -> Response`
  [`lily/Core/Networking/Implementations/URLSessionAPIClient.swift:URLSessionAPIClient`].
  Since 2026-12-25 (part 2 of the 2026-12-22 review's fixes) in two files: the token a request carries and the
  renewal of one the backend refused are an extension,
  `func token(for caller: String?, endpoint: String) async throws -> String?` and
  `func renewedToken(insteadOf refused: String?, for caller: String?, after refusal: APIError, endpoint: String) async throws -> String`
  [`lily/Core/Networking/Implementations/URLSessionAPIClient+Token.swift:URLSessionAPIClient`]; `identity`,
  `tokenProvider`, `logger` and the stored `renewal: (refused: String, task: Task<AccessToken, Never>)?` are
  internal for it.

- **2026-12-26.** `URLSessionAPIClient.init` takes `sleep: @escaping Sleep = systemSleep` last
  [`lily/Core/Networking/Implementations/URLSessionAPIClient.swift:URLSessionAPIClient.init`].

## Invariants

- Decoder dates: a custom strategy parses ISO-8601 with fractional seconds first, then the plain form; anything else
  throws `DecodingError.dataCorrupted`. Encoder dates: `.iso8601`. Key names are left as they are (no key strategy)
  [`APIJSONCoding.swift:APIJSONCoding.makeDecoder()`, `APIJSONCoding.swift:APIJSONCoding.makeEncoder()`].
- `instantText(_:)` writes what the encoder writes into a body: ISO-8601 to the second in UTC
  (`2027-01-15T08:00:00Z`), for an instant sent as a query item [`APIJSONCoding.swift:APIJSONCoding.instantText(_:)`].
- `makeSession()` is `URLSessionConfiguration.default` with `timeoutIntervalForRequest = AppConfig.API.requestTimeout`
  and no delegate [`URLSessionAPIClient.swift:URLSessionAPIClient.makeSession()`].
- Every request carries `Accept: AppConfig.API.Headers.json` and the version header
  (`AppConfig.API.Headers.appVersion` = `AppVersion.headerValue`). A body is JSON-encoded and adds the
  `Content-Type` header. `AppConfig.API.Headers.localUserID` is sent only when `sendsLocalUserHeader` and
  `identity.currentUserID` is set. The `Authorization` header (`bearerPrefix + token`) is sent only when
  `identity.currentUserID != nil` and `tokenProvider?.accessToken()` answers one: gated on the app's session, not on
  the keychain [`URLSessionAPIClient.swift:URLSessionAPIClient.makeURLRequest(_:)`].
- **2026-12-25 (findings LG1-02 and LG1-03): a signed-in caller's request is sent only with a token, and a
  refused token is renewed once.** `send` reads `identity.currentUserID` once, as the request's caller, and the
  local-user header and the token are that caller's on every attempt.
  - The token (`token(for:endpoint:)`): with no caller (a guest) or no provider (mocked auth) there is none, the
    provider is not asked and the request goes out without `Authorization`, as before. For a caller, the
    provider's `AccessToken` decides: `.token` is sent; `.unavailable` throws
    `URLError(.userAuthenticationRequired)` and `.noSession` throws
    `APIError.http(status: AppConfig.API.unauthorizedStatus, body: nil)`, and in both nothing is sent. Before,
    the request went out bare, the backend's anonymous routes answered it as a guest's and the app kept that
    answer as the caller's. Callers of `send(_:failingWith:)` read the first as `.network` and the second as
    `.sessionExpired`.
  - The renewal (`send`, `renewedToken`): an answer with `AppConfig.API.unauthorizedStatus` to a request that
    carried a token is followed by one `tokenProvider.freshAccessToken()` and one repeat of the whole request
    with the token it answers. The backend refuses a token before a handler writes, so the repeat never writes
    twice. Requests refused with the same token share one renewal: `renewal` keeps the task by the token it
    replaces, a request whose refusal comes after the task ended is handed its token, and a renewal that
    answered no token is forgotten, so the next refusal asks again. `.unavailable` at the renewal throws the
    `URLError` above and the request is not repeated; `.noSession` rethrows the 401 (the provider reported the
    session itself). A request without a token (a guest's, the mock's) is not repeated, nor is any other status.
  - The second refusal: a 401 to the repeat calls `tokenProvider.reportTokenRefusedByBackend()` and is thrown;
    there is no third attempt.
  - The caller: the repeat is made only while `identity.currentUserID` is still the caller the request was
    made for; otherwise the 401 is thrown. A token renewed for whoever is signed in by then is never sent with
    another user's request
  [`URLSessionAPIClient.swift:URLSessionAPIClient.send`, `URLSessionAPIClient+Token.swift:URLSessionAPIClient.token(for:endpoint:)`,
  `URLSessionAPIClient+Token.swift:URLSessionAPIClient.renewedToken`].
- Query items are percent-encoded with `urlQueryAllowed` minus `+&=`, so a `+` in a search reaches the backend as `+`
  [`URLSessionAPIClient.swift:URLSessionAPIClient.queryAllowed`, `URLSessionAPIClient.swift:URLSessionAPIClient.url(_:path:query:)`].
- Status handling: a non-`HTTPURLResponse` throws `APIError.notHTTPResponse`; a status outside `AppConfig.API.successStatuses` (`200..<300`) throws
  `APIError.http(status:, body: the decoded {code, message} if any, retryAfter: Retry-After in seconds if present)`.
  The failure log is a warning when the status is in `AppConfig.API.clientErrorStatuses` but not
  `AppConfig.API.contentTooLargeStatus` (a 413 `REQUEST_TOO_LARGE` is the app's drift, so it logs at error although its
  code is known) and the body code is a known `BackendErrorCode`, or the status is `AppConfig.API.unauthorizedStatus` or
  `AppConfig.API.rateLimitedStatus`; otherwise an error. The log carries the code, never the body
  [`URLSessionAPIClient.swift:URLSessionAPIClient.failure(_:data:endpoint:)`, `URLSessionAPIClient.swift:URLSessionAPIClient.isRefusal(status:body:)`].
- Decoding: empty data with an `EmptyDecodable` response type answers `.empty`; otherwise the JSON decoder runs and a
  failure throws `APIError.decodingFailed` [`URLSessionAPIClient.swift:URLSessionAPIClient.decode(_:from:endpoint:)`].
- Lists are read row by row (2026-12-23). `APIJSONCoding.decodeResponse(_:from:)` makes a decoder of its own for the
  answer, puts a fresh `DroppedRows` in its `userInfo`, decodes a response type that is a bare list (`BareRowList`:
  any `[Row]`) through `decodeRows(from:with:)` and every other type as it is, and answers the value with the rows
  left out. So a bare list and the lists a page type reads through `decodeRows(_:forKey:)` (`Page`, `InboxPage`)
  lose only the rows that do not decode; a response that is one object, or whose list is no list, throws as before.
  `URLSessionAPIClient.decode` reads every answer through it and logs one warning per dropped row
  [`APIJSONCoding.swift:APIJSONCoding.decodeResponse(_:from:)`, `URLSessionAPIClient.swift:URLSessionAPIClient.decode(_:from:endpoint:)`].
- Transport failures (`URLError`) are logged and rethrown unchanged; a cancellation (`AppError.isCancellation`) is
  logged at debug, anything else at warning [`URLSessionAPIClient.swift:URLSessionAPIClient.perform(_:endpoint:)`].
- The token is read per request and never logged; log lines name the endpoint by `logPath` when the request has one
  [`URLSessionAPIClient.swift:URLSessionAPIClient.send(_:)`].

- **2026-12-24.** `URLSessionAPIClient.decode` answers an `UnreadableList` with one error line, "<endpoint>
  returned a <kind> list of <count> rows, none of which decodes", and `APIError.decodingFailed`; no per-row
  warning is logged for that answer [`lily/Core/Networking/Implementations/URLSessionAPIClient.swift:URLSessionAPIClient.decode`].

- **2026-12-24, the last polish.** `URLSessionAPIClient.failure` reads `Retry-After` through `APIError.retryAfterSeconds`: a header that is
  not a count of whole seconds up to a week travels as no header
  [`lily/Core/Networking/Implementations/URLSessionAPIClient.swift:URLSessionAPIClient.failure`].
- `URLSessionAPIClient.makeSession()` since 2026-12-25 (review finding XE-02) sets `urlCache = nil` and
  `requestCachePolicy = .reloadIgnoringLocalCacheData`: an account's answers are kept off the disk by the
  session, not by the `no-store` the backend sends with them; the request timeout is unchanged
  [`lily/Core/Networking/Implementations/URLSessionAPIClient.swift:URLSessionAPIClient.makeSession()`].

- **2026-12-26.** `send` repeats a request once only when its method is GET and the failure has a
  `pauseBeforeReadingAgain`: one info line "GET <path> asked to be read again; once more", the pause, then the
  second answer is the answer, a second refusal included. Every other method and every other failure is thrown
  as before [`lily/Core/Networking/Implementations/URLSessionAPIClient.swift:URLSessionAPIClient.send(_:)`].

## Side Effects

- `URLSession.data(for:)` once per `send` [`URLSessionAPIClient.swift:URLSessionAPIClient.perform(_:endpoint:)`]
  (2026-12-25: twice for a request repeated after a refused token, not at all for a signed-in caller without a
  token).
- Reads `identity.currentUserID` and `tokenProvider?.accessToken()` per request
  [`URLSessionAPIClient.swift:URLSessionAPIClient.makeURLRequest(_:)`] (2026-12-25: in `send` and
  `token(for:endpoint:)`; after a refused token also `tokenProvider.freshAccessToken()`, in a task of its own
  kept in `renewal`, `identity.currentUserID` once more, and `tokenProvider.reportTokenRefusedByBackend()` on a
  second refusal).
- Logging under `.network`: debug "Sending <METHOD path>" and "<endpoint> cancelled"; warning "<endpoint> failed before
  a response"; warning or error "<endpoint> failed with status <N> (<CODE>)"; error "<endpoint> returned a non-HTTP
  response" and "<endpoint> returned a body that does not decode as <Type>"; since 2026-12-23 warning "<endpoint>
  row <index> of the <Kind> list left out (id <id>): it does not decode", once per row a list answer left out, the
  id only when the row has one, never anything else of the row
  [`URLSessionAPIClient.swift:URLSessionAPIClient`]. Since 2026-12-25, never with a token in them: warning
  "<endpoint> not sent: no access token to be had for the signed-in caller just now" and "<endpoint> not sent:
  the pool has no session for the signed-in caller", warning "<endpoint> not repeated: its token could not be
  renewed just now", info "<endpoint> not repeated: its caller is no longer the signed-in user", and under
  `.auth` info "<endpoint> was refused its token: renewing it at the pool once"
  [`URLSessionAPIClient+Token.swift:URLSessionAPIClient`].

- **2026-12-26.** Network: a second GET of the same request after a `409 TRY_AGAIN`; time: one sleep of at most
  `AppConfig.API.tryAgainLaterMaxWait` [`lily/Core/Networking/Implementations/URLSessionAPIClient.swift:URLSessionAPIClient.send(_:)`].

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/Networking`)
- `lilyTests/Networking/LossyRowsTests` pins the dropped-row line by count plus fragment (the endpoint, `row <n>`,
  the kind, the id) and that it never carries the row's content; `oneObjectTheAppCannotReadStillFails` pins that a
  single object fails as before.

- **2026-12-24.** `LossyRowsTests.aPageWhoseEveryRowIsUnreadableFailsUnderOneErrorLine`.

- **2026-12-24, the last polish.** `RetryAfterHeaderTests.aThrottleWithAHostileHeaderNamesNoWait`, `.aLostRaceWithAHostileHeaderIsThePlainOne`,
  `.aHeldSendsWaitStillTravels`; `URLSessionAPIClientTests.retryAfterHeaderTravelsWithTheError`.

- **2026-12-25 (part 2).** `lilyTests/Networking/URLSessionAPIClientTokenTests.swift`:
  `aSignedInCallerWithoutATokenSendsNothing` (both answers), `aPoolThatCouldNotBeAskedIsATransportFailure`,
  `aRefusedTokenIsRefreshedAndTheRequestRepeatedOnce` (the body sent again whole, no token in any line),
  `aSecond401EndsTheSession`, `concurrentRefusalsShareOneRefresh`,
  `aRefusalThatComesAfterTheRenewalLandedTakesItsToken`, `aRenewalThatCouldNotBeMadeIsTriedAgainByTheNextRefusal`,
  `aRenewalThePoolRefusesLeavesTheRefusalAsItWas`, `aRefusalIsNotRepeatedOnceItsCallerIsNoLongerTheUser`,
  `aRefusalOfARequestWithoutATokenIsNotRepeated`, `anotherFailureIsNotRepeated`;
  `URLSessionAPIClientTests.noAuthorizationHeaderWhileAuthIsMocked` (was `noAuthorizationHeaderWithoutAToken`,
  whose second case sent a signed-in caller's request bare) and `tokenIsReadPerRequest`. End to end, with the
  real Cognito service and the session controller: `lilyTests/App/SignedInRequestTokenTests.swift`.
  `StubBackend(acceptingBearer:json:)` and `StubBackend.credentials` (`lilyTests/Support/NetworkingDoubles.swift`)
  serve both suites.
- The session's cache (2026-12-25): `lilyTests/Networking/SessionsKeepNoResponsesTests.swift`.

- **2026-12-26**, under `./scripts/ci.sh unit`: `lilyTests/Networking/ReadAgainTests.swift`
  (`aListingTurnedAwayIsReadOnceMoreAfterTheSecondItNames`, `aRefusalThatNamesNoWaitIsReadAgainAfterTheUsualPause`,
  `aSecondRefusalIsTheAnswer`, `aWaitTooLongToSitOutIsNotSatOut`, `aWriteIsNeverRepeatedByTheClient`,
  `anyOtherRefusalOfAReadIsNotReadAgain`).
