# Networking

Source: `lily/Core/Networking/`

## Overview

The networking seam to Laurel and the rules every backend call follows. A repository builds an `APIRequest` and calls
`client.send(request, failingWith: fallback)`: the client (`Implementations/`) talks `URLSession` and JSON, and the
direct files here turn an `APIError` into the typed `AppError` the screens show (`APIFailureMapping.swift`), repeat a
write that lost a race once (`LostRace`, `WriteGate`), read a write whose answer was lost back before any popup
(`LostAnswer`), settle a create whose answer was lost by looking it up under its client id or, after a `*_ID_REUSED`,
updating it (`CreateFlow`), and read a download with progress (`ProgressDataTask`). Paths, header names, status codes and
timeouts live in `AppConfig.API` (`lily/Config/`) and are cited by name.

Since 2026-12-12 (Phase 4 of the coaches round, session packs) `APIFailureMapping.swift` has the seven codes a
pack earns and one more way to send: `sendIfServed(_:failingWith:)`, for a read of a route an older backend may
not have. A 404 whose body names no code the app knows means the backend does not serve the path at all, and
that send answers `nil` for it, which its caller reads as nothing there; every other failure is mapped as
before. One route is read this way, the caller's packs (`GET /api/me/packs`,
[`../../Features/Coaches/Implementations/EGM.md`](../../Features/Coaches/Implementations/EGM.md)), so an app with
packs against a Laurel without them shows no packs and no popup. Roll-out is still Laurel first
(`docs/notes/coaches.md`, "Phase 4").

Since 2026-12-22 (photos, `docs/notes/photos.md`) three things moved or arrived. The two sends that map failures,
`send(_:failingWith:)` and `sendIfServed(_:failingWith:)`, are in a file of their own, `APIClient+Failing.swift`,
unchanged; `APIFailureMapping.swift` keeps the codes and the two `APIError` extensions. The presigned PUT that
`URLSessionAttachmentUploader` held is `PresignedPut`, here, so chat attachments and photos put a file into the
bucket by one recipe and over one kind of session; the target it sends to, `UploadTarget`, moved from the chat's
models to [Models](./Models/EGM.md). And `BackendErrorCode` has the five codes a photo earns, each a
`PhotoFailure` under `AppError.photo` ([`../Errors/EGM.md`](../Errors/EGM.md)).

## Interface

- Children: [Interfaces](./Interfaces/EGM.md) (`APIClient`), [Models](./Models/EGM.md) (`APIRequest`, `APIError`,
  `AppVersion`, `Page`, `NoContent`, `OptionalBody`, `WireNamedKind`, `Coordinate.queryItems`, since 2026-12-22
  `UploadTarget`, and since 2026-12-23 `LossyRows` with `DroppedRows`, `BareRowList` and `decodeRows(_:forKey:)`:
  a list read row by row, a row that does not decode left out and logged by the client), [Implementations](./Implementations/EGM.md) (`URLSessionAPIClient`, `APIJSONCoding`).
