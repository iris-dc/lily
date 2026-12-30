# Auth, session, networking and the backend

> Cognito through Amplify, the session state machine and its restore rules, the networking seam, the wire contract in words, usage statistics, AWS deployment. Moved out of `README.md` and `CLAUDE.md` on 2026-10-17 and kept as written. The reference part describes the feature as the README did; the dated notes record decisions, lessons and the evidence behind them, newest last, so an older sentence can be superseded by a later one or by a marker such as "(removed 2026-10-14)". Read this file before touching the area; the rules that apply everywhere are in `AGENTS.md`.

## Reference (from the README)

Early days. Auth is real: email + password against the Cognito user pool `lily-users` through Amplify Swift, configured in code (no JSON file in the bundle), with the verification code Cognito emails after sign-up entered in the app; Apple and Google stay on the sheet and answer "Coming soon" until the pool has identity providers. Events and profiles come from the Laurel backend when it runs locally (see [Backend](#backend)) or from in-memory mocks with `-mock-events`; `-mock-auth` swaps Cognito for a mock. The AWS side (Laurel on Fargate at `https://api.iskra.red`, DynamoDB, the Cognito user pool) is defined and deployed by the `iris-dc/rose` CDK repository; release builds point at it and send the Cognito access token as a Bearer (see [AWS deployment](#aws-deployment)).

- Session persistence across relaunch: the guest choice, and the signed-in user (Amplify keeps the tokens in the keychain and refreshes them; the app only caches who is signed in). A relaunch checks the cached user against the pool (since 2026-10-11): one whose refresh token expired is dropped and the app opens signed out, one that cannot be checked offline is kept and the backend's 401 decides (and a refresh token the pool refuses later ends the session mid-run with the popup, 2026-11-01), a sign-out interrupted before the pool was told is finished, and a pool session left behind a guest choice is ended with the guest standing.

### Architecture notes

- **Session state machine.** `SessionController` owns `SessionState` (`loading` (removed 2026-10-17: the state starts from the cache, see the dated note at the end), `signedOut`, `guest`, `signedIn`). Views only read it; all transitions are methods on the controller.
- **Auth is Cognito through Amplify, behind two seams.** `AuthService` (`restoreSession`, `signIn(with:)`, `signUp`, `confirmSignUp`, `resendConfirmationCode`, `signOut`) is what the app calls; `CognitoAuthService` implements it, and `AuthTokenProvider`, over a `CognitoClient`, the thin mockable surface the service needs (`isSignedIn`, `accessToken`, `currentUser`, `fetchEmail`, `signIn`, `signUp`, `confirmSignUp`, `resendCode`, `signOut`, failing with `CognitoClientError`). `AmplifyCognitoClient` is the one file that imports Amplify: it maps `AuthError`/`AWSCognitoAuthError` to `CognitoClientError`, reads the access token from `fetchAuthSession()` (Amplify refreshes it), and configures Amplify once, on its first call, from `AmplifyConfigurationBuilder` (the legacy `awsCognitoAuthPlugin` JSON built from `AppConfig.Cognito`, stating `USER_SRP_AUTH` explicitly) instead of an `amplifyconfiguration.json` in the bundle. Configuring on first use rather than at construction keeps Amplify out of the unit tests, which build the default composition root. `CognitoAuthService` maps the client errors to `AppError` (wrong or unknown credentials to `invalidCredentials`, since the pool hides user existence; `emailNotConfirmed`, `emailTaken`, `invalidConfirmationCode`, `tooManyAttempts`, `sessionExpired`), makes the `AuthUser` from `sub` and the email attribute (`AuthUser.displayName(fromEmail:)`) (removed 2026-10-31: `AuthUser` is `{id, email?}`, the name is the backend's profile, see the dated note), signs the pool out again when that read fails after the pool accepted the sign-in (or on a restore without a cached user), so the app is never a guest over a pool session, and answers Apple and Google with `providerUnavailable` ("Coming soon") until the pool has identity providers. Since 2026-10-11 `restoreSession()` also asks the pool for a token before trusting the cache (Amplify keeps `isSignedIn` true after the refresh token expired; an expired one drops the cached user and signs the pool out, so the app opens signed out, while a check that fails offline keeps the user and the backend's 401 decides), finishes a sign-out interrupted before the pool was told (`StoredSession.signingOut`, written before Amplify is asked and cleared once it answered) and ends a pool session found next to a guest choice, the guest standing; every compensating pool sign-out goes through `signOutOfPool(after:)`, whose own failure is logged ("Pool sign-out after <step> failed too"), the one line that explains a later launch's silent sign-in. `confirmSignUp` answers a `ConfirmOutcome` (`signedIn`, `confirmedButSignInFailed`, `failed`): a confirmed account whose sign-in did not land is reported once and the email form returns to sign-in, because the pool refuses a second confirmation.
- **SessionStore is a hint, not truth.** It stores the guest choice and the signed-in user as last seen, so a relaunch shows the profile without a round trip; `CognitoAuthService` only trusts a cached `.signedIn` while Amplify still has a session whose refresh token is alive (a check that cannot be made offline keeps it) and drops it otherwise; a `.signingOut` marker records a sign-out the pool has not confirmed yet, so the next launch finishes it, and a guest choice always outranks a leftover pool session. Tokens never live there: Amplify keeps them in the keychain. The mock stores its fake session in the same place.
- **Networking seam:** repositories depend on the `APIClient` protocol and describe a call as an `APIRequest` (method, path, query items, optional `Encodable` body, response type). `URLSessionAPIClient` builds the URL from the base URL it is given (`AppDependencies.apiBaseURL(from:logger:)`: `AppConfig.API.baseURL` for the build configuration, or the `-api-base-url` launch argument in debug builds), sends and decodes JSON with the shared conventions in `APIJSONCoding`, adds `X-App-Version` on every request and `X-Local-User-Id` in debug builds when a user is signed in, and turns non-2xx answers into `APIError.http(status:body:)` with the backend's `{code, message}`; transport failures stay `URLError`. `APIClient.send(_:failingWith:)` then maps known backend codes to their `AppError`, other `URLError`s to `.network` and anything else to the caller's fallback, while cancellation passes through untouched so a screen the user left never raises the popup. Request failures are logged with method, path and status (never bodies or headers): a refusal the product expects (a 4xx carrying a known backend code, or any 401 or 429) at warning, a fault (a 5xx, an unreadable body, an unknown code such as `VALIDATION_FAILED`, which signals client-validation drift) at error; a request may name a `logPath` so a secret in the path never reaches the log (the device token's `DELETE` logs `/api/me/devices/<token>`). `BackendErrorCode.appError` is one exhaustive switch, so a code added without a mapping fails to compile.
- **Sign-in flow:** the sheet has a navigation bar with Close (its email form a back button of its own, `auth-back`, which drops the keyboard before the pop; see `design-and-ui.md`, 2026-10-28 and 2026-10-29), mounts its own `.errorPopup`, because a sheet is drawn above the root where the shared popup lives (`ErrorCenter` tracks the mounts and only the topmost draws), and it dismisses when `session.state.user` appears, which also works for guests who are already inside the app. `SignInViewModel` and `EmailSignInViewModel` own their sign-in `Task` and cancel it when the sheet disappears; `SessionController` treats `CancellationError` as a quiet exit, holds one authentication slot for sign-in, sign-up and confirmation alike, and `signOut()` clears local state before the remote call and ignores re-entry. Email sign-in and sign-up answer an `EmailAuthResult` (`signedIn`, `confirmationRequired`, `failed`): a sign-up the pool wants confirmed, or a sign-in refused because the email was never confirmed, is not an error and shows no popup; `EmailSignInViewModel` switches its `mode` to `.confirm`, where `canSubmit` needs `AppConfig.Cognito.confirmationCodeLength` digits, `submit()` runs `SessionController.confirmSignUp(email:code:password:)` (confirm, then the normal sign-in with the kept password; it answers a `ConfirmOutcome`, and on `confirmedButSignInFailed` the form returns to sign-in with the email and password kept, since the pool refuses a second confirmation, while a refused code keeps the confirm step and its code), `resendCode()` asks for a new code and the mode toggle reads "Back to sign in". `UserDefaultsSessionStore` logs cache hit, miss and invalidation and discards an unreadable blob with a warning.

### Backend

Events and profiles come from **Laurel**, the Spring Boot backend (its own repository), which the app reaches at `AppConfig.API.baseURL`. The base URL follows the build configuration and the device: **debug** builds on the **simulator** use `AppConfig.API.localBaseURL`, `http://localhost:8080` (the Mac's loopback), while **release** builds and **debug builds on a phone** use `AppConfig.API.productionBaseURL`, `https://api.iskra.red` (Laurel on AWS, deployed by `iris-dc/rose`; see [AWS deployment](#aws-deployment)); a phone's loopback is the phone, and an app opened from the home screen gets no launch arguments, so a debug build there would otherwise answer "You're offline" to everything.

**Simulator.** The simulator shares the Mac's loopback interface, so a Laurel started locally with its `local` profile (DynamoDB Local, auth bypass, seeded with the same nine fixture events the mocks produce) is all that is needed: start it, run the app, and Explore shows the seeded events. Participation is not seeded: against the backend every game shows Join and Home starts empty, while the mocks pre-join every fourth fixture so the tab has content. Plain HTTP to `localhost` needs no App Transport Security exception, because ATS exempts unqualified host names.

**Physical iPhone.** A device on the same Wi-Fi reaches the Mac by its Bonjour name. Add the launch argument `-api-base-url http://<mac-name>.local:8080` to the `lily` scheme (Product → Scheme → Edit Scheme → Run → Arguments; the Mac's name is under System Settings → General → Sharing, "Local hostname"). `-api-base-url` takes a value, the next argument (as `-mock-user-id`, `-realtime-endpoint` and `-app-language` do); `AppConfig.LaunchArguments.value(following:in:)` reads it and `AppDependencies.apiBaseURL(from:logger:)` accepts it when it parses as a URL with a scheme and a host (logged at info as `API base URL overridden: <url>`; anything else is logged at warning and ignored). Like every launch argument it is honoured in debug builds only. Laurel binds all interfaces, so nothing changes on its side (superseded by Laurel's commit of 2026-12-02, marked here 2026-12-26: a local Laurel listens on loopback only, `server.address: ${SERVER_ADDRESS:127.0.0.1}` in its `application-local.yaml`, and Compose publishes its ports on loopback only, `${LAUREL_PUBLISH_HOST:-127.0.0.1}:8080:8080`, so a phone reaches nothing until that one run opts in: `SERVER_ADDRESS=0.0.0.0 SPRING_PROFILES_ACTIVE=local ./gradlew bootRun`, or `LAUREL_PUBLISH_HOST=0.0.0.0 docker compose up`. While it runs so, anyone on that network can act as any local user, the operator included: the `local` profile trusts `X-Local-User-Id`. Opt in for the run that needs it and stop it after. A phone that answers "You're offline" to every request, pull after pull, is a Laurel still on loopback, not the Local Network prompt below); macOS may ask once whether to allow incoming connections for Java. iOS shows the Local Network permission prompt on the first request (the usage text is the `INFOPLIST_KEY_NSLocalNetworkUsageDescription` build setting of the Debug configuration only: a release build ignores the argument and never reaches a `.local` host), and that first request may fail before you tap Allow: pull to refresh.

**Release.** `https://api.iskra.red` takes the Cognito access token the app sends as `Authorization: Bearer <token>`; anonymous reads (`GET /api/events?scope=upcoming`, `GET /api/events/{id}`) work without one, so guests browse, and everything else answers 401 without a valid token, which the app shows as "Session expired" (corrected 2026-11-02, deep-review finding L002: the anonymous reads are the routes Laurel's `SecurityConfig` permits, `GET /api/events` with `scope=upcoming` (`joined` is 401), `GET /api/events/{id}`, `GET /api/groups`, `GET /api/groups/{id}`, `GET /api/groups/{id}/events`, `GET /api/groups/{id}/tournaments`, `GET /api/tournaments` and `GET /api/tournaments/{id}`, whose answer to a guest is the root alone with `entries`, `matches` and `standings` empty since 2026-11-01, plus the legal pages `/terms` and `/privacy`; a private group or tournament is hidden by the service, not the chain; a bad token on a public route is still a 401; the guest Explore, Discover groups, Discover tournaments and the public group and tournament details rely on this list, so a change to Laurel's `SecurityConfig` must reach both repositories).

Without a backend, launch with `-mock-events`: `MockEventRepository` serves the fixtures and joins, leaves and creates in memory (a created game is hosted by the signed-in mock user under the host name "You", with the draft's client id as its id), and `MockProfileRepository` accepts every display name (since 2026-10-31 it mirrors Laurel: a profile created on the first read with the default "Player", a rename trimmed and capped at 32 code points). Previews use the same mocks through `AppDependencies.makeMock()`, and the UI tests pass the argument so they never depend on a running server. Without either, every list load and join reports "You're offline" through the popup, and the lists show the refreshable "Couldn't load events" state (the landing makes no request; its miniatures draw the fixtures).

**Identity.** The user id is the Cognito `sub`. The app authenticates with the Cognito **access token** (`Authorization: Bearer <token>`, `AppConfig.API.Headers`), read per request from an `AuthTokenProvider` (`CognitoAuthService` over Amplify, which refreshes tokens itself); a guest has none and sends no `Authorization` header, and the client asks for one only while the app's session has a user (`IdentityProvider.currentUserID`), so a token Amplify still holds after a sign-in the app rolled back never personalises a guest's requests (since 2026-12-25 a signed-in user's request is sent only with a token, and a 401 on a request that carried one is repeated once with a renewed token before the session ends: the dated note at the end). A 401 from the backend maps to `AppError.sessionExpired` and a 429 (Laurel's rate limit, code `RATE_LIMITED`) to `AppError.rateLimited`, whatever was asked and before the code lookup (`APIError.appError(fallback:)`); the popup then reads "Slow down a moment". Locally, Laurel's `local` profile still bypasses auth for requests **without** a Bearer header and trusts the `X-Local-User-Id` header a **debug build** adds for the signed-in user (`AppConfig.API.sendsLocalUserHeader`, `true` only under `#if DEBUG`); a debug build signed in through Cognito sends a real token too, which the local Laurel validates for real, so start it with the pool and client ids (`COGNITO_USER_POOL_ID=eu-central-1_JmfE31ODT COGNITO_APP_CLIENT_ID=54dul3essertek166u2st78s4a`); it ignores the local header when a Bearer token is present. A guest against the local backend runs as its `local-dev` user, which the backend treats like any other user; it is the app that hides Join and Leave for guests (`Participation.hidden`), so a header-less `curl` can join as `local-dev`. The header value comes from an `IdentityProvider` (`SessionIdentityProvider` reads `SessionController.state.user?.id`), so the client never depends on the session controller. Right after a successful sign-in the app `PUT`s the user's display name to the profile endpoint, fire and forget, so the backend can stamp the host's name onto events; a failure is logged, never shown (removed 2026-10-31: the app writes a name only when the user saves one on Profile).

**Contract, in words.** JSON, UTF-8, ISO-8601 instants in UTC (`2026-09-13T17:00:00Z`; the app also reads fractional seconds and always writes without). Every request carries `X-App-Version: <CFBundleShortVersionString> (<CFBundleVersion>)`, e.g. `1.0 (42)` (`AppConfig.API.Headers.appVersion`; the value is an `AppVersion` read once from `Bundle.main` and injected into `URLSessionAPIClient`, so tests pin it), so the backend can tell app versions apart in its logs and statistics. Query values are percent-encoded with `+`, `&` and `=` escaped (`URLComponents.percentEncodedQuery`), because `URL.append(queryItems:)` left a `+` bare and Laurel's servlet layer read it as a space. `GET /api/events?scope=upcoming|joined` lists events: `joined` returns the caller's upcoming events, hosted ones included, uncapped and ascending by start (past games are not listed); `upcoming` is capped at 100 (Laurel's `events.upcoming-limit`) and **ordered by relevance for the caller, not by start**. Explore sends the user's position with that request as `lat` and `lon` when it is known (`EventRepository.events(in:near:)`; `Coordinate.rounded(toDecimals:)` at `AppConfig.Events.positionPrecision`, two decimals, about a kilometre, printed with fixed decimals and a `.` whatever the locale; never sent with `joined`), and the backend weighs distance, the event types the caller views and joins, the hosts they join, their own participation and the start time; a guest with a position gets distance and time, without one the plain start order, and the app tolerates any order (a game created from Explore goes to the top of that list, by start time on Home). `POST /api/events/{id}/participants` joins and `DELETE` on the same path leaves; both return the updated event. `PUT /api/events/{id}` (`UpdateEventPayload`: the create body without `clientEventId` and `groupId`, an absent optional removing the stored one) replaces every editable field for the host and returns the event; `403 NOT_HOST` ("Not your game") for anyone else, `409 CAPACITY_TOO_LOW` ("Too few spots") when the new capacity is below the people already in, which the form prevents beforehand by flooring the stepper at that count (neither applies while the edit allows extra players, when the capacity is a target the host may set below them, nor when it sends none, which lifts the limit), and anything else without copy becomes `.eventUpdateFailed` ("Couldn't save your changes"). `POST /api/events` creates a game and answers `201` with the event, the caller as host and first participant; the body (`CreateEventPayload`) carries `clientEventId`, `title`, `type`, `startsAt`, `location {name, coordinate}`, the optional `capacity` (left out for a game without a limit), `allowsExtraParticipants` (always sent; `true` makes a capacity the number of players needed, so joins past it are accepted and the game is never full) and the optional `description`, `lookingFor`, `skillLevel` and `price`, left out when blank or free. `clientEventId` is a UUID the app chooses once per draft (`EventDraft.clientId`) and sends with every attempt; the backend uses it as the event id (lower-cased), so a create repeated after a lost answer or a `TRY_AGAIN` gets the same game back instead of making a second one, and `409 EVENT_ID_TAKEN` means another user's game already has that id. `EVENT_ID_REUSED` (409, the same id retried with a different body) is handled the same way: the app knows neither code, maps both to `.eventCreationFailed`, and its refetch of the id then finds the game that did land (superseded 2026-11-01: see below). The form's limits (`AppConfig.Events.Creation`: 80 UTF-16 units of title, 120 of place name, 1000 of description, 300 of "looking for", counted with `utf16.count` because Bean Validation's `@Size` counts Java's `String.length()`, so an emoji is two; 2 to 200 players; a price with at most seven integer digits and two decimals) mirror the backend's constraints, so a draft that passes on the device never earns a `400 VALIDATION_FAILED`; the app additionally requires a start at least 15 minutes ahead, where the backend only requires the future. `PUT /api/profile` with `{"displayName"}` returns the profile. An event carries `id`, `title`, `type` (`EventType`, including `other`), `startsAt`, `location {name, coordinate {latitude, longitude}}`, `capacity` (absent for a game without a limit), `allowsExtraParticipants` (read as `false` when absent, so older payloads and fixtures keep decoding), `participantCount`, `hostUserId`, `hostName`, `isJoined` (whether the caller participates) and the optional details `description`, `lookingFor`, `skillLevel` (`beginner|intermediate|advanced`) and `price {amount, currencyCode}` (a JSON number, absent means free); optional fields are absent, never `null`, and `SportEvent` decodes the shape directly, key for key. Failures carry `{"code", "message"}`: `EVENT_NOT_FOUND` (404), `EVENT_FULL`, `ALREADY_JOINED`, `NOT_A_PARTICIPANT`, `HOST_CANNOT_LEAVE`, `TRY_AGAIN` (409; the last means the write lost a race with another player or was throttled by DynamoDB and is safe to repeat) `VALIDATION_FAILED` (400) and `RATE_LIMITED` (429, with a `Retry-After` header; the app maps it to `.rateLimited`, "Slow down a moment", by the code and by the status alone when the body is missing, the way a 401 becomes `.sessionExpired`, whatever was asked); the first six map to their own `AppError` cases and copy, anything else (including `EVENT_ID_TAKEN`) (superseded 2026-11-02 for `EVENT_ID_TAKEN`: a case of its own mapping to the same `.eventCreationFailed`, so the popup is unchanged and the client logs it at warning) becomes `.eventsUnavailable` on a read, `.participationFailed` on a join or leave and `.eventCreationFailed` ("Couldn't create your game") on a create, and a transport failure becomes `.network`. `GET /api/events/{id}` returns one event: the detail screen fetches it after any of the 409s, and after a 500 or a transport failure on a join or leave (the write may have committed before the answer was lost), so the count on screen and in the lists behind it is the server's before the popup explains the refusal; a `TRY_AGAIN` is first repeated once after `AppConfig.API.tryAgainDelay`.

(2026-11-01) Every build from Xcode reports `1.0 (1)`; only `./scripts/ci.sh release-archive <n>` numbers a build (`CURRENT_PROJECT_VERSION` on the command line at archive time, `docs/notes/build-test-and-simulator.md`), so the statistics' version dimension separates archives, not developer builds.

**Usage statistics.** The taps the backend cannot see for itself are reported by a signed-in user to `POST /api/interactions` (`Core/Statistics`): `event_viewed` (event id, type and host id) when a detail opens, `filter_applied` when the filter panel closes on a changed filter or "Show all events" is tapped, and `presentation_changed` (`list` or `map`). The body is `{"interactions": [{"kind", "occurredAt", ...}]}` with at most `AppConfig.Statistics.batchSize` entries, answered `202 {"accepted": n}`. A `filter_applied` carries the **shape** of the filter (`FilterSummary`: the selected type names (at most `AppConfig.Statistics.maxFilterTypes`, 32, Laurel's cap; the first sorted names), the radius in metres, and whether a price cap, a level, a date range or "open spots only" is set (superseded, marked 2026-12-26: the cap is 48 since 2026-11-11, Laurel's `FilterSummaryDto.MAX_TYPES`; since the filter rework of 2026-11-26 the summary is `types`, `maxDistanceMeters`, `minAttendees`, `timesOfDay`, `skillLevel`, `hasDateWindow` and `openSpotsOnly`, with no price flag; and `Interaction` has eight kinds, `group_viewed`, `group_search_performed`, `chat_opened`, `tournament_viewed` and `coach_viewed` beside the three this paragraph names)), never the amount, the dates or any text; no interaction carries a coordinate, by construction of `Interaction`. `RemoteInteractionRecorder` buffers them per user and posts when `batchSize` (10) have gathered, `flushDelay` (30 s) after the first one, when the app goes to the background (`AppRootView`), or before a sign-out while the Bearer still goes out (`RemoteInteractionRecorder` is a `SessionObserver`; capped at `AppConfig.Statistics.signOutFlushTimeout`, 3 s, and what is still buffered once the session has ended is dropped); the buffer is capped at `maxBuffered` (100, oldest dropped) and a failed post is a warning under the `.statistics` log category, never a popup or a retry. **Guests send nothing, ever**: an interaction recorded without a signed-in user is dropped on the spot, and entries recorded for a user who signed out before the flush are dropped then. Mock runs (`-mock-events`, previews, UI tests) use `NoOpInteractionRecorder`. The backend records joins, leaves, creates and list views itself, keeps per-user aggregates and a Firehose stream to S3 (see the `iris-dc/rose` and `iris-dc/laurel` READMEs); only the Cognito `sub` identifies a user there.

### AWS deployment

The infrastructure lives in the `iris-dc/rose` CDK repository (eu-central-1): an Application Load Balancer in front of one ECS Fargate task running Laurel at `https://api.iskra.red` (Route 53 zone `iskra.red`, ACM certificate), three on-demand DynamoDB tables, a Cognito user pool `lily-users` (email + password; Apple and Google identity providers are follow-ups) with the app client `lily-ios`, CloudWatch alarms and a monthly budget. The pool id and the client id the app will need are the `UserPoolId` and `UserPoolClientId` outputs of rose's `RoseAuthStack`. Pushing to `rose/main` deploys, and a green `laurel/main` run triggers a rose deploy with that commit.

Release builds point at `https://api.iskra.red` (`AppConfig.API.productionBaseURL`) and send the Cognito access token as a Bearer: `AppDependencies.makeDefault()` wires `CognitoAuthService(client: AmplifyCognitoClient(...))` as both the `AuthService` and the API client's `AuthTokenProvider`, with the pool and client ids from `AppConfig.Cognito` (no `amplifyconfiguration.json`; the file names stay git-ignored so a generated one can never ship by accident). The backend validates issuer, expiry, `token_use == access` and `client_id`. Apple and Google identity providers in the pool are the follow-up. See `CLAUDE.md` for the reasoning. (Superseded 2026-10-17, marked 2026-12-26: `CLAUDE.md` holds Claude Code specifics alone since that day; the reasoning is in the next section, taken from it, and in the dated notes.)

## From the former CLAUDE.md Backend section

- **Identity stays in Cognito** (Apple, Google, email + password). The backend never issues credentials; it validates Cognito JWTs (`spring-boot-starter-security-oauth2-resource-server` against the user-pool JWKS) and reads the user id from the `sub` claim. The iOS `AuthService` interface is shaped 1:1 after Amplify.Auth for this reason.
- **Business logic and data live in Laurel**, a Java Spring Boot 4 backend in its own repository (`../laurel`, GitHub `iris-dc/laurel`) with its own `CLAUDE.md`, Gradle build and GitHub Actions on a Linux runner; iOS CI stays on macOS. It validates Cognito JWTs with `spring-boot-starter-security-oauth2-resource-server`, stores data in DynamoDB (on-demand), and runs as one small ECS Fargate task behind an ALB at `https://api.iskra.red` while traffic is low (watch idle cost against Lambda + SnapStart); the infrastructure is the `iris-dc/rose` CDK repository (`../rose`). Its `GET /api/me` returns the caller's `sub`. Decided 2026-09-22 with Laurel and rose: the app sends the Cognito **access token** as `Authorization: Bearer <token>`; Laurel validates issuer, expiry, `token_use == access` and `client_id`; anonymous reads (`GET /api/events?scope=upcoming`, `GET /api/events/{id}`) need no token, everything else answers 401 without one (superseded 2026-11-02: see the Reference sentence above for Laurel's full list).

## Rules moved from `AGENTS.md` (2026-12-26)

`AGENTS.md` had grown to 355 lines against its own "under about 300" (review finding LDOC-03). What follows left it on 2026-12-26 and is in force as before: each item reads as it stood there, and `AGENTS.md` points here. A rule changed later is changed here, with its date.

- **How `restore()` settles a disagreement.** The pool wins, an unreachable pool keeps the cache; a refresh token the pool refuses later ends the session once, through `endExpiredSession()` and the "Session expired" popup. The dated entries below hold the rules in full (2026-10-17, 2026-11-01 and 2026-12-25).
- **A phone against a Laurel on the Mac.** `AppConfig.API.baseURL`: debug on the simulator `http://localhost:8080`, everything else `https://api.iskra.red`; `-api-base-url http://<mac-name>.local:8080` points a debug device build at a Laurel on the Mac, which listens on loopback only unless that run opts in (`SERVER_ADDRESS=0.0.0.0 ./gradlew bootRun`, or `LAUREL_PUBLISH_HOST=0.0.0.0 docker compose up`): while it does, anyone on the network can act as any local user.
- **The local profile's header and the Cognito ids.** A local Laurel (`local` profile, DynamoDB Local) trusts `X-Local-User-Id`, which the app sends in debug builds only (`AppConfig.API.sendsLocalUserHeader`), never logged; a debug build signed in through Cognito sends a real Bearer too, so start Laurel with `COGNITO_USER_POOL_ID=eu-central-1_JmfE31ODT COGNITO_APP_CLIENT_ID=54dul3essertek166u2st78s4a`.
- **A list read row by row.** Hand-written `init(from:)` only to default a missing key or to read a list row by row (`decodeRows(_:forKey:)`: a row the app cannot read is left out of a `Page`, the inbox's page or a bare list and logged by index, kind and id; one object still fails whole, and so does a list that keeps none of its rows).
- **The tolerant wire enums**, as `AGENTS.md` listed them (the list is kept in the root `EGM.md`, "Wire tolerance", from now on): `EventType`, `SkillLevel`, `MessageKind`, `GroupKind`, `InboxItemKind`, `AttachmentKind`, `TournamentFormat`, `TournamentStatus`, `EntryStatus`, `MatchStatus`, `MatchSlot`, `InviteStatus`, `InviteCandidateSource`, `MembershipChange.Kind`, `BookingStatus`, `BookingRole`, `BookingEvent`, `ReviewTag`, `PackStatus`, `PackEvent`, `PremiumSource`.
- **Since when the features are on.** Groups, chat and tournaments are on in every configuration since the AppSync realtime transport landed, 2026-11-13; coaches since 2026-12-06.

## Dated notes

- **Backend calls go through one seam.** `Core/Networking/`: repositories depend on the `APIClient` protocol and build an `APIRequest` (method, path, query, optional `Encodable` body, response type); `URLSessionAPIClient` is the only type that knows URLs, headers and JSON conventions (`APIJSONCoding`: ISO-8601 instants, read with or without fractional seconds, written without). Every path lives in `AppConfig.API`, and so does the base URL per build configuration: `localBaseURL` (`http://localhost:8080`; the simulator reaches the Mac's loopback, and ATS exempts unqualified host names, so no plist exception) is `baseURL` under `#if DEBUG && targetEnvironment(simulator)`, `productionBaseURL` (`https://api.iskra.red`) otherwise (since 2026-10-17: a debug build opened from a phone's home screen gets no launch arguments, so the scheme's `-api-base-url` does not reach it, and with `localhost` as its default it answered every request with "You're offline", the phone's loopback being the phone; a debug build on a device now talks to production by default, and `-api-base-url http://<mac-name>.local:8080` still points it at a Laurel on the Mac). `api.iskra.red` is defined by the `iris-dc/rose` CDK repo at `../rose` (Laurel on Fargate behind an ALB; Cognito pool `lily-users`, client `lily-ios`, ids in the `RoseAuthStack` outputs; it resolves only after rose's first-time setup) and takes the Cognito access token the app sends as a Bearer (anonymous reads work without one; see the Cognito note below). A debug build on a physical iPhone reaches a Laurel on the same Wi-Fi through the one launch argument that takes a value, `-api-base-url http://<mac-name>.local:8080` (`AppConfig.LaunchArguments.apiBaseURL`; the value is the next argument, read by `AppConfig.LaunchArguments.value(following:in:)`, which returns `nil` when the flag is missing, last, or followed by another `-` flag); `AppDependencies.apiBaseURL(from:logger:)` takes it when it parses as a URL with a scheme and a host (info `API base URL overridden: <url>` under `.network`), otherwise warns and keeps `AppConfig.API.baseURL`, and hands the result to `URLSessionAPIClient(baseURL:)`. The device shows the Local Network permission prompt once (`INFOPLIST_KEY_NSLocalNetworkUsageDescription` in the app target's Debug block of the pbxproj only, because a release build ignores the argument and must not ship a development-only permission string; there is no build-setting form of `NSAppTransportSecurity`, and a `.local` host name needs none) and the first request may fail before it is answered: pull to refresh. Use `client.send(request, failingWith: fallback)` from repositories: it maps the backend's `{code, message}` codes to `AppError` (`APIFailureMapping.swift`), other `URLError`s to `.network`, everything else to the fallback, and lets cancellation through untouched. Fakes: `FakeAPIClient` records requests and replays queued responses; `StubBackend` + `StubURLProtocol` stub a unique host per test for the real client.
- **The local identity header is debug-only.** Laurel's `local` profile bypasses auth for requests without a Bearer header and trusts `X-Local-User-Id` on them. `AppConfig.API.sendsLocalUserHeader` is `true` only under `#if DEBUG`; the value comes from an `IdentityProvider` (`SessionIdentityProvider`, which reads `sessionController.state.user?.id`; `AppDependencies` links it after the controller exists because the controller's own profile sync goes through the client; superseded 2026-10-31: the sync is gone, the repositories are still built around the provider before the controller exists, so the link stays). Never send it in release, never log it. A debug build signed in through Cognito sends a real Bearer token too, which the local Laurel validates for real and prefers over the header, so start it with `COGNITO_USER_POOL_ID=eu-central-1_JmfE31ODT COGNITO_APP_CLIENT_ID=54dul3essertek166u2st78s4a`. `-mock-events` swaps both repositories for in-memory mocks; the UI tests pass it and must keep passing without a backend.
- **Cognito through Amplify Swift (2026-09-22).** `amplify-swift` (up to next major from 2.61.0; `Amplify` and `AWSCognitoAuthPlugin` products, app target only) is configured **in code**, once, from `AppConfig.Cognito` (`region`, `userPoolId`, `appClientId`, the `RoseAuthStack` outputs) through `AmplifyConfigurationBuilder` (the legacy `awsCognitoAuthPlugin` JSON with `CognitoUserPool.Default` and `Auth.Default.authenticationFlowType = USER_SRP_AUTH`, decoded into Amplify's `JSONValue`; the Gen2 `AmplifyOutputs.data` shape exists in 2.61 but cannot state the flow, and the pool's `lily-ios` client allows SRP + refresh only): no `amplifyconfiguration.json` in the bundle, nothing to keep in sync by hand, and the `.gitignore` entries stay so a generated one can never ship. `AmplifyCognitoClient` (`Core/Auth/Implementations`, the only file importing `Amplify`, `AWSCognitoAuthPlugin` and `AWSPluginsCore`) configures Amplify lazily on its first call behind one static `Task`, not in `AppDependencies` at construction, because the unit tests build the default composition root (`makeDefault(arguments: [])`) and nothing there may reach Amplify; it also signs a stale Amplify session out before a sign-in, since Amplify answers `invalidState` otherwise. Seams: `CognitoClient` (`isSignedIn`, `accessToken`, `currentUser` (sub + username), `fetchEmail`, `signIn` → `CognitoSignInStep` done / confirmationRequired / otherStep(name), `signUp` → `CognitoSignUpStep`, `confirmSignUp`, `resendCode`, `signOut`; errors as `CognitoClientError`) and `AuthTokenProvider` (`accessToken() async -> String?`). `CognitoAuthService` implements `AuthService` and `AuthTokenProvider` over the client: restore trusts a cached `.signedIn` only while Amplify has a session (else it clears it) (superseded 2026-10-11: the restore order is in the deep-review bullet), sign-in loads `currentUser` + `fetchEmail` into `AuthUser(id: sub, displayName: AuthUser.displayName(fromEmail:), email:)` and caches it in the `SessionStore` (tokens stay in Amplify's keychain; `StoredSession` doc updated); when either read fails after the pool accepted the sign-in (or on a restore that found no cache) it signs the pool out again (`client.signOut()`, a warning under `.auth`) and rethrows, so the pool and the app never disagree about who is signed in (2026-09-26), a sign-in answering "confirm sign-up" throws `.emailNotConfirmed`, and `.apple`/`.google` throw `.providerUnavailable` ("Coming soon" in the popup; the buttons stay). Error mapping: notAuthorized/userNotFound/invalidPassword → `.invalidCredentials` (the pool hides user existence), userNotConfirmed → `.emailNotConfirmed`, usernameExists → `.emailTaken`, codeMismatch/codeExpired → `.invalidConfirmationCode`, limitExceeded → `.tooManyAttempts`, network → `.network`, sessionExpired → `.sessionExpired`, other → `.authFailed(.email)`. `URLSessionAPIClient(tokenProvider:)` sets `Authorization: Bearer <token>` per request when the provider has one and `identity.currentUserID` is set (the Bearer follows the app's session, not Amplify's keychain, so the provider is not even asked for a guest; never logged; `nil` provider under the mock) and `APIError.appError(fallback:)` maps any 401 to `.sessionExpired` and any 429 to `.rateLimited` before the code lookup (Laurel's 429 carries `RATE_LIMITED` and a `Retry-After` header; the app reads neither, the copy "Slow down a moment" just asks for a pause). Every request also carries `X-App-Version: <CFBundleShortVersionString> (<CFBundleVersion>)` (`AppConfig.API.Headers.appVersion`), the `headerValue` of an `AppVersion` (`Core/Networking/Models`, keys in `AppConfig.Version`) read once from `Bundle.main` by default and injected into `URLSessionAPIClient(appVersion:)`; the tests pin `1.0 (42)`, and the value is never logged. **Confirm flow:** `SessionController.signUp` and `signIn(withEmail:)` return `EmailAuthResult` (`signedIn`, `confirmationRequired`, `failed`; `signIn(with:) -> Bool` stays for providers); `.confirmationRequired` shows no popup and `EmailSignInViewModel` switches `mode` to `.confirm` (`EmailAuthMode`): one code field (`numberPad`, `.oneTimeCode`, identifier `auth-confirmation-code`; superseded 2026-12-03: six boxes drawn over that field, `CodeBoxesField`), Confirm (`auth-submit`, enabled at `AppConfig.Cognito.confirmationCodeLength` digits) runs `confirmSignUp(email:code:password:)` (confirm, then the normal sign-in with the kept password; answers `ConfirmOutcome` since 2026-10-11), "Resend code" (`auth-resend-code`) and the mode toggle (`auth-mode-toggle`) reading "Back to sign in"; copy in `AppBranding` (`confirmEmailTitle` "Check your email", `confirmEmailSubtitle(email:)`). Launch arguments: `-mock-auth` (mock, no token provider), `-mock-auth-confirm` (mock with `.requireConfirmation(code: AppConfig.Auth.mockConfirmationCode)`, "123456"), `-mock-auth-fail` (mock failing with `.network`); fail beats confirm beats plain (`AppDependencies.mockAuthBehavior(from:)`), so the UI tests add one to their default `-mock-auth`. `AmplifyCognitoClient` only runs when none is present, so tests and UI-test runs never configure Amplify. A refresh token that expired keeps `SessionController` signed in while every call answers "Session expired" until the user signs out and in again; automatic sign-out on that is a follow-up (since 2026-10-11 an expired refresh token is dropped on the next launch; the mid-session sign-out stays open) (closed 2026-11-01, see the dated note below). Provider sign-in is stubbed until the pool has Apple and Google identity providers. Tests: `CognitoAuthServiceTests` (over `FakeCognitoClient` in `lilyTests/Support/AuthDoubles.swift`), `AmplifyConfigurationBuilderTests`, `SessionControllerConfirmationTests`, the confirm cases in `SignInViewModelsTests`, the bearer cases in `URLSessionAPIClientTests`, the 401 case in `RemoteEventRepositoryTests`, the auth selection in `AppDependenciesTests`; UI: `LilySignInTests/testEmailSignUpConfirmsWithTheCodeAndLandsInApp`. `ci.sh` passes `-skipPackagePluginValidation`: `smithy-swift` (transitive via the AWS SDK) ships a build plug-in that `xcodebuild` refuses to validate without an interactive approval.
- **Cached-first session restore (2026-10-17, on the user's report that the app showed a dark screen for seconds).** `SessionController.init` reads the `SessionStore` and starts from it (`.signedIn(cached user)`, `.guest`, or `.signedOut` for nothing and for a `.signingOut` marker), so the first frame is the landing or the shell and `SessionState.loading` and the `LaunchView` with the wordmark are gone (`Wordmark`, `LilyTheme.Fonts.wordmark`, `Typography.wordmarkTrackingPerPoint` deleted; the system's generated launch screen covers the process start). `restore()` is idempotent: the first call starts one `Task` that asks `authService.restoreSession()`, later calls join it. The answer is settled over the state the first frame showed, and only when the state is still that one (a sign-in or sign-out made meanwhile wins, logged at debug "Session changed during the restore check"): a session equal to the cache logs "Session verified" at debug; a session the cache missed sets `.signedIn` ("Session restored for user"); (since 2026-12-25 never on a fresh install: the entry of that date); nil over a cached user runs `endCachedSession(of:)`, which cancels the profile sync, awaits `sessionWillEnd`, clears a `.signedIn` store, sets `.signedOut` and calls `sessionDidEnd`, logged at warning "Cached session dropped: the pool has no session for user"; nil over a guest or nothing keeps "Restored guest mode" / "No stored session". A thrown check keeps the cache ("Could not verify the cached session, keeping it"), where the old restore landed on the store's choice. `AppDependencies.init` picks the start tab from the cached state right after building the controller, so the shell's first frame is on Home for a cached user; `ShellSync.restore()` moves it only when the check changed the state; `ShellSync.run`, `HomeView.loadIfStale()` and `ChatsView.conversationLoads` begin with `await sessionController.restore()`, so no user-scoped load runs before the pool answered (the loads need the access token that same check obtains, so nothing is slower). `signOut()` and the dropped cached session share `endLocalSession()`, which holds `isSigningOut`, so a sign-out tapped while the dropped session warns its observers is turned away and every observer hears the end once; a session that changed hands during the warning (a sign-in landed) stands and the end is dropped. The service's compensating store writes run while the UI is live now; the sub-second window is accepted, and a guest choice made during the check is re-saved over whatever the service wrote (2026-11-01: a sign-out's `.signingOut` marker now survives the check too). Why: on a phone the old flow showed `LaunchView` until Amplify had configured and refreshed the token, one to three Cognito round trips; measured on the simulator the signed-out path reached the landing one second after the tap, and the aurora fade (3.5 s) made even that read as a dark screen. Tests: `SessionControllerCachedRestoreTests` (the init state per stored value, the ended cached session with observers, the kept cache on a failed check, the pool session without a cache, the quiet verified cache, one check per process, a sign-out during the check), `ShellSyncTests.aRunWaitsForTheSessionCheck`, `aRunCancelledWhileTheSessionCheckRunsLoadsNothing`, `restoreMovesTheTabOnlyWhenTheCheckChangedTheState`, `AppDependenciesSessionTests`; `SpySessionObserver.holdsWillEnd` parks the last word; `FakeAuthService` counts restores and holds them (`HoldsRequests`), `SessionHarness.makeController()` builds a second controller over a seeded store.

- **The display name is chosen, never derived (2026-10-31, deep-review finding L024).** Until now `AuthUser.displayName(fromEmail:)` title-cased the email's local part ("jane.doe1987@x" -> "Jane Doe1987"), `SessionController.syncProfile` PUT it to `/api/profile` on every sign-in, and Laurel showed it to anonymous readers as `hostName` and to members on rosters and in chats: personal data the user never chose to publish, with no editor, and every sign-in overwrote a name chosen elsewhere (the seed's "Alex Tester" became "Support+tester1"). Now `AuthUser` is `{id, email?}`; the sign-in writes nothing (Laurel creates every profile with `profile.default-display-name` "Player" on first contact and stamps that); `ProfileStore` (`Features/Profile/State`, a `SessionObserver` registered in `finishWiring`) loads `GET /api/profile` once per session when Profile opens and `rename(to:)` is the one `PUT`; `DisplayNameDraft` refuses a blank name and more than 32 code points (`AppConfig.DisplayName.length`, Laurel's cap measured the same way through `String.codePointCount`, where `wireLength` would count an emoji twice), `DisplayNameViewModel` (a `DraftSubmitting`) saves only a changed valid name, `.contentRejected` reads "Please rephrase" (reworded 2026-12-27 to "That can't be used here": no text is judged by its words, `chat.md`, that date), a codeless failure `.profileUpdateFailed` "Couldn't save your name". The too-long hint is its own key ("Keep your name under %lld characters"): the group and tournament key translates "name" as a thing's title ("Название"), wrong for a person. Names already stored for accounts that signed in before this build stay until the user renames; an event's `hostName` is a creation-time snapshot Laurel never rewrites. A `GET /api/profile` still out when a rename answers is dropped (`ProfileStore.performLoad`, the store already holding the newer name for that user; found in the review the same day), so a slow first load never puts "Player" back over a name just saved. Tests: DisplayNameDraftTests, ProfileStoreTests, DisplayNameViewModelTests, RemoteProfileRepositoryTests, MockProfileRepositoryTests, CodePointsTests, LilyProfileTests.testChoosingADisplayNameOnProfileShowsIt; screenshots under reviews/2026-10-31-display-name/.

- **One rule for a write whose answer was lost (2026-11-01, must-fix L-outcomes of the 2026-10-31 deep review: L029, L030, L049, L081, L088, L094, L408).** `LostAnswer<State>` (`Core/Networking`) is the read-back every write shares: a `.network` or the route's 5xx fallback (`leavesOutcomeUnknown`) is read back before the popup (`refetch`, then `apply`, so the screen agrees with the backend first), a stale-screen refusal (`isWorthAnotherLook`) is read back too but never counted as landed, and `settle(_:despite:intent:)` answers `landed` (the fresh state shows the intent, logged "<what> landed despite <error>; nothing to report"), `didNotLand` or `unresolved` (a failed read-back, "Could not read back after <what>", or an intent the fresh state cannot tell). `WriteGate.run(_:settling:_:)` lets a gate ask it before logging and reporting. `CreateFlow` repeats one `TRY_AGAIN` like every other write (`tryAgainDelay`, `sleep`) and answers a `409 *_ID_REUSED` (our earlier create landed with other details and its answer was lost; Laurel refuses to answer the old body) with the draft as a `PUT` under the same id (`submit(clientID:describing:send:update:)`), so the one stored item carries every field the PUT carries and the sheet closes on the update's answer (what the PUT cannot carry keeps the first tap's and is logged per field: the event's group, `events.md`; the tournament's format, team size, visibility and group, `tournaments.md`); a refused update shows the update route's copy. `EVENT_ID_REUSED`, `GROUP_ID_REUSED` and `TOURNAMENT_ID_REUSED` map to `.createIdReused` (no copy of its own: `CreateFlow` settles it before any popup, and `ErrorMessageMapper` reads it as `.tryAgain` should it ever leak; `*_ID_TAKEN` stays the creation failure, settled by the lookup). Sites: the three create forms, pins (`chat.md`), the vote (`chat.md`), the inbox answers (`inbox-people-and-push.md`), the tournament entry writes (`tournaments.md`), the event detail's join and leave (`events.md`, routed the same day in place of its own refetch). Left on their own read-backs, which the rule does not fit without a behaviour change: `GroupDetailViewModel` (a three-way refetch, fresh / gone / unavailable, where `GROUP_NOT_FOUND` and a `NOT_A_MEMBER` on a leave count as landed and the caller is re-checked before `apply`) and `ChatViewModel+Send` (the catch-up writes the cache itself and the room is checked even when it failed, since the live echo may have landed); and `ProfileStore.renamed(to:despite:)` (`profile-and-feedback.md`, written before the rule; the same shape, a candidate for the next pass). The inbox's read-back is the store's `reload()`, whose `StoreLoader` reports its own failure before the write's error is reported: one popup, since `ErrorCenter.report` replaces `current` within the same turn, but two "Presenting error" lines. Tests: `LostAnswerTests`, `WriteGateTests`, `CreateFlowTests`, `ErrorHandlingTests.everyCodeMapsToItsCase`, `EventDetailViewModelTests`.

- **One rule for answers that outlive the session (2026-11-01, deep-review item L-caller: L077, L075, L080, L384).** An answer that lands after the session changed is dropped, never written into the next caller's store or disk: the caller is read before the request and re-checked after every await with `IdentityProvider.isStillCaller(_:orDrop:logger:)` (debug `.cache` line "<what> for a previous caller dropped", pinned as count plus fragment); loads that may be joined run through `SingleFlight.run(key: userID)` (`StoreLoader`, `ProfileStore`, and since today `MeStore` and `BlockListStore`); a `SessionObserver` whose work writes to disk cancels and drains it in `sessionWillEnd`, registered ahead of the observer that sweeps (`AttachmentLoader` before `DiskAttachmentCache`), since `notifySessionWillEnd` awaits observers in registration order. Nothing in `Core/Auth` changed for this: `SessionController` and `SessionStore` already follow the rule, as does `ProfileStore` (`Features/Profile/State`). The inbox's two guards (`loadOlder`, `markRead`) are now pinned by `InboxStoreConcurrencyTests`.

- **A refresh token the pool refuses mid-session ends the session (2026-11-01, deep-review findings L025, L022, L023).** Until now `CognitoAuthService.token(_:_:)` swallowed Amplify's `sessionExpired` (the pool's refresh token is 30 days and does not slide, rose `refreshTokenDays: 30`; an operator's suspension runs `AdminUserGlobalSignOut`), every request went out bare, Laurel's 401 became the popup "Session expired / Please sign in again" and nothing moved `SessionState`: the user stayed on Home behind that popup with no sign-in path until the process was killed (the sign-in sheet mounts only for guests; a cold relaunch recovered since 2026-10-11). Now `CognitoAuthService` is a `SessionExpiryReporter` (`Core/Auth/Interfaces`): the first token fetch (`accessToken()` or `freshAccessToken()`) refused with `.sessionExpired` fires `onSessionExpired` once (armed again by a token that comes back; `.network`, `.other` and a nil answer never fire it; since 2026-12-25 a nil answer, the pool holding no session, fires it too), and `AppDependencies.wireSessionExpiry` (`+Session.swift`, from `finishWiring`) wires it to `SessionController.endExpiredSession()`, which logs at warning with the user id, ends the local session like `signOut()` (observers' last word, store cleared, state `.signedOut`, so the landing with Sign in shows), reports `AppError.sessionExpired` once unless that popup is already up, then signs Amplify's keychain out through the shared `signOutOfPool()` (`.partial`, since the revoke fails on a dead token). A second report while a sign-out runs is turned away by the sign-out slot; a report with nobody signed in does nothing; the request that found the dead token still goes out bare and fails as before (superseded 2026-12-25: it is not sent; it fails as a refused token without leaving the device, see the note of that date). `restoreSession()` answers nil when the store holds `.signingOut` after the token check: a sign-out that landed during the refresh keeps its marker (before, `loadAndCacheSession` wrote `.signedIn` over it, so a `.failed` pool sign-out could sign the departed user back in on the next launch); the user load runs only over an empty store, and the sign-in path still caches over `.guest` and `.signingOut`. `CognitoAuthService.mapped` logs an `.other(description)` at warning ("Cognito call failed: <description>", Amplify's canned condition text, never the user) before it becomes `.authFailed`, so an `InvalidParameterException`, a trigger failure or a failed Amplify configuration is readable (the 2026-10-30 CI keychain incident was diagnosed outside the log). The mock needs no mirror: it has no token provider, so no mid-session expiry exists in mock runs. `makeDefault`'s `-reset-session` judgement moved to `startsFresh(arguments:logger:)` in `+Session.swift` to keep the function within SwiftLint's body limit. Tests: `CognitoAuthServiceTests` (expiry once, other failures silent, `.other` logged), `CognitoAuthServiceSessionTests` (marker kept during the check; sign-in over a marker or a guest choice), `SessionControllerExpiryTests`, `AppDependenciesSessionTests.aDeadRefreshTokenMidSessionSignsTheUserOutThroughTheRoot`. Not driven on a simulator (no view changed; the landing after a sign-out and the popup are pinned by `LilyProfileTests.testSigningOutReturnsToTheLanding` and by `ErrorMessageMapperTests` and `ErrorCenterTests`); the device check is a signed-in debug build whose test account gets `admin-user-global-sign-out`, then a pull-to-refresh after the access token's hour.
- **Pre-commit review of the 2026-11-01 patches (2026-11-01).** `LostAnswer.settle` re-checks `Task.isCancelled` after a successful `refetch`: a caller cancelled during the read-back (the sheet dismissed, the session ended) is `.unresolved` with nothing applied and no popup, where before the fresh state was applied under the cancelled caller (test `LostAnswerTests.aCallerCancelledDuringTheReadBackGetsNoStateAndNoVerdict`). A legacy session blob carrying `displayName` is now pinned by `UserDefaultsSessionStoreTests.aLegacyBlobWithADisplayNameStillLoadsTheSignedInSession`. Follow-ups recorded, not fixed: `SessionController.endExpiredSession` can report `.sessionExpired` a second time when a 401 follows the first report (the popup re-animates), and an expired refresh token found at launch ends the session silently while the same refusal mid-run shows "Session expired".
- **The email form's text actions are ink (2026-11-01, deep-review finding L554).** `EmailSignInView.textButton` ("Resend code", the mode toggle) was `.borderless` with `.foregroundStyle(Color.lilyAccent)` (2.97:1 over the aurora); it is `lilyTextButton(font: LilyTheme.Fonts.caption)` now (16.95:1 measured on the mode toggle), identifiers `auth-mode-toggle` and `auth-resend-code` unchanged. The rule is in `design-and-ui.md` the same day.
- **Contract samples (2026-11-02, moved here from `AGENTS.md`'s wire-types rule to keep that file within its length).** Contract samples for Laurel's JSON are `ContractSamples` (declared in `lilyTests/Support/NetworkingDoubles.swift`, extended per area in the `*Fixtures.swift` and `AttachmentDoubles.swift` files) and are pinned by tests: a wire type's test decodes the sample and checks the fields, so a change to Laurel's JSON lands in the sample and the type together. The rule itself (key names, omitted optionals, ISO-8601 instants, tolerant kinds) stays in `AGENTS.md`.
- **Three more backend codes and the 413 (2026-11-02, deep-review finding L360).** A mechanical diff of Laurel's `ErrorCodes` (69 constants) against `BackendErrorCode` found three codes Laurel answers on routes the app calls and the app did not name, so their 4xx logged at error as "client validation drifted" while their group and tournament siblings logged at warning: `EVENT_ID_TAKEN` (409 on `POST /api/events`, another host owns the client id) is `eventIdTaken` mapping to `.eventCreationFailed`, the same popup as before, so `CreateFlow`'s refetch by id still finds the other host's game and keeps the failure; `INVITE_LIMIT` (409 on `POST /api/tournaments/{id}/invites`, the tournament has invited `tournaments.max-invited` = 500 distinct people; never answered on a group invite) is `inviteLimit` mapping to the new `.tournamentInviteLimit` ("Can't invite more people / This tournament has invited as many people as it can.") instead of `.inviteUnavailable`'s "Please try again in a moment", which no retry could make true; `REQUEST_TOO_LARGE` (413 `CONTENT_TOO_LARGE`, the JSON body over Laurel's `max-document-length` of 256 KiB) is `requestTooLarge` mapping to the new `.requestTooLarge` ("Couldn't send that / It's larger than the server accepts."), handled with `.network` and `.rateLimited` in `ErrorMessageMapper.transportMessage` since no route's logic ran. The 413 keeps the error level in the log: `URLSessionAPIClient.isRefusal` excludes `AppConfig.API.contentTooLargeStatus` (413) from the refusals, because every body the app sends is bounded far below the limit, so a 413 is the app's drift, not a state the screen expects (`URLSessionAPIClientQueryAndLogTests.aRequestTooLargeAnswerKeepsItsCopyAndLogsAtError`; the two 409s at warning in `anExpectedConflictOnACreateOrAnInviteLogsAtWarning`). "Exhaustive" in `BackendErrorCode`'s doc means the `appError` switch, not a copy of Laurel's list: Laurel's 69 codes are the enum's 61 plus eight that have no case on purpose, the framework and status codes a conforming app never earns (`VALIDATION_FAILED`, `UNAUTHENTICATED`, `INTERNAL_ERROR`, `NOT_FOUND`, `METHOD_NOT_ALLOWED`, `UNSUPPORTED_MEDIA_TYPE`) and the two of the operator routes the app does not call (`REPORT_NOT_FOUND`, `FEEDBACK_NOT_FOUND`), each falling to the route's fallback; `BackendErrorCodeTests` (its own file now, `ErrorHandlingTests.swift` was at the file limit) pins the 61, the eight and every mapping, with the wording "every case of the enum" instead of "every code the backend can answer". The mock tournament invite repository does not mirror the 500-invitee cap: the fixtures cannot reach it. The 413 is recognised by status too, beside the 401 and the 429 in `APIError.appError(fallback:)` (the pre-commit review's finding, 2026-11-02): the load balancer's own 413 carries no `{code, message}` body, and before this it fell to the route's fallback (`SendFailingWithTests.aBodyTooLargeIsRequestTooLargeEvenWithoutACode`).
- **2026-11-02 (wave 4 of the 2026-10-31 review).** `AppError.authCancelled` is gone with its two catalog keys: every path into `AppError.wrapping` filters `CancellationError` first (`SessionController.report`, `MeStore`, `WriteGate`, `CreateFlow`, `LostAnswer`, every `errorCenter.report(error)` site), so the case was unreachable; add it back with the first provider whose sign-in reports a user cancellation. `CognitoAuthService.init` requires `languageCode` (the default read the system language, not the Profile choice). `AuthProvider.Kind` is no longer `CaseIterable`. `ErrorMessageMapper.message(for:)` sends the tournament cases to `tournamentMessage(for:)` directly (wave 3 freed the arm when it folded the transport cases into one); `peopleMessage` ends in `unknownMessage`.

- **Account deletion, stage 1: the client's non-visual machinery (2026-11-07; wire contract `groups-plan/account-deletion-plan.md`, design Part A client end path).** `MeRepository` gains `deletionPlan()` (`GET /api/me/deletion-plan` -> `DeletionPlan`, five advisory counts (six since 2026-12-25, with `bookingsCancelled`: `profile-and-feedback.md`), fallback `.deletionPlanUnavailable`) and `deleteAccount()` (`DELETE /api/me`, asynchronous-accepted 202 with an empty body, replays land in the same job, fallback `.accountDeletionFailed`); a post-completion replay is the tombstone's categorical 401, which `APIFailureMapping` maps to `.sessionExpired` before any body is read (superseded 2026-12-25 for the delete request itself: only the 401 that carries the gate's code is the deletion, `profile-and-feedback.md`), and `DeletionSettle.isLanded` (`.sessionExpired` or `.userNotFound`, the latter accepted for robustness) is the locked sheet's inverted success check. `MockMeRepository` rehearses the machine: claim, replay-while-running success, one more 200 poll, then the 401 everywhere, so the flow settles without a backend. `SessionController`: `beginAccountDeletion()` stands `endExpiredSession()` down (no popup, no early end under the locked sheet; the job's global sign-out makes racing 401s expected), `cancelAccountDeletion()` lifts it, and `endDeletedSession()` (only the acknowledge tap will call it, per the relocation contract's teardown order) gives observers the new `SessionObserver.sessionWillEndWithoutNetwork()` - default forwards to `sessionWillEnd()`, overridden by `PushCoordinator` (the stored registration dropped with no device DELETE: the job removed the rows) and `RemoteInteractionRecorder` (no flush: the gate refuses the account's writes) - then clears the store, ends the state, tells `sessionDidEnd()` (snapshots and stores clear as on every end) and still runs the pool sign-out so Amplify's keychain cannot resurrect the dead session on the next launch. Wire tombstones: an additive optional `deleted` on exactly four representations (`ChatMessage` sender, `SportEvent` host, `Tournament` organizer, `EntryMember`), absent unless true, mapped in one place (`Tombstone`, People/Models) to the localized "Deleted user" (`AppBranding.DeletedUser.name`, seven languages, the native read owed with the recent keys) and `Symbols.deletedUser` (`person.slash`); `TournamentPermissions.organizerProfile` is nil for a tombstoned organizer. Error copy: `peopleMessage` now chains to `accountMessage` (`ErrorMessageMapper+Profile.swift`) for `.deletionPlanUnavailable` / `.accountDeletionFailed` (supersedes 2026-11-02's "peopleMessage ends in unknownMessage"). Tests: `DeletionPlanTests`/`DeletionSettleTests` (the JSON pinned in `ContractSamples.deletionPlan`), `RemoteMeRepositoryTests`, `MockMeAndModerationRepositoryTests` (the state machine), `SessionControllerDeletionTests` (teardown order and the stand-down), `PushCoordinatorSignOutTests`, `RemoteInteractionRecorderTests`, `TombstoneTests`, `TournamentPermissionsTests`.

- **Account deletion, stage 2: the flow's UI over stage 1's machinery (2026-11-07).** `DeleteAccountViewModel`
  (Features/Profile/ViewModels) drives the pinned client sequence: counts summary (zero lines dropped) → destructive
  confirmation → locked sheet sending `DELETE /api/me` and polling `GET /api/me` every
  `AppConfig.AccountDeletion.pollInterval` (2 s; an answering read means the job runs, `.network` settles on a later
  read, the loop never gives up — the contract's inverted check) → the one-time acknowledgment, whose tap alone calls
  `endDeletedSession()`. The session seam is the new `AccountDeletionSession` protocol (`Core/Auth/Interfaces`),
  conformed by `SessionController` in `+AccountDeletion`, so the view model never names the concrete controller;
  `beginAccountDeletion()` runs at the confirm (racing 401s end nothing under the locked sheet) and a refusal before
  the claim backs out through `cancelAccountDeletion()` with the popup. Deletion is reachable terms-pending through
  the entry on `TermsSheet` (`terms-delete-account`); the identical teardown on both paths is the relocation
  contract's. (The terms-pending path was removed 2026-11-08 with the terms gate; Settings is the one way in.) Tests: `DeleteAccountViewModelTests` (the poll over `HeldSleep`, the teardown order over a spy
  session), `LilySettingsTests` end to end on `MockMeRepository`'s state machine.
- **Session ends and the profile sheet (2026-11-07, relocation slice 4).** `AppNavigation.sessionDidEnd()` now also
  clears `isProfilePresented`, so every end path composes with the sheet: Settings' Sign out dismisses it over the
  landing while `shellGeneration` rebuilds the shell (the migrated `testSigningOutReturnsToTheLanding`) (superseded
  2026-12-04, round 4: the landing's cross-fade ran unseen under the sheet, so Sign out now lowers the sheet and
  fades the landing in over the shell while the session says its last word, `signOut(after:)` over
  `AppNavigation.leaveShell()`; the entry of that date below and `shell-and-navigation.md`; the account-deleted
  end is unchanged); the
  account-deleted end keeps its pinned order — only the acknowledge tap ends the session, then the flag clears and the
  chain collapses; and a terms debt arising while the sheet is up (a sign-in from the sheet under
  `-mock-terms-pending`, or `noteTermsRequired()`) makes `MainTabView` drop the sheet first, so the root's terms sheet
  always presents (`testSignInFromTheProfileSheetYieldsToTheTermsSheet`). (Removed 2026-11-08: the terms gate and the yield went; the walk retired with them.)
- **The terms gate is removed; agreement is by use (2026-11-08, owner decision).** The app never prompts to accept
  terms: `TermsSheet`/`TermsViewModel` and the root's non-dismissable mount are gone, nothing raises a sheet on
  `TERMS_REQUIRED` (the code stays decoded and mapped to popup copy as a defensive path; Laurel retired the refusal on
  its side the same day), and `PUT /api/me/terms` is no longer called (laurel keeps it as a compat endpoint for shipped
  clients). Laurel stamps `acceptedTermsVersion` at account creation, so the stored model stays coherent; `Account`
  decodes and ignores the two terms fields. Apple guideline 1.2's agree-to-terms expectation is met by the sign-up
  footnote on the email form's sign-up step ("By creating an account you agree to the Terms of use and Privacy
  policy", `auth-agreement`): one localized sentence (`AppBranding.signUpAgreement`) whose two names are tappable
  ink-underlined runs opening `TermsScreen`/`PrivacyPolicyScreen` as `LegalSheet`s over the sign-in context
  (`AppConfig.Legal` link tokens; `SignInSheet` and `EmailSignInView` carry `errorCenter` and `language` through for
  them) (superseded 2026-12-03: `LegalSheet` is deleted, the documents are pushed over the form inside the sign-in sheet as `LegalDocumentScreen`, and only `language` rides through). The privacy policy's Changes paragraph reads agreement-by-use on both sides (the app's catalog key and
  laurel's `privacy.html`, changed together). Walk:
  `LilySignInTests.testSignUpShowsTheAgreementFootnoteWithWorkingLinks`; key coverage: `SignUpAgreementTests`.
- **The realtime socket's token (2026-11-13, production plan phase 3).** `AppSyncRealtimeTransport` authenticates with the Cognito ACCESS token, read afresh from `AuthTokenProvider.accessToken()` at connect (into the `Sec-WebSocket-Protocol` handshake as base64url `{host, Authorization}`) and again on every subscribe frame — exactly the token the REST client sends, so the socket needs no credential of its own; nothing of it is ever logged, only a refusal's HTTP status. Decision 2 of the production plan (does AppSync's Cognito mode accept the access token, or only the ID token?) stays open until the deployed smoke run; fallback A is the recorded one-file escape: add `idToken()` to `AuthTokenProvider` (`CognitoAuthService` can hand it from the same Amplify session) and have the transport read that instead — nothing else changes. Mapping at the upgrade: 401 is `.unauthorized` and takes the controller's expired-session path (reported once, no reconnect); any other 4xx is `.unavailable` — the kill switch (`config.realtime.clientConnectionsEnabled` off flips connection auth to IAM-only) lands in catch-up with no popup and the next foreground asks again; a 5xx or a transport error backs off along the table. The renewal is unchanged: `freshAccessToken()` five minutes before `exp`, still the only caller of the forced refresh.
- **The sign-in sheet: its options as a page, a sign-up form that scrolls in the half sheet, an eye on the
  password, the code in six boxes (2026-12-03, the owner's corrections: "Create your account: at half size part of
  the text can't be seen", "no option to show the password", "Check your email: Resend code and Back to sign in too
  far apart; six boxes instead of a plain field").** (The sign-up form scrolling in the half sheet superseded
  2026-12-05 for the ordinary type sizes: the sheet rests as tall as the form's column; the entry of that date
  below.) All four are in `Features/SignIn/Views` and
  `Core/UI/Components`; the view models and `SessionController` are unchanged.
  (1) **`SignInSheet` is split.** `SignInOptionsScreen` is the options as a page: the title, the three provider
  buttons centred in the smallest height seen (`restHeight`), the push of the email form, and the `SignInViewModel`,
  which it owns and cancels when it disappears (covered by the email form, or gone with its sheet). `SignInSheet`
  keeps the `NavigationStack`, Close, the detents and their selection (`restDetent`, `formDetent`) (superseded
  2026-12-05: the stored detent and `formDetent` are gone; the sheet keeps `isLarge` and derives one `detent`
  binding from it and `restDetent`; below),
  `lilyFormSheet()`, the popup and the dismissal once a user exists. The split serves the one-layer-of-sheets rule
  (`design-and-ui.md`, same date): the guest's profile pushes the same page on its own stack with
  `detent: .constant(.large)`, that sheet being full height already. For the same rule the sign-up footnote's two
  documents are pushed over the form (`navigationDestination(item:)` to `LegalDocumentScreen`, the link tokens
  mapped by `LegalDocument(agreementURL:)`); `LegalSheet` is deleted, and `EmailSignInView` no longer takes an
  `errorCenter`. The sheet goes large while a document is read (`wantsLargeSheet`: a field with the focus or a
  pushed document; superseded 2026-12-04, below: `restsLarge` and `settleSheet()`), and `openLegal(_:)` drops the
  focus as the page comes. The form's `onDisappear` cancels its
  call whenever the form goes, a document pushed over it included, so `openLegal(_:)` does nothing while a call is
  out (`viewModel.isBusy`): the push would end it with its outcome unknown. What was typed stays for the way back.
  The footnote moved to `EmailSignInView+Agreement.swift` (the file-length limit).
  (2) **The sign-up form scrolls in the half sheet.** With its footnote the sign-up form is taller than the medium
  detent, and a swipe there grew the sheet instead of scrolling, so at that size the last lines were out of reach.
  `SignInSheet` sets `.presentationContentInteraction(.scrolls)`: a swipe on the form scrolls it and the sheet
  keeps its size. The UI test swipes from the sheet's lower half, because a swipe that starts on the title, under
  the bar, is still the bar's. (Superseded 2026-12-05: the owner read a form that scrolls at rest as text that
  does not fit, so the sheet now rests as tall as the sign-up form's column and nothing is cut.
  `.presentationContentInteraction(.scrolls)` stays for a column that even the fitted sheet cannot hold; the UI
  test is replaced. The entry of that date below.)
  (3) **Show password.** `PasswordField` (`Core/UI/Components`) is one SwiftUI `SecureField` with an eye at its
  trailing edge (`auth-password-reveal`; `DesignTokens.Symbols.passwordShow` "eye" and `passwordHide` "eye.slash";
  read out as `AppBranding.showPasswordAction` / `hidePasswordAction`, "Show password" / "Hide password", in the seven
  languages). The one field does all the editing, shown or hidden, and the eye never moves the focus: while the
  password shows, the field's dots and caret are cleared (`foregroundStyle(.clear)`, `tint(.clear)`) and the text is
  drawn over them (`shownText`, a `Text(verbatim:)` on one line truncated at its head, so its tail, where the typing
  goes on, stays in view; `auth-password-shown`). The keyboard, the focus and the large detent stay through the eye,
  and an empty field keeps its placeholder shown or hidden. Three designs were built, and UI tests decided between
  them. (a) Two SwiftUI fields, masked and plain, handing the focus over: the masked field wiped its text at the first
  keystroke after it regained the focus (typing "?" after hiding left "?" alone), and the plain field typed
  differently (smart punctuation, another layout). (b) One UIKit `UITextField` whose `isSecureTextEntry` the eye
  switched, its focus a `Bool` binding: the SwiftUI focus of the email field beside it fought it. Four UI tests
  crashed the app in `-[_UIFieldEditorHost addFieldEditor:]` under `becomeFirstResponder` from `updateUIView`, and
  `testTheSheetGrowsOnceForTheKeyboardAndStaysThroughTheFocusChanges` lost the password's focus after a tap from the
  email field. (c) The one secure field with the text drawn over it, which all 17 `LilySignInTests` pass. Its known
  cost, stated in the type's comment: the dots' places are not the letters', so while the password shows the caret
  cannot be placed by a tap; typing goes on at the caret, which is at the end unless it was moved while hidden. A tap
  on the text runs the caller's `takeFocus` instead of reaching the field while the password shows or while
  `interceptsTaps` is true. `EmailSignInView` passes `interceptsTaps: detent != .large` and `takeFocus: {
  focus(.password) }` (the sheet still half grows before the field takes the focus) and gives the field
  `.focused($focusedField, equals: .password)` (superseded 2026-12-04, below: the focus is bound on the secure field
  itself, through `focus:` and `focusValue:`), so the form's focus is the one `@FocusState focusedField` (`Field {
  email, password, code }`), as before the eye. `showsPassword` is reset at every change of `viewModel.mode`, so the
  code step and the way back to sign in never open on a shown password. The field answers to `auth-password` as a
  secure text field throughout; its three identifiers travel as one
  `PasswordField.Identifiers(field:shownText:reveal:)` (superseded 2026-12-04: the top-level
  `PasswordFieldIdentifiers`).
  (4) **The code step.** `CodeBoxesField` (`Core/UI/Components`) draws `AppConfig.Cognito.confirmationCodeLength` (6)
  glass boxes over one transparent `TextField` (`.numberPad`, `.oneTimeCode`, still `auth-confirmation-code`, named
  for VoiceOver by `AppBranding.confirmationCodeLabel`, the renamed `confirmationCodePlaceholder`: the boxes carry no
  placeholder). The field takes the typing, a paste and the code the keyboard offers; the boxes draw its digits, with
  an accent rim on the box the next digit lands in while the field has the focus. No `GlassEffectContainer` goes
  around the boxes: one was tried, and it drew its glass over the rim, which then read as a dim line (seen on a
  screenshot). The caret is held at the end, where the rim says the next digit goes (`TextField(text:selection:)` and
  `holdCaretAtEnd`): a tap on the unseen text would put it among the digits. `CodeBoxesField.sanitized(_:length:)`
  (superseded 2026-12-04: `CodeDigits.sanitized(_:length:)`)
  keeps the digits 0 to 9 of any script as ASCII (`wholeNumberValue`; the pool's codes are ASCII, and a number that is
  no digit, a fraction or a circled twelve, is nothing) up to the length, and is applied after the change, not in the
  binding (a binding that refuses a keystroke leaves the field holding it). Tokens:
  `DesignTokens.Layout.codeBoxHeight` 56, `codeBoxCursorWidth` 1.5, `codeDigitMinimumScale` 0.6,
  `LilyTheme.Fonts.codeDigit`. The text actions under the submit are one `VStack` at
  `DesignTokens.Spacing.stackedTextActions` (0), so on the code step "Resend code" and "Back to sign in" stack flush
  (each label's 44 pt hit area keeps them apart), where the form's `Spacing.xl` stood between them.
  Tests: `CodeBoxesFieldTests` (superseded 2026-12-04: the suite is `CodeDigitsTests`, in the same file; with
  `digitsOfAnyScriptBecomeAscii`); UI, in `LilySignInTests+Fields.swift`:
  `testTheEyeShowsThePasswordAndKeepsTheKeyboard` (the shown text, `auth-password-shown`, reads as typed; the
  secure field keeps the focus through the eye both ways; typed on after showing and after hiding, the password
  ends as "long-enough!?"), `testAChangeOfStepHidesTheShownPassword` (the shown text goes with the step) and
  `testTheSignUpFormScrollsInTheHalfSheet` (replaced 2026-12-05 by `testTheSignUpFormRestsWhereAllOfItShows`); in
  `LilySignInTests.swift`:
  `testEmailSignUpConfirmsWithTheCodeAndLandsInApp` (the two actions touch; seven typed digits leave six) and
  `testSignUpShowsTheAgreementFootnoteWithWorkingLinks` (the terms are a page pushed over the form, Back returns
  to it with the email kept); `LilyProfileTests.testAGuestSignsInOnPagesPushedOnTheProfileSheet` (the options
  pushed on the profile sheet, the providers in their places after the keyboard and the way back). Looked at on the
  iPhone 17 Pro simulator, kept under `~/.claude/projects/<project>/reviews/2026-12-03-corrections/`: `shots2/`
  (`signup-terms`, `confirm-empty`, `confirm-typed`, `guest-signin-pushed`, and `half-rest` and `half-dragged` for
  the half sheet) and, for the password field and the boxes as they ended, `shots3/` (`pw-shown`, `code-typed`,
  `boxes`). Supersedes,
  above: the "one code field" of the confirm flow, the `LegalSheet`s "over the sign-in context" and the
  `errorCenter` the two views carried for them (2026-11-08).
- **The sheet keeps its size from sign-up to the code step, and each field owns its focus (2026-12-04, the owner from
  the phone, iOS 27: "Moving from Create your account to Check your email is broken: the sheet moves up and down
  several times, and I see a gray background").** Reproduced on the iOS 26.5 simulator when the keyboard's Go submits:
  Go drops the focus, so the sheet shrank to half while the sign-up was out and grew again under the keyboard coming
  back for the code field. With the Sign up button the sheet never moved (a 10 fps contact sheet of a recording of
  each way). In `EmailSignInView`, `wantsLargeSheet` and its `onChange` are replaced by `restsLarge` and
  `settleSheet()`. `restsLarge` is what keeps the whole sheet: a focused field, a legal document being read, or
  `viewModel.mode == .confirm` (the code step is all keyboard, so its sheet is large before the field focuses and
  never moves under it). `settleSheet()`, called on a change of `restsLarge` and of `viewModel.isBusy`, grows the
  sheet for what needs it and gives the size back when nothing does, never while a call is out (`guard restsLarge ||
  !viewModel.isBusy`). `goBack()` sets the detent to medium itself, since the code step keeps the sheet large focused
  or not and the options rest half. (2026-12-05: "medium" asked by the form now means wherever the sheet rests,
  which for the sign-up form is taller than half; `goBack()` therefore also clears the height the form reported, so
  the options rest half. The entry of that date below.)
  The focus is bound on the fields themselves, not on the containers around them. `PasswordField<Focus>` and
  `CodeBoxesField<Focus>` (`Focus: Hashable`) take `focus:` (a `FocusState<Focus?>.Binding`) and `focusValue:` and put
  `.focused(focus, equals: focusValue)` on the secure field and on the code's text field. A binding on the password's
  capsule also took in the eye; and `CodeBoxesField` kept an inner `@FocusState` under the caller's binding on its
  row, a second opinion on who is focused. It has none now: its rim reads the caller's focus and a tap on its row
  writes it. `EmailSignInView` passes `focus: $focusedField` with `.password` and `.code`. With the two types generic,
  `PasswordField.Identifiers` became the top-level `PasswordFieldIdentifiers` and `CodeBoxesField.sanitized` became
  `CodeDigits.sanitized(_:length:)` (a `nonisolated enum` in the same file, asked without naming a focus type); the
  unit suite is `CodeDigitsTests` in `lilyTests/UI/CodeBoxesFieldTests.swift`.
  UI tests, both in `lilyUITests/LilySignInTests+Fields.swift` under `-mock-auth-confirm`:
  `testTheSheetKeepsItsSizeFromGoToTheCodeStep` types the sign-up, presses Go on the password and samples the back
  button's row every 50 ms for three seconds; every sample is within a point of where the row stood with the sheet
  large, then the code step shows and its field takes the focus. `testBackFromTheCodeStepRestsTheSheetHalf` goes to
  the code step by the Sign up button and taps Back: the providers stand where they stood in the half sheet before the
  form. Evidence, `~/.claude/projects/<project>/reviews/2026-12-04-corrections/`: the contact sheets
  `rec-before/testSignUpToCodeByGoKey-sheet.png` and `rec-before/testSignUpToCode-sheet.png` (the Go key and the
  button, before) and `rec-after/testSignUpToCodeByGoKey-sheet.png`. Seen on the simulator only; the phone's iOS 27 is
  not checked. Supersedes, in the 2026-12-03 entry above: `wantsLargeSheet`, the `.focused` put on `PasswordField` and
  on `CodeBoxesField` from outside, `PasswordField.Identifiers`, `CodeBoxesField.sanitized` and the suite's name
  `CodeBoxesFieldTests`.
- **A sign-out takes the caller's preparation beside the last word (2026-12-04, round 4; the owner: logging out
  teleports to the landing).** `SessionController.signOut(after preparation: (() async -> Void)? = nil)`: the
  private `endLocalSession(after:)` starts the preparation in a `Task` (only when there is one), awaits the
  observers' last word (`notifySessionWillEnd()`), then awaits the task, and only then clears the store and the
  state. So the session ends once both are done and what shows the end waits for neither after the other. The
  preparation is whatever the caller has to do before the end may be seen; Settings' Sign out hands it a closure
  over `AppNavigation.leaveShell()`, which lowers the profile sheet and lets the landing fade in over the shell
  (the why, the film and the navigation side are in `shell-and-navigation.md`, same date). With no preparation
  `signOut()` is what it was. The order after that is unchanged: the store clears, the state flips, observers hear
  `sessionDidEnd()`, then the pool; a sign-in that landed meanwhile still stands (superseded 2026-12-29:
  nobody signs in while a sign-out runs, see that date), and the one-sign-out slot is
  held for the whole of it, the preparation included. A second sign-out while one is in flight is turned away by
  that slot before its preparation runs: what the first caller prepared (a cover over the shell) is the first
  one's to take back, which is why Settings notes inside its closure whether it ran.
  `endExpiredSession()` and the restore's dropped session call `endLocalSession()` with no preparation.
  The two last-word notifiers are one: `notifySessionWillEnd(_ lastWord:)`, whose default says `sessionWillEnd()`
  to each observer in turn; `endDeletedSession()` passes `{ await $0.sessionWillEndWithoutNetwork() }`. The
  deleted end's own notifier is gone; the fold kept `SessionController` under SwiftLint's 200-line type body.
  Tests: `SessionObserverTests.signOutEndsTheSessionOnceTheLastWordAndTheCallersPreparationAreBothDone`
  (the last word is said and the preparation held: still signed in; the preparation released: signed out, one
  `sessionDidEnd()`) and `aSignOutTurnedAwayNeverRunsItsPreparation` (with the first sign-out held in its last
  word, a second one runs no preparation and ends nothing). Open: an expired session and an account deletion's
  acknowledgment still end the session with no preparation, so without this path (the deletion's under the
  profile sheet); and on a stalled network the last word can take up to 3 s for the push device's unregistration
  and 3 s for the statistics flush, one after the other, during which the inert landing stands over a shell that
  takes no touches.
- **The sign-in sheet rests as tall as the form it shows (2026-12-05, round 5 of the owner's corrections; the
  owner's second recording from the phone, iOS 27).** On the sign-up form ("Create your account") at rest, the
  agreement under the buttons stood cut at the half sheet's bottom edge (`phone-sign-up-footnote-cut.png`). The
  form scrolled there by design since 2026-12-03 (above, "(2) The sign-up form scrolls in the half sheet"); the
  owner reads a cut line at rest as text that does not fit. The evidence is under
  `~/.claude/projects/<project>/reviews/2026-12-05-corrections/`.
  The rule. The sheet rests half while what the form says shows there, and otherwise as tall as shows the form's
  whole column. `SignInFormFit` (`lily/Features/SignIn/Models/SignInFormFit.swift`, a `nonisolated` value with no
  view in it; `Features/SignIn/Models` is a new folder) holds three heights: `contentHeight`, the form's column
  with its padding, zero while no form is laid out; `topInset`, what stands over a page of the sheet, the bar; and
  `bottomInset`, the sheet's own bottom inset, which a page may draw under. `restHeight(overHalf:footPadding:)`
  answers the height of the resting sheet that shows the whole column, `contentHeight + topInset - bottomInset`,
  or `nil` while the half sheet already shows all of it but the column's own padding at its foot (that height
  less `footPadding` is no more than `half`), and `nil` with no column.
  Who writes what. `EmailSignInView` takes `fit: Binding<SignInFormFit>` and reports its column's height through
  `onGeometryChange` on the column. `SignInOptionsScreen` takes `formFit:` the same way, hands it on to the form
  and writes the two insets from its own `GeometryReader` (`onChange(of: proxy.safeAreaInsets, initial: true)`),
  not while the email form is presented: the options page is at rest when it is read, and on the form the
  keyboard and the push move those insets about. The options page also clears `contentHeight` whenever the email
  form stops being presented (`onChange(of: viewModel.isEmailFormPresented)`), however it left, so the sheet
  never goes on resting for a form that is gone; the clear runs in `.smooth(Duration.normal)`, the animation of
  the form's own way back, so a pop that did not go through `goBack()` shrinks the sheet where it would have
  snapped. `SignInSheet` owns the value (`formFit`). Both parameters
  default to a constant, which the guest's profile leaves: its sheet is full height already and nothing reads
  the fit there.
  The sheet. `SignInSheet` keeps `isLarge` where it stored a detent, and reads the half sheet's height once, as
  the sheet comes up (`halfHeight`, from `onGeometryChange` on its stack, taken from the first positive sample
  while the detent is `.medium`). `restDetent` is `.large` at the accessibility type sizes, as before; else
  `.height(fit)` when `formFit.restHeight(overHalf: halfHeight, footPadding:
  DesignTokens.Layout.signInColumnPadding)` answers one; else `.medium`. `signInColumnPadding` is a new token
  (`lily/Config/DesignTokens+Layout.swift`, equal to `Spacing.xl`, 24): the padding around the columns of both
  pages of the sheet and the foot padding of the fit are one value, because the fitted height counts the form's
  padding at the foot as room the half sheet may cut.
  The detents are `[restDetent, .large]` and the selection is one derived binding, `detent`: it reads `isLarge ?
  .large : restDetent` and a write sets `isLarge` to whether `.large` was asked. So the detents on offer and the
  one selected never disagree, which a stored `.medium` would have once the rest became a height; and the
  form's ask for `.medium` when the focus goes (`settleSheet()`, `goBack()`) means wherever the sheet rests, the
  job `formDetent` had. Nothing is reset on a change of type size, as the stored detent had to be: the detent is
  derived, and `restDetent` answers for the new size. `EmailSignInView.goBack()` clears `fit.contentHeight` in
  the same animation in which it asks for `.medium`, so the sheet shrinks with the pop and the providers rest
  half again; the options page's clearing covers every other way out, in the same animation.
  `.presentationContentInteraction(.scrolls)` stays: a column the fitted sheet still cannot hold (the largest
  type sizes short of the accessibility ones) scrolls at rest.
  Measured on the simulator (iPhone 17 Pro, iOS 26.5), facts worth keeping. A `.height(h)` detent gives the
  sheet's root content a geometry height of exactly h, the bottom safe-area inset left out. `.medium` gives
  435.67 there, not half of the 778 `maxDetentValue`, which is why the half height is read from the sheet and
  not reckoned. On a page of the sheet the bar is a 70 pt top inset and the bottom inset is 34. In English at
  the default type size the form's column is 416.67 tall in sign-in mode: 416.67 + 70 - 34 = 452.67, 17 pt over
  half, all of it inside the column's 24 pt foot padding, so the sheet stays half and the push from the
  providers moves nothing. In sign-up mode it is 474.33: the rest height is 510.33, about 75 pt over half. In
  Russian at the XL type size the sign-in column is 426.33, 2.7 pt more than the half sheet shows, so there the
  sheet grows 26.67 pt, to 462.33, as the email form is pushed, and rests at 544.33 for the sign-up form. The
  column reported no transient heights during the push, two values only. The form's own scroll-view insets
  cannot be used for this: during the push they pass through top 93.67 and bottom 0, and with the keyboard up
  the bottom is 308; that is why the options page supplies them.
  Two reviews of the round (same day) and what they changed. The first: the one token for the columns' padding
  and the fit's foot padding, where `Spacing.xl` stood in three places; the options page's clearing of the
  column's height, where `goBack()` alone cleared it; the half height taken only from a positive sample; and the
  sheet's reset on a change of type size removed, the detent being derived. The second: the options page's
  clearing is animated, where it snapped the sheet to half.
  Tests. Unit, `SignInFormFitTests` (`lilyTests/SignIn/SignInFormFitTests.swift`, `@MainActor`), four cases:
  `nothingToFit` (no form laid out, the sheet rests half), `halfShowsIt` (a column the half sheet shows whole,
  or all but its foot padding, exactly the padding over included), `tallerThanHalf` (a point more than the
  padding over, and the sign-up form's 474: the height that shows all of it, padding too) and
  `withoutABottomInset` (no bottom inset to draw under, so the sheet is that much taller). UI, in
  `lilyUITests/LilySignInTests+Fields.swift`: `testTheSignUpFormRestsWhereAllOfItShows` replaces
  `testTheSignUpFormScrollsInTheHalfSheet`. It notes the back button's row with the sign-in form in the half
  sheet, changes to sign-up, drops the keyboard with Return on the password, and asserts that the row rests more
  than 20 pt higher than at half and below three tenths of the screen (taller than half, short of the whole
  screen), that the agreement is hittable and wholly on screen with no scroll, and that after Back the Close
  button's row is where the back button's stood at half, within 2 pt. No test walks the fitted height in
  another language or at another type size, or a way out of the form other than Back.
  Evidence, from the simulator: `sim-sign-in-half_sign-up-fitted_options-half.png` (the sign-in form in the half
  sheet, the sign-up form in the fitted sheet with the agreement whole, the providers half again),
  `sim-sign-up-drag-to-rest-frames.png` (the sign-up form from the whole sheet with the keyboard up down to its
  rest, cut into frames) and the first two frames of
  `sim-russian-xl-sign-in_sign-up_plus-after-reselect_plus-after-tab.png` (Russian at XL: the sign-in form in a
  sheet a little taller than half, and the sign-up form with the agreement whole).
  Open: not checked on the phone (iOS 27); the numbers above are the simulator's, and the rule reads them from
  the running sheet, not from constants. Supersedes, above: the stored detent with `formDetent`, and for the
  ordinary type sizes "the sign-up form scrolls in the half sheet" of 2026-12-03.
- **A load nobody is looking at, and a list route the backend does not have (2026-12-12, Phase 4 of the coaches
  round: session packs; the feature's record is `coaches.md`, "Phase 4", same date).** Two additions to the shared
  seams, both made for the packs and neither special to them.
  (1) A quiet read in `StoreLoader`. `loadIfStale` and `reload` take `quietly: Bool = false`. A quiet load is every
  other load in what it asks, records and logs (the same freshness rules and cooldown, one request at a time, the
  failure logged at error under the store's category, `loadFailed` set); the one difference is that its failure
  is not reported to the popup but kept, with the caller it was made for. The store's next call that is not quiet
  tells it, once: `loadIfStale` while the cooldown still keeps it from asking, and `reload` after its flight, also
  when it joined the quiet load in flight. An answer, a `reset()` and a failure that was reported leave nothing to
  tell; another caller is never told the first one's failure; a task cancelled meanwhile (the screen dismissed)
  tells nothing and the failure waits. The why: a read made for a title's number, or beside a screen that shows
  something else, must not raise a popup over a screen that did not ask, and a failure nobody was told of must
  not be lost either. Who uses it: `MyPacksStore`, which has a loader per side (`packs asked for`, `packs to
  coach`) and whose protocol takes the flag (`PacksStore.loadIfStale(as:quietly:)`, `reload(as:quietly:)`). Quiet:
  the Coaches root's read ahead of the Coaching pane, for the title's count (`CoachesView`); the Coaching pane's
  packs beside its bookings (`CoachingPaneReads`: the bookings' read tells its own failure, the packs' is told
  only on a look the bookings answered); the booker's packs beside a coach's times on the booking page
  (`CoachScheduleViewModel.loadPacks`); and the read after a pack request refused as sent twice or as one too
  many (`PackWriter`: the refusal is on the popup, and a failed read must not take its place). Not quiet: My
  sessions' packs (`MyPacksViewModel`, `MySessionsRefresh`). Every store that existed before passes nothing and
  reads as it did.
  (2) A list route's uncoded 404 read as empty. `APIError.saysTheRouteIsMissing` is true for a 404 whose body is
  absent or names no code the app knows (Laurel's framework `NOT_FOUND`): the backend does not serve the path at
  all, where a thing a route looked for and did not find carries a code of its own (`COACH_NOT_FOUND`,
  `PACK_NOT_FOUND`). `APIClient.sendIfServed(_:failingWith:)` answers `nil` for exactly that failure and maps
  every other one as `send(_:failingWith:)` does. `RemotePackRepository.packs(as:)` is its one caller: `GET
  /api/me/packs?role=booker|coach` on a Laurel without packs reads as "no packs", an empty list with one warning
  under `.network` (`The backend serves no /api/me/packs: no packs as the <role>`), so every screen that reads
  packs stands as it does without them and no pack control is shown that could fail. Only the list is read that
  way: one pack, the request and the four writes go through the plain send, and the same 404 there is their
  route's fallback. The roll-out order is still Laurel first (`coaches.md`, "Phase 4": an older app's coach save
  is the case that needs it).
  Also on the seam: seven backend codes with a case and an `AppError` each (`OFFER_HAS_PACKS`, `PACK_NOT_FOUND`,
  `PACK_NOT_PENDING`, `PACK_NOT_ACTIVE`, `PACK_EXHAUSTED`, `PACK_ID_REUSED`, `TOO_MANY_PACK_REQUESTS`; the enum
  has 89 cases, Laurel's list 96 as `BackendErrorCodeTests` counts it), the fallback `.packActionFailed` for an
  answer, a withdrawal and a close, and `FORBIDDEN` on a pack route reworded to `.notYourPack` by the repository,
  as the bookings' does. `PACK_ID_REUSED` is not `.createIdReused`: a pack has no update to send instead, so the
  stored request stands. The day's cap on pack requests is a 429 and reads as every throttle does.
  Known gap: `URLSessionAPIClient` still logs the packs route's 404 of a backend without packs at error (`<endpoint>
  failed with status 404`), since an uncoded 404 is no refusal by its rule (`isRefusal`), though the repository
  reads it as "no packs"; against such a backend each read of the list leaves that error line beside the
  repository's warning.
  Tests: `StoreLoaderQuietTests` (eight, among them `theNextCallThatIsNotQuietTellsTheFailureOnce`,
  `aCallThatJoinsAQuietLoadTellsItsFailure`, `anotherCallerIsNotToldTheFirstOnesFailure`);
  `PackRoutesTests.aBackendWithoutPacksHoldsNone` and `onlyAMissingListRouteReadsAsNoPacks`;
  `PackRefusalCopyTests.theSevenCodesBecomeTheirErrorsOnAnyRoute`; `BackendErrorCodeTests`. After the review fixes
  of that evening nothing could be run on a simulator (`build-test-and-simulator.md`, same date): the tree
  compiles for all three targets and lints, and the unit numbers are owed. Contracts: `docs/egm/lily/Core/Changes`,
  `Core/Networking`, `Core/Errors`.
- **The backend answers on a second host, the site's, and the round rolls out Laurel, then rose, then the app
  (2026-12-13, corrections after the coaches round on a phone; the app's side of the links is in
  `shell-and-navigation.md` and `groups.md`, same date).** Nothing is committed, pushed or deployed by this
  entry. Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`
  **The site host.** Laurel answers for `iskra.red` on the same load balancer as `api.iskra.red` and serves
  only the site's routes there, all `GET` and anonymous: a landing page, `/coach/{id}` (a redirect to the App
  Store on an iPhone or iPad once a store URL is configured, to the landing page for everything else and for
  everyone today, the store URL being one empty configuration value), the invite link's page `/join`, the
  association file and the legal pages; any other path under that host is 404, so the API is not served under
  the site's name. The API host is unchanged: `api.iskra.red/coach/*` and `/join` keep answering for links
  already shared, Laurel still writes invite links on `api.iskra.red` (the app re-spells them,
  `GroupChatInviteLink.handedOut`), and `AppConfig.API.baseURL` does not move.
  **The roll-out order: Laurel, then rose, then the app.** rose (the certificate, the apex alias and the host
  rule) before Laurel would serve the whole API under `iskra.red`, since the Laurel that is deployed does not
  yet tell the two hosts apart. The app comes last: it writes `iskra.red` links, and a link is of use only
  once the site answers. And the new app must be on every phone before any coach is saved without a venue: a
  build of `6674ffa` or older cannot decode a coach, a booking or a notice without `locationName`, so one
  venue-less coach breaks its lists (`coaches.md`, same date).
  **The push mechanics.** Laurel's push workflow runs rose's `cdk deploy --all` at rose's `main`, and rose's
  push builds Laurel's `main`. So the two repositories are never pushed together: push Laurel alone, let its
  run finish, then push rose. Pushes and deploys stay the owner's.
  **Left.** The App Store link waits for the app to be on the store (one value on the backend). iOS reads the
  association file when a build is installed, so a Release build installed before `iskra.red` serves it keeps
  opening Safari until the system reads the file again.
- **Who an answer belongs to: the caller, by user id and by session; and what joins the launch's session
  check (2026-12-18, the fix wave before `staging` was merged into `main`).** Nothing is committed by this
  entry. Verification: the merge gate of 2026-12-18.
  **The caller is a user in a session.** The stores and lists already dropped an answer whose caller was no
  longer signed in (`IdentityProvider.isStillCaller`, by user id). Screens that open another screen after a
  wait did not, or compared the id alone, which the same person signing out and in again passes. The check
  for them is `PlaceKeeping` (`shell-and-navigation.md`, same date): the user id and
  `AppNavigation.shellGeneration`, which `sessionDidEnd()` moves for every ended session, a sign-out and an
  expired refresh token alike. An answer for a previous caller opens nothing and keeps nothing: no page on
  a tab, no conversation or room added to Mine, no popup about a game that is gone.
  **A failure is one caller's too.** `EventListViewModel` and `TournamentListViewModel` outlive the session.
  They dropped a signed-in caller's answer that landed after the sign-out; a failure that landed then was
  still recorded and reported, so "no connection" came up on the landing and the list stood failed for
  whoever came next. Both now drop it, with one debug line under `.cache` ("failed for a caller who signed
  out; dropped"); a guest's failure is handled as before. It became reachable because Home's reads no
  longer end with the view (`HomeLoads`). `HomeLoadsTests.aReadThatFailsAfterItsCallerSignedOutIsToldToNobody`.
  **Links and tapped notifications join `restore()`.** The rule "nothing loads for a user the pool has not
  confirmed" now covers what opens the app from outside. `AppDependencies.openLink(_:)` awaits
  `sessionController.restore()` before it asks the link routers; `PushCoordinator.handleTap(_:)` awaits
  `confirmSession`, the same check handed in by the root, before it opens the tap. Before, a coach's link
  that cold-launched the app with an expired session opened nothing (its page went with the session the
  check ended), and a tap was opened for the user the device remembered, who might be one the pool no longer
  had. `restore()` verifies once per process, so after the launch nothing is waited for.
  `AppDependenciesOpenedLinkTests`, `PushTapAtLaunchTests`.
  **Left open.** The wait on the check has no bound of its own, as for every load that joins it. The read
  marker moved by a plain send from outside a room's chat needs the backend's conditional follow to be
  right when realtime missed a line (`chat.md`, same date).

- **Lists are read row by row (2026-12-23, review finding JB-01, the app's half).** The app has one date
  strategy, and it throws on a string `Date.ISO8601FormatStyle` cannot parse; no list was read lossily, so one
  row with such an instant failed the whole response it travelled in. Laurel bounded no instant of a tournament,
  a match or a game, so any account could store `registrationClosesAt: "-0001-01-01T00:00:00Z"` or a start in
  the year 10000 on a public tournament, and Explore's and Home's tournaments were an error for everyone the
  listing reached until an operator deleted the root. Laurel's half refuses such instants; this is the app's
  defence in depth, decided in the review's plan: a list drops the row it cannot read.
  **The one place.** `LossyRows<Row>` (`lily/Core/Networking/Models/LossyRows.swift`) decodes an array element by
  element, keeps what decodes and notes what does not in the decoder's `DroppedRows`. Two ways into it:
  `KeyedDecodingContainer.decodeRows(_:forKey:)`, which `Page` (`{items, nextCursor}`: tournaments, groups,
  members, participants, coaches, bookings, reviews, invite candidates) and `InboxPage` read their `items`
  through, and `BareRowList`, which every `[Row]` conforms to, so a response that is a bare list (the games,
  `GET /api/events`) is read the same way with no word from its repository.
  `APIJSONCoding.decodeResponse(_:from:)` is what `URLSessionAPIClient` reads every answer through: a decoder of
  its own per answer carries the note, and the client logs one warning per row left out, "<endpoint> row <index>
  of the <Kind> list left out (id <id>): it does not decode": the place, the list's kind and the row's id when it
  has one, never the row's content (the `DecodingError` is not printed: its description quotes the value).
  **What still fails whole.** An answer that is one object (a tournament's detail, a game), a list that is no
  list, a page without `items`: `APIError.decodingFailed` and the error line, as before.
  **The inbox is in, on purpose.** Its items carry the very instants of the finding (an event invite's
  `startsAt`, a match reminder's `scheduledAt`), and one unreadable notice would lock the invited person's whole
  inbox. `hasMore`, `nextBefore` and `lastReadId` are the page's own and are kept as answered.
  **Left strict, on purpose.** `MessagePage` (a room's history: no instant in a message is the client's, and a
  line silently missing from the cache both screens write is a worse fault than a room that says it cannot
  load), `PollStates`, `PacksResponse` (`{packs}`) and the lists inside a single object (a tournament detail's
  entries and matches). A row dropped from a list can still be asked for by id, and then fails as an object.
  **The cost.** A contract drift that makes every row unreadable now shows as an empty list with a warning per
  row instead of the error popup; the warnings name the kind, so a debugging session sees it, the user does not.
  (Changed 2026-12-24, the entry of that date at the end of this note: a list that had rows and keeps none
  fails the answer again, under one error line.)
  `GroupVisibility` and `MemberRole` stay strict: a group whose access the app cannot read is now left out of
  its list instead of failing it, which guesses nothing.
  **Checked on the Mac's Foundation** (a scratch program over the app's own `LossyRows.swift`, `Page.swift` and
  `APIJSONCoding.swift`; the simulator service was lost that morning, `build-test-and-simulator.md`, same date):
  `parseInstant` answers nothing for `-0001-01-01T00:00:00Z`, `+10000-01-01T00:00:00Z` and `-99999999999`, the
  link the finding left unverified; a page with one such row yields the others and its cursor, with the row
  noted by index, kind and id; every row bad yields an empty page; a bare list, a `null` row and a row without
  an id behave as the tests say; one object and a list that is no list still throw.
  **Tests** (`lilyTests/Networking/LossyRowsTests`, through the real client over `StubBackend`):
  `aPageWithARowTheAppCannotReadYieldsTheOtherRows`, `aPageWhoseEveryRowIsUnreadableIsEmpty`,
  `aBareListLeavesOutTheRowsTheAppCannotRead`, `anInboxPageLeavesOutTheNoticeTheAppCannotRead`,
  `aListThatReadsWholeLogsNothing`, `oneObjectTheAppCannotReadStillFails`,
  `aPageWhoseItemsAreNoListStillFails`, `aDecoderWithNoNoteStillLeavesTheRowOut`, `aPageIsWrittenAsItWasRead`;
  the log line is pinned by count plus fragment. **Not run on a simulator yet**: they compile for iOS, and the
  unit run is owed after the reboot (run 2026-12-23 after the reboot: `LossyRowsTests` passed in the hosted run
  of 5,778 tests, `build-test-and-simulator.md`, same date).
- **A forgotten password can be reset, and an address someone else signed up can be taken back (2026-12-23,
  review findings LG1-01 and LT2-19, the app's half of XD-18 and LG1-04, and LG1-07 with LT1-02; everything
  below the screens, which are the next step's).** (The taking back was removed 2026-12-24 by the owner's
  decision, and four statements below are corrected by the reviews of that date: each is marked where it
  stands, and the entry "The reviews of the password reset" at the end of this file says what holds now.) Email and password is the one sign-in that works, and the app
  had no way back into an account whose password was forgotten: `CognitoClient` and `AuthService` ended at sign
  in, sign up, confirm, resend and sign out. The pool was ready (`accountRecovery: EMAIL_ONLY`, and rose's Custom
  Message trigger already words `CustomMessage_ForgotPassword` in seven languages). The second gap: a sign-up
  makes the Cognito user at once, unconfirmed, under the password the caller chose, so anyone could sign up
  somebody else's address (or a user their own, with a mistyped password) and that address was closed for good:
  Sign up answered "Email already in use", Sign in "Check your details".
  **The calls.** `CognitoClient.resetPassword(email:languageCode:)` is Amplify's `resetPassword(for:options:)`
  (Cognito `ForgotPassword`) with the client metadata `locale`, the way the sign-up and the resend pass the app's
  language, so the trigger mails the code in it; `confirmResetPassword(email:code:newPassword:)` is
  `confirmResetPassword(for:with:confirmationCode:)` (`ConfirmForgotPassword`); `signOutEverywhere()` is
  `signOut(options:)` with `globalSignOut: true`. `AuthService` gains `resetPassword(email:)` and
  `confirmResetPassword(email:code:newPassword:)`.
  **What the pool's refusals mean, per call** (`CognitoAuthService`). The two reset calls read them through one
  table of their own, since nobody is signing in: a code that does not match and an address without an account
  are both `.invalidConfirmationCode` (the pool itself answers the second as the first while
  `preventUserExistenceErrors` is on); an expired code is `.recovery(.codeExpired)`; a password the pool's policy
  refuses `.recovery(.passwordNotAccepted)`; a limit `.tooManyAttempts`; no connection `.network`; anything else
  `.recovery(.resetFailed)`, never "Couldn't sign in". Asking for a reset answers normally when the pool names
  the address unknown or refuses the request's parameter (what it answers for an account with no confirmed
  address once the setting is off): with the setting on the pool answers "sent" for both by itself, and this
  keeps the app's answer the same whatever the setting, so the call never tells which addresses are registered
  (2026-12-24: true of those two refusals; a limit, and an account in a state the pool does not reset, are
  still refused as themselves).
  A confirm reads "not authorized" as `.recovery(.alreadyConfirmed)` and a resend reads a refused parameter as
  the same; everywhere else a refused parameter is an unnamed failure, logged by its kind. An expired
  confirmation code is `.recovery(.codeExpired)` too now (it read "That code didn't match").
  **A reset ends the sessions the account had.** Cognito keeps the refresh tokens it issued through a password
  reset. So `CognitoAuthService.confirmResetPassword`, once the pool took the password, signs in with it and signs
  out everywhere (the pool's global sign-out), which ends every earlier session and leaves nobody signed in on
  the device; the session controller's own sign-in follows. It is best effort (until 2026-12-24: an ending that
  did not land is owed since then and tried again until it lands): the password is set either way,
  a failure is a warning line (`Earlier sessions not ended after the password reset`), and an access token issued
  before stays good at Laurel until it expires (an hour by rose's configuration; Laurel verifies tokens locally).
  One consequence the owner should know: a reset signs the user's other devices out ("Session expired" there at
  the next refresh). This is not in the review's plan; it is here because of the window below.
  **The session's steps** (`SessionController+PasswordReset.swift`). `requestPasswordReset(email:)` refuses an
  address that is none on the device (`.recovery(.emailNeeded)`, nothing sent), else asks the pool inside the
  authentication slot. `confirmPasswordReset(email:code:newPassword:)` sets the password and then signs in with
  it, as the confirmation of a sign-up does: `.signedIn`, or `.resetWithoutSignIn` when the pool took the password
  and nobody was signed in (the form returns to sign-in with the new password kept; the code is spent), or
  `.failed`. What each of four things comes to: a **second submit** while one is out is turned away by the slot,
  before the pool, with no popup; a **lost answer** is shown as the network failure it is and nothing else
  changes, and the pool's answer to a repeat decides (the same code sets the password if the first did not land;
  if it did, the code is spent, the repeat reads "That code has expired", and a new code sets the password again:
  no password is ever tried on a guess, since a wrong guess counts against the account's failed sign-ins); a
  **dismissed sheet**: the pool answers all the same (Amplify's calls do not observe cancellation), so each step
  looks at its own task after the answer: a failure is an info line and no popup, a reset that landed signs
  nobody in, a confirmation that landed asks for no reset; an **expired code** has its own copy and keeps the
  step, where "Resend code" asks for a new one.
  **An address that has an account** (`settleTakenEmail`, `confirmExistingAccount`; **removed 2026-12-24**, this
  paragraph and the next describe what was built and is gone). When a sign-up is refused
  as taken, the app asks the pool to resend the confirmation code, the one call it answers differently for the
  two kinds of account. Sent: nobody ever confirmed that address, so the account was made by someone who cannot
  read its mailbox (or by its owner, long ago); the form takes the code (`.unconfirmedAccountExists`), confirms
  the address, and is taken straight to the reset, which mails a second code: the account's password is whoever's
  signed it up, so the app never signs in with a password the form holds, the owner sets one, and after the reset
  no earlier password works and no earlier session lives. The password typed at the sign-up is kept as the new
  one, so the second step asks for the code alone; the sign-in after it is told as the new account's (the
  interests page). Refused as confirmed: the account is its owner's; the popup says "There's already an account
  with this email. Sign in, or reset your password." and the form returns to sign-in, where the reset is
  (`.accountExists`). Could not be asked: the address is taken, which is all that is known (a lost connection and
  a limit are shown as themselves). A confirm refused as "confirmed already" on that path is one whose earlier
  answer was lost, and goes on to the reset.
  **The window the app cannot close, for the owner** (closed 2026-12-24 by removing the path that opened it;
  what the review found the hour to be worth is in that entry). The pool mails a reset code only to a confirmed address, so
  the stranger's account has to be confirmed before its password can be replaced. Between those two calls (the
  time it takes to read a second mail, or for ever if the user gives up there) the account is confirmed under a
  password the stranger knows, where before it could never be confirmed at all. Someone who signed an address up
  and keeps trying that password can get in during the window; the reset then ends their refresh token (above),
  leaving them at most the access token's hour. If the user abandons the flow after the first code, the account
  stays the stranger's to sign in to until the owner resets the password from "Forgot password?" (which now
  works, the address being confirmed, and ends the stranger's sessions). What closes it for good is on the
  pool's side and belongs with part 3's clean-up of unconfirmed users: delete an unconfirmed account instead of
  confirming it (it holds nothing: no token was ever issued for it), so the owner's sign-up simply succeeds
  under their own password; and a Post Confirmation trigger on `ConfirmForgotPassword` that signs the user out
  everywhere would make the end of earlier sessions the pool's own, not the app's best effort.
  **Still closed.** "Forgot password?" for an address whose account was never confirmed mails nothing (the pool
  answers "sent", as for an unknown address), so the reset step waits for a code that does not come; the way out
  is Sign up, which leads to the code step above (until 2026-12-24; since then the way out is the account's own
  password, which leads to its code, or the pool's clean-up, which frees the address within a day). The screens'
  copy should say so (it does since the same day: the reset step's footnote, the entry below). A sign-in that stops at
  Amplify's `resetPassword` step (an operator's `admin-reset-user-password`) still reads "Couldn't sign in"; the
  user can now tap "Forgot password?", which is the flow the pool asks for there.
  **The form's view model** (`EmailSignInViewModel`). Two more steps: `confirmExisting` (the code of an address
  signed up before; removed 2026-12-24) and `resetPassword` (the reset's code and a new password, held to the rule sign-up holds a
  password to). `requestPasswordReset()` is the "Forgot password?" action of the sign-in step: it asks for the
  address in the email field, never disabled for want of one (the session says what is missing), and drops the
  password tried so far. `resendCode()` asks for the step's own kind of code. A code step keeps the address it was
  entered with, whatever the email field holds since (the sign-up's code step too). `EmailAuthMode` says what
  each step's page holds (`asksForEmail`, `asksForPassword`, `asksForCode`, `choosesPassword`,
  `offersPasswordReset`), so the form draws by those.
  **What the form still has to draw** (nothing of it is drawn: `EmailSignInView` still draws by `mode ==
  .confirm`, so the two new steps would show the credential fields, and nothing calls `requestPasswordReset()`)
  (drawn the same day, the entry below; two things differ from this list: the rule under the password field stays
  on the sign-in step too, and the three subtitles were reworded).
  On the sign-in step a text action "Forgot password?" (`AppBranding.PasswordReset.forgotAction`, identifier
  `auth-forgot-password`, `AccessibilityIdentifiers.authForgotPassword`) calling `requestPasswordReset()`,
  disabled while `isBusy`; the code boxes wherever `mode.asksForCode` (the existing `auth-confirmation-code`),
  with the password field under them wherever `mode.asksForPassword` (`auth-password`, placeholder
  `passwordPlaceholder`, content type `.newPassword` and the hint wherever `mode.choosesPassword`); the email
  field only where `mode.asksForEmail`; "Resend code" (`auth-resend-code`) wherever `mode.asksForCode`; the
  submit (`auth-submit`) and the toggle (`auth-mode-toggle`, "Back to sign in" on the three code steps) as they
  are; the sheet resting large and the focus going to the code on every code step. The copy is in the catalog in
  seven languages and owes a native read.
  **The mock** (`-mock-auth`, `-mock-auth-confirm`; `MockAuthService`). A reset for any address is answered as
  sent and takes the one code the mock mails (`123456`, or the behaviour's own under a test); `000000`
  (`AppConfig.Auth.mockExpiredCode`) is refused as expired, any other code as not matching, a password under
  eight characters as not accepted; after a reset no other password signs that address in.
  `unconfirmed@example.com` (`mockUnconfirmedEmail`) is the address someone else signed up: Sign up is refused as
  taken and leads to the code step, no password signs it in, `123456` confirms it and the reset follows.
  (That address and its constant were removed 2026-12-24 with the taking back.)
  `taken@example.com` (`mockTakenEmail`) has a confirmed account: Sign up is refused with the popup and the form
  returns to sign-in. Both work under every mock behaviour but `-mock-auth-fail`; no launch argument is new.
  **Logs.** Info `Password reset asked` and `Password reset confirmed`, once each per call the pool took; a
  refusal the form expects (a code, a password, a limit, no connection) at warning as `<step> refused: <error>`,
  a fault at error as `<step> failed: <error>`; the service's `Earlier sessions ended after the password reset`
  (info) or `... not ended ...` (warning). No line carries the address, the code or a password, and there is no
  user id to name before a sign-in. The older steps' failures keep the levels `report` gives them (finding
  LG1-15, not this step's).
  **The table between Amplify's errors and the app's is reachable** (LG1-07, LT1-02): it was a private extension
  no test could name; it is `CognitoClientError.init(amplify:)` now, with `AmplifyCognitoClient.step(of:)` and the
  sign-out's `failure(of:everywhere:)` beside it, and `lilyTests/Auth/AmplifyErrorMappingTests` holds it to its
  rows with errors built by hand. That file imports `Amplify` and `AWSCognitoAuthPlugin` through the app the
  tests are hosted in; the test target links no package. A refused parameter has a name of its own, so the
  pool's text for it, which quotes the value it refused (the address), no longer reaches the log (a part of
  LG1-12).
  **Read in the packages' sources** (`build/DerivedData/SourcePackages/checkouts`, amplify-swift 2.61.0 and its
  aws-sdk-swift): what each call sends (`AWSAuthResetPasswordTask`, `AWSAuthConfirmResetPasswordTask`,
  `AWSAuthResendSignUpCodeTask`: `ForgotPassword`, `ConfirmForgotPassword` and `ResendConfirmationCode`, the
  metadata passed on, an answer without delivery details an `unknown` error); how each of the pool's exceptions
  becomes an `AuthError` (`AWSCongnitoIdentityProvider+AuthErrorConvertible.swift`: `NotAuthorizedException` is
  `notAuthorized` with nothing under it, the others `service` errors over an `AWSCognitoAuthError`, their
  description the pool's own message; `PasswordHistoryPolicyViolationException` has no row and arrives as
  `unknown`); which exceptions each operation lists (`CognitoIdentityProviderClient.swift`); and that a refused
  global sign-out is a partial result carrying `globalSignOutError` (`SignOutGlobally.swift`).
  **Not confirmed without a real pool** (the service's behaviour, known from its documentation only): that a
  resend for a confirmed account is refused as an invalid parameter ("User is already confirmed") with
  `preventUserExistenceErrors` on, which the whole question "whose account is it" stands on (if the pool answered
  "sent" instead, the form would show the code step for an owner's account and no mail would come; any code typed
  there is refused as confirmed, which leads on to the reset of that owner's own account, by their own mailbox);
  that a confirm for a confirmed account is "not authorized"; that a reset for an unknown or unconfirmed address
  is answered as sent and mails nothing; that a reset's confirm answers a mismatch for an unknown address and
  "expired" for a code that was used or replaced; that a wrong password on an unconfirmed account reads as a
  wrong password before "not confirmed"; that the reset leaves earlier refresh tokens alive and the global
  sign-out ends them all; that the trigger gets the reset's client metadata; the pool's limits on resets and
  resends and a code's life; and, in Amplify at run time, a sign-in, a sign-out everywhere and a sign-in in a
  row. None of it was run: there is no pool in the tests, and no AWS call was made.
  **Tests** (all written with the simulator service down; **run 2026-12-23 after the reboot, all green** in the
  hosted run of 5,778 tests, `AmplifyErrorMappingTests` loading Amplify's symbols from the host; `build-test-and-simulator.md`, same
  date; they compile and the test bundle links): `lilyTests/Auth/AmplifyErrorMappingTests`,
  `CognitoAuthServiceResetTests`, `MockAuthServiceResetTests`, `SessionControllerPasswordResetTests` (with its
  `...ConfirmTests` file), `SessionControllerExistingAccountTests` and `ExistingAccountOverTheMockTests`,
  `lilyTests/SignIn/EmailSignInViewModelResetTests` and `...ExistingAccountTests` (the three
  `...ExistingAccount...` suites were removed 2026-12-24 with the taking back; `SessionControllerTakenAddressTests`
  and `TakenAddressOverTheMockTests` hold what stands),
  `ErrorMessageMapperTests.recoveryFailuresSayWhatToDoNext`; `CognitoAuthServiceTests.clientErrorsBecomeAppErrors`
  follows the two changed rows.
- **The password reset's screens (2026-12-23, review findings LG1-01 and LT2-19 and the screen side of XD-18 and
  LG1-04; the step after the entry above). Written and compiled, NOT RUN and NOT SEEN when written (run and
  captured the same day after the reboot: "After the reboot" at the end of this entry): the simulator service was
  still down (`build-test-and-simulator.md`, same date), so no unit test, UI test or screenshot of this entry
  exists yet.**
  **The form draws by what a step holds.** `EmailSignInView` no longer asks `mode == .confirm`. Its fields are in
  `EmailSignInView+Fields.swift` (the main file was at its length): one column of the code's boxes wherever
  `mode.asksForCode`, the email field wherever `mode.asksForEmail`, and the password field wherever
  `mode.asksForPassword`, with the rule under it ("At least 8 characters"). The password field is the one
  `PasswordField` on every step: its placeholder is the view model's (`passwordPlaceholder`, "New password" on the
  reset step) and its content type `.newPassword` wherever `mode.choosesPassword`, `.password` on sign-in; the
  boxes stay `.oneTimeCode`. The rule stays under the password on the sign-in step as well, where the list above
  moved it to the chosen passwords alone: the sign-in's submit waits for a password of that length too, and the
  line was there before. `restsLarge` and the focus after a change of step read `mode.asksForCode`, so every code
  step keeps the whole sheet and opens with the focus in the boxes; the eye is hidden again at every change of
  step, as before. No component is new and none was restyled: `CodeBoxesField`, `PasswordField`, `ScreenTitle`,
  the form's `textButton` and its column are what the confirmation step had. `ValidationHint` is not used: no
  field of these steps has an issue to state under it (a refusal is the popup's, the password's rule is the plain
  line the sign-up has).
  **The four pages.** Sign-in: as it was, with "Forgot password?" (`auth-forgot-password`) as a second text
  action over the toggle, stacked flush like the code step's two (moved to the rule's line under the password
  the same day, by the owner's decision: the last part of this entry); never disabled for want of an address (the
  popup "Enter your email first" says what is missing), disabled while a call is out. The reset
  (`.resetPassword`): "Reset your password", one line on what was mailed, the six boxes, "New password" with the
  eye, the rule, "Set new password", then "Resend code" over "Back to sign in", and under them a footnote
  (`auth-code-help`, set like the sign-up's agreement): "No code? Check the address. If you never finished
  signing up with it, sign up again." It is the answer to "Still closed" above: the pool mails a reset code only
  to a confirmed address and says "sent" for every other, so the page names the way on. The code step of an
  address signed up before (`.confirmExisting`): "Check your email", why a code is asked for, the boxes alone,
  "Confirm", "Resend code", "Back to sign in". The reset that follows it: the reset page with the password typed
  at the sign-up already in the field and no footnote (that address was confirmed a moment ago, so its code is on
  the way; `EmailSignInViewModel.missingCodeHelp` is `nil` there). (The `.confirmExisting` step and the reset
  that followed it were removed 2026-12-24 with the taking back; the footnote now shows on every reset step.)
  **Copy.** The three subtitles were two sentences each, the second telling what the fields already say; each is
  one line on what was mailed now: "If %@ has an account, we sent it a code." (worded for an address without an
  account too), "Email confirmed. We sent %@ one more code to set your password." and "%@ was signed up before
  but never confirmed. We sent it a new code." With the footnote that is four keys in and three out; the catalog
  is in `localization.md`, same date. All seven languages, machine-written, owed a native read.
  **Nobody leaves a code step while its call is out** (`EmailSignInViewModel.holdsThePage`: `isBusy &&
  mode.asksForCode`). The page then refuses the sheet's swipe (`interactiveDismissDisabled`), and its back button
  and "Back to sign in" are disabled, the rule a page that writes follows elsewhere (`DraftScreen`): a code step's
  answer changes the account at the pool whatever becomes of the form (an address confirmed with no reset asked
  is the window above left open), so the form stays to hear it. This holds for the sign-up's own code step too
  since this date, which had no lock; the credential steps are as they were (a form that goes cancels its call;
  findings LG1-05 and LG1-17 are not this step's). The session's own handling of a dismissed form stays under it.
  **The sheet's height, for the owner: the sign-in step no longer fits the half sheet in English (superseded
  2026-12-23: the action costs the step no height since the owner's decision, the last part of this entry).**
  The step is one text action taller (44 pt). By the rule of 2026-12-05 the sheet rests half only while the half sheet shows
  all of the form but its foot padding, and the sign-in column was 416.67 pt, 7 pt short of that limit. With the
  action it is 460.67 pt by arithmetic, so the sheet should rest 496.67 pt tall for the sign-in step, 61 pt over
  half, growing as the email form is pushed, as it already did in Russian at the XL type size (26.67 pt there).
  Nothing of this was measured or seen (measured after the reboot, at the end of this entry: about 58 pt, in one
  frame). Two UI walks pinned the old fact and were changed to state the rule
  instead (both put back as they were at `0e042bd` with the owner's decision, the last part of this entry): `testTheEmailFormKeepsTheTitleWhereTheSheetHadIt` compares the two titles by their distance from the
  bar's button (2 pt), no longer by their place on the screen, and still holds that nothing moves once the push
  has settled; `testTheSignUpFormRestsWhereAllOfItShows` reads "half" from the options' Close before the push,
  where it read it from the sign-in form. What must be looked at first after the reboot: a film of the push in
  English at the default size, to see whether the sheet grows with the push or jumps (a write to the form's
  height outside an animation snapped the sheet on 2026-12-05, which is why the options page clears it inside
  one; the form's own report is not inside one). If it jumps, or the owner wants the half sheet kept for
  sign-in, the ways out are an animated report, or the action on the password's line where the rule stands;
  both are a design call, not made here.
  **Tests, all written, none run when written (all green after the reboot, below).** Unit, `lilyTests/SignIn/EmailSignInViewModelPageTests.swift` (seven, in the
  `EmailSignInViewModelTests` suite): the reset step's submit and resend hold the page until answered, so do the
  code step of an address signed up before and the sign-up's code step, a credential step's call never does (a
  sign-in, and the request for a reset, which is still the sign-in step's), the footnote stands on the reset step
  alone and not after a confirmation, and each code step's subtitle names the address once in words of its own.
  UI, in `LilySignInTests` (no new class): `LilySignInTests+Reset.swift` holds
  `testAForgottenPasswordIsResetWithTheCodeAndSignsIn`, `testARefusedResetCodeShowsThePopupAndKeepsTheStep` (a
  code that does not match, then `000000`, then the mailed one), `testForgotPasswordWithoutAnAddressSaysSoAndStaysOnSignIn`,
  `testBackToSignInFromTheResetStepKeepsTheAddressAndDropsTheCode` and `testBackFromTheResetStepRestsTheSheetHalf`;
  `LilySignInTests+ExistingAccount.swift` holds `testAnAddressSignedUpBeforeIsConfirmedThenResetAndSignedIn`
  (`unconfirmed@example.com`), `testBackToSignInFromAnExistingAccountsCodeStepKeepsTheAddress` and
  `testASignUpForATakenAddressReturnsToSignInWhereTheResetIs` (`taken@example.com`) (that file and its first
  two walks were removed 2026-12-24 with the taking back; the third lives on in
  `LilySignInTests+TakenAddress.swift`). They mirror the form's
  identifiers and the mock's codes and addresses in `AuthIDs`. Not walked: the lock (the mock answers in under a
  second), "Resend code" (it shows nothing when it works, finding LG1-11), any language but English, any type
  size but the default, the iPad.
  **Owed by eye, once a simulator runs (captured after the reboot, below; the judging is still owed)** (the capture walk and its command lines are in the fix log,
  `~/.claude/projects/<project>/reviews/2026-12-22-deep-review/fix/part1-lily.md`, Y3): the sign-in step
  at rest and under the keyboard, the reset step empty, filled, refused and at its foot, the code step of an
  address signed up before, the reset after it, and the taken address's popup over sign-in; each at the default
  size, at `UICTContentSizeCategoryAccessibilityXXXL`, in Russian and Polish, and on the iPad; and the film of
  the push named above. Open besides: whether iOS offers to save the new password under the right address (the
  reset page carries no username field); whether the keyboard hides "Back to sign in" on the reset step until a
  scroll (by arithmetic it does on a 6.3-inch phone); the number pad has no Next, so the new password is reached
  by a tap.
  **After the reboot (2026-12-23, 11:39 to 13:10; the numbers are in `build-test-and-simulator.md`, same date).**
  Run: 5,778 unit tests in 800 suites passed, this entry's seven and the entry above's 81 among them; all 27 walks
  of `LilySignInTests` passed at the first run, the eight new ones and the two changed ones among them. Nothing in
  the three steps' code or tests had to change.
  Captured, for a judge, under `~/.claude/projects/<project>/reviews/2026-12-22-deep-review/fix/y3-shots/`
  (`INDEX.md` lists every file with what a correct picture must show): the nine steps at the default size, at
  AX XXXL, in Russian, in Polish and on the iPad, each with the frames of the form's elements as the shot was
  taken (`measurements.txt`), the password shown through the eye where `XCUIScreen` blanks its dots, and a film
  of the push, the way back and the change of step into the reset, cut by stored frame. **Not judged yet**
  (when this was written; judged the same day, not met: `fix/y3-shots/JUDGE.md`, and "The owner's decision"
  below).
  **Measured (iPhone 17 Pro simulator, iOS 26.5, English, default size), for the owner's decision named above.**
  (1) The sheet rests about 58 pt taller for the sign-in step than for the options, where Y3 reckoned 61 (58.3 by
  the sheet's edge in the film; the bar's button at 375.7 pt where the options' stood at 434.2; "Welcome back" at
  446.7 where it stood at 505.3), and the whole column shows: "New here? Create an account" ends at 843.0 pt of
  the screen's 874, about the column's 24 pt padding over the sheet's foot.
  (2) **It does not grow with the push, it steps:** read from the film frame by frame, the sheet's top is at
  421.3 pt in one stored frame and at 362.3 pt in the next, 7 ms later, then settles 3.7 pt to 366.0; the form
  slides in after it. Back from the form steps the same way (363.3 to 422.0 between two frames). Both in two
  takes of the push. The moves between detents that stay on offer glide: the growth for the keyboard (366 to 67 pt
  in 38 steps) and Back from the reset step (67 to 424 pt in 29).
  (3) Why, from two experiments of one line each, filmed and taken out again (`fix/y3v-proofs/experiments/`):
  reporting the form's height inside `withAnimation` changes nothing (the same 59 pt in one frame, and `goBack()`
  writes inside one already); offering `[.medium, restDetent, .large]` makes the push glide (421 to 366 pt over
  about 330 ms, no step over 7 pt) and leaves Back stepping. So UIKit steps when the detent the sheet stands at
  leaves the set in the update that selects another, and animates a selection among detents that stay. The same
  step must have been there since 2026-12-05 wherever the rest height differs from half (Russian at XL on the
  push, the sign-up form at rest on Back); nobody had filmed it. A sheet that grows without a step needs the
  detent it is leaving kept on offer until it has left (and taken off after, or a drag could rest the sheet half
  with the form cut): a change to `SignInSheet`'s detents with its own film, **not made here**.
  (4) With the keyboard up on the sign-in step, "Forgot password?" stands just over the keyboard and "New here?
  Create an account" behind its Passwords bar (its row 524.7 to 568.7 pt; the bar is drawn from about 541 pt),
  where before this entry it stood in the row "Forgot password?" has now and showed. On the reset step "Back to
  sign in" stands at the keyboard's edge (550.7 to 594.7 pt against 583) with the footnote under the keyboard,
  and on the reset after a confirmation, whose subtitle takes three lines, under it (570.7 to 614.7); a scroll
  reaches each (`default/06-reset-foot`).
  **Still the owner's, with these numbers (decided 2026-12-23, the third of the three: the next part):** the
  sign-in step as it stands (a taller sheet that steps 58 pt at
  the push and on Back, and the way to sign-up behind the keyboard's bar), the same step with the sheet's growth
  made a glide, or "Forgot password?" placed where it costs the column no row, which keeps the half sheet, the
  title's place through the push (2026-10-28) and the toggle over the keyboard. **Still owed by eye:** the
  judge's read of the shots and the film; VoiceOver over the reset step; the lock while a code step's call is
  out; whether iOS offers to save the new password under the right address; a phone (iOS 27), where none of this
  has been seen; and a reset and a taken address against the real pool.
  **The owner's decision (2026-12-23, after the judge's read of the first capture: NOT MET, one blocker, seven
  should, ten nit; `fix/y3-shots/JUDGE.md` in the review folder).** "Forgot password?" stands trailing on the
  rule's line under the password field of the sign-in step ("At least 8 characters" leading), adds no height,
  and takes a line of its own under the rule only where the two do not fit one line, by measurement; the
  decision as it was handed to this step put that at "from about XXL up it takes its own line", the words the
  part "Where the rule's line turns" answers to.
  **How it is built.** `PasswordRuleRow` (`Features/SignIn/Views`) is the rule and one action in a
  `ViewThatFits(in: .horizontal)`: one line on the first baseline, or the rule over the action at the trailing
  edge. `EmailSignInView+Fields.passwordHint` gives it the reset where `mode.offersPasswordReset` and nothing on
  the other steps, so the reset, sign-up and code steps are as they were. The action is drawn by
  `lilyLineTextButton(font:color:roomOffset:)` at the rule's caption size in ink: its label is as high as its
  words, and its 44 pt of tap room is a clear shape behind them that takes part in no layout, the way a card's
  controls have had theirs since 2026-12-13 (`CardButtonStyle`'s room, now the shared `ControlTapRoom`). The room
  stands 6 pt lower than the words (`DesignTokens.Layout.signInRuleActionRoomOffset`, half of what the gap to
  the submit is wider than the gap to the field), so it reaches 8 pt over the line, short of the password
  field, and 20 pt under it, short of the submit (measured: the room 358.7 to 402.7 pt, the submit from 406.3). `textActions` under the submit holds the toggle
  alone again (and "Resend code" on a code step); `SignInSheet`, `SignInFormFit` and `SignInOptionsScreen` are
  as at `0e042bd`, and so are `LilySignInTests.swift` and `LilySignInTests+Fields.swift`, the two walks Y3
  changed included.
  **Measured against `0e042bd` (iPhone 17 Pro simulator, iOS 26.5, English, default size;
  `fix/y3-shots-2/` in the review folder, `INDEX.md` there).** At rest: the bar's button at 434.2 pt on the
  options and on the sign-in step, the title at 505.3 pt on both and through the push, Back and the push again
  (29 reads), the toggle's row ending at 859.3 pt of 874: the half sheet, as before the reset existed. From the
  film, the sheet's top edge in every stored frame: 424.3 pt before and after the push and before and after
  Back; between, it is off that row by at most 3.3 pt, the lift the system gives a sheet while a control in it
  is held (on the Email button and the back button alike, and in the first film before its step); the largest
  change between two stored frames is 3.0 pt in the first push, 1.3 pt in the second and 1.0 pt on Back, where
  the first film had 59. Under the keyboard the toggle's row is 480.7 to 524.7 pt, its slot of before, over the
  Passwords bar (drawn from about 539). The rule and the action share a line in all seven languages at the
  default size in the column of the narrowest phone the app runs on (327 pt on a 375 pt screen,
  `PasswordRuleRowTests`); in English, Russian and Polish on the
  simulator the gap between them is 114, 98 and 88 pt. At the largest size the rule takes two lines and the
  action its own line 12 pt under it. (Where the line turns between those two sizes was measured the next
  morning and the row changed for it: the last part of this entry.)
  **The judge's findings.** B1 (the 59 pt step), S1 (the last row late over a pale band), S2 (the toggle behind
  the Passwords bar) and S3 (a heavier sign-in step): gone with the row, by the numbers above and the second
  film. S6 (two text actions as one paragraph at the largest size): they are no longer neighbours, and a text
  action whose label wraps centres its lines (`textButton`). S7 (both popups cut at the largest size): the
  popup's words shrink before any is cut (`ErrorPopup`, `DesignTokens.Layout.popupTextMinimumScale`, 0.6;
  taken back the same day after the second judge's read, so S7 is open again and older: `design-and-ui.md`,
  same date);
  both show whole in `ax-xxxl/05` and `09`. N7: the Russian, Ukrainian and Polish "with it" now name the
  address, and the Polish "nigdy niepotwierdzony" is "nigdy nie został potwierdzony" (`localization.md`).
  **Left, with the reason.** S4 (on the iPad at rest "Sign in" is cut by the sheet's edge) is older than the
  reset: the options page, which no step of this chain touched, has "Continue with Email" cut by the same edge
  (971.0 to 1023.0 pt against an edge near 1007, `ipad/00`), and with the column back at its old height "Sign
  in" is still cut (983.0 to 1033.5 pt, `ipad/01`); for the app's own bug list (on the iPad the resting sheet is shorter
  than its pages; why was not looked into). S5 (on the reset step "Back to sign in" and the footnote are under the number
  pad) is left by decision: what the step needs to finish (the boxes, the new password, its rule, the submit,
  "Resend code") stands over the pad; under it are a way out, which the bar's back button also is, and a help
  line, and a drag reaches both; lifting them is another arrangement of a code step that the settled sign-up
  code step would have to follow, so it is the owner's. N1 to N3 are older than the reset (a scrolled page
  under the clear bar, the popup's place and the code boxes' shape on the iPad); N4 to N6 and N10 are wording,
  for the owner and the native read; N8 and N9 are how the settled code step leaves and arrives.
  **Tests.** Unit: `PasswordRuleRowTests` (hosted layout: the action costs the rule's line no height in seven
  languages, the action is as high as its words, the action takes its own line at the largest size, the line
  turns by what fits). UI: `testForgotPasswordStandsOnTheRulesLineAndATapUnderItsWordsIsItsOwn` (the words on
  the rule's line, the room at least 44 pt and over the submit, a tap 10 pt under the words asks for the
  address); the two walks of the push and the sign-up's rest pass as written at `0e042bd`. Runs: the build
  notes, same date. **Still owed by eye:** the judge's read of the second capture; the sizes between the
  default and the largest, where the line turns; VoiceOver; a phone.
  **Where the rule's line turns, measured, and the rule made to give way first (2026-12-23 evening and
  2026-12-24, after the second judge's read: met with remarks, `fix/y3-shots-2/JUDGE.md`; the third capture is
  `fix/y3-shots-3/` in the review folder, `INDEX.md` there).** The judge's gap: the two-line form was pictured
  at the largest size only, and by arithmetic the longer languages reach it two sizes above the default, where
  the sheet may still rest half. Measured on the iPhone 17 Pro simulator (402 x 874 pt, the column 354 pt) in
  the seven languages at L, XL, XXL, XXXL, AX1 and AX5, 42 launches, the frames of the options at rest and of
  the sign-in step at rest and under the keyboard each time (`row-before-the-fix/`). "Over half" is how much
  taller than the options' half sheet the sheet rests for the sign-in step (the resting sheet is drawn at
  0.96, so the screen shows 0.96 of it):
  Spanish and Portuguese turned at XL, where the second line cost 30.0 pt: 56.6 pt over half against 26.7 with
  one line, and the toggle's end under the keyboard at 564.3 pt against 534.3 (the keyboard's bar from about
  541: behind it against clear of it). French, Ukrainian and Polish turned at XXL (32.3 pt: 68.9 against
  36.6; the toggle 576.7 against 544.3). English and Russian turned at XXXL (35.0 pt: 81.3 against 46.3; 589.0
  against 554.0). The one-line figures are measured in the languages still on one line at that size, and at
  XXXL after the change; they agree with `SignInFormFit.restHeight` to a tenth.
  So on this phone nothing began to move that stood still at `0e042bd`: the half sheet holds the sign-in
  step at the default size only, and from XL up the sheet already rested taller for it and stepped at the
  push (the older step of "After the reboot", (3)). But the second line made that step 30 to 35 pt longer, in
  two languages from one size above the default, and hid the way to sign-up behind the keyboard's bar where
  `0e042bd` shows it; and a taller phone, whose half sheet is taller under the same form, rests half at sizes
  where this one does not, so there the second line would have brought a step where there was none (by
  arithmetic for 932 and 956 pt of height; not measured, one simulator).
  **The change** (`PasswordRuleRow`, `DesignTokens.Layout.signInRuleMinimumScale` 0.7): the least room
  between the two is `Spacing.md` (it was twice that); where they still do not fit, the rule is drawn smaller,
  to no less than 0.7 of its size, on the action's baseline and in a line of the full height, so the row is one
  line high and the step as tall as without the action; the action keeps its size and width. The action takes
  its own line only where that is not enough, and at the accessibility sizes, where `SignInSheet` rests whole
  and nothing is shrunk for a reader who chose them. `ViewThatFits` still decides; the rule stands in a small
  layout whose ideal width is that share of its line (`GivingWay`), so the measurement says whether giving way
  is enough. **This moves the owner's "from about XXL up it takes its own line" to the accessibility sizes, and
  to XXXL in Spanish and Portuguese: the owner's to confirm.** (What is decided, 2026-12-24: the placement, on
  the rule line's row, is the owner's decision of 2026-12-23. That the action takes its own line from AX1, and
  from XXXL in Spanish, with the rule stepping down first, is how that decision was carried out where the
  sheet would otherwise have moved; it was reported to the owner on 2026-12-24 and stands unless the owner says
  otherwise. Portuguese shares the line at XXXL since its action was shortened that day.)
  **Measured after it** (`row/`, the same 42 launches; fifteen films of the push, Back and the push again,
  `film/`, each read frame by frame). On this phone the row turns at AX1 in English, Russian, French,
  Ukrainian and Polish, where the sheet is whole on both pages (one rest at 66.7 pt through each of the five
  films), and at XXXL in Spanish and Portuguese (the rule would be at 0.60 and 0.63). At every size below
  those the step is as tall as with one line: 0 over half at L, 26.7 at XL, 36.6 at XXL, 46.3 at XXXL (72.3
  in French), the toggle's end under the keyboard 524.7, 534.3, 544.3 and 554.0 pt (580.0 in French). The films at the size
  below each turning size show the older step and no more: 424.3 to 380.0 pt at XXXL (44.6 pt between two
  stored frames; English, Russian, Ukrainian, Polish), to 355.0 in French, to 389.0 at XXL in Spanish and
  Portuguese (35 pt). Left: Spanish and Portuguese at XXXL, two lines, 81.3 pt over half where one line gives
  46.3, the step 78 pt where it was 44.6 (films `es-XXXL`, `pt-XXXL`). The control film at L reads 424.3 pt
  before and after each move, 3.3 pt off it at most.
  Other widths were laid out in a hosting controller, not on a device (`rule-row-hosted-table.txt`): one line
  at L and XL in every language from a 327 pt column up; two lines below the accessibility sizes only in
  Spanish and Portuguese (XXL on a 375 pt phone, XXXL up to 420 and 402 pt), French and Polish (XXXL on 375).
  By arithmetic the sheet already rests taller than half in each of those cells; the closest is Spanish at
  XXXL on a 420 x 912 phone (the rule at 0.6995, the sheet about 3 pt over half): owed on such a simulator.
  **The sign-up step** (`sign-up/default`, `sign-up/ru`): its rule row has no action and stands as the reset
  step's did in the first capture, the password's words to the rule 26.4 pt and the rule to the submit 24.0,
  the same rows as the sign-in step's under the keyboard; at rest the sheet stands 74.7 pt over half (71.7
  drawn), which is the sign-in column of `0e042bd` (416.67) plus the agreement and its gap by the sheet's rule,
  and the agreement ends at 843.0 pt of 874, whole. `testTheSignUpFormRestsWhereAllOfItShows` is as at
  `0e042bd`.
  **The shared popup** is as at `0e042bd` again; why its words are cut at the largest sizes over a keyboard,
  and the pictures, are in `design-and-ui.md`, same date. **Unit:** `PasswordRuleRowTests`, seven tests (its
  measure proposed no height before, under which a line button measures nothing: it proposes room now).
  **Still owed by eye:** the judge's read of the third capture (the rule drawn smaller beside the action, at XL
  to XXXL; read 2026-12-24: **met with remarks**, `fix/y3-shots-3/JUDGE.md`, no blocker, two should, six nit:
  the popup's cut words at the largest sizes, which are the shared popup's and older, and the 78 pt step in
  Spanish and Portuguese at XXXL); a phone; VoiceOver; a simulator 420 pt wide and one 440 pt wide for the tall
  phones' rests.
- **The reviews of the password reset, and the claim of an address removed (2026-12-24; reviews B and C of
  the reset, `fix/part1-lily-review-B.md` and `-C.md` in the review folder; the owner's decision of the same
  day).** Two reviews returned FIX on the work of 2026-12-23. This entry says what holds now; the entries above
  are marked where they no longer do.
  **The claim path is gone (the owner's decision).** Review B showed that confirming an address a stranger
  had signed up, so that its owner could then reset the password, let the stranger in: between the two codes
  the account was confirmed under the stranger's password, a script that polled a sign-in got a session within
  seconds of the owner's first code, and the hour its access token lived was enough to register a device for
  the owner's notifications (the row lives 180 days), to post or to delete the account; an owner who stopped
  after the first code left the account the stranger's. The app cannot close that: the pool mails a reset code
  only to a confirmed address, and the app has no call that removes an account whose password it does not
  know. So the path is removed whole: the resend of a confirmation code on "already an account",
  `settleTakenEmail`, `confirmExistingAccount`, `EmailAuthResult.unconfirmedAccountExists`, the form's
  `confirmExisting` step and its jump into the reset, the mock's `unconfirmed@example.com`, their two subtitles
  and catalog keys, their tests and walks. What frees such an address is the pool's own clean-up (rose): an
  account left unconfirmed for 24 hours is deleted, checked hourly, and it never held a token.
  **A sign-up refused as "already an account"** is now one popup and the form back on sign-in, where "Forgot
  password?" is; nothing is mailed, confirmed, reset or signed in, and the app does not ask the pool which kind
  of account it is. The popup is true of both: "Email already in use. There's already an account with this
  email. Sign in, or reset your password. If its sign-up was never finished, the email frees up within a day and
  you can sign up again." The reset step's word on a missing code says the same of an unfinished sign-up.
  ("within a day" reads "in about a day" since the third look, below: rose frees the address 24 to 25 hours
  after its sign-up.)
  **What stays:** whoever signs in with the right password of their own unconfirmed account is led to its code
  step and, with the code, in (`performSignIn`, `.confirmationRequired`). The mock had never refused a sign-in
  as unconfirmed, so nothing walked this; it keeps a sign-up that waits for its code now, and
  `testAnUnfinishedSignUpIsRefusedAsTakenAndItsOwnPasswordLeadsToItsCode` walks it. One older thing left as it
  is: that code step says "We sent a code to x", and the code it means is the sign-up's, which may be a day
  old; "Resend code" is one tap under it.
  **A reset's promise is kept (review B must-fix 2).** A Cognito password reset does not end refresh tokens;
  only a sign-out everywhere made as the account does, which takes a sign-in and a sign-out after the pool took
  the password. When either failed, nothing remembered. Now the ending is owed from the moment the pool took
  the password (since 2026-12-25 from the moment the request leaves, the final look below) (`SessionStore.loadOwedSignOuts`, a digest of the address and the time, in UserDefaults beside
  the session and not cleared with it, since a debt dropped unpaid would leave the old password's sessions
  alive; no address is written for it) and is tried until it lands: right after the reset; at each sign-in of
  that account (sign in, sign out everywhere, sign in again; if it fails again the user is still signed in and
  the debt stands); at a launch that finds that account signed in, once a token fetched from the pool has
  shown it within reach (the session found ends with the earlier ones, since the pool ends all of an account's
  sessions or none, and the user signs in again; out of reach, nothing is tried, because Amplify ends the
  device's session whether or not the pool hears the sign-out); and at its sign-out. (Two of these did not
  hold, see the third look below: the launch attempt is removed, by decision, and the sign-out never paid,
  because the controller clears the store before the service read the account from it.) A debt older than a
  refresh token lives (30 days) is dropped: the pool has ended those sessions itself. Each attempt is one log
  line, with the user id where one is known and never the address.
  **What a reset ends and what it does not.** It ends: every refresh token the account had, once the sign-out
  everywhere has landed, so every other device reads "Session expired" at its next refresh. It does not end:
  an access token issued before that; Laurel verifies tokens locally, so such a token is good until it expires,
  at most an hour (rose: `accessTokenMinutes: 60`). Nor does it remove a push device registered meanwhile.
  Closing those is the pool's and Laurel's (a Post Confirmation trigger that signs the user out everywhere;
  Laurel refusing tokens issued before a reset), recorded for part 3, not the app's.
  **Every step of the form runs under a deadline (review C must-fix 1; review B 11; finding LG1-05).** A code
  step locks its page while its call is out, and nothing bounded the call: the SDK's own limit was a minute a
  request, three tries, and a reset is up to eight requests. `SessionController.authenticating` now runs each
  attempt in a task of its own inside `Deadline.within(AppConfig.Auth.stepDeadline)`, 20 s for the whole step.
  Past it the slot is given back (so the page is free), the shared popup says "That took too long. Check your
  connection and try again.", and the attempt is cancelled: a sign-in the pool still answers is signed out
  again and the stored choice put back, a failure it still answers is an info line, a reset that still lands
  signs nobody in, and no second popup comes. A form that goes away cancels its attempt the same way, which
  is what LG1-05 asked: a sheet dismissed while the pool is signing the user in no longer wakes up signed in.
  An attempt given up may still be on its way to the pool, so the next one waits for it to end, inside its own
  deadline; and the plug-in is built with a 15 s request timeout and one retry
  (`AWSCognitoNetworkPreferences`), so that wait is short. (Untrue, see the third look below: Amplify does not
  apply that timeout to the pool's calls, a call without an answer is a minute, twice; the popup's words and
  the cancelling at the deadline changed with it.) A reset whose answer was lost this way is the lost
  answer of 2026-12-23: the same code reads "That code has expired" if it had landed, and the new password
  signs in.
  **The pause between two mails (review B 9).** The pool sends 50 mails a day in all. "Resend code" and "Forgot
  password?" were held only while a call was out. The session now keeps the last mail asked for (its kind, the
  address, the time; one mail only, which the third look below made a mail per kind and address): for
  `AppConfig.Auth.mailPause`, 30 s, "Resend code" for that address is disabled and
  reads "Resend code in 27s", counted down a second at a time like the chat's cooldown, and "Forgot password?"
  for it opens the reset step on the code already mailed without asking for another. The pause is the
  session's, so leaving the form does not end it; another address and the other kind of mail are not held; a
  mail that could not be asked for starts none; a code that was taken ends it.
  **The password rule is the pool's (review B 3).** rose's policy is eight characters and no classes, but the
  pool refuses, before any policy, a password with white space at either end or longer than 256 characters.
  `CredentialsValidator.passwordFault(in:)` refuses those too, the rule's line under the field says which
  ("No spaces at the start or end", "At most 256 characters"), and where the pool still refuses a parameter of
  a new password the popup is "Choose another password", not "Couldn't reset your password. Please try again
  in a moment." (on a sign-up: "Check your details").
  **Smaller things.** A sign-out everywhere is judged on plain values (`SignOutVerdict`), its deciding row
  matched by label and tested; a result that cannot be read is a failure for it (B 5). "Too many attempts"
  reads "Please try again later." since the pool's limits last from seconds to a day, and a request its web ACL
  refuses is named a limit by the one thing Amplify gives it, its suggestion's text (B 6). A confirm or a
  resend answered "confirmed already" is an earlier confirmation whose answer was lost: the confirm goes on to
  its sign-in, the resend returns the form to sign-in (B 7). The mock's codes are spent when used, a reset
  nobody asked for has no code, and a sign-up left at its code holds its address (B 8). A refusal the form
  expects (wrong details, a wrong code, a limit, no connection, a taken address) logs at warning through the
  one reporter, a fault at error (B 10). B 4 is moot: the answer of a resend is no longer read as "never
  confirmed" by anything.
  **The screens (review C).** The rule beside "Forgot password?" steps down in whole points to a floor of 11 pt
  (and 0.7 of its size) and is never cut: each candidate is as wide as its words, and one that does not fit is
  passed over for the next, then for two lines (C 2, C 3); `PasswordRuleRowInkTests` reads the rule off a
  picture of the row in seven languages on six widths, the 320 pt screen among them
  (`fix/y3-shots-4/rule-row-hosted-table.txt`). The line button keeps its height under a short proposal (C 5).
  A change to a code step is announced to VoiceOver (C 6). "Back to sign in" from the reset step drops the new
  password that was never set (C 7). Copy as the review listed, the Portuguese action shortened to "Esqueceu a
  senha?" (C 8). The reset step's word on a missing code stays the step's last line (C 13, decided here after
  trying the other way: under the subtitle its three lines put "Resend code" and "Back to sign in" under the
  number pad, 566 to 654 pt against a pad from 583; `design-and-ui.md`, same date). The agreement shows by a
  flag (C 14). C 4 is accepted as it stands. **Left:** C 12, Password AutoFill, which needs Laurel's
  `apple-app-site-association` and the `webcredentials` entitlement and belongs to the app-bugs part.
  **Tests.** `SessionControllerTakenAddressTests`, `SessionControllerDeadlineTests`,
  `CognitoAuthServiceOwedSignOutTests`, `SignOutVerdictTests`, `EmailSignInViewModelStepsTests`,
  `PasswordRuleRowInkTests`, and additions to the suites that were there; the walks are in
  `LilySignInTests+Reset.swift` and `LilySignInTests+TakenAddress.swift`. The runs are in
  `build-test-and-simulator.md`, same date.
  **Only a phone against the real pool settles:** that the pool answers a sign-up for an unconfirmed address
  as "exists" (the popup's first sentence), and frees it within a day (its second; rose's clean-up must be
  deployed); a password with a trailing space, and one of 257 characters; how long a limit lasts; what the web
  ACL's refusal reads once the ACL exists; the deadline with the connection stalled (a link conditioner, not
  airplane mode, which fails at once); that a session signed out everywhere at launch reads as a plain return
  to the landing (no longer happens: nothing is paid at launch, see the third look below); VoiceOver's reading
  of the announcement; the 30 s pause against a slow mail.
- **The networking seam after its review (2026-12-24: `fix/part1-lily-review-A.md` and `-review-D.md` under the
  review folder).**
  **`Retry-After` on `TRY_AGAIN`.** Laurel answers a write that lost a race with the bare `409 TRY_AGAIN`, and
  a write an earlier request of the same write still holds (today: a chat send whose attachment another request
  of that send has claimed) with `409 TRY_AGAIN` and a `Retry-After` in whole seconds, one at least, the claim's
  life (90 s) at most. `URLSessionAPIClient` already read the header of any status into
  `APIError.http(status:body:retryAfter:)`; `APIError.appError(fallback:)` now turns the code with a header
  above zero into `AppError.tryAgainLater(retryAfter:)` and leaves `.tryAgain` for the bare one. The rule lives
  in the one place every write's repeat does, `LostRace.attemptTwice` (which `WriteGate`, `CreateFlow` and the
  direct callers go through): a wait of `AppConfig.API.tryAgainLaterMaxWait` (15 s) or less is slept out once
  and the same request repeated; a longer one is not waited for and not repeated, the write fails at once; the
  repeat's own failure is the write's, whatever it is; without the header nothing changed (400 ms, one repeat).
  The popup of a write still held reads "Still sending" (retitled "Not sent yet" later on 2026-12-24) over "An earlier try is still going through." and when
  to come back (`chat.md`, same date, for the bubble); the lists that name `.tryAgain` an expected refusal name
  the new case too, so its line is a warning.
  **A wait said to a person.** A 429 always carried its `Retry-After` (`.rateLimited(retryAfter:)`), and above
  60 s the popup said "Try again later". The backend's per-account caps (games made in an hour, tournaments in
  a day, renames in an hour, requests to a coach in a day) answer the same code with waits of minutes and
  hours, so that case now reads "That's the limit for now" over "You've done this as often as you can for now.
  Try again in about 40 minutes." The wait is `RoundedWait(seconds:)` (`lily/Core/System/RoundedWait.swift`,
  thresholds in `AppConfig.Waits`, sentences in `AppBranding.Waits`): always rounded up, never down, so what is
  said has passed when the wait has: a moment (to 20 s), about a minute (to 60 s), 2 to 10 minutes one by one,
  then steps of five to 50, about an hour, 2 to 23 hours, tomorrow. Up to 60 s the copy is the throttle's, as
  before. Such a refusal is logged at warning by the writes that meet the caps (`AppError.isRateLimit`;
  `events.md`, same date).
  **A list that keeps none of its rows fails again.** Reading lists row by row (2026-12-23, above) turned a
  contract drift into an empty list: Explore and Home said "nothing here", Mine emptied (and with it the Chats
  rows, the room subscriptions, the unread set and the snapshot), Discover showed an empty state that could
  never page, and the log held warnings only. `LossyRows` now throws `UnreadableList(kind:count:)` when the
  list had one row or more and none decodes; the client logs one error line, "<endpoint> returned a <Kind>
  list of <n> rows, none of which decodes", and answers `APIError.decodingFailed`, as any unreadable body. A
  list that loses some rows keeps the rest and logs each dropped one, as before; an empty list is empty. One
  bad row is a fault of the data, every row bad a fault of the contract; a list of exactly one row cannot tell
  the two apart and fails, which costs nothing now that Laurel leaves an unreadable row out of its listings.
  Every consumer takes the failure as it takes any failed load: nothing is applied, so what was held stays.
  **The test host is a debug build's.** `AppConfig.TestHost` was compiled into every configuration, the one
  switch from outside that was (a release build could not take the branch from a phone: only a developer's
  launcher sets an environment). It is declared inside `#if DEBUG` now, `LilyApp.makeDependencies()` asks it
  there alone, and outside `DEBUG` the name is declared unavailable, so a release build that named it, or a
  `TestHost` declared for every configuration, would not compile: `./scripts/ci.sh release-build` is the pin.
  **Tests.** `LostRaceTests` (13: the wait held by `HeldSleep`, the bound in, a second past it not waited for,
  one repeat, the bare code untouched, a cancelled wait), `SendFailingWithTests.aTryAgainWithRetryAfterCarriesItsWait`,
  `RoundedWaitTests`, `RateLimitCopyTests`, `LossyRowsTests` (17: the failing list in a page, a bare list, the
  inbox and a decoder with no note; an empty page; the written keys; the three lists that stay strict, each
  failing whole on one unreadable row), `LilyAppHostTests`.
