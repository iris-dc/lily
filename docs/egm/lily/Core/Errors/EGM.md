# Core: Errors

Source: `lily/Core/Errors/`

Every failure the app can show to the user is one case of `AppError`. `ErrorMessageMapper` is the one place where a
case becomes copy, and `ErrorCenter` is the one funnel a failure reaches the user through: the shared `ErrorPopup`
(`lily/Core/UI/Components/ErrorPopup.swift`) observes it. The backend's `{code, message}` bodies are turned into
cases elsewhere (`lily/Core/Networking/APIFailureMapping.swift`, `BackendErrorCode`).

This directory must never hold copy outside the mapper, show a string that is not read through `localized(_:)`,
trap on a case without copy, start a task or a timer, or log the fault itself (that is logged where it happens).
`ErrorCenter` must never filter, de-duplicate or queue what it is told.

## Interface

### The error

- `lily/Core/Errors/AppError.swift:AppError`: the enum, `Error`, `Equatable`, `Sendable`, `nonisolated`. Its cases,
  by family, each with the backend code it stands for in its comment:
  - signing in and the session: `authFailed(provider:)`, `providerUnavailable(provider:)`, `invalidCredentials`,
    `emailTaken`, `emailNotConfirmed`, `invalidConfirmationCode`, `tooManyAttempts`, `authTimedOut`,
    `recovery(RecoveryFailure)`, `sessionExpired`;
  - the transport: `network`, `rateLimited(retryAfter:)`, `requestTooLarge`, `unknown`;
  - a write to repeat: `tryAgain`, `tryAgainLater(retryAfter:)`, `createIdReused`;
  - events (`eventsUnavailable` to `eventUpdateFailed`, `startMovesSpent(retryAfter:)`, the event invites, and
    `eventRemoval(EventRemovalFailure)`);
  - groups, invites and the inbox (`groupsUnavailable` to `cannotInvite`, with `contentRejected`);
  - chat, attachments, polls and pins (`chatUnavailable` to `pinFailed`, with `attachmentTooLarge(caps:)`);
  - moderation, people, profiles, group chats, invite links and account deletion (`reportFailed` to
    `accountDeletionFailed`);
  - tournaments (`tournamentsUnavailable` to `tournamentChatUnavailable`,
    `tournamentRemoval(TournamentRemovalFailure)`, `tournamentRoom(TournamentRoomFailure)`);
  - a write a change overtook: `overtaken(OvertakenWrite)`; the contact form: `feedbackFailed`;
  - coaches, bookings, reviews, the coach's own side and packs (`coachesUnavailable` to `notYourPack`);
  - `premium(PremiumFailure)` and `photo(PhotoFailure)`.
- `lily/Core/Errors/AppError+Wrapping.swift:wrapping(_:)`: any thrown error as an `AppError`.
- `lily/Core/Errors/AppError+Wrapping.swift:asksForAnotherTry`: `TRY_AGAIN` in either shape.
- `lily/Core/Errors/AppError+Wrapping.swift:isRateLimit`: the backend's 429.
- `lily/Core/Errors/AppError+Wrapping.swift:isRefusalOfAnyWrite`: what any write may be answered whatever it writes.
- `lily/Core/Errors/AppError+Wrapping.swift:isCancellation(_:)`: the caller left mid-request; never shown.

### Failures told apart by a type of their own

Each is a `nonisolated` enum, `Equatable`, `Sendable`, `CaseIterable`, carried by one `AppError` case.

- `lily/Core/Errors/RecoveryFailure.swift:RecoveryFailure` (`AppError.recovery`): the password reset's failures,
  the two an emailed confirmation code meets, and the pool's refusal of an account it holds switched off
  (`codeExpired`, `alreadyConfirmed`, `passwordNotAccepted`, `emailNeeded`, `resetFailed`, `resetUnanswered`,
  `accountDisabled`).
- `lily/Core/Errors/EventRemovalFailure.swift:EventRemovalFailure` (`AppError.eventRemoval`): `removedByHost`,
  `alreadyOut`, `gameBegan` (a removal asked of a game that has begun: "This event has already started" /
  "Nobody can be removed from it any more.").