- `nonisolated enum BackendErrorCode: String, CaseIterable, Sendable`: 98 cases since 2026-12-23 (`EVENT_LIMIT`, the
  entry of that date below); 97 since 2026-12-22 (the five of
  photos: `PHOTOS_DISABLED` → `.photo(.disabled)`, `PHOTO_TOO_LARGE` → `.photo(.tooLarge)`, `PHOTO_NOT_ALLOWED` →
  `.photo(.notAPicture)`, `PHOTO_NOT_FOUND` → `.photo(.notFound)`, `PHOTO_LIMIT_REACHED` → `.photo(.limitReached)`);
  92 since 2026-12-19 (Premium's
  `PURCHASE_INVALID` → `.premium(.notVerified)`, `PURCHASE_NOT_YOURS` → `.premium(.notYours)`,
  `PREMIUM_UNAVAILABLE` → `.premium(.unavailable)`); 89 until then (82 until Phase 4 of 2026-12-12,
  79 until that day, 78 on 2026-12-07, 76 before)
  whose raw values are Laurel's codes
  (`EVENT_NOT_FOUND`, `EVENT_FULL`, `ALREADY_JOINED`, `NOT_A_PARTICIPANT`, `HOST_CANNOT_LEAVE`, `NOT_HOST`,
  `CAPACITY_TOO_LOW`, `TRY_AGAIN`, `RATE_LIMITED`, `REQUEST_TOO_LARGE`, `CONTENT_REJECTED`, `FORBIDDEN`, `NOT_A_MEMBER`, `BANNED`,
  `ACCOUNT_SUSPENDED`, `TERMS_REQUIRED`, `GROUP_NOT_FOUND`, `MESSAGE_NOT_FOUND`, `USER_NOT_FOUND`, `EVENT_ID_TAKEN`, `EVENT_ID_REUSED`,
  `GROUP_ID_TAKEN`, `GROUP_ID_REUSED`, `GROUP_FULL`, `OWNER_CANNOT_LEAVE`, `MEMBER_BANNED`, `MEMBERSHIP_LIMIT`, `INVITE_EXPIRED`,
  `INVITE_NOT_PENDING`, `INBOX_ITEM_NOT_FOUND`, `ALREADY_MEMBER`, `CANNOT_INVITE`, `INVITE_LIMIT`, `BLOCK_LIMIT`, `CONVERSATION_LIMIT`,
  `GROUP_CHAT_LIMIT` (2026-12-01: the caller owns the maximum number of group chats, `AppError.groupChatLimit`;
  answered by a group chat's create alone), `INVITE_LINK_NOT_FOUND` (2026-12-02: a group chat's invite link that
  is unknown, was reset, or whose chat is gone, `AppError.inviteLinkNotFound`), `REPLY_TARGET_NOT_FOUND`, `ATTACHMENT_NOT_FOUND`, `ATTACHMENT_TOO_LARGE`, `ATTACHMENT_TYPE_NOT_ALLOWED`,
  `ATTACHMENTS_DISABLED`, `POLLS_NOT_ALLOWED`, `NOT_A_POLL`, `POLL_ANONYMOUS`, `NOT_PINNABLE`, `TOO_MANY_PINS`,
  `TOURNAMENT_NOT_FOUND`, `TOURNAMENT_ID_TAKEN`, `TOURNAMENT_ID_REUSED`, `TOURNAMENT_LIMIT`, `NOT_ORGANIZER`,
  `TOURNAMENT_LOCKED`, `REGISTRATION_CLOSED`, `TOURNAMENT_FULL`, `ALREADY_ENTERED`, `TEAM_FULL`, `ENTRY_NOT_FOUND`,
  `NOT_ENOUGH_ENTRIES`, `MATCH_NOT_FOUND`, `NOT_IN_MATCH`, `MATCH_NOT_READY`, `DRAW_NOT_ALLOWED`, `EVENT_STARTED`
  (2026-11-15), and the twelve of the coaches contract (2026-12-06): `COACH_NOT_FOUND`, `OFFER_NOT_FOUND`,
  `CANNOT_BOOK_SELF`, `SLOT_UNAVAILABLE`, `BOOKING_LIMIT`, `BOOKING_ID_REUSED`, `BOOKING_ID_TAKEN`,
  `BOOKING_NOT_FOUND`, `BOOKING_NOT_PENDING`, `BOOKING_STARTED`, `BOOKING_NOT_ACTIVE`, `REVIEW_NOT_ALLOWED`, and
  the two of slice Y5 (2026-12-07): `OFFER_CHANGED` (a booking request whose offer no longer has the length or
  price the request says the caller saw; nothing was written) and `REVIEW_NOT_FOUND` (a report of a review an
  operator deleted meanwhile; until then an operator code with no case), and, since 2026-12-08,
  `DISPLAY_NAME_REQUIRED` (a save of the caller's coach while the account still has no display name of its own:
  a coach is listed under a name), and, since 2026-12-12 (Phase 3 of the coaches contact plan), the three of a
  session's new time and its notes: `PROPOSAL_EXISTS` (a new time for a booking that has one waiting for its
  answer), `PROPOSAL_NOT_FOUND` (an answer to a proposed time that was withdrawn, answered or has passed, or
  that names another proposal than the one that stands) and `BOOKING_NOT_ENDED` (notes for a session that has
  not ended), and, since 2026-12-12 (Phase 4 of that plan), the seven of session packs: `OFFER_HAS_PACKS` (a
  save of the caller's coach that removes or re-times an offer a waiting or running pack names),
  `PACK_NOT_FOUND` (also a pack the caller is no party to), `PACK_NOT_PENDING`, `PACK_NOT_ACTIVE` (a close of,
  or a session from, a pack that is not approved or has ended), `PACK_EXHAUSTED` (a session from a pack with
  none left; also what the loser of a race for the last one is answered), `PACK_ID_REUSED` (the same client id
  sent again with other details) and `TOO_MANY_PACK_REQUESTS`);
  `var appError: AppError`
  [`lily/Core/Networking/APIFailureMapping.swift:BackendErrorCode`]. Laurel's 105 codes as
  `BackendErrorCodeTests` counts them (96 on 2026-12-12 after Phase 4, 89 until Phase 4, 86 until that day: 71 on
  2026-12-02, the fourteen of the coaches plan
  and `DISPLAY_NAME_REQUIRED`, on Laurel's `main` at `161af0f`, 2026-12-08; the three of Phase 3 and the seven
  of Phase 4 were in Laurel's uncommitted tree when this was written and are on its `main` since `33abd78`,
  2026-12-13) are
  the enum's 98 less `TERMS_REQUIRED`, which Laurel retired, plus eight with no case (restated 2026-12-26: the
  sentence read "96 codes ... these 89 less `TERMS_REQUIRED`" beside an enum of 97; Laurel's `ErrorCodes.java`
  holds 106 on that day, the 105 and `LATER_MATCH_PLAYED`, whose case is the tournament correction's)
  on purpose: the framework codes `VALIDATION_FAILED`, `UNAUTHENTICATED`, `INTERNAL_ERROR`, `NOT_FOUND`, `METHOD_NOT_ALLOWED`,
  `UNSUPPORTED_MEDIA_TYPE` and the operator codes `REPORT_NOT_FOUND` and `FEEDBACK_NOT_FOUND`, which fall to the
  route's fallback.
- `extension APIError { func appError(fallback: AppError) -> AppError }` [`lily/Core/Networking/APIFailureMapping.swift:APIError.appError(fallback:)`].
- `extension APIClient { func send<Response: Decodable>(_ request: APIRequest<Response>, failingWith fallback: AppError) async throws -> Response }`
  [`lily/Core/Networking/APIClient+Failing.swift:APIClient.send(_:failingWith:)`; in `APIFailureMapping.swift`
  until 2026-12-22].
- Since 2026-12-12 (Phase 4): `extension APIError { var saysTheRouteIsMissing: Bool }`
  [`lily/Core/Networking/APIFailureMapping.swift:APIError.saysTheRouteIsMissing`] and `extension APIClient { func
  sendIfServed<Response: Decodable>(_ request: APIRequest<Response>, failingWith fallback: AppError) async throws
  -> Response? }` [`lily/Core/Networking/APIClient+Failing.swift:APIClient.sendIfServed(_:failingWith:)`; in
  `APIFailureMapping.swift` until 2026-12-22]. The
  statuses it looks for are `AppConfig.API.notFoundStatus` (404) and `AppConfig.API.methodNotAllowedStatus` (405),
  both in `lily/Config/AppConfig+Packs.swift`.
