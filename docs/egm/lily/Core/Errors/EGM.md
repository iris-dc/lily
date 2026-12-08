# Errors

Source: `lily/Core/Errors/`

## Overview

The app's single typed failure and the one funnel that shows it. `AppError` is the `nonisolated`, `Equatable`, `Sendable`
enum every repository and service throws (134 cases since 2026-12-08; 133 since 2026-12-07, 131 before), with
`wrapping(_:)` to normalise
any thrown error and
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
  - coaches (2026-12-06): `coachesUnavailable`, `coachNotFound`, `offerNotFound`, `cannotBookSelf`,
    `slotUnavailable`, `bookingLimit`, `bookingAlreadyRequested` (`BOOKING_ID_REUSED`: an earlier request under the
    same client id stands with other details), `bookingRequestFailed`, `bookingsUnavailable`, `bookingNotFound`,
    `bookingNotPending`, `bookingStarted`, `bookingNotActive`, `notYourBooking` (`FORBIDDEN` on a booking route,
    remapped by `RemoteBookingRepository`), `bookingActionFailed`, `reviewNotAllowed`, `reviewFailed`,
    `coachUpdateFailed`, `scheduleUnavailable` and `availabilityUpdateFailed`; and, since 2026-12-07 (slice Y5),
    `offerChanged` (`OFFER_CHANGED`: the coach changed the offer's length or price after the caller saw it;
    nothing was booked) and `reviewNotFound` (`REVIEW_NOT_FOUND`: the review is gone, deleted by an operator; what
    a report of it is answered); and, since 2026-12-08, `displayNameRequired` (`DISPLAY_NAME_REQUIRED`: the
    caller's coach was not saved because the account has no display name of its own yet; a coach is listed
    under a name, never under the backend's default), declared beside `coachUpdateFailed`, with its copy on the
    people arm beside the name's own save. It is the one refusal the own-coach store's writes expect, logged
    at warning (`lily/Features/Coaches/State/MyCoachStore.swift:writeGate`). Which of the coaches cases are
    refusals a booking's own state or the caller's standing earns
    (logged at warning by `WriteGate` and `CreateFlow`, `.rateLimited` among them) and which mean the screen held
    an older booking is told by `AppError.isBookingRefusal` and `saysTheBookingMoved`, declared beside their one
    caller, not in this directory (`lily/Features/Coaches/Implementations/BookingWriter.swift:isBookingRefusal`,
    `saysTheBookingMoved`);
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
  `matchMessage`, `tournamentInviteMessage`, `tournamentLimitMessage`, `tournamentMembershipLimitMessage`);
  `coachMessage(for:)` (`+Coaches.swift`, 2026-12-06, its own arm, private `bookingRequestMessage`,
  `bookingActionMessage`, `coachingMessage`, `bookingLimitMessage`, `bookingAlreadyRequestedMessage`,
  `reviewNotAllowedMessage` and, since 2026-12-07, `staleMessage(for:)`, what changed under the caller); private
  `transportMessage(for:)` in `ErrorMessageMapper.swift` for `.network`, `.rateLimited`, `.requestTooLarge` and,
  since 2026-12-06, `.unknown`, which takes its `default`.
- `PresentedError` (`lily/Core/Errors/ErrorCenter.swift:PresentedError`): `struct: Identifiable, Equatable` (main-actor);
  `id: UUID`, `error: AppError`, `message: ErrorMessage`.
- `ErrorCenter` (`lily/Core/Errors/ErrorCenter.swift:ErrorCenter`): `@Observable final class`;
  `init(logger: any Logging, autoDismissDelay: Duration? = AppConfig.ErrorPopup.autoDismissDelay)`;
  `private(set) var current: PresentedError?`, `private(set) var presenters: [UUID]`, `let autoDismissDelay: Duration?`;
  `report(_: AppError)`, `report(_: any Error)`, `dismiss(_ id: PresentedError.ID? = nil)`,
  `beginPresenting(_: UUID)`, `endPresenting(_: UUID)`, `isTopPresenter(_: UUID) -> Bool`.

## Invariants