- `lily/Core/Errors/TournamentRemovalFailure.swift:TournamentRemovalFailure` (`AppError.tournamentRemoval`):
  `byOrganizer`, `fromTeam`, `inviteeOut`, `notTheirTeam`.
- `lily/Core/Errors/TournamentRoomFailure.swift:TournamentRoomFailure` (`AppError.tournamentRoom`):
  `removedFromChat`, `notInChat`, `personNotInChat`, `followsEntry`, `organizerStays`, `removalNotOrganizers`.
- `lily/Core/Errors/OvertakenWrite.swift:OvertakenWrite` (`AppError.overtaken`): `personOutOfReach`,
  `reportChanged`, `laterMatchPlayed`, `eventBegan`.
- `lily/Core/Errors/PremiumFailure.swift:PremiumFailure` (`AppError.premium`): `unavailable`, `purchaseFailed`,
  `activationFailed`, `notVerified`, `notYours`, `nothingToRestore`.
- `lily/Core/Errors/PhotoFailure.swift:PhotoFailure` (`AppError.photo`): `disabled`, `tooLarge`, `notAPicture`,
  `notFound`, `gone`, `limitReached`, `uploadFailed`, `updateFailed`, `notAllAdded`.
  - `lily/Core/Errors/PhotoFailure.swift:isExpected(_:)`: whether a thrown error is a refusal the screen expects.

### The copy

- `lily/Core/Errors/ErrorMessageMapper.swift:ErrorMessage`: a title and a body; `spoken` is both as one utterance,
  `wordCount` the words a reader has to get through.
- `lily/Core/Errors/ErrorMessageMapper.swift:ErrorMessageMapper.message(for:)`: the copy of an error.
- `lily/Core/Errors/ErrorMessageMapper.swift:ErrorMessageMapper.unknownMessage`: the generic copy.
- `lily/Core/Errors/ErrorMessageMapper.swift:ErrorMessageMapper.transportMessage(for:)`: the copy of no
  connection, a throttle and a body refused as too large.
- `lily/Core/Errors/ErrorMessageMapper+Recovery.swift:unansweredTitle`,
  `lily/Core/Errors/ErrorMessageMapper+Recovery.swift:unansweredBody`: the copy of a step with no answer within its
  deadline, read by the forms that show it in place.
- The area functions (`chatMessage(for:)`, `attachmentMessage(for:)`, `pollAndPinMessage(for:)`,
  `coachMessage(for:)`, `hostMessage(for:)`, `eventRemovalMessage(for:)`, `groupMessage(for:)`,
  `moderationMessage(for:)`, `groupChatMessage(for:)`, `overtakenMessage(for:)`, `peopleMessage(for:)`,
  `photoMessage(for:)`, `premiumMessage(for:)`, `accountMessage(for:)`, `recoveryMessage(for:)`,
  `tournamentMessage(for:)`, `tournamentRoomMessage(for:)`) are links of the mapper's own chains: other directories
  call `message(for:)`.

### The funnel

- `lily/Core/Errors/ErrorCenter.swift:PresentedError`: the error on screen: `id` (new per report), `error`,
  `message`.
- `lily/Core/Errors/ErrorCenter.swift:ErrorCenter`: `@Observable`, main-actor. It is built with a logger, an
  optional `autoDismissDelay` (default `AppConfig.ErrorPopup.autoDismissDelay`) and an optional `ScreenReading`.
  - `lily/Core/Errors/ErrorCenter.swift:ErrorCenter.current`: the error shown, or `nil`.
  - `lily/Core/Errors/ErrorCenter.swift:ErrorCenter.report(_:)`: shows an `AppError`, or any error after
    `wrapping(_:)`.
  - `lily/Core/Errors/ErrorCenter.swift:ErrorCenter.dismiss(_:)`: clears the popup.
  - `lily/Core/Errors/ErrorCenter.swift:ErrorCenter.autoDismissDelay(for:)`: how long one message stays.
  - `lily/Core/Errors/ErrorCenter.swift:ErrorCenter.beginPresenting(_:)`,
    `lily/Core/Errors/ErrorCenter.swift:ErrorCenter.endPresenting(_:)`,
    `lily/Core/Errors/ErrorCenter.swift:ErrorCenter.isTopPresenter(_:)`: the popup mounts on screen and which one
    draws.
  - `lily/Core/Errors/ErrorCenter.swift:ErrorCenter.speaksErrors`: whether a screen reader is told each error.