- Since 2026-12-22: `nonisolated enum PresignedPut`: `enum Failure: Error, Equatable, Sendable { case
  refused(status: Int), connection(String) }`; `static func send(_ fileURL: URL, to target: UploadTarget, over
  session: URLSession, onBytesSent: @escaping @Sendable (Int64) -> Void) async throws`;
  `static func makeSession(waitsForConnectivity: Bool = true, timeout: TimeInterval =
  AppConfig.Chat.Attachments.uploadTimeout, stall: TimeInterval = AppConfig.Chat.Attachments.uploadTimeout) ->
  URLSession` [`lily/Core/Networking/PresignedPut.swift:PresignedPut`].
- `enum LostRace` (main-actor): `static func attemptTwice<Value>(delay: Duration, sleep: Sleep = systemSleep, logger: any Logging, category: LogCategory, retrying what: String, _ attempt: () async throws -> Value) async throws -> Value`
  [`lily/Core/Networking/LostRace.swift:LostRace.attemptTwice`].
- `struct WriteGate` (main-actor): `category: LogCategory`, `logger`, `tryAgainDelay: Duration`,
  `report: (any Error) -> Void`, `var isExpected: (AppError) -> Bool = { _ in false }`;
  `@discardableResult func run(_ what: String, _ work: () async throws -> Void) async -> Bool` and
  `@discardableResult func run(_ what: String, settling: (any Error) async -> Bool, _ work: () async throws -> Void) async -> Bool`
  [`lily/Core/Networking/WriteGate.swift:WriteGate`].
- `struct LostAnswer<State>` (main-actor): `category: LogCategory`, `logger`, `leavesOutcomeUnknown: (AppError) -> Bool`,
  `var isWorthAnotherLook: (AppError) -> Bool = { _ in false }`, `refetch: () async throws -> State`,
  `apply: (State) -> Void`; `enum Settlement: Equatable { landed, didNotLand, unresolved; var isLanded: Bool }`;
  `func settle(_ what: String, despite error: any Error, intent: (State) -> Bool?) async -> Settlement`
  [`lily/Core/Networking/LostAnswer.swift:LostAnswer`].
- `struct CreateFlow<Created: Identifiable> where Created.ID == String` (main-actor): `noun`, `category`, `logger`,
  `tryAgainDelay: Duration`, `var sleep: Sleep = systemSleep`, `report: (any Error) -> Void`,
  `var isExpected: (AppError) -> Bool = { _ in false }` (2026-12-07: the refusals that are a product state the
  screen shows, as on `WriteGate`), `leavesOutcomeUnknown: (AppError) -> Bool`, `notFound: AppError`, `lookup: (String) async throws -> Created`,
  `isOurs: (Created) -> Bool`;
  `func submit(clientID: String, describing: (Created) -> String, send: () async throws -> Created, update: () async throws -> Created) async -> Created?`
  [`lily/Core/Networking/CreateFlow.swift:CreateFlow`].
- `nonisolated enum ProgressDataTask`: `static func run(_ url: URL, in session: URLSession, progress: (@MainActor @Sendable (Double) -> Void)?) async throws -> (Data, URLResponse)`;
  private `TaskHandle: Sendable` over a `Mutex<State>` from `Synchronization`
  [`lily/Core/Networking/ProgressDataTask.swift:ProgressDataTask.run(_:in:progress:)`].
- **2026-12-23, `EVENT_LIMIT`.** `BackendErrorCode.eventLimit = "EVENT_LIMIT"`
  [`lily/Core/Networking/APIFailureMapping.swift:BackendErrorCode.eventLimit`], the enum's 98th case, mapped by
  `appError` to `AppError.eventLimit`: Laurel's `409` on a create by an account that already hosts
  `events.max-hosted-upcoming` (30) upcoming events, and on an edit that moves a started event ahead of now at
  that count.

- **2026-12-24.** `LostRace.attemptTwice` is unchanged in shape; it now also catches
  `AppError.tryAgainLater` [`lily/Core/Networking/LostRace.swift:LostRace.attemptTwice`].

- **2026-12-24, the last polish.** `APIError.retryAfterSeconds(_ header: String?) -> TimeInterval?` (static, `nonisolated`)
  [`lily/Core/Networking/Models/APIError.swift:APIError.retryAfterSeconds`].

- **2026-12-25** (XB-01). `APIError.saysTheAccountIsDeleted: Bool`
  (`lily/Core/Networking/APIFailureMapping.swift:APIError.saysTheAccountIsDeleted`).
- **2026-12-25** (LH-02). `PresignedPut.makeSession(waitsForConnectivity:timeout:stall:)`: `stall` now defaults to
  `AppConfig.Chat.Attachments.uploadStallTimeout` (`lily/Core/Networking/PresignedPut.swift:PresignedPut.makeSession`).
- **2026-12-26.** `[lily/Core/Networking/APIFailureMapping.swift:BackendErrorCode.laterMatchPlayed]`: `case
  laterMatchPlayed = "LATER_MATCH_PLAYED"`, mapped by `appError` to `.overtaken(.laterMatchPlayed)`.

- **2026-12-26.** `APIError.pauseBeforeReadingAgain: Duration?`
  [`lily/Core/Networking/APIFailureMapping.swift:APIError.pauseBeforeReadingAgain`].

## Invariants