- **The third look at the sign-in round (2026-12-24, the evening; `fix/part1-lily-review3-signin.md` in the
  review folder).** A third review of the work above returned FIX: three must-fix, ten should-fix; the removal of
  the claim path it found complete. This entry says what holds now; the entry "The reviews of the password
  reset" above is marked where it no longer does.
  **What Amplify really bounds (2.61.0, read in its sources under `build/DerivedData/SourcePackages/checkouts`,
  not run).** Of the two network preferences the app gives the plug-in, the pool's calls honour one. The retry
  count reaches the user pool's client (`AWSCognitoAuthPlugin+Configure.swift:121-126`,
  `RetryStrategyOptions(maxRetriesBase:)`): with the app's `1`, two tries instead of three. The request timeout
  does not: the client's engine is `FoundationClientEngine()` (`PluginClientEngine.swift:13-17`), which builds
  `URLSession(configuration: .default)` itself and sets no timeout on its requests
  (`FoundationClientEngine.swift:40-43`, `ClientRuntimeFoundationBridge.swift:13-27`); the value lands in
  `HttpClientConfiguration(connectTimeout:)` (`+Configure.swift:117-119`), which that engine never reads, and in
  the Hosted UI's own session (`:169-181`), which the app does not have. A timeout is transient to the SDK and
  is retried (`smithy-swift`, `DefaultRetryErrorInfoProvider.swift:46-50`). So a pool call that gets no answer
  is URLSession's 60 s, a backoff, and 60 s again, about two minutes, and a sign-in is several calls. And the
  caller's cancellation is not heard: every auth call runs on the plug-in's serial `TaskQueue`
  (`AWSCognitoAuthPlugin+ClientBehavior.swift`; `Amplify/Core/Support/TaskQueue.swift:19-23`, `:41-52`), so a
  call that left stays out until URLSession ends it and the app's next call waits behind it inside Amplify,
  whatever the app does. The "15 s a request" of the morning was untrue. The constant is now
  `AppConfig.Cognito.hostedUIRequestTimeout` (60, URLSession's own, so it changes nothing; Amplify's
  initialiser needs a value) and says what reads it; no sentence or constant of the app states a bound on a
  request to the pool. A link conditioner on a phone settles the seconds.
  **The rule that follows (must-fix 2 and 3).** One request of the form is on its way to the pool at a time
  (`SessionController+Slot.swift`; a request is `AuthRequest`: the step and what was typed). A step's deadline
  (20 s) bounds the wait, not the request: past it the form is released, one popup says "Taking longer than
  usual. There's no answer yet. Wait a moment and try again, or go back.", and a request the pool was asked
  stays out, because nothing can end it. From there: **the same tap again joins it** (the pool is not asked a
  second time; the caller waits under a deadline of its own and is shown the one answer when it lands; the
  address is compared as the pool reads it); **what it answers still counts while the user stays on the step**
  (a late sign-in signs in, a late refusal is shown, a mail is noted); **leaving the step drops the answer**, as
  before (`dropUnansweredAttempt()`, called when the form's step is left, when the form goes away and when the
  user chooses to browse as a guest: a late sign-in is signed out again, a late reset signs nobody in, a late
  failure is an info line); **something else typed is another request**, which drops the first one's answer and
  waits its turn behind it; and **a request given up while it waited its turn is never sent**: once its turn
  comes it looks at its own cancellation before anything is asked of the pool. Before, only the sign-in looked,
  so "Forgot password?" tapped three times across three popups was three mails once the connection came back,
  "Set new password" a spent code sent twice more, a sign-up an account made minutes after its form was told it
  took too long. The pause between mails is asked again when the turn comes, so a request that waited behind a
  mail's own twin asks for no second one. A provider that opens a sheet of its own (Apple, Google, the day they
  come) has no deadline: a person types there (`AppConfig.Auth.stepDeadline(for:)`).
  What the form alone could act on (opening a code step) is not acted on by an answer nobody waited for; the
  same tap again does it, by joining the request or, once it has landed, by asking anew: a reset request within
  its pause opens the step on the code already mailed, and a sign-up is the next paragraph.
  **The user's own sign-up, unheard (should-fix 6).** A sign-up whose answer the form did not hear (it came
  after the release with nobody waiting, or the request was lost on its way) may have made the account. The
  session remembers that address, and a sign-up for it that the pool refuses as taken goes on to the sign-in
  with the password typed, which leads the user's own unconfirmed account to its code step, as the sign-in
  always did; with another password it is only "Check your details" (an unconfirmed account cannot be reset:
  the first password is the way in, or the wait until the address is freed). Any other taken address is still
  the one popup.
  **A reset that took long (should-fix 4).** The new password's deadline popup adds "If it went through, sign
  in with your new password." (`RecoveryFailure.resetUnanswered`). While the user stays, the pool's late answer
  signs them in; the same tap again joins it; a user who left signs in with the new password, and the sign-in
  pays what the reset owed. (Untrue when written, true since 2026-12-25, the final look below: a reset whose
  answer was lost had noted no debt, so that sign-in was plain.) Still as it was: a repeat after the request has landed and its sign-in failed reads
  "That code has expired" for a code that was used; rewording that popup was not asked and is left.
  **The owed sign-out everywhere (must-fix 1, should-fix 7 and 8).** It was never paid at a sign-out: the
  controller ends the session on the device first, so the store was empty when the service looked for the
  owing account in it, and the service's test used an order the app never has. The controller now names the
  account and why the session ends (`AuthService.signOut(_ ending: SessionEnding)`), and nothing is read from
  the store for it. By the owner's decision the debt is paid only where the user loses nothing: right after the
  reset, before the sign-in that follows; at the account's next sign-in (sign in, sign out everywhere, sign in
  again, one step to the user); and at the user's own sign-out. **Never at a launch**: that ended the session
  the user was in without a word, at every launch while the pool refused. An expired session pays nothing (it
  cannot ask the pool for anything) and still owes; an account deleted on this device has its mark struck
  without a request, the backend ending that account's sessions itself. The mark is an unsalted SHA-256 of the
  address, trimmed and lower-cased, with the time the debt began, under `lily.session.owedSignOuts` in
  UserDefaults: no address and no user id in clear, in the store or in a log line, but a pseudonym, not
  anonymous: whoever knows an address can check it against the digest. (Since 2026-12-25 the mark stands for a
  reset that may have landed, not only for one that did: a new password sent whose answer never came marks the
  address too, for up to the 30 days.) It outlives a sign-out the pool refused
  and `-reset-session`, and goes when paid, when the account is deleted here, or 30 days after the reset, the
  life of a refresh token. One consequence to know: a sign-out everywhere ends every session of the account,
  those opened on purpose on other devices after the reset included (a reset on phone A whose ending failed, a
  sign-in on phone B the next day, a sign-in on A a week later signs B out); the pool ends all or none.
  **A late sign-in undone (should-fix 5).** It put back a snapshot of the store taken before the sign-in, which
  wrote over a guest choice made meanwhile and wiped the marker of a sign-out that failed. It now follows the
  present state: a guest choice is written back, and otherwise the store is as the service's own sign-out left
  it, marker included, which the next launch finishes.
  **Smaller.** The pause between mails is kept per kind and address, so asking for another address's mail does
  not free the first (9). "within a day" reads "in about a day" in seven languages, the Polish and Portuguese
  "with it" name the e-mail (10; rose frees an address 24 to 25 hours after its sign-up, and **its sweep is
  `dryRun: true` today**: the sentence is true only once rose deletes). White space at a password's ends is
  judged as the pool does, the ASCII kind, so a password that ends in a no-break space can still be typed at
  sign-in; the longest password is counted in UTF-16 units and no longer said to be "as it travels" (13). The
  code step's announcement is posted at high priority (13). The mock's stalled code stays out for 120 s
  whatever its caller does and then fails as a lost connection, as a call Amplify has sent.
  **Tests.** `SessionControllerRequestQueueTests` and `SessionControllerOwedSignOutTests` run the controller
  over the real `CognitoAuthService` and a scripted client that holds a call and answers it whatever became of
  its caller (`PoolSessionHarness`), so "never sent" and "paid at the sign-out" are what the client saw;
  `SessionControllerDeadlineTests` was rewritten for the rule; additions to `SessionControllerTakenAddressTests`,
  `SessionControllerConfirmationTests`, `CognitoAuthServiceOwedSignOutTests`,
  `EmailSignInViewModelTests` (the page), `MockAuthServiceResetTests`, `CredentialsValidatorTests` and
  `PasswordRuleRowInkTests`. Each must-fix's tests were seen red with its fix taken out
  (`build/results/y4f3a-red-without-the-fixes.log`). The runs are in `build-test-and-simulator.md`, same date.
  **Only a phone against the real pool settles:** the seconds from the first popup until a second tap is
  really sent, with a link conditioner; that a wrong password on an unconfirmed account reads "Check your
  details" and never the code step; sign in, sign out everywhere, sign in, in a row in Amplify, and the other
  device's "Session expired" within the hour; a password with a trailing no-break space; whether the
  announcement is heard.