## Invariants

### The mapper

- `message(for:)` is an exhaustive `switch` over `AppError` with no `default`: a new case does not compile until
  it is routed to an area function (`lily/Core/Errors/ErrorMessageMapper.swift:ErrorMessageMapper.message(for:)`).
- Every area function's `switch` ends in a `default` that hands the error to the next function of its chain or
  returns `unknownMessage`, so no path traps (`lily/Core/Errors/ErrorMessageMapper.swift:unknownMessage`).
- The chains, each ending in `unknownMessage`:
  - auth, then recovery, then transport (`lily/Core/Errors/ErrorMessageMapper+Recovery.swift:recoveryMessage(for:)`);
  - event, then host, then event invite (`lily/Core/Errors/ErrorMessageMapper+Events.swift:hostMessage(for:)`);
  - group, then group write, then invite (`lily/Core/Errors/ErrorMessageMapper+Groups.swift:groupMessage(for:)`);
  - chat, then polls and pins (`lily/Core/Errors/ErrorMessageMapper+Chat.swift:chatMessage(for:)`,
    `lily/Core/Errors/ErrorMessageMapper+Polls.swift:pollAndPinMessage(for:)`);
  - attachments (`lily/Core/Errors/ErrorMessageMapper+Chat.swift:attachmentMessage(for:)`);
  - moderation (`lily/Core/Errors/ErrorMessageMapper+Groups.swift:moderationMessage(for:)`);
  - people, then group chats, then account deletion, then Premium, then photos, then the host's removal, then the
    overtaken writes (`lily/Core/Errors/ErrorMessageMapper+People.swift:peopleMessage(for:)`,
    `lily/Core/Errors/ErrorMessageMapper+GroupChats.swift:groupChatMessage(for:)`,
    `lily/Core/Errors/ErrorMessageMapper+Profile.swift:accountMessage(for:)`,
    `lily/Core/Errors/ErrorMessageMapper+Premium.swift:premiumMessage(for:)`,
    `lily/Core/Errors/ErrorMessageMapper+Photos.swift:photoMessage(for:)`,
    `lily/Core/Errors/ErrorMessageMapper+Events.swift:eventRemovalMessage(for:)`,
    `lily/Core/Errors/ErrorMessageMapper+Overtaken.swift:overtakenMessage(for:)`);
  - tournament, then entry, then match, then tournament invite, then removal, then the room
    (`lily/Core/Errors/ErrorMessageMapper+Tournaments.swift:tournamentMessage(for:)`,
    `lily/Core/Errors/ErrorMessageMapper+TournamentRooms.swift:tournamentRoomMessage(for:)`);
  - coach, then booking request, then booking action, then the coach's own side, then what changed under the
    caller, then a session's new time and notes, then packs
    (`lily/Core/Errors/ErrorMessageMapper+Coaches.swift:coachMessage(for:)`).
- The copy of `RecoveryFailure`, `PremiumFailure` and `PhotoFailure` is an exhaustive `switch` over the failure: a
  new failure does not compile until it has copy (`lily/Core/Errors/ErrorMessageMapper+Photos.swift:PhotoFailure`,
  `lily/Core/Errors/ErrorMessageMapper+Premium.swift:PremiumFailure`,
  `lily/Core/Errors/ErrorMessageMapper+Recovery.swift:RecoveryFailure`).
- A chain exists to keep each `switch` under SwiftLint's cyclomatic complexity limit: a function at the limit takes
  no new case, a new link takes it.
- Every `ErrorMessageMapper+Area.swift` file is a `nonisolated extension ErrorMessageMapper`; `AppError`,
  `ErrorMessage`, the mapper and the failure enums are `nonisolated`, so copy is read from any isolation.
- Every title and body is read through `localized(_:)`; the mapper is pure (`localized(_:)`, `AppConfig` and
  `AppBranding` reads only).