- `BackendErrorCode.appError` is an exhaustive switch (a new code without a mapping fails to compile; exhaustive as a
  switch, not as a copy of Laurel's list). Same-named cases map one to one (`groupChatLimit` to `.groupChatLimit`
  among them, 2026-12-01, and `inviteLinkNotFound` to `.inviteLinkNotFound`, 2026-12-02); the exceptions are `rateLimited` to
  `.rateLimited(retryAfter: nil)`, `forbidden` to `.insufficientRole`, `banned` to `.bannedFromGroup`, `eventIdTaken` to
  `.eventCreationFailed`, `groupIdTaken` to `.groupCreationFailed`, `eventIdReused`, `groupIdReused` and
  `tournamentIdReused` to `.createIdReused`, `membershipLimit` to `.membershipLimitReached`, `inviteNotPending` and
  `inboxItemNotFound` to `.inviteNotPending`, `inviteLimit` to `.tournamentInviteLimit`, `blockLimit` to
  `.blockLimitReached`, `attachmentTooLarge` to `.attachmentTooLarge(caps: .group)`, `tournamentIdTaken` to
  `.tournamentCreationFailed`, and of the coaches codes (2026-12-06) `bookingIdTaken` to `.bookingRequestFailed`
  and `bookingIdReused` to `.bookingAlreadyRequested`, never `.createIdReused`: a booking has no update route, so
  a reused id is shown, not settled by `CreateFlow`. The two codes of 2026-12-07 map one to one: `offerChanged` to
  `.offerChanged` and `reviewNotFound` to `.reviewNotFound`. `REVIEW_NOT_FOUND` is answered to a report of a
  review (`POST` of a report whose target is a review, `docs/egm/lily/Features/Groups/Models/EGM.md`), so with
  its case the popup says the review is gone, where the route's fallback `.reportFailed` said the report failed.
  The code of 2026-12-08 maps one to one as well, `displayNameRequired` to `.displayNameRequired`: it is
  answered to a save of the caller's coach (a 409), so with its case the popup says the name is missing and
  the coach screens lead back to the name field, where the route's fallback `.coachUpdateFailed` said only that
  the save failed. The three codes of 2026-12-12 (Phase 3) map one to one: `proposalExists` to
  `.proposalExists`, `proposalNotFound` to `.proposalNotFound`, `bookingNotEnded` to `.bookingNotEnded`. Each
  is a 409 or a 404 of a booking's proposal or notes route (`docs/egm/lily/Features/Coaches/Implementations/EGM.md`,
  `RemoteBookingRepository`), so with its case the popup says what stands in the way, where the routes'
  fallback `.bookingActionFailed` said only that it did not work
  [`APIFailureMapping.swift:BackendErrorCode.appError`].
- `APIError.appError(fallback:)`: a non-`.http` error is the fallback; `AppConfig.API.unauthorizedStatus` is
  `.sessionExpired` (2026-12-25: by then the client has renewed the token once and repeated the request, or the
  401 is the client's own for a signed-in caller the pool holds no session for:
  [Implementations](./Implementations/EGM.md)), `AppConfig.API.rateLimitedStatus` is `.rateLimited(retryAfter:)` and
  `AppConfig.API.contentTooLargeStatus` is `.requestTooLarge`, all three before the body is read (they may come without
  one); a known body code maps through `BackendErrorCode`; anything else is the fallback
  [`APIFailureMapping.swift:APIError.appError(fallback:)`].
- `send(_:failingWith:)`: an `APIError` becomes its `appError(fallback:)`; a `URLError` other than `.cancelled`
  becomes `AppError.network`; `URLError.cancelled` and every other error pass through unchanged
  [`APIClient+Failing.swift:APIClient.send(_:failingWith:)`].
- The packs' codes (2026-12-12, Phase 4). Each of the seven has a case and an `AppError` of its own
  (`.offerHasPacks`, `.packNotFound`, `.packNotPending`, `.packNotActive`, `.packExhausted`, `.packIDReused`,
  `.tooManyPackRequests`), on whichever route answers it: `PACK_NOT_FOUND`, `PACK_NOT_ACTIVE` and
  `PACK_EXHAUSTED` also arrive on the bookings route, for a session asked for from a pack. `PACK_ID_REUSED` is
  not `.createIdReused`: a pack has no update to send in the create's place, so the stored request stands and
  the caller is told so. `FORBIDDEN` keeps its shared mapping here (`.insufficientRole`) and is reworded to
  `.notYourPack` by the packs' repository alone, as the bookings' does for its routes. The day's cap on pack
  requests is a 429 and so `.rateLimited(retryAfter:)`, with no case
  [`APIFailureMapping.swift:BackendErrorCode.appError`,
  `lily/Features/Coaches/Implementations/RemotePackRepository.swift:asPackRoute`].