- `message(for:)` is an exhaustive `switch` over all 134 cases with no `default`, so a new `AppError` case that is not
  routed is a compile error; `.network`, `.rateLimited`, `.requestTooLarge` and `.unknown` go to `transportMessage(for:)`
  (`.requestTooLarge` reads "Couldn't send that / It's larger than the server
  accepts."), every other case goes to an area function (`ErrorMessageMapper.swift:message(for:)`).
- `.rateLimited`'s title is "Slow down a moment" whatever the wait. Its body follows the `retryAfter` it carries
  (2026-12-07, slice Y5; before, the value was not used in the copy): a wait longer than
  `AppConfig.API.longRetryAfter` (60 s) reads "Too many requests. Try again later.", a shorter one or none reads
  "Too many requests. Try again in a few seconds."; the comparison is strict, and the number itself is never
  shown. The long form is for a cap counted over a day, such as a day's booking requests
  (`AppConfig.Coaches.maxRequestsPerDay`), whose `Retry-After` is hours
  (`ErrorMessageMapper.swift:transportMessage(for:)`, `lily/Config/AppConfig.swift:longRetryAfter`).
- Every area switch ends in a `default` that chains or returns `unknownMessage`, so no path traps:
  `eventMessage -> hostMessage -> eventInviteMessage` (`.eventStarted`, `.inviteeAlreadyJoined`,
  `.cannotInviteToEvent`, `.eventInviteLimit`; 2026-11-15; `hostMessage` also answers `.eventChatUnavailable` —
  "Chat unavailable" over "The chat isn't available for this event."), `groupMessage -> groupWriteMessage -> inviteMessage`, `chatMessage -> pollAndPinMessage`,
  `peopleMessage -> groupChatMessage -> accountMessage` (`peopleMessage` itself answers the profile saves,
  `.interestsUpdateFailed` among them since 2026-12-01: "Couldn't save your interests" over "Please try again in a
  moment.", and, since 2026-12-08, `.displayNameRequired`, which `message(for:)` routes to the people arm: "Your
  name is missing" over "Coaches are listed under their name. Add yours and save again."; 2026-12-01: the group
  chat cases ride the people arm of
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
  for this tournament."), `coachMessage -> bookingRequestMessage -> bookingActionMessage -> coachingMessage ->
  staleMessage`
  (2026-12-06; `.bookingLimit` names `AppConfig.Coaches.maxPendingPerBooker`, `.reviewNotAllowed` the review
  window in days, `.bookingAlreadyRequested` says the earlier request went through and where to find it; the
  fifth switch, `staleMessage`, since 2026-12-07 (slice Y5): `.offerChanged` reads "This offer has changed" over
  "The coach changed its length or price. Check it and ask again.", `.reviewNotFound` "Review not found" over
  "This review is no longer available.", and its `default` is the chain's `unknownMessage`, which was
  `coachingMessage`'s before; both cases ride the coaches arm of `message(for:)`, so the main switch keeps its
  ten arms);
  `.createIdReused`
  shares `.tryAgain`'s copy in `eventMessage` (`CreateFlow` settles it before any popup); `authMessage`,
  `attachmentMessage` and `moderationMessage` fall straight to `unknownMessage` (`ErrorMessageMapper*.swift`).
- Every title and body is read through `localized(_:)` (`lily/Core/Localization/Localized.swift`); the limits in the copy
  come from `AppConfig` (`Groups.maxMemberships`, `Moderation.supportEmail`, `People.maxConversations`,
  `GroupChats.maxChats` and, through the shared hint, `GroupChats.memberRange`,
  `Tournaments.maxOrganizedOpen`, `Tournaments.maxPerUser`, `Chat.Attachments.videoMaxDurationSeconds`,
  `Coaches.maxPendingPerBooker`, `Coaches.reviewWindow`); the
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
- `AppError`, `ErrorMessage` and `ErrorMessageMapper` are `nonisolated`, and all nine per-area files are
  `nonisolated extension ErrorMessageMapper`, so copy can be read from any isolation; `PresentedError` and `ErrorCenter`
  are main-actor. The main switch has ten arms, each an area function (`authMessage`, `transportMessage` and
  `eventMessage` in the root file, the other seven in the `+Area` files; `groupChatMessage` in `+GroupChats.swift` and
  `accountMessage` in `+Profile.swift` are chained from `peopleMessage`, not arms); `.unknown` had an arm of its own
  until 2026-12-06, when the coaches arm took its place and it joined the transport arm; the chained files keep each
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
- The case list and its copy: `lilyTests/Errors/AppErrorCases.swift` lists every case once (`AppErrorCases.all`,
  with an exhaustive `listed(_:)` switch that fails to compile on a case left out, and
  `AppErrorCasesTests.everyCaseIsListedOnce`); `ErrorMessageMapperTests.everyErrorHasCopy`
  (`lilyTests/Errors/ErrorHandlingTests.swift`) runs over that list and fails for any case but `.unknown` that
  reads the generic copy, so the two cases of 2026-12-07 and the one of 2026-12-08 are held to copy of their
  own.
- The coaches copy of 2026-12-06: `CoachesConfigTests.bookingRefusalsHaveTheirOwnCopy` (the titles of the
  refusals, the limit and the review window in the bodies of `.bookingLimit` and `.reviewNotAllowed`, `.unknown`
  still the generic copy), `CoachesConfigTests.everyFallbackNamesItsRoute` (the eight fallbacks read eight
  different titles) and `CoachesConfigTests.bookingRefusalsAreExpectedAndFaultsAreNot` (`isBookingRefusal`,
  `saysTheBookingMoved`).
- The copy of 2026-12-07 (slice Y5): `lilyTests/Coaches/CoachesConfigTests.swift`,
  `CoachesConfigTests.anOfferThatChangedAndAReviewThatWentHaveTheirOwnCopy` (the title and body of
  `.offerChanged`, the title of `.reviewNotFound`, a `Retry-After` of 5400 s reading "Try again later." and one
  of 30 s "Try again in a few seconds."); `ErrorMessageMapperTests.rateLimitedHasItsOwnTitle` holds that a short
  wait and none read alike.
- The copy of 2026-12-08: `CoachesConfigTests.aSaveRefusedForWantOfANameHasItsOwnCodeAndCopy` (the sampled body
  of the 409 `DISPLAY_NAME_REQUIRED` maps to `.displayNameRequired` over the fallback `.coachUpdateFailed`, and
  reads the title and body above); `AppErrorCases.all` lists the case, and
  `BackendErrorCodeTests.everyCodeHasItsOwnCopy` (`lilyTests/Errors/BackendErrorCodeTests.swift`) holds its code
  to copy that is not the generic one.