- A number named in copy comes from `AppConfig`, never a literal: `Events.maxHostedUpcoming`,
  `Groups.maxMemberships`, `Moderation.supportEmail`, `People.maxConversations`, `GroupChats.maxChats`,
  `Tournaments.maxOrganizedOpen`, `Tournaments.maxPerUser`, `Chat.Attachments.videoMaxDurationSeconds`,
  `Coaches.maxPendingPerBooker`, `Coaches.pendingPacksLimit`, `Coaches.reviewWindow`.
- The attachment-too-large body names the caps the error carries (`AttachmentCaps`), so the copy agrees with what
  the room refuses (`lily/Core/Errors/ErrorMessageMapper+Chat.swift:attachmentCapsBody`).
- `.rateLimited` with no wait, or one up to `AppConfig.API.longRetryAfter`, reads as a moment's throttle; a longer
  wait reads as an allowance used up and names the wait through `AppBranding.Waits.tryAgain(after:)`
  (`lily/Core/Errors/ErrorMessageMapper.swift:rateLimitedMessage(retryAfter:)`).
- `.tryAgain` and `.createIdReused` share one copy that names no domain
  (`lily/Core/Errors/ErrorMessageMapper.swift:eventMessage(for:)`).
- `.contentRejected` is a name the service keeps for itself, a name that shows nothing, or a link in a name or
  a description; no text is refused for its words and a message is held to no content rule. Its copy states
  those two rules (no links in names and descriptions, a few names reserved) and never speaks of words or of
  rephrasing (`lily/Core/Errors/AppError.swift:contentRejected`,
  `lily/Core/Errors/ErrorMessageMapper+Groups.swift:groupWriteMessage(for:)`).
- `.tryAgainLater` and `.startMovesSpent` name their wait through `AppBranding.Waits.tryAgain(after:)`
  (`lily/Core/Errors/ErrorMessageMapper+Chat.swift:chatMessage(for:)`,
  `lily/Core/Errors/ErrorMessageMapper+Events.swift:startMovesSpentMessage(retryAfter:)`).
- No backend code maps to `eventRemoval`, `tournamentRemoval` or `tournamentRoom`: the repositories restate codes
  that speak of a group on their own routes, and the copy speaks of the game, the tournament, the team or the
  tournament's chat (`lily/Core/Errors/TournamentRemovalFailure.swift:TournamentRemovalFailure`,
  `lily/Core/Errors/TournamentRoomFailure.swift:TournamentRoomFailure`).
- Copy that one answer gives for two causes is true of both. A return refused as `removedFromChat` names nobody
  as the remover (the organiser or an operator took the caller out), and `removalNotOrganizers` says that only
  a removal the organiser made is theirs to take back
  (`lily/Core/Errors/ErrorMessageMapper+TournamentRooms.swift:tournamentRoomMessage(for:)`). `accountDisabled`
  says that the account was suspended or is being deleted and names `Moderation.supportEmail` for an appeal
  (`lily/Core/Errors/ErrorMessageMapper+Recovery.swift:accountDisabledBody`). `eventInviteLimit` says that the
  event has invited as many people as it can or is not taking new people at the moment, the second being a
  game withheld while its host is suspended
  (`lily/Core/Errors/ErrorMessageMapper+Events.swift:eventInviteMessage(for:)`).

### The error's helpers

- `wrapping(_:)` in order: an `AppError` unchanged, any `URLError` as `.network`, anything else as `.unknown`; it
  filters no cancellation (`lily/Core/Errors/AppError+Wrapping.swift:wrapping(_:)`).
- A cancellation is `Task.isCancelled`, a `CancellationError` or a `URLError` with code `.cancelled`; the paths
  into the popup ask it before they report (`lily/Core/Errors/AppError+Wrapping.swift:isCancellation(_:)`).
- `asksForAnotherTry` is true for `.tryAgain` and `.tryAgainLater` alone
  (`lily/Core/Errors/AppError+Wrapping.swift:asksForAnotherTry`).
- `isRefusalOfAnyWrite` is true for every `.rateLimited` and for `.contentRejected`, nothing else; such a refusal
  logs at warning (`lily/Core/Errors/AppError+Wrapping.swift:isRefusalOfAnyWrite`).