- `saysTheRouteIsMissing` (2026-12-12, Phase 4) is true for an `.http` error with status
  `AppConfig.API.notFoundStatus` whose body is absent or names a code with no case in `BackendErrorCode`
  (Laurel's framework `NOT_FOUND` among them), and for one with status `AppConfig.API.methodNotAllowedStatus`
  whatever its body (a path the backend serves for another method alone, as `GET /api/groups/{id}/invites` on a
  backend that only takes the send there), and for nothing else: a 404 with a code the app knows
  (`COACH_NOT_FOUND`, `PACK_NOT_FOUND`) is a thing a route looked for and did not find, and any other status is
  a failure whatever its body says. Only `sendIfServed` asks it, and only reads go through `sendIfServed`: a
  write answered 405 is a failure [`APIFailureMapping.swift:APIError.saysTheRouteIsMissing`].
- `sendIfServed(_:failingWith:)` (2026-12-12, Phase 4) answers `nil` exactly when the failure
  `saysTheRouteIsMissing`; otherwise it is `send(_:failingWith:)`: an `APIError` becomes its
  `appError(fallback:)`, a `URLError` other than `.cancelled` becomes `.network`, a cancellation and every other
  error pass through. It is for a read whose absence has a safe meaning of its own, on a route an older
  backend may not have: an empty list, or a state that says "nothing". A write must never use it, and neither
  must a read whose `nil` would hide a failure (one thing the caller asked for by id), since "not served" would
  then read as success. It has three callers, each of which names what `nil` means
  (the rule read "a list ... a read of one thing must not use it ... its one caller is the packs' list" until
  2026-12-26; Premium's read, of one record, has used it since 2026-12-19 and the pending invites' since
  2026-12-25): the packs' list
  (`lily/Features/Coaches/Implementations/RemotePackRepository.swift:RemotePackRepository.packs(as:)`), which
  answers an empty list and logs one warning; a group's pending invites
  (`lily/Features/Groups/Implementations/RemoteInviteRepository.swift:RemoteInviteRepository.pendingInvites(groupID:)`),
  which answers `nil`, shown as no invites with one warning by `PendingInvitesViewModel.load()`; and who is
  Premium (`lily/Features/Premium/Implementations/RemotePremiumRepository.swift:RemotePremiumRepository.state()`,
  `GET /api/me/premium`), where no route reads as `PremiumState.none`: nobody is a member on a backend that
  has no Premium, and the claim of a purchase goes through the plain send and fails loudly there. One pack,
  the request and the four pack writes, an invite sent or withdrawn and the purchase's claim go through the
  plain send, so the same 404 there is their route's fallback
  [`APIClient+Failing.swift:APIClient.sendIfServed(_:failingWith:)`]. Known gap: the client under it has
  already logged that 404 at error, since an uncoded 404 is no refusal by its rule
  (`lily/Core/Networking/Implementations/URLSessionAPIClient.swift:isRefusal`), so against a Laurel without
  the route every such read leaves one error line (`<endpoint> failed with status 404`) though nothing failed
  for the caller: beside the repository's warning for the packs' list and the invites, and with no line of
  the caller's own for Premium, once a session (and again once the record ran out) in a build with Premium.
- `LostRace.attemptTwice` retries exactly once, only on `AppError.tryAgain`, after `sleep(delay)`; a second
  `tryAgain` propagates like any refusal [`LostRace.swift:LostRace.attemptTwice`]. (Superseded 2026-12-24:
  it also retries once on `AppError.tryAgainLater` whose wait it sits out; the dated entries below.)
- `WriteGate.run` wraps the work in `LostRace.attemptTwice(delay: tryAgainDelay)`, answers `true` on success; a
  cancellation (`AppError.isCancellation`) answers `false` silently; any other failure is first handed to `settling`
  (`{ _ in false }` for `run(_:_:)`), and `true` from it answers `true` with nothing logged or reported; otherwise the
  failure is logged (warning when `isExpected(appError)`, else error) and passed to `report`, then `false`. The busy
  flag stays at the call site [`WriteGate.swift:WriteGate.run(_:settling:_:)`, `WriteGate.swift:WriteGate.log(failure:of:)`].
- `LostAnswer.settle`: an error that is no `AppError`, or one neither `leavesOutcomeUnknown` nor `isWorthAnotherLook`,
  is `.unresolved` with nothing fetched or logged. Otherwise `refetch()` runs once (warning "outcome unknown ...;
  reading back" for an unknown outcome, info "Reading back after ..." for a refusal); a thrown refetch is `.unresolved`
  (warning unless cancelled), and so is a successful one under a caller cancelled meanwhile (`Task.isCancelled` checked
  after the read-back: nothing applied, nothing logged); otherwise the fresh state is passed to `apply` before anything
  else. A refusal is then
  `.didNotLand` whatever the intent (the backend's word that nothing changed is never read as landed); an unknown
  outcome is `.landed` when `intent(fresh)` is `true`, `.didNotLand` when `false`, `.unresolved` when `nil`
  [`LostAnswer.swift:LostAnswer.settle(_:despite:intent:)`].
- `CreateFlow.submit`: `send` runs through `LostRace.attemptTwice(delay: tryAgainDelay, sleep: sleep)` (one
  `TRY_AGAIN` repeat under the same client id); success is logged at info with `describe(created)`. A cancellation
  answers `nil` and reports nothing. `.createIdReused` runs `update` through the same repeat and answers its result
  (warning "was repeated with other details; updating it", info "updated with the latest details"); an update failure
  is logged at error and reported, never looked up (a cancellation answers `nil` quietly). Any other failure is
  logged first, at warning when it is an `AppError` that `isExpected` names, else at error (2026-12-07; always at
  error before, and still for the creates of an event, a group, a tournament and a group chat, which pass no
  `isExpected`: only `BookingWriter.request` does, with `AppError.isBookingRefusal`); when
  `leavesOutcomeUnknown(appError)`, `lookup(clientID)` runs: an answer that `isOurs` is returned as landed (info), the
  `notFound` error means it did not land (debug), another lookup failure is a warning unless cancelled; a failure that is
  kept goes to `report` and `nil` is answered [`CreateFlow.swift:CreateFlow.submit(clientID:describing:send:update:)`,
  `CreateFlow.swift:CreateFlow.updated(_:_:)`, `CreateFlow.swift:CreateFlow.stored(_:despite:)`].
- `ProgressDataTask.run` honours a cancellation that lands before or after the data task starts (`TaskHandle.start`
  cancels instead of resuming when already cancelled); the KVO observation on `progress.fractionCompleted` is
  invalidated when the task completes; a completion with neither data nor error throws `URLError(.badServerResponse)`;
  each progress value is reported on the main actor in its own `Task`
  [`ProgressDataTask.swift:ProgressDataTask.run(_:in:progress:)`, `ProgressDataTask.swift:TaskHandle`].
- The photos' codes (2026-12-22). Each of the five maps to a `PhotoFailure` under `AppError.photo`, on whichever
  route answers it: `photosDisabled` to `.photo(.disabled)`, `photoTooLarge` to `.photo(.tooLarge)`,
  `photoNotAllowed` to `.photo(.notAPicture)` (the device's word for bytes it cannot read is the same failure),
  `photoNotFound` to `.photo(.notFound)` and `photoLimitReached` to `.photo(.limitReached)`. The three failures
  without a code, `.photo(.uploadFailed)`, `.photo(.updateFailed)` and `.photo(.notAllAdded)`, are a route's
  fallback or the device's own and are never the mapping of a code; nor is `.photo(.gone)`, since the same day's
  follow-up what the moderation repository makes of `.photo(.notFound)` answered to a report
  ([Groups Implementations](../../Features/Groups/Implementations/EGM.md))
  [`APIFailureMapping.swift:BackendErrorCode.appError`].
- `PresignedPut.send` (2026-12-22) makes one `PUT` of the file with exactly the headers the target names, since the
  signature covers them, and nothing else. A 2xx (`AppConfig.API.successStatuses`) is the only success: any other
  status, or a response that is not HTTP (status 0), throws `Failure.refused(status:)`; a `URLError` other than a
  cancellation throws `Failure.connection` with the error's description, which names no URL; a cancellation passes
  through as the session throws it. The bucket's XML error body is never read, so no signed URL reaches a log
  through it. The caller words and logs the failure in its own terms (`.attachmentUploadFailed` for the chat,
  `.photo(.uploadFailed)` for a photo, `.network` for a lost connection in both).
  `makeSession(waitsForConnectivity:timeout:stall:)` is a default configuration in which the whole upload has
  `timeout` (the resource's) and `stall` is how long no byte may move before the upload is given up (the
  request's). By default it waits for a connection and both are `AppConfig.Chat.Attachments.uploadTimeout`, which
  is the chat's upload behind a bubble that says it is waiting, as before; the photo uploader asks for a session
  that does not wait, with `AppConfig.Media.uploadTimeout` for the whole and `AppConfig.Media.uploadStallTimeout`
  for a stall (`lily/Core/Media/Implementations/URLSessionPhotoUploader.swift:URLSessionPhotoUploader.makeSession()`).
  Foreground only either way: an upload the app is backgrounded through fails
  [`PresignedPut.swift:PresignedPut.send(_:to:over:onBytesSent:)`,
  `PresignedPut.swift:PresignedPut.makeSession(waitsForConnectivity:timeout:stall:)`].
- **2026-12-23, `EVENT_LIMIT`.** A `409` whose body names `EVENT_LIMIT` becomes `.eventLimit` whatever the
  route's fallback; `CreateFlow` treats it as it treats every typed refusal that does not leave the outcome
  unknown (no lookup under the client id, the failure reported, `nil` answered), and logs the kept failure at
  warning where the caller's `isExpected` names it, as `CreateEventViewModel` does
  [`lily/Core/Networking/CreateFlow.swift:CreateFlow.submit`].

- **2026-12-24, `Retry-After` on `TRY_AGAIN`.** `APIError.appError(fallback:)` answers
  `.tryAgainLater(retryAfter:)` for the code `TRY_AGAIN` with a `Retry-After` above zero, `.tryAgain` without
  one; no other code reads the header (a 429 carries its own in `.rateLimited`)
  [`lily/Core/Networking/APIFailureMapping.swift:APIError.appError`]. `LostRace.attemptTwice` sleeps a
  `.tryAgainLater` out once, for exactly `retryAfter`, and repeats the attempt, when `retryAfter <=
  AppConfig.API.tryAgainLaterMaxWait`; a longer one is rethrown at once with no wait and no repeat; the repeat's
  own failure is thrown whatever it is; `.tryAgain` keeps `delay` and one repeat. Each repeat logs one info
  line: "<what> lost a race; retrying once" or "<what> is held by an earlier request; retrying once in <n> s"
  [`lily/Core/Networking/LostRace.swift:LostRace.attemptTwice`]. `WriteGate.run` and `CreateFlow.submit` inherit
  it; the chat send calls `LostRace` itself.

- **2026-12-24, the last polish.** A `Retry-After` reaches the app as whole seconds or not at all: `retryAfterSeconds` answers a value
  only for ASCII digits (surrounding spaces aside) that make a number no greater than `AppConfig.Waits.longest`;
  a sign, a fraction, an exponent, a date, `inf`, `nan`, a run of digits no `Int` holds and an empty value are
  `nil`, and `URLSessionAPIClient` builds `APIError.http(retryAfter:)` from it alone
  [`lily/Core/Networking/Models/APIError.swift:APIError.retryAfterSeconds`,
  `lily/Core/Networking/Implementations/URLSessionAPIClient.swift:URLSessionAPIClient.failure`].
  `LostRace.attemptTwice` sits out a `tryAgainLater` only when its wait lies in
  `0...AppConfig.API.tryAgainLaterMaxWait`; any other (longer, negative, not a number) is rethrown with no wait
  and no repeat, and no such value is converted to an integer [`lily/Core/Networking/LostRace.swift:LostRace.attemptTwice`].
- `PresignedPut.makeSession(...)` since 2026-12-25 sets `urlCache = nil`, like every session the app builds
  [`lily/Core/Networking/PresignedPut.swift:PresignedPut.makeSession`].

- **2026-12-25.** `saysTheAccountIsDeleted` is true exactly for an `.http` of status 401 whose body's code is
  `AppConfig.API.unauthenticatedCode`; a 401 with no body, with another code, and the code under another status
  are false. `appError(fallback:)` is unchanged: every 401 is `.sessionExpired`.
- **2026-12-25.** A session of `PresignedPut.makeSession()` gives up an upload under way after
  `uploadStallTimeout` (30 s) without a byte moved and the whole upload, its wait for a connection included,
  after `uploadTimeout` (800 s).
- **2026-12-26.** `TRY_AGAIN`, `USER_NOT_FOUND` and `EVENT_STARTED` keep their shared mapping (`.tryAgain`,
  `.userNotFound`, `.eventStarted`); the routes on which they mean something else restate them in their own repository
  (`RemoteTournamentRepository.confirm`, `AppError.asInviteRefusal`, `RemoteEventRepository.update`).

- **2026-12-26.** `pauseBeforeReadingAgain` is `nil` unless the body's code is `TRY_AGAIN`; then the header's wait when
  it is above 0 and at most `AppConfig.API.tryAgainLaterMaxWait`, `AppConfig.API.tryAgainDelay` when there is
  none, `nil` for a longer one [`lily/Core/Networking/APIFailureMapping.swift:APIError.pauseBeforeReadingAgain`].
- **2026-12-26.** `WriteGate.run` and `CreateFlow` log a failure that `isRefusalOfAnyWrite` at warning, whatever the
  screen's `isExpected` says [`lily/Core/Networking/WriteGate.swift:WriteGate`,
  `lily/Core/Networking/CreateFlow.swift:CreateFlow`].
- **2026-12-26 (part 11).** `BackendErrorCode.termsRequired` is removed: the enum has 98 cases, Laurel's 106 codes are
  these 98 plus the eight without a case, and a `TERMS_REQUIRED` still answered reads as the fallback of the
  route it arrived on [`lily/Core/Networking/APIFailureMapping.swift:BackendErrorCode`]. The earlier counts
  in this contract (89, "less `TERMS_REQUIRED`") are superseded.

## Side Effects

- `URLSession.dataTask(with:)`, `resume()` and `cancel()`, plus KVO on the task's `Progress`
  [`ProgressDataTask.swift:ProgressDataTask.run(_:in:progress:)`].
- Waits through the injected `Sleep` between the two attempts [`LostRace.swift:LostRace.attemptTwice`,
  `CreateFlow.swift:CreateFlow.attemptTwice(_:_:_:)`].
- Calls the caller's `refetch` and `apply` closures once per read-back [`LostAnswer.swift:LostAnswer.settle(_:despite:intent:)`],
  and the caller's `settling` closure once per non-cancelled failure [`WriteGate.swift:WriteGate.run(_:settling:_:)`].
- Calls the caller's `report` closure (the shared `ErrorCenter`) with the kept failure
  [`WriteGate.swift:WriteGate.run(_:settling:_:)`, `CreateFlow.swift:CreateFlow.submit(clientID:describing:send:update:)`].
- Logging under the caller's `category`: info "<what> lost a race; retrying once" [`LostRace.swift`]; warning or
  error "<what> failed: <error>" [`WriteGate.swift`]; warning "<what> outcome unknown (<error>); reading back", info
  "Reading back after <error> on <what>", warning "Could not read back after <what>: <error>", info "<what> landed
  despite <error>; nothing to report" [`LostAnswer.swift`]; info "<Noun> created <id> <tail>", warning (an
  expected refusal) or error "Create failed for <noun> <clientID>: <error>", info "Create landed for <noun> <id> despite <error>", debug "No <noun> of ours under
  <clientID>", warning "Could not check whether <noun> <clientID> landed", warning "Create of <noun> <clientID> was
  repeated with other details; updating it", info "<Noun> <id> updated with the latest details", error "Update after a
  reused id failed for <noun> <clientID>: <error>" [`CreateFlow.swift`].
- `sendIfServed(_:failingWith:)` (2026-12-12, Phase 4) makes the one request its `send` makes and logs nothing
  itself: the line that a route is not served is its caller's (`RemotePackRepository.packs(as:)`, at warning
  under `.network`: `The backend serves no /api/me/packs: no packs as the <role>`), the client's own failure
  line stands as described above [`APIClient+Failing.swift:APIClient.sendIfServed(_:failingWith:)`].
- `PresignedPut.send` (2026-12-22): `URLSession.upload(for:fromFile:delegate:)` with a task delegate that relays
  `totalBytesSent` to `onBytesSent` on the session's own queue; no logging of its own (the two uploaders log, by
  the attachment's or the upload's id) [`PresignedPut.swift:PresignedPut.send(_:to:over:onBytesSent:)`,
  `PresignedPut.swift:UploadProgressDelegate`].

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/Networking`:
  `SendFailingWithTests`, `LostRaceTests`, `WriteGateTests`, `LostAnswerTests`, `CreateFlowTests`; `BackendErrorCode`'s
  89 cases (since Phase 4 of 2026-12-12; 82 since Phase 3 of that day), their mappings and the eight Laurel codes
  without a case are pinned by
  `lilyTests/Errors/BackendErrorCodeTests.swift`: `BackendErrorCodeTests.theEnumAndTheCodesWithoutACaseAreLaurelsList`
  (the count), `everyCodeMapsToItsCase` (the table, `OFFER_CHANGED` and `REVIEW_NOT_FOUND` in it since
  2026-12-07, `DISPLAY_NAME_REQUIRED` since 2026-12-08), `everyCodeHasItsOwnCopy` and
  `laurelsFrameworkAndOperatorCodesHaveNoCaseOnPurpose`; the two codes of 2026-12-07
  through `APIError.appError(fallback:)`, a 409 and a 404, by
  `CoachesConfigTests.anOfferThatChangedAndAReviewThatWentHaveTheirOwnCopy` (`lilyTests/Coaches`), and the one
  of 2026-12-08, the sampled 409 body over the fallback `.coachUpdateFailed`, by
  `CoachesConfigTests.aSaveRefusedForWantOfANameHasItsOwnCodeAndCopy`; the three of 2026-12-12 (Phase 3) are
  in `everyCodeMapsToItsCase`'s table and, each as a sampled 409 body through `APIError.appError(fallback:)`
  with its copy, in `CoachesConfigTests.aNewTimeAndTheNotesHaveTheirOwnRefusalCopy`). Since Phase 4 of 2026-12-12
  the count the first of those tests holds is 89 and its comment reads Laurel's list as 96; the seven pack codes
  are in `everyCodeMapsToItsCase`'s table.
- The packs' codes and the missing route (2026-12-12, Phase 4), under the same command, in `lilyTests/Coaches`:
  `PackRefusalCopyTests.theSevenCodesBecomeTheirErrorsOnAnyRoute` (each as a sampled 409 body over the fallback
  `.packActionFailed` and through `BackendErrorCode.appError`; a 500 with `INTERNAL_ERROR` is the fallback);
  `PackRoutesTests` over the remote repository and a fake client: `aBackendWithoutPacksHoldsNone` (a 404 with
  `NOT_FOUND` and a 404 with no body each answer an empty list with one warning mentioning the path and `no
  packs`, and nothing else is logged by the repository), `onlyAMissingListRouteReadsAsNoPacks` (a 404
  `COACH_NOT_FOUND` on the list stays `.coachNotFound`; the uncoded 404 on one pack, the request and a close is
  each route's fallback; a 500 with `NOT_FOUND` on the list is `.bookingsUnavailable`; no warning),
  `theDaysCapOnRequestsIsAThrottleWithItsWait`, `thePackCodesBecomeTheirOwnErrors`,
  `theWrongSideIsToldItIsTheOtherSides` and `eachRouteHasItsFallback`. `sendIfServed` and
  `saysTheRouteIsMissing` have no suite under `lilyTests/Networking`: they are pinned through those two tests of
  the one route that uses them, and the client's error line for the uncoded 404 is pinned by no test (the fake
  client logs nothing). After the review fixes of the evening of 2026-12-12 nothing could be run on a simulator
  (`docs/notes/build-test-and-simulator.md`, same date): the tree compiles for all three targets and lints,
  and the unit and UI numbers of Phase 4 are owed.
- The level of `CreateFlow`'s failure line: `BookingRefusalTests.aRefusalTheScreenExpectsIsLoggedAsAWarning` (one
  warning "Create failed for booking", no error, for each expected refusal) and
  `BookingRefusalTests.aFaultIsStillLoggedAsAnError` (`lilyTests/Coaches/BookingRefusalTests.swift`); the same rule
  on `WriteGate` by `WriteGateTests.anExpectedRefusalIsLoggedAtWarningAndStillReported` and
  `anUnexpectedRefusalStaysAtErrorWhenAnotherOneIsExpected`.
- Photos (2026-12-22), under the same command: `BackendErrorCodeTests.theEnumAndTheCodesWithoutACaseAreLaurelsList`
  holds the count at 97 and `everyCodeMapsToItsCase` has the five photo codes in its table.
  `SendFailingWithTests` pins the two sends as before; the move to `APIClient+Failing.swift` changed no behaviour.
  `PresignedPut` has no suite of its own: it is pinned through its two callers, the chat's
  `lilyTests/Chat/URLSessionAttachmentUploaderTests` and the photos'
  `lilyTests/Media/PhotoWireTests` (`anUploadIsTwoPutsWithTheTicketsHeadersTheSmallCopyFirst`,
  `aRefusedPutFailsTheUploadWithoutNamingTheAddress`). The defaults of `makeSession(waitsForConnectivity:timeout:stall:)`
  are pinned through the chat's uploader (`theSessionWaitsForConnectivityWithTheUploadTimeout`: it waits, and
  both timeouts are the chat's upload timeout); the photo uploader's own choice (no waiting, its allowance and
  its stall) is pinned by no test, since `PhotoWireTests` hands it a stubbed session.
- **2026-12-23, `EVENT_LIMIT`.** `lilyTests/Errors/BackendErrorCodeTests` (`everyCodeMapsToItsCase` has the row,
  `everyCodeHasItsOwnCopy` runs over it, `theEnumAndTheCodesWithoutACaseAreLaurelsList` counts 98 against Laurel's
  105); `lilyTests/Events/CreateEventOutcomeTests.theEventLimitReachesThePopupAndKeepsTheDraft`. Passed in the
  hosted run of 5,789 tests the same day.

- **2026-12-24.** `LostRaceTests` (six new cases, the wait held by `HeldSleep`);
  `SendFailingWithTests.aTryAgainWithRetryAfterCarriesItsWait`.

- **2026-12-24, the last polish.** `RetryAfterHeaderTests` (22 hostile values, seven kept, the client over the wire for a 429 and a
  `TRY_AGAIN`); `LostRaceTests.aWaitThatIsNoneFailsTheWriteWithoutWaiting`.

- **2026-12-25.** `RemoteMeRepositoryTests.theGatesCodeCountsOnlyOnA401`; `URLSessionAttachmentUploaderTests
  .theSessionGivesUpAStalledUploadEarlyAndGivesTheLargestFileItsTime`, `.thePhotoUploadersSessionKeepsItsOwnLimits`.
- **2026-12-26** (compiled, not run). `BackendErrorCodeTests` (the table holds `LATER_MATCH_PLAYED`);
  `RemoteTournamentCorrectionTests`.
- **2026-12-26**, under `./scripts/ci.sh unit`: `lilyTests/Networking/ReadAgainTests.swift` (6),
  `lilyTests/Networking/WriteGateTests.swift` (`whatAnyWriteCanMeetIsLoggedAsAWarningAndReported`),
  `lilyTests/Networking/CreateFlowTests.swift` (a refused text is a warning),
  `lilyTests/Networking/HourLongWaitTests.swift` (4).
- 2026-12-26 (part 11): `BackendErrorCodeTests.theRetiredTermsCodeFallsToTheRoutesFallback`, `theEnumAndTheCodesWithoutACaseAreLaurelsList` (98).
- **2026-12-26, the low bucket (T3).** No code change. `send(_:failingWith:)`'s comment says what passes through unmapped (an
  error neither the backend's nor the transport's). Test (unrun):
  `URLSessionAPIClientQueryAndLogTests.aHashInAPathSegmentIsEncoded` (`manual#<ulid>` leaves as `manual%23...`).

### The follow-up after the merge, 2026-12-26 (part 11)

- `CreateFlow.submit(clientID:details:describing:send:update:)` (generic over `Details: Equatable`): the flow
  remembers the details of an attempt whose outcome nobody learned (the send failed with an unknown outcome and
  the lookup failed too; `UnsettledAttempts`, for the life of the flow). A later attempt whose lookup finds the
  caller's item after such an attempt with other details sends the draft as an update, the path
  `.createIdReused` takes, instead of settling on what may be the first attempt's item
  [`lily/Core/Networking/CreateFlow.swift:CreateFlow.submit(clientID:details:describing:send:update:)`].
  `submit(clientID:describing:send:update:)` stays and compares nothing. The same details twice, or a first
  attempt the lookup settled as not landed, behave as before. Tests (unrun):
  `lilyTests/Networking/CreateFlowEditedDraftTests.swift` (5).
