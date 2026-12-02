# Errors

Source: `lily/Core/Errors/`

## Overview

The app's single typed failure and the one funnel that shows it. `AppError` is the `nonisolated`, `Equatable`, `Sendable`
enum every repository and service throws (111 cases), with `wrapping(_:)` to normalise any thrown error and
`isCancellation(_:)` to tell a caller leaving mid-request from a fault. `ErrorMessageMapper` turns every case into a
localized `ErrorMessage` through one exhaustive switch that routes to per-area `nonisolated extension` files, each
chaining to the next and ending in `unknownMessage`. `ErrorCenter`, an `@Observable` main-actor class mounted once on
the root, holds the error on screen, logs what the user was shown and tracks popup presenters so only the topmost mount
draws.

## Interface

- `AppError` (`lily/Core/Errors/AppError.swift:AppError`): `nonisolated enum: Error, Equatable, Sendable`, one flat case list:
  - auth: `authFailed(provider: AuthProvider.Kind)`, `providerUnavailable(provider: AuthProvider.Kind)`,
    `invalidCredentials`, `emailTaken`, `emailNotConfirmed`, `invalidConfirmationCode`, `tooManyAttempts`, `sessionExpired`;
  - transport: `rateLimited(retryAfter: TimeInterval?)`, `requestTooLarge` (a 413 `REQUEST_TOO_LARGE`: the app's own
    drift, repeating cannot help), `network`;
  - events: `eventsUnavailable`, `eventNotFound`, `eventFull`, `alreadyJoined`, `notAParticipant`, `hostCannotLeave`,
    `tryAgain`, `participationFailed`, `eventCreationFailed`, `placeNotFound` (client-side, 2026-11-05: the typed place
    could not be geocoded into a spot; raised before the create goes out), `createIdReused` (a `*_ID_REUSED` on any create: the
    earlier create landed and `CreateFlow` updates it), `notHost`, `capacityTooLow`, `eventUpdateFailed`; the event-invite refusals (2026-11-15):
    `inviteeAlreadyJoined`, `cannotInviteToEvent`, `eventStarted` (`EVENT_STARTED`: invites only before the start)
    and `eventInviteLimit` (the shared `INVITE_LIMIT`, remapped by the event invite repository), plus
    `eventChatUnavailable` (the event's room missing from the backend, pre-backfill: the detail's chat opener remaps
    the room fetch's `.groupNotFound`, so an event screen never pops group copy);
  - groups and invites: `groupsUnavailable`, `groupNotFound`, `groupFull`, `notAMember`, `bannedFromGroup`, `memberBanned`,
    `ownerCannotLeave`, `insufficientRole`, `membershipLimitReached`, `groupCreationFailed`, `groupActionFailed`,
    `contentRejected`, `inviteExpired`, `inviteUnavailable`, `inboxUnavailable`, `inviteActionFailed`, `inviteNotPending`,
    `alreadyMember`, `cannotInvite`;
  - chat, attachments, polls and pins: `chatUnavailable`, `messageSendFailed`, `messageNotFound`, `replyTargetNotFound`,
    `attachmentNotFound`, `attachmentTooLarge(caps: AttachmentCaps)`, `attachmentTypeNotAllowed`, `attachmentsDisabled`,
    `attachmentUploadFailed`, `attachmentUnavailable`, `pollsNotAllowed`, `notAPoll`, `pollAnonymous`, `voteFailed`,
    `notPinnable`, `tooManyPins`, `pinFailed`;
  - moderation and people: `reportFailed`, `blockLimitReached`, `userNotFound`, `accountSuspended`, `termsRequired`
    (a tolerant decode of the `TERMS_REQUIRED` refusal laurel retired 2026-11-08; its copy is transitional — "The
    terms of use changed" / the shared retry body — never an acceptance prompt),
    `feedbackFailed`, `profileUnavailable`, `profileUpdateFailed`, `aboutUpdateFailed`, `interestsUpdateFailed`
    (2026-12-01: saving the caller's interests failed without a code of its own; the choice stays for a repeat),
    `conversationFailed`, `conversationLimit`, `deletionPlanUnavailable` (the deletion-plan preview failed without a code of its own) and
    `accountDeletionFailed` (`DELETE /api/me` failed before the job was claimed; a 401 instead means it landed,
    `DeletionSettle`);
  - group chats (2026-12-01): `groupChatCreationFailed` (a create failed without a code of its own, an id someone
    else owns included), `groupChatUpdateFailed` (adding people or renaming failed without a code of its own),
    `groupChatPeopleUnavailable` (the people a chat may take could not be loaded), `groupChatLimit`
    (`GROUP_CHAT_LIMIT`: the caller owns `AppConfig.GroupChats.maxChats` group chats already) and `groupChatFull`
    (`GROUP_FULL` on a chat's add or a join by link, restated by `AppError.inAGroupChat(fallback:)` in
    `lily/Features/GroupChats/Implementations` so the popup speaks of the chat and its size, not of a group);
  - invite links (2026-12-02): `inviteLinkNotFound` (`INVITE_LINK_NOT_FOUND`: the link was reset, never issued, or
    its chat is gone, one answer for all) and `inviteLinkUnavailable` (reading a chat's link, previewing one or
    joining by one failed without a code of its own);
  - tournaments: `tournamentsUnavailable`, `tournamentNotFound`, `tournamentCreationFailed`, `tournamentUpdateFailed`,
    `tournamentActionFailed`, `registrationClosed`, `tournamentFull`, `alreadyEntered`, `teamFull`, `entryNotFound`,
    `notOrganizer`, `tournamentLocked`, `notEnoughEntries`, `notInMatch`, `matchNotReady`, `matchNotFound`,
    `drawNotAllowed`, `tournamentLimit`, `tournamentMembershipLimit` (open tournaments only: in registration or in
    progress), `inviteeAlreadyEntered`, `cannotInviteToTournament`, `tournamentInviteLimit` (`INVITE_LIMIT` on an invite:
    the tournament has invited `tournaments.max-invited` distinct people) and `tournamentChatUnavailable` (the
    tournament's room missing from the backend: the same chat-opener remap as the event's);
  - and `unknown`.
- `AppError.wrapping(_ error: any Error) -> AppError`, `AppError.isCancellation(_ error: any Error) -> Bool`
  (`lily/Core/Errors/AppError.swift:wrapping`, `isCancellation`).
- `ErrorMessage` (`lily/Core/Errors/ErrorMessageMapper.swift:ErrorMessage`): `nonisolated struct: Equatable, Sendable`;
  `title`, `body`.
- `ErrorMessageMapper` (`lily/Core/Errors/ErrorMessageMapper.swift:ErrorMessageMapper`): `nonisolated enum`;
  `static message(for: AppError) -> ErrorMessage`; `static var unknownMessage`; private `authMessage(for:)` and
  `eventMessage(for:)` in the main file. Per-area `nonisolated extension`s: `hostMessage(for:)`
  (`ErrorMessageMapper+Events.swift`, chaining to the private `eventInviteMessage(for:)`, the event-invite refusals;
  2026-11-15); `groupMessage(for:)` and `moderationMessage(for:)` (`+Groups.swift`, private
  `groupWriteMessage`, `inviteMessage`, `membershipLimitMessage`, `accountSuspendedMessage`); `chatMessage(for:)` and
  `attachmentMessage(for:)` (`+Chat.swift`, private `attachmentCapsBody(_:)`); `pollAndPinMessage(for:)` (`+Polls.swift`);
  `peopleMessage(for:)` (`+People.swift`, chaining to `groupChatMessage(for:)` in `+GroupChats.swift` for the five
  group chat cases and the two invite link cases (2026-12-02), with a private `groupChatLimitMessage`, 2026-12-01, which chains on to `accountMessage(for:)` in
  `+Profile.swift` for the delete-account cases); `tournamentMessage(for:)` (`+Tournaments.swift`, its own arm of `message(for:)`, private `entryMessage`,
  `matchMessage`, `tournamentInviteMessage`, `tournamentLimitMessage`, `tournamentMembershipLimitMessage`); private
  `transportMessage(for:)` in `ErrorMessageMapper.swift` for `.network`, `.rateLimited` and `.requestTooLarge`.
- `PresentedError` (`lily/Core/Errors/ErrorCenter.swift:PresentedError`): `struct: Identifiable, Equatable` (main-actor);
  `id: UUID`, `error: AppError`, `message: ErrorMessage`.
- `ErrorCenter` (`lily/Core/Errors/ErrorCenter.swift:ErrorCenter`): `@Observable final class`;
  `init(logger: any Logging, autoDismissDelay: Duration? = AppConfig.ErrorPopup.autoDismissDelay)`;
  `private(set) var current: PresentedError?`, `private(set) var presenters: [UUID]`, `let autoDismissDelay: Duration?`;
  `report(_: AppError)`, `report(_: any Error)`, `dismiss(_ id: PresentedError.ID? = nil)`,
  `beginPresenting(_: UUID)`, `endPresenting(_: UUID)`, `isTopPresenter(_: UUID) -> Bool`.

## Invariants

- `message(for:)` is an exhaustive `switch` over all 111 cases with no `default`, so a new `AppError` case that is not
  routed is a compile error; `.network`, `.rateLimited` and `.requestTooLarge` go to `transportMessage(for:)` (the
  `retryAfter` value is not used in the copy; `.requestTooLarge` reads "Couldn't send that / It's larger than the server
  accepts."), every other case goes to an area function (`ErrorMessageMapper.swift:message(for:)`).
- Every area switch ends in a `default` that chains or returns `unknownMessage`, so no path traps:
  `eventMessage -> hostMessage -> eventInviteMessage` (`.eventStarted`, `.inviteeAlreadyJoined`,
  `.cannotInviteToEvent`, `.eventInviteLimit`; 2026-11-15; `hostMessage` also answers `.eventChatUnavailable` —
  "Chat unavailable" over "The chat isn't available for this event."), `groupMessage -> groupWriteMessage -> inviteMessage`, `chatMessage -> pollAndPinMessage`,
  `peopleMessage -> groupChatMessage -> accountMessage` (`peopleMessage` itself answers the profile saves,
  `.interestsUpdateFailed` among them since 2026-12-01: "Couldn't save your interests" over "Please try again in a
  moment."; 2026-12-01: the group chat cases ride the people arm of
  `message(for:)`, because one more arm broke SwiftLint's complexity limit; `groupChatMessage` answers "Couldn't
  create the chat", "Couldn't update the chat" and "Couldn't load people", each over "Please try again in a
  moment.", `.groupChatLimit` as "Too many group chats / You can own at most 100 group chats. Delete one to start
  another." and `.groupChatFull` as "This chat is full" over `AppBranding.GroupChats.hint(for: .tooManyPeople)`, "A
  chat holds at most 50 people"; `accountMessage` answers "Couldn't check your account" / "Couldn't delete your
  account", both over
  "Please try again in a moment."; the flow's settled outcomes — 401, `USER_NOT_FOUND` — never reach copy,
  `DeletionSettle` lands them), `tournamentMessage -> entryMessage -> matchMessage -> tournamentInviteMessage` (which also answers
  `.tournamentInviteLimit`: "Can't invite more people / This tournament has invited as many people as it can.";
  `tournamentMessage` itself answers `.tournamentChatUnavailable` — "Chat unavailable" over "The chat isn't available
  for this tournament."); `.createIdReused`
  shares `.tryAgain`'s copy in `eventMessage` (`CreateFlow` settles it before any popup); `authMessage`,
  `attachmentMessage` and `moderationMessage` fall straight to `unknownMessage` (`ErrorMessageMapper*.swift`).
- Every title and body is read through `localized(_:)` (`lily/Core/Localization/Localized.swift`); the limits in the copy
  come from `AppConfig` (`Groups.maxMemberships`, `Moderation.supportEmail`, `People.maxConversations`,
  `GroupChats.maxChats` and, through the shared hint, `GroupChats.memberRange`,
  `Tournaments.maxOrganizedOpen`, `Tournaments.maxPerUser`, `Chat.Attachments.videoMaxDurationSeconds`); the
  attachment-too-large body is computed from the `AttachmentCaps` carried in the error, bytes to MiB (1024 x 1024) by integer division
  (`ErrorMessageMapper+Chat.swift:attachmentCapsBody`).
- `wrapping` in order: an `AppError` unchanged; any `URLError` to `.network`; anything else (a `CancellationError`
  included) to `.unknown` (`AppError.swift:wrapping`). `isCancellation` is true when the current task is cancelled,
  the error is a `CancellationError`, or a `URLError` with code `.cancelled`; such errors are never shown
  (`AppError.swift:isCancellation`): every path into the mapper filters a cancellation first through it (the view
  models and stores before they report; `WriteGate`, `CreateFlow`, `LostAnswer` and `StoreLoader` for what runs through
  them; `SessionController.report(_:during:fallback:)` tests `CancellationError` itself), and the two funnels
  `ErrorCenter.report(_: any Error)` wraps without a check of its own, relying on
  its callers (`ErrorCenter.swift:report`).
- `ErrorCenter.report` filters, de-duplicates and queues nothing: each call replaces `current` with a
  `PresentedError` carrying a fresh `UUID`, so an identical error re-animates; `report(_: any Error)` goes through
  `AppError.wrapping` first. `dismiss(nil)` always clears `current`; `dismiss(id)` only when it is the current one
  (`ErrorCenter.swift:report`, `dismiss`).
- `beginPresenting` removes then appends the presenter, so each appears once and the latest is last;
  `isTopPresenter` is true only for `presenters.last`, so an error raised while a sheet is up shows once, above the sheet
  (`ErrorCenter.swift:beginPresenting`, `isTopPresenter`).
- `autoDismissDelay` is only stored: `nil` keeps the popup up until dismissed (`-hold-popups`); the view schedules the
  dismissal, nothing in this directory does (`ErrorCenter.swift:autoDismissDelay`).
- `AppError`, `ErrorMessage` and `ErrorMessageMapper` are `nonisolated`, and all eight per-area files are
  `nonisolated extension ErrorMessageMapper`, so copy can be read from any isolation; `PresentedError` and `ErrorCenter`
  are main-actor. The main switch has ten arms: nine area functions (`authMessage`, `transportMessage` and
  `eventMessage` in the root file, the other six in the `+Area` files; `groupChatMessage` in `+GroupChats.swift` and
  `accountMessage` in `+Profile.swift` are chained from `peopleMessage`, not arms) plus `.unknown`; the chained files keep each
  area switch under SwiftLint's complexity limit.
- Invite link copy (2026-12-02): `.inviteLinkNotFound` reads `AppBranding.GroupChats.InviteLink.deadTitle` over
  `deadMessage` ("This invite link no longer works" / "Ask someone in the chat for a new one."), the same words the
  join sheet's dead state draws; `.inviteLinkUnavailable` reads "Invite link unavailable" over "Please try again in
  a moment."; `.groupChatFull`'s title is `AppBranding.GroupChats.chatFull`, shared with the join sheet's standing
  [`lily/Core/Errors/ErrorMessageMapper+GroupChats.swift:ErrorMessageMapper.groupChatMessage(for:)`].

## Side Effects

- `ErrorCenter.report` logs `"Presenting error: <error>"` at info under `.ui` on every call: the fault itself is logged
  where it happened, this line records what the user was shown (`ErrorCenter.swift:report`).
- Observable mutations: `current` (report, dismiss) and `presenters` (begin/endPresenting) (`ErrorCenter.swift`).
- No `Task`, `Timer` or sleep anywhere in the directory. The mapper is pure: `localized(_:)` and `AppConfig` reads only.
- `AppError.isCancellation` reads the calling task's `Task.isCancelled` (`AppError.swift:isCancellation`).

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the suites live under `lilyTests/Errors`; the group chat
  copy and its limits are also pinned by
  `lilyTests/GroupChats/RemoteGroupChatRepositoryTests.theNewErrorsNameTheChatAndItsLimits`, the invite link copy by
  `RemoteGroupChatInviteLinkTests.theLinkErrorsSayWhatHappenedToTheLink`).