- A photo's expected refusals are a rate limit and the failures `tooLarge`, `notAPicture`, `disabled`,
  `limitReached` and `gone`; anything else is a fault (`lily/Core/Errors/PhotoFailure.swift:isExpected(_:)`).

### The centre

- Each `report` replaces `current` with a `PresentedError` of a new `id`, so an identical error animates again
  (`lily/Core/Errors/ErrorCenter.swift:ErrorCenter.report(_:)`).
- Each `report` logs one info line under `.ui`, "Presenting error: <error>", and nothing at error level; tests
  pin the line by count and fragment (`lily/Core/Errors/ErrorCenter.swift:ErrorCenter.report(_:)`).
- Each `report` announces `ErrorMessage.spoken` once to the screen reader the centre holds
  (`lily/Core/Errors/ErrorCenter.swift:ErrorCenter.report(_:)`).
- `dismiss(_:)` with an id that is not the current error's changes nothing; with no id it clears whatever is shown
  (`lily/Core/Errors/ErrorCenter.swift:ErrorCenter.dismiss(_:)`).
- `beginPresenting` removes the presenter and appends it, so each stands once and the latest is last; only the last
  presenter draws (`lily/Core/Errors/ErrorCenter.swift:ErrorCenter.isTopPresenter(_:)`).
- A popup stays for the configured delay or for the time its words take at
  `AppConfig.ErrorPopup.readingWordsPerSecond`, whichever is longer, the reading time capped at
  `AppConfig.ErrorPopup.longestAutoDismissDelay` (`lily/Core/Errors/ErrorCenter.swift:ErrorCenter.autoDismissDelay(for:)`).
- A popup has no delay (it stays until dismissed) while the centre's `autoDismissDelay` is `nil` (`-hold-popups`)
  or a screen reader is running (`lily/Core/Errors/ErrorCenter.swift:ErrorCenter.autoDismissDelay(for:)`).
- A word is a run between white space that holds a letter or a digit
  (`lily/Core/Errors/ErrorMessageMapper.swift:ErrorMessage.wordCount`).

## Side Effects

- Logs: one info line under `.ui` per `report` (`lily/Core/Errors/ErrorCenter.swift:ErrorCenter.report(_:)`).
- Accessibility: one announcement per `report` through `ScreenReading.announce`.
- Observable state: `current` (report, dismiss) and `presenters` (begin and end presenting).
- `isCancellation(_:)` reads the calling task's `Task.isCancelled`.
- No network, disk, notification, navigation, task, timer or sleep anywhere in the directory.

## Verification

- `./scripts/ci.sh unit`, the suites under `lilyTests/Errors/`:
  - `AppErrorCases.swift`: every `AppError` case listed once (`everyCaseIsListedOnce`), the list the other suites
    run over;
  - `ErrorHandlingTests.swift`: every error has copy, the titles of each family, `wrapping(_:)`, and the centre
    (the log line, a fresh identity per report, a stale dismiss, the presenters' order);
  - `BackendErrorCodeTests.swift`: every backend code has its case and its own copy;
  - `RateLimitCopyTests.swift`: the two readings of a rate limit, the held send, the expected refusals;
  - `ErrorPopupDelayTests.swift`: how long a message stays, in every language, and the word count;
  - `ErrorPopupSpeechTests.swift`: the announcement, and a popup held while a screen reader runs.
- Elsewhere: `lilyTests/Networking/WriteGateTests.swift` and `lilyTests/Networking/HourLongWaitTests.swift`
  (`isRefusalOfAnyWrite`, `PhotoFailure.isExpected`), `lilyTests/Coaches/PackRefusalCopyTests.swift` (the packs'
  copy), `lilyTests/Tournaments/RemoteTournamentRoomTests.swift` (the room's failures restated by the repository),
  `lilyTests/Auth/DisabledAccountTests.swift` (the switched-off account's copy).
- `./scripts/l10n-check.py` (in `./scripts/ci.sh lint`) requires every literal the mapper reads to be a key of the
  catalog in every language.
- The popup as drawn is `lily/Core/UI/Components/ErrorPopup.swift`'s; `lilyUITests/LilyStateTests.swift` shows one
  after a failed Explore load.