- **`Retry-After` is read as whole seconds, a week at most (2026-12-24, the evening; the third look at the date
  limits, `fix/part1-lily-review3-core.md` item 2, under the review folder).** The client read the header as any
  `Double`, and the app computes with the number: `RoundedWait` turned it into minutes and hours through `Int`,
  the lost race's log line and the composers' countdowns did the same, so `Retry-After: inf`, `1e30` or a long
  run of digits was a crash a server (or anything answering in its place) could cause with one header.
  `APIError.retryAfterSeconds(_:)` now takes ASCII digits alone, as the header's delta-seconds are, no further
  than `AppConfig.Waits.longest` (a week, more than any cap of the backend's); a sign, a fraction, an exponent,
  a date, a number past the week and an empty value are no header, so a 429 falls back to the screen's own
  pause and a `TRY_AGAIN` is the plain lost race. Beyond the parse, `RoundedWait(seconds:)` is total (no wait,
  a negative and NaN are a moment; infinity and anything past the last step are tomorrow), and
  `LostRace.attemptTwice` sits a wait out only when it lies in `0...tryAgainLaterMaxWait`.
  `RetryAfterHeaderTests` (the parse, and the client over the wire for a 429 and a `TRY_AGAIN`),
  `RoundedWaitTests.everyNumberAnswersAStep`, `RateLimitCopyTests.aWaitNoIntegerHoldsStillHasItsCopy`,
  `LostRaceTests.aWaitThatIsNoneFailsTheWriteWithoutWaiting`.
- **The final look: a reset whose answer is lost owes too (2026-12-25; `fix/part1-lily-review4-signin.md` in the
  review folder, its one must-fix).** The debt of a sign-out everywhere was written only after the pool's call
  returned. It throws although the pool took the password whenever the first try's answer is lost: the SDK
  repeats a request that timed out, and the repeat of one that landed is told the code has expired, or times
  out too; a process killed while the request is out is the same case. Nothing was owed then, and the popup of
  a reset that took long sends the user to a sign-in, which found no debt and was plain: whoever held the old
  password kept a refresh token for up to 30 days. `CognitoAuthService.confirmResetPassword` now notes the debt
  **before** the pool is asked and takes it back only when the refusal proves no password was set
  (`CognitoClientError.provesNoPasswordWasSet`: a code that did not match, an unknown address, a password or a
  parameter the pool refused, a limit (a limit no longer, the same day: part 2's entry below)), and then to what
  the account owed before the request: an older debt
  stays, with the date it began, whatever this attempt answers (corrected the same day: true of a refusal that
  proves nothing was set; a reset that succeeds or whose outcome is unknown dates the debt anew, since
  `noteSignOutEverywhereOwed` writes the present time before the pool is asked). `.network`, an expired or spent code and every
  failure whose outcome is unknown keep it. A debt kept in vain costs one sign-out everywhere at that
  account's next sign-in or sign-out here, the price the owner accepted for one. Tests, over the real service
  (`SessionControllerLostResetTests`): `.network`, `.codeExpired` and an unreadable failure from the reset,
  then a sign-in whose client calls end `signIn, signOutEverywhere, signIn`; the five refusals leave no debt;
  a mismatched code leaves an older debt in place; the debt is on the device while the request is out. Seen
  red: with the debt noted after the call, as it was, the three lost answers and the debt-before-the-call test
  fail; with nothing taken back, the five refusals; with the debt struck outright on a refusal, the older
  debt (`build/results/y5-red-{a,b,c}.log`). One test more pins that a repeat with a corrected address is
  another request and is not joined to the first (`SessionControllerRequestQueueTests`).
- **A signed-in user's request is sent only with a token, and a token the backend refuses is renewed once
  before the session ends (2026-12-25, part 2 of the fixes of the 2026-12-22 review: findings LG1-02 and LG1-03).**
  **What was wrong.** `accessToken()` answered `String?` and turned every failure into `nil`, and the API client
  sent the request without a header then. On the routes Laurel permits to guests (`GET /api/events`, the group,
  tournament and coach reads) that request is a 200 with the guest's view: Explore with every game unjoined, a
  tournament without entries, a private group "not found", all taken for the signed-in user's and written to the
  snapshots; on the other routes the same passing failure read "Session expired / Please sign in again". And a 401
  on a token Amplify still held for good (an account deleted on another device, a device clock set back) was a
  popup and nothing else: no refresh, no end of the session, no way to sign in from the shell.
  **The token read says why it has nothing.** `AuthTokenProvider.accessToken()` and `freshAccessToken()` answer an
  `AccessToken` (`Core/Auth/Models`): `.token`, `.unavailable` (the pool could not be asked or did not answer as
  itself) or `.noSession` (the pool holds no session it will give a token for). `CognitoAuthService`
  (`+Token.swift`) answers `.noSession` for a refresh the pool refused (Amplify's `sessionExpired` and
  `signedOut`, as since 2026-11-01) and, new, for a pool with no session at all; both are reported once through
  `onSessionExpired`, so `SessionController.endExpiredSession()` ends the session with its one popup. Every other
  failure is `.unavailable` and ends nothing. The description of an `AccessToken` never holds the token.
  **Decided against the finding's letter.** It asked to end the session on everything but a lost connection ("no
  retry heals an `.other` from the pool"). Read in Amplify 2.61 (`FetchAuthSessionOperationHelper`,
  `AuthorizationError.authError`, `FetchSessionError.authError`), what reaches the app as `.other` or
  `.limitExceeded` from a token read is a throttle, a 5xx of the pool, Amplify's `invalidState` or a
  configuration fault, and the first three pass by themselves; a refused refresh always arrives as
  `sessionExpired` (`InformSessionError`: the pool's `NotAuthorizedException`, which is also what it answers
  for an account that is gone, the pool's clients having `preventUserExistenceErrors` on in rose). Ending a
  session on them would sign a user out, and sweep what a sign-out sweeps, for a
  hiccup; it is also the restore's rule since 2026-10-11 (only `sessionExpired` drops a cached session). The
  cost: such a failure reads "You're offline" on a phone that is online. The harm the finding names is closed
  either way, because nothing is sent.
  **What the client does (`URLSessionAPIClient+Token.swift`).** For a signed-in caller (`identity.currentUserID`,
  read once per request) `.unavailable` throws `URLError(.userAuthenticationRequired)`, which every caller of
  `send(_:failingWith:)` reads as `.network`, and `.noSession` throws a 401 of the client's own, read as
  `.sessionExpired`; neither leaves the device. A guest's request goes out without a token and the provider is
  not asked; under mocked auth there is no provider and requests go out as they were.
  **A 401 on a request that carried a Bearer** is followed by one `freshAccessToken()` and one repeat with the
  token that comes back. Laurel refuses a token before a handler writes anything (the bearer filter, `CallerGate`
  for a deleted account: read in `SecurityConfig`, `AuthUtils`, `CallerGate`), so the repeat never writes twice.
  Requests refused with the same token share one renewal, those whose refusal comes after it landed too (the
  client keeps the last renewal by the token it replaced); a renewal that brought no token is forgotten, so the
  next refusal asks again, and the request fails as `.network`. A renewal the pool refuses is the pool's own
  report. A second 401 is reported through `AuthTokenProvider.reportTokenRefusedByBackend()` to the same
  `onSessionExpired`: the session ends, with the popup and the landing's sign-in. The repeat is not made when the
  app's user is no longer the one the request was made for: a token renewed for whoever is signed in by then is
  never sent with another user's request. While an account is being deleted the report stands down as before
  and the 401 still reaches the delete flow, which waits for it.
  **To know.** A backend that refuses every token (a Laurel deployed with the wrong pool or client id; a local
  Laurel started without `COGNITO_USER_POOL_ID` and `COGNITO_APP_CLIENT_ID` under a debug build signed in through
  Cognito) signs each user out at their next request, where it used to show "Session expired" over a session that
  stood. A device clock set back costs one extra round trip an hour. The realtime connection reads the token as
  before (`.value`); its own 401 handling is unchanged.
  **Tests.** `URLSessionAPIClientTokenTests` (the client over `StubBackend` and `FakeAuthTokenProvider`: nothing
  sent without a token, one refresh and one repeat, a second 401 reported, concurrent refusals sharing one
  refresh, a late refusal taking the renewal made, a failed renewal tried again, the repeat refused for another
  user, no repeat for a guest or the mock); `SignedInRequestTokenTests` (the same end to end: the real client, the
  real `CognitoAuthService` over `FakeCognitoClient` and the session controller as the root wires them,
  `PoolBackedRoot` in `lilyTests/Support`: the request not sent and the session standing for `.network`,
  `.limitExceeded`, `.other`; not sent and the session ended for no session and a refused refresh; a refused token
  refreshed and repeated; a refreshed token refused ending the session; the delete flow's 401);
  `CognitoAuthServiceTokenTests` (moved out of `CognitoAuthServiceTests`: the answers, the reports).
  `aTokenFetchThatFailsForAnotherReasonReportsNoExpiry` of 2026-11-01 held that a nil answer reports nothing; it
  reports now. Each rule was seen red with its line taken out (`build/results/p2y1-red-a.log`, `-d.log`; the
  runs are in `build-test-and-simulator.md`, same date). **Not run against the real pool or a phone:** a deleted
  account's second device, a clock set back, a throttled refresh.
- **The sign-in slot after the final look: a caller that left, a step switched mid-call, an answer in the
  deadline's own turn, a limit that proves nothing (2026-12-25, part 2; `fix/part1-lily-review4-signin.md` in the
  review folder, should-fix 3, 4 and the first point of 7, and round Y5's two).**
  **A caller that went away gives the slot back at once (3).** The wait in `authenticating` heard no
  cancellation, so a form closed five seconds into a stalled sign-in kept the slot until the twentieth, and a tap
  on the form opened again was turned away with a debug line and no popup. The wait is now a race of three
  (`SessionController+Slot.swift:answers`): the request ended, the deadline passed, the caller left. `Deadline`
  is unchanged, its other callers keep their rule. The request itself stays out, cancelled, with its answer
  dropped when it comes, and the next request waits its turn behind it, so the pool is still asked one thing at
  a time. A caller that left hears `busy`, never the request's later outcome; a provider's sheet, which has no
  deadline, is released the same way.
  **Switching the step drops the request, and so does an edit after the release (4).** "Create account" tapped
  during a sign-in left the sign-in out and undropped (`dropUnansweredAttempt()` stands down while a caller holds
  the slot): a popup at the deadline on the other step, and a sign-in landing a minute later on the sign-up form.
  `EmailSignInViewModel.toggleMode()` now cancels the running submit, which frees the slot (3) and drops the
  answer. And once the form was released at its deadline, a change to the address, the password or the code
  drops the request still out: its answer would be for what stood there before. A field written with the value
  it holds drops nothing, and a request the form still waits for is kept. An answer to a submit that was given
  up opens no step. No layout changes; the submit of the step switched to is live at once, where it waited for
  the old call's answer or deadline.
  **An answer in the deadline's own turn is the caller's (7, first point).** When the pool answered in the turn
  the deadline passed, the caller was released all the same: "Taking longer than usual" written over the
  answer's own popup, and a warning that the request "was never sent". After the wait `authenticating` asks
  whether the flight has ended (it is no longer the session's; only the slot's holder starts one) and, if so,
  hands the caller the request's outcome.
  **A limit is no proof that nothing was set (Y5-1).** `provesNoPasswordWasSet` listed `.limitExceeded`; unlike
  a mismatched code or a refused password it depends on the time and on earlier attempts, so the SDK's repeat
  of a request that landed can be turned away by it, and the debt was then taken back with the password set. A
  limit keeps the debt now; kept in vain, it costs one sign-out everywhere at that account's next sign-in or
  sign-out here.
  **Sentences put right (Y5-2).** The store's and the service's comments say that a reset of unknown outcome
  owes and that a mark can stand for a reset only tried; `-hold-popups` no longer names a fixed delay; the two
  sentences above in this file carry their corrections.
  **Tests**, over the real service and a scripted pool (`PoolSessionHarness`):
  `SessionControllerLeftCallerTests` (the slot free with the request still out, the next caller behind it, the
  provider's sheet over `SessionHarness`; a refusal and a sign-in in the deadline's turn);
  `EmailSignInViewModelLeftStepTests` (the form over the real session: a switch while it waits, a switch while a
  reset is asked, an edit of each field after the release, what drops nothing);
  `SessionControllerLostResetTests` (a limit among the unknown outcomes; a refused reset of one account leaves
  another's debt); `ErrorPopupDelayTests` (the reset's deadline message stays eight seconds or more in all
  seven languages, the Polish, 24 words, exactly eight). Changed with the rule:
  `aResetThatLandedAfterItsFormWasDismissedSignsNobodyIn` (the caller hears `.failed`), and
  `aDeadlinePassedForAFormThatWentRaisesNoPopup` is gone (the slot waits for no deadline). Seen red:
  `build/results/p2y1-red-b.log` (the wait deaf), `-c.log` (the switch and the edit), `-d.log` (the same turn),
  `-a.log` (the limit, the other account's debt).

- **A fresh install starts signed out (2026-12-25, review finding XE-15; step Y2 of the fix plan's part 2).**
  Amplify keeps the pool's tokens in the keychain, which outlives the app, and its pinned version says it clears
  nothing on a reinstall on purpose (`AWSCognitoAuthCredentialStore.swift`: a `UserDefaults` flag read while the
  device's protected data was not available "caused valid credentials to be incorrectly cleared"). The app
  then treated an empty session store beside a pool session as a session to restore: whoever installed the app
  within the refresh token's 30 days after someone removed it without signing out was signed in as that person.
  - **How a fresh install is told.** By what removing the app takes away, the app's own `UserDefaults`:
    it is a fresh install when, at the start of the launch's session check, the device can be read **and** the
    defaults hold neither the install's note (`lily.install.hasRun`, new: `InstallRecord`,
    `UserDefaultsInstallRecord`) **nor** a stored session choice (`SessionStore.load() == nil`: no cached
    user, no guest choice, no sign-out marker). **An update** keeps its defaults: the build that brings the
    note finds none, but a signed-in app holds its cached user and a guest its choice, so neither is taken for
    fresh, and the note is written for the launches after. **A restored device** (a backup, a migration, an
    app the system offloaded and brought back) gets its defaults back, the note and the stored session with
    them. The one install the two conditions cannot tell from a fresh one is an updated app with nothing
    stored beside a pool session, which is a sign-in killed between the pool's answer and the user's read: on
    the first launch of this build alone it is asked to sign in again.
  - **The trap Amplify names.** The note is read and written only while
    `UIApplication.shared.isProtectedDataAvailable` (asked when the note is, in the session check, not when the
    root is built: the shared application does not exist yet then). A device not unlocked since it started,
    and a locked one, read as "cannot tell": nothing is judged, nothing is written, and the session is kept as
    before. So the worst case of the rule is the old behaviour, never a signed-out user.
  - **What happens to the session the keychain kept** (`CognitoAuthService.restoreSession`,
    `markSessionOfAnEarlierInstall`). It is ended as a sign-out the pool was never told of: the store gets the
    `.signingOut` marker, the note is written after it, and the existing marker path signs the pool out and
    clears the marker. A pool that cannot be reached at that first launch keeps the marker, nobody is signed
    in, and the next launch (no first run any more) finishes it. The note is written only once the pool has
    answered whether it holds a session, so a launch cut short before that judges again; a guest choice or a
    sign-in stored while the pool was asked is this install's own and stands. The session controller shows
    the landing throughout (`.signingOut` reads as signed out) and tells no observer of a restore.
  - **Log.** Info under `auth`: "Ending a pool session an earlier install left in the keychain: a fresh
    install starts signed out", then the marker path's "Finishing a sign-out interrupted before the pool was
    told"; "First run of this install noted"; "The install's note is not read: the device's protected data is
    not available yet".
  - **Tests** (`FreshInstallTests`, thirteen): the fresh install over a kept session (service and through the
    real `SessionController`), the update over a signed-in app, the restored device, the install that ran
    before with a sign-in cut short, the pool that could not end it, the pool that could not answer, the
    device that cannot be read, a sign-in made while the pool is asked, the note itself (written once; nothing
    read or written while locked), and the root handing the service the note of its own defaults. Seen red:
    `build/results/p2y2-red-f.log` (the session restored as before; a locked device judged; the note never
    written: 20 issues), `-g.log` (the note alone decides: the update and the sign-in made meanwhile are
    signed out, 5 issues), `-h.log` (the note written before the pool answered). **Not run on a device:** an
    uninstall and install over a real pool session (on a simulator: sign in, `xcrun simctl uninstall`, install,
    launch: the landing must stay, and the log shows the first line above).

- **The wire of step Y8 (2026-12-26; the app's half of Laurel's L4, L8, L9 and L10).** Four refusals that mean
  "what the screen knew has changed" share one error, `AppError.overtaken(OvertakenWrite)`: `USER_NOT_FOUND` on
  an invite or a group chat's people (`personOutOfReach`), `TRY_AGAIN` on a confirmation that named its score
  (`reportChanged`, restated on that route alone so nothing repeats it), `LATER_MATCH_PLAYED` (new code,
  `laterMatchPlayed`) and `EVENT_STARTED` on an edit (`eventBegan`). `PageOrList<Item>` (`Core/Networking/Models/
  Page.swift`) decodes `{items, nextCursor}` and the bare list a backend from before a route's paging answers.
  Three requests gained a field the screen already held: the confirmation's `{scoreA, scoreB}`, the manual
  member's `clientMemberId`, the own games' `limit` and `cursor`. The areas' notes of the same date say why.

- **What the backend changed in parts 2 to 4 of the 2026-12-22 review's fixes, the app's half (2026-12-26, step Y7).**
  Read from Laurel's fix worktree (`review-fixes`), never called. Four facts of the networking seam; the
  areas' own halves are in their notes of the same date (devices: `inbox-people-and-push.md`; tournaments,
  coaches, Premium, the feedback form).
  - **A typed text is read as Laurel stores it.** `String.trimmed` drops from both ends what `Texts.stripped`
    drops (white space, the spaces of other widths, control characters, the basic plane's format characters,
    the fillers), by ranges of code points in `AppConfig.Texts.padding`, not by the device's Unicode tables,
    so a length is measured on the kept form. A **name on one line** is read through `String.asName`
    (`Core/Validation/String+Name.swift`), the one place: what would break its line (`AppConfig.Texts.lineBreakers`:
    controls, U+2028/2029, the direction embeddings, overrides and isolates) is dropped, the ends are trimmed,
    and a name that shows nothing (`showsNothing`: Laurel's `TextFolding.showsNothing`) is the empty name, which
    every draft already reads as missing or too short at its own field. Drafts that read through it: the
    display name, a game's title and place, a tournament's name, a match's place, a team's and a hand-added
    player's name, a coach's name, headline, venue and offer names. **Why dropped, not refused:** none of those
    characters can be seen in a field, so a hint could not say what to remove. **Proof:** a Java program run
    against Laurel's compiled classes printed, for every code point, where its three rules hold
    (`fix/p3-y7-proofs/text-oracle.txt`, `TextOracle.java`); `TextRulesOracleTests` holds every scalar against
    those tables. One disagreement is listed there by name: U+1171E is a nonspacing mark in Java 21's
    Unicode 15.0 and a spacing mark on the device. **Not mirrored:** the reserved names (Laurel's list is the
    owner's to prune; a copy would refuse names the backend has since allowed): they come back as
    `CONTENT_REJECTED`. Groups' and group chats' names are the other track's drafts and still read `trimmed`.
  - **`CONTENT_REJECTED` and `429` are states any write can meet** (`AppError.isRefusalOfAnyWrite`; since
    2026-12-27 the first is a reserved name or a link in a name or a description only, `chat.md`, that date): the shared
    popup over the form that sent it, logged at warning by `WriteGate`, `CreateFlow`, `ProfileFieldViewModel`,
    `FeedbackViewModel` whatever the screen's own list of expected refusals says; a refused photo ticket too
    (`PhotoFailure.isExpected`). A wait the backend names above `AppConfig.API.longRetryAfter` already reads
    "That's the limit for now ... Try again in about 12 hours" through `AppBranding.Waits`; `HourLongWaitTests`
    pins that an invite into a game or a tournament, both photo tickets and a new time for a session hand the
    wait on unchanged. No sentence per route was added: the four routes say what the generic one says.
  - **A read the backend asks to be made again is made once more by the client.** `URLSessionAPIClient.send`
    repeats a **GET** answered `409 TRY_AGAIN` once, after its `Retry-After` when that is 15 s or less
    (`APIError.pauseBeforeReadingAgain`), after `tryAgainDelay` where it names none, and not at all for a longer
    wait; one info line "asked to be read again; once more". A positioned listing turned away at once under a
    flood is the case (`Retry-After: 1`). A write is never repeated there: its one repeat stays its screen's
    (`LostRace`). `ReadAgainTests` (6); two wire tests of `RetryAfterHeaderTests` moved from GET to POST so they
    sleep nothing.
  - **Nothing was called.** Only a Laurel of that branch proves the refusals' codes on the wire.
  - **The terms refusal is gone from the app (2026-12-26, part 11; compiled, not run).** Laurel retired
    `TERMS_REQUIRED` on 2026-11-08 and keeps `PUT /api/me/terms` and the two fields only until no installed app
    needs them. `Account.termsVersion` is read with `decodeIfPresent`, so a `GET /api/me` without the terms
    fields is an account; `BackendErrorCode.termsRequired`, `AppError.termsRequired`, its copy and its four
    special cases (the chat's refusals, the group detail's two rules, the tournament detail's two) are removed.
    The enum has 98 cases; Laurel's 106 codes are these and the eight without a case. A `TERMS_REQUIRED` still
    answered reads as the fallback of its route. Once this build is the oldest in use, Laurel can drop the
    route and the fields. Tests: `AccountCodingTests.anAccountWithoutTheTermsFieldsDecodes`,
    `BackendErrorCodeTests.theRetiredTermsCodeFallsToTheRoutesFallback`.

- **The low bucket of the 2026-12-22 review in this area (2026-12-26; tests written, not run).**
  - **A sign-in refused as unconfirmed asks for a code (LG1-11).** The pool mails nothing with that refusal and
    the sign-up's code lives a day, yet the step said "We sent a code". The form now asks for a new one once as
    it enters the step (the session's pause between two mails applies; an account confirmed meanwhile returns to
    sign-in). Not verified against a pool: if Cognito did mail on the refusal, this is a second mail.
  - **The pool's words stay out of the log (LG1-12).** `CognitoClientError.other` carried Amplify's
    description, which for a service error is Cognito's own message and quotes the refused value (the user name
    is the email). It carries the failure's kind now: Amplify's case, and the pool's condition or the underlying
    error's type where one rides along. The line is "Cognito call failed: service: lambda".
  - **The mock signs out as the real service does (LG1-16):** a marker first, cleared only while it still
    stands, so a guest choice made during the mock's delay is kept.
  - **`CognitoUser.username` is gone (LG1-19);** nothing read it.
  - **Statistics (XA-05, LG1-19, LG2-05).** `AppConfig.Statistics.maxBuffered` is 50, Laurel's
    `statistics.max-batch-size` (it was 100, supersedes "capped at `maxBuffered` (100, oldest dropped)" above):
    a flush posts the whole buffer as one body and a longer one is a 400 for the whole batch. The cap bounds a
    flush, not a retry buffer: a failed post is dropped. The flush on going to the background is best effort:
    nothing holds the process awake for it (a background task assertion is not built).
  - **What a Release build still reads from the command line (XE-08).** The app's own flags are debug-only.
    Foundation's argument domain is not: `UserDefaults.standard` answers `-<key> <value>` before the stored value
    in every configuration, so a run can be started with another language or a forged cached session kind. A
    session named that way is settled by the pool's check, and requests carry Amplify's token alone. Moving the
    stored choices to a suite without an argument domain would orphan every installed app's stored values: not
    done.
  - **A `#` in a path (XB-08).** `URLSessionAPIClientQueryAndLogTests.aHashInAPathSegmentIsEncoded` pins that a
    hand-added player's id (`manual#<ulid>`) leaves as `manual%23...`.
  - **Left, with what each needs:** a sign-in waiting for the launch's session check (LG1-08: the wait belongs
    inside the flight, after `earlier?.value`, so the step's deadline covers it; the session suites' fakes then
    see a restore before every first sign-in); `CreateFlow` updating what a lookup finds after a draft was
    changed between two sends (LG1-09: the three forms hold whether the draft changed) (done 2026-12-26, the
    follow-up below: the flow itself remembers); feedback's client id
    (LF-15: Laurel deduplicates first); an invite link copied with an expiry (XE-11:
    `UIPasteboard.general.setItems(_:options:)` with `.expirationDate` behind `Pasteboard.copy(_:expiring:)`,
    called by `GroupChatInviteLinkViewModel`) (done 2026-12-26 as `Pasteboard.copy(secret:for:)`, below).

- **The follow-up after the merge (2026-12-26, part 11; compiled, not run).**
  - **`CreateFlow` updates what a lookup finds after an edited draft (LG1-09).** The flow remembers what an
    attempt sent when nobody learned what became of it (the send's outcome unknown and the lookup failed too:
    `UnsettledAttempts`, for the life of the form). A later attempt whose lookup finds the caller's item after
    such an attempt with other details sends the draft as an update, the path `.createIdReused` takes, instead
    of closing the sheet on what may be the first attempt's item. The three forms pass their wire payload as
    the details; the group chat's sheet settles an edited draft itself and passes none.
    `CreateFlowEditedDraftTests`.
  - **An invite link is copied as a secret (XE-11):** `Pasteboard.copy(secret:for:)` writes the one plain-text
    item under `.localOnly` and an expiry of ten minutes. Not tried on a device.
  - **The realtime endpoint the account names is followed only to an Events host (XE-04):** `chat.md`, this date.

- **A switched-off account is told so at the sign-in, with the address for an appeal (2026-12-26, JG-14; the
  owner's answer A4).** Laurel disables the pool user at a suspension and for the length of an account deletion
  (`CognitoAccountDirectory.disable`, called by the operator's suspension and by `DynamoAccountDeletionService`).
  The pool refuses such an account as "not authorized", the error a wrong password gets, and the app showed
  "Check your details": a person suspended by mistake had no session, so no contact form, and no address. Now:
  - `CognitoClientError(amplify:)` reads the refusal's words: a `notAuthorized` whose description holds
    `AppConfig.Cognito.disabledAccountMark` ("User is disabled", the pool's own sentence, which Amplify passes on
    as the description) is `.userDisabled`; every other stays `.notAuthorized`. The words are compared, never
    kept or logged. This is the second mark the table reads off Amplify's text (`webACLRefusalMark` is the first):
    the pool has no error of its own for either.
  - `.userDisabled` is `AppError.recovery(.accountDisabled)` on the shared table (sign-in, sign-up, confirm,
    resend) and on the reset's two calls, where it replaces "Couldn't reset your password. Please try again in
    a moment.", which no later moment would have made true. It never proves that no password was set. It is a
    `RecoveryFailure` (what can go wrong on the way back into an account) and not a case of `AppError` itself:
    that enum fills its file to the lint's limit, and the recovery failures' copy is an exhaustive switch.
  - The copy is new and claims neither cause, because the pool does not say which: "This account can't sign in" /
    "It was suspended or is being deleted. To appeal a suspension, write to support@iskra.red." The address is
    `AppConfig.Moderation.supportEmail`, the constant `ACCOUNT_SUSPENDED`'s popup already reads. Seven languages;
    the six translations owe a native read like every new key.
  - It is a refusal the form expects, as every recovery failure but `resetFailed` is: one popup, a warning in
    the log ("Sign-in via email refused: recovery(...accountDisabled)"), the form stays where it is with the
    address kept.
  - The mock pool knows one such account, `suspended@example.com` (`AppConfig.Auth.mockDisabledEmail`): refused
    at a sign-in whatever the password and at a reset, and taken for a sign-up.
  - Not proven: what the live pool answers. That a disabled user's `InitiateAuth` reads "User is disabled." is
    the message Cognito is known for and was not tried against `lily-users` (no AWS call in this step). If the pool
    should word it otherwise, or mask it behind `preventUserExistenceErrors`, the app shows "Check your details"
    as before: to try, suspend a test account with the admin CLI and sign in on a phone.
  - What the pool tells is what anyone who types the address can learn from the pool directly; the app adds no
    knowledge to it.
  - Tests (written, not run): `DisabledAccountTests`, the new rows of `CognitoAuthServiceTests.errorCases` and of
    `CognitoAuthServiceResetTests`' two tables (`AppErrorCases` takes the new failure from
    `RecoveryFailure.allCases`); UI:
    `LilySignInTests.testASignInToASwitchedOffAccountNamesWhereToAppeal`.

- **The privacy text says what the app sends: maps, devices, the load balancer's log, coaching, Premium
  (2026-12-26, XE-12; the owner's answers A10 and A11). THE APP IS AHEAD OF THE SERVED PAGE: the English was
  written here, from the code, before Laurel's page had its sentences; the two must be made one text before a
  release** (`AppBranding.Privacy` and `laurel/src/main/resources/pages/privacy.html` change together; the
  page was unchanged in Laurel's fix worktree when this was written). (Reconciled 2026-12-26, the night: the
  page has the six sentences, and the app took the page's one addition; the last sub-entry below.)
  - **Changed paragraphs (three keys replaced in place in the catalog).** "Who we share data with": the place
    lookups as the code makes them (`CoreLocationGeocoder`): what is typed for a place of an event, a group, a
    tournament or a coach's area goes to Apple's Maps with a region centred on the draft's spot or, with location
    access, on the device's position (`AppConfig.Events.placeSearchRegionMeters`, 100 km); a spot set on the map
    is sent as coordinates to be named (`MKReverseGeocodingRequest`), and a coach's page asks for the town of the
    coach's spot (`CoachPageArea`). "Your devices.": the registration's two more fields
    (`DeviceRegistrationPayload.environment`, `.mutedKinds`), and 90 days where the text said 180: Laurel's
    `push.devices.retention` is `P90D` on its fix branch (deep review JE-08) and its page still says 180.
    "Technical logs.": the load balancer's access log, 30 days (rose's change for A11): the time, the caller's
    network address, the request's address, which carries the rounded position (`lat`, `lon`) and a search's
    words (the `query` item), and the user agent; no header, so no token.
  - **New paragraphs (five keys).** "Coaching." (what `SaveCoachPayload`, `BookingRequestPayload`,
    `PackRequestPayload`, `SessionNotesPayload` and `ReviewPayload` carry; the terms a booking and a pack are
    kept for are Laurel's `coaches.booking-retention` P90D, `request-retention` P7D, `bookings-lookback` P90D,
    a session that took place for good). "Premium." (Apple sells and bills; the purchase carries the account
    identifier as its `appAccountToken`, `AccountToken`; the app sends Apple's signed transaction,
    `PremiumClaim`; what Laurel keeps is its premium record). A fourth paragraph of "Deleting your account":
    what Laurel's deletion does to a coach page, to sessions and reviews, to the Premium record, and the
    subscription's marker that keeps the old identifier (`premiumHolder`, no expiry).
  - Seven languages; the six translations were made from the existing paragraphs with the new clauses set in,
    and owe a native read. `PrivacyConfigTests` (the counts, 20 paragraphs and 11 leads, and
    `thePolicyNamesWhatTheAppSends`). Written, not run.
  - Not said and still owed, for whoever reconciles: the App Store's privacy answers ("App Privacy") name
    neither purchases nor coaching content; the terms say nothing of a paid subscription (`premium.md`, "Owed
    before a submission").
  - **The two texts are one (2026-12-26, the night).** Laurel's page (its branch at `9ec9cef`, English only)
    carries the six sentences word for word, with one clause the app did not have: in "Technical logs." the
    address the load balancer logs "can carry the rounded position and the words of a search sent with it, and
    your device's push token when the app unregisters it" (`DELETE /api/me/devices/{token}` names the token in
    its path, `RemoteDeviceRepository.unregister`). The app adopts the clause: the key replaced in place and its
    six translations (`PrivacyConfigTests.thePolicyNamesWhatTheAppSends` pins it). "Your devices." says 90 days
    on both sides; the page writes `&mdash;` where the app writes "—". If the token in a logged path is
    unwanted, the remedy is the route (the token in a body), in Laurel and the app together, not the text.

- **The contract of `lily/Core/Errors` rewritten in the present tense (2026-12-26).**
  `docs/egm/lily/Core/Errors/EGM.md` says what the directory does today (the error, the failures told apart by
  a type of their own, the mapper's chains, the centre), with no dates. Its append-only history, as it stood on
  this date, is `docs/notes/egm-history/Core-Errors.md` (superseded entries in it are not marked reliably). Why:
  the owner's decision on the review's finding LDOC-13: a contract must fit one read (under 50 KB), so it is
  rewritten when its directory changes, never appended to, and the dated history lives in the notes.

- **The owed device sweep answers its time (2026-12-27, the final review's Y-NET-01).** `CognitoAuthService` as
  `DeviceSweepDebts` answers when the account's sessions were ended everywhere (`owedDeviceSweep(of:)`, the time
  `noteDeviceSweepOwed(by:)` stored) and strikes the debt only when the landed sweep named a time no earlier
  than the one stored (`settleDeviceSweep(of:endedAt:)`): the push round sends that time as the sweep's reach
  (`DELETE /api/me/devices?before=`), so a device registered since keeps its row. The whole of it:
  `inbox-people-and-push.md`, this date. `APIJSONCoding.instantText(_:)` is how an instant goes into a query
  item (the body encoder's form, to the second in UTC).

- **Nobody signs in while a session is being ended, and every last word is followed by the end (2026-12-29,
  carried over from the parked encryption work, which found it; the fix is the controller's and names nothing
  of encryption).** A sign-out gave its observers their last word and then looked whether the state had
  changed; if a sign-in had landed meanwhile it "stood down": the store and the state were left and no
  observer heard `sessionDidEnd()`. The word can take seconds (the device's unregistration, the statistics
  flush), and Amplify lets a sign-in through meanwhile (it ends the pool's old session on the way). What
  followed: another account was signed in over the first account's per-user state, since most observers clear
  in `sessionDidEnd()` alone (the chat's room cache with the opened rooms, the unread marks, the outbox, Mine,
  the shell's lists), the shell was not built anew (`shellGeneration`), and the attachment loader and the disk
  cache, shut in their last word (`isEnding`), stayed shut for the rest of the process: no picture loaded until
  a relaunch. And when it was the same person signing in again, the state equalled the one being ended, so
  the sign-out cleared the store and signed them out again a moment after their sign-in.
  The cure is one rule in `SessionController`, with no observer changed: (1) a request is sent only once no
  sign-out is in flight, the pool's part included (`launch` awaits `signOutInFlightEnds()`; the waiters are
  continuations resumed as `holdingSignOutSlot` gives the slot back), so the pool hears the sign-out before
  the next sign-in and the wait counts against the step's deadline like any wait for a turn; (2) a request
  still out as a sign-out begins is given up (`giveUpAttemptStillOut()`: one waiting its turn is never sent, a
  sign-in the pool answers afterwards is undone as a late one is); (3) the launch's check that answers inside
  a sign-out is dropped (`A sign-out is running`); (4) `settleEndedSession` always tells `sessionDidEnd()`.
  The one change of state a last word can still meet is a choice to browse made while a signed-out state was
  being ended, which stands (store and state left, the pool not told) with the end told all the same. So the
  latch in `AttachmentLoader` and `DiskAttachmentCache` is gone without a line changed in either: each is
  opened by the end, and the end now always comes. Telling the observers afterwards that a sign-out stood
  down was weighed and left: it would come after `sessionDidSignIn`, when a sweep takes the new person's
  fresh state with it (and the push coordinator would silence the device for them).
  What a person can reach: through the whole of a last word the state is still signed in, so the landing
  takes no touch (`AppRootView`); the stretch they can act in is the one after it, when the session has ended
  on the device and the pool is still being told. The slot is held through both.
  Not covered, by reading and not run: a sign-in over a signed-in shell with no sign-out between them (the
  landing stays up for an instant after a registration on it) tells observers `sessionDidSignIn` and no end.
  `AppNavigation.shellLeaveDidSettle()` is still called by Settings and now only repeats what
  `sessionDidEnd()` did. Still unpinned: the three other ends (`endExpiredSession`, `endDeletedSession`, the
  launch check's own) with a request waiting behind them, and a sign-up, a confirmation or a reset given up
  by a sign-out that begins.
  Tests (written on a Mac whose simulator service was lost: type-checked, **not run** on this date; they ran
  green on the parked branch over the same controller): `SessionControllerSignOutSlotTests` (a sign-in asked
  for inside a last word, same account and another; a request still out; one given up while it waited; a
  restore answer; a choice to browse), `SessionControllerPoolSignOutTests` (the pool's part, parked through
  `FakeAuthService.holdsSignOut` / `isHoldingSignOut` / `releaseSignOut()`, a hold apart from `holdsRequests`:
  a sign-in sent once the pool has answered or refused; a second sign-out turned away; a restore answer
  dropped; the email form's deadline), `AppDependenciesHandOverTests` and `+Pool` (the mock composition root
  and the app's own observers: the second account finds no cached room, unread mark, unsent bubble, list of
  Home or Explore, Mine, or held invite link of the first, the shell is built anew, and the same person
  signing in again stays signed in and reads their rooms), `AttachmentHandOverTests` (the real loader and disk
  cache over folders of the test's own, across a sign-in inside a last word and across a choice to browse
  inside one).

## 2026-12-29, after the review: every sign-in's wait for its turn has the deadline, and what the slot's tests now pin (review findings RA-02 and RA-05 of `review-lily.md`)

- **RA-02.** The step deadline was written for the email form, whose steps are requests; a provider that opens
  a sheet of its own, where a person types, has none. Since a sign-in waits for a sign-out in flight, that
  left Apple's and Google's buttons waiting without a bound, all three disabled and no popup, for as long as
  the pool took to hear the sign-out. The rule is now one for every kind: a request that waits its turn behind
  a sign-out or an earlier request (`AuthFlight.waitsItsTurn`) is held to `AppConfig.Auth.stepDeadline` until
  it is sent. Past it the slot is given back with the `.authTimedOut` popup and the request is never sent, as
  for the email form. Once the pool is asked, a provider's sign-in is waited for to its end as before, and
  one with nothing ahead sets no timer at all (`SessionController+Slot.swift:answers`).
- **RA-05, the slot.** `SessionControllerSlotEndsTests`: a sign-in asked for while the pool is told of an
  expired session's end, of a deleted account's end, or inside the last word of the end the restore brings,
  is sent once that end is over; a sign-up, a confirmation, a new password and a reset's request still out
  when a sign-out begins are answered by the pool all the same and sign nobody in (`answersCancelledCalls`);
  a request that wakes into a second sign-out goes on waiting (the `while` of `signOutInFlightEnds`), is
  given up by it and is never sent. `SessionControllerPoolSignOutTests` has the provider's deadline: past it
  behind the pool, sent after its turn, and with nothing ahead.
- **RA-05, the hand-over over every store.** The two hand-over tests now run over one root
  (`AppDependenciesHandOverTests+Stores.makeRoot`: the mock world with the caller a coach, a profile without
  interests, Premium one game short of a milestone and offering its welcome, list snapshots as files in a
  folder of the test's own) for an account that registered on the device, and fill and read twenty-seven
  stores, found from `AppDependencies.finishWiring` and the four `sessionObservers` lists: the chat cache,
  unread marks, unsent bubbles, Explore's and Home's events, Find's coaches, Mine, the held and the opened
  invite link, the inbox, the profile, the account, the block list, bookings, the own coach, packs, the
  coach's kept answers, the coach cache, the review sheet, a coach photo on its way up, Premium, its Home
  card, the welcome offer, the interests page, a tournament's page, the device registration, and the list
  snapshots on disk. Each test first proves every one of them holds something. None holds anything when the
  last observer hears the end (the last word's test) or while the pool is being told (the pool's test), and
  none once the second account is in. **No store kept the first account's data.**
- **What stays, by design.** Five choices live in `UserDefaults` for the device and are a guest's too: the
  language, the currency, Explore's saved filter, Find's saved filter and the push mutes ("a mute is per
  device, like the permission it refines", `inbox-people-and-push.md`). The tests pin the mute as staying.
  Whether a saved filter should go with the account is the owner's call; nothing was changed.
- **Not read over the root, and why.** The attachment loader, its disk cache and the unsent files are covered
  by `AttachmentHandOverTests` over folders of the test's own: the root's are the process's, which another
  suite's sign-out sweeps. The realtime connection, the two fetch-aheads and the interaction recorder hold
  requests, not answers.
