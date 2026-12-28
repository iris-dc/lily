> History, not a contract: the contract of `lily/Core/Errors` as it stood on 2026-12-26, an append-only history kept for its reasons and dates; superseded entries are NOT marked reliably.
> The present contract is `docs/egm/lily/Core/Errors/EGM.md`.

# Errors

Source: `lily/Core/Errors/`

## Overview

The app's single typed failure and the one funnel that shows it. `AppError` is the `nonisolated`, `Equatable`, `Sendable`
enum every repository and service throws (146 cases since 2026-12-12, Phase 4 of the coaches contact plan, session
packs; 137 since Phase 3 of that plan, earlier the same day; 134
since 2026-12-08, 133 since 2026-12-07, 131 before), with
`wrapping(_:)` to normalise
any thrown error and
`isCancellation(_:)` to tell a caller leaving mid-request from a fault. `ErrorMessageMapper` turns every case into a
localized `ErrorMessage` through one exhaustive switch that routes to per-area `nonisolated extension` files, each
chaining to the next and ending in `unknownMessage`. `ErrorCenter`, an `@Observable` main-actor class mounted once on
the root, holds the error on screen, logs what the user was shown and tracks popup presenters so only the topmost mount
draws.

Since 2026-12-12 (Phase 4 of the coaches round, session packs) `AppError` has nine more cases, one per backend
code a pack earns (seven), the fallback of a pack's writes and the other side's write on a pack, and
`ErrorMessageMapper+Coaches.swift` a seventh switch, `packMessage(for:)`, with their copy. All nine ride the
coaches arm of `message(for:)`, so the main switch keeps its nine arms. Nothing else in the directory changed.

Since 2026-12-19 (iskra Premium) `AppError` has 147 cases: one more, `premium(PremiumFailure)`, whose payload
(`PremiumFailure.swift`, new) tells Premium's six failures apart, with their copy in
`ErrorMessageMapper+Premium.swift` (new), reached at the end of the people arm's chain. `wrapping(_:)` and
`isCancellation(_:)` moved to `AppError+Wrapping.swift` (new), unchanged, the enum's file being at its length
limit.

Since 2026-12-22 (photos, `docs/notes/photos.md`) `AppError` has 148 cases: one more, `photo(PhotoFailure)`, whose
payload (`PhotoFailure.swift`, new) tells a photo's nine failures apart (eight until the same day's follow-up
added `gone`, a reported photo that is no longer shown), with their copy in
`ErrorMessageMapper+Photos.swift` (new), reached at the end of the people arm's chain after Premium's.

Since 2026-12-23 (the password reset, `docs/notes/auth-and-backend.md`, review findings LG1-01, XD-18 and LG1-04)
`AppError` has 149 cases: one more, `recovery(RecoveryFailure)`, whose payload (`RecoveryFailure.swift`, new) tells
apart the five things that go wrong on the way back into an account, with their copy in
`ErrorMessageMapper+Recovery.swift` (new), between the auth copy and the transport's.

## Interface

- `AppError` (`lily/Core/Errors/AppError.swift:AppError`): `nonisolated enum: Error, Equatable, Sendable`, one flat case list:
  - auth: `authFailed(provider: AuthProvider.Kind)`, `providerUnavailable(provider: AuthProvider.Kind)`,
    `invalidCredentials`, `emailTaken`, `emailNotConfirmed`, `invalidConfirmationCode`, `tooManyAttempts`, `sessionExpired`;
  - transport: `rateLimited(retryAfter: TimeInterval?)`, `requestTooLarge` (a 413 `REQUEST_TOO_LARGE`: the app's own
    drift, repeating cannot help), `network`;
  - events: `eventsUnavailable`, `eventNotFound`, `eventFull`, `alreadyJoined`, `notAParticipant`, `hostCannotLeave`,
    `tryAgain`, `participationFailed`, `eventCreationFailed`, `startMovesSpent(retryAfter:)` (2026-12-26: a 429 on an
    edit whose wait is a day's; it took the place of `placeNotFound`, removed with the forward geocode), `createIdReused` (a `*_ID_REUSED` on any create: the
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
    at warning (`lily/Features/Coaches/State/MyCoachStore.swift:writeGate`). Since 2026-12-12 (Phase 3: a
    session's new time and its notes) three more, declared between `bookingNotActive` and `notYourBooking`:
    `proposalExists` (`PROPOSAL_EXISTS`: a new time for a booking that has one waiting for its answer),
    `proposalNotFound` (`PROPOSAL_NOT_FOUND`: an answer to a proposed time that is no longer there: withdrawn,
    answered, passed, or replaced by another than the one the answer names) and `bookingNotEnded`
    (`BOOKING_NOT_ENDED`: notes for a session that has not ended yet). The same phase widened what four older
    cases stand for, in their doc comments: `slotUnavailable` is what a request and a proposed new time are
    both answered; `bookingStarted` is too late to answer, cancel or move; `bookingNotActive` answers a cancel,
    a new time, the answer to one, and notes for a booking that is not a confirmed session or whose booker's
    account is gone; `notYourBooking` also covers the coach alone writing notes and nobody answering their own
    proposal; `bookingActionFailed` is the fallback of every one of those writes
    (`lily/Core/Errors/AppError.swift:AppError`). Which of the coaches cases are
    refusals a booking's own state or the caller's standing earns
    (logged at warning by `WriteGate` and `CreateFlow`, `.rateLimited` among them) and which mean the screen held
    an older booking is told by `AppError.isBookingRefusal` and `saysTheBookingMoved`, declared beside their one
    caller, not in this directory (`lily/Features/Coaches/Implementations/BookingWriter.swift:isBookingRefusal`,
    `saysTheBookingMoved`). Since 2026-12-12 (Phase 4: session packs) nine more, declared after
    `availabilityUpdateFailed` and before `unknown`: `offerHasPacks` (`OFFER_HAS_PACKS`: a save that removes or
    re-times an offer a waiting or running pack names), `packNotFound` (`PACK_NOT_FOUND`: the pack is gone, or
    the caller is neither its coach nor the person who asked), `packNotPending` (`PACK_NOT_PENDING`: an answer
    to, or a withdrawal of, a request that is no longer waiting), `packNotActive` (`PACK_NOT_ACTIVE`: a close
    of, or a session from, a pack that is not approved or has ended), `packExhausted` (`PACK_EXHAUSTED`: a
    session from a pack whose sessions are all taken), `packIDReused` (`PACK_ID_REUSED`: the pack id sent again
    with other details; the earlier request stands), `tooManyPackRequests` (`TOO_MANY_PACK_REQUESTS`: the caller
    has `AppConfig.Coaches.pendingPacksLimit` requests waiting), `packActionFailed` (no code: the fallback of an
    answer to a request, its withdrawal and a close) and `notYourPack` (no code of its own: `FORBIDDEN` on a
    pack route, remapped by `lily/Features/Coaches/Implementations/RemotePackRepository.swift:asPackRoute`)
    (`lily/Core/Errors/AppError.swift:AppError`). Which of them a pack's writer expects and which mean the
    screen held an older pack is told by `AppError.isPackRefusal` and `saysThePackMoved`, declared beside their
    caller as the booking's pair is (`lily/Features/Coaches/Implementations/PackWriter.swift:isPackRefusal`,
    `saysThePackMoved`); the same phase added `.packNotFound`, `.packNotActive` and `.packExhausted` to
    `isBookingRefusal`, since a session asked for from a pack is refused on the bookings route;
  - and `unknown`.
- `AppError.wrapping(_ error: any Error) -> AppError`, `AppError.isCancellation(_ error: any Error) -> Bool`
  (`lily/Core/Errors/AppError+Wrapping.swift:wrapping`, `isCancellation`; since 2026-12-19 in a `nonisolated extension` of
  their own, `lily/Core/Errors/AppError+Wrapping.swift`, the enum's file being at its length limit).
- `AppError.premium(PremiumFailure)` (2026-12-19; `lily/Core/Errors/AppError.swift:premium`,
  `lily/Core/Errors/PremiumFailure.swift:PremiumFailure`): one case for all of Premium, the enum's 147th, told
  apart by its payload, a `nonisolated enum: Equatable, Sendable, CaseIterable` of six: `unavailable` (nothing
  to read or to sell, `PREMIUM_UNAVAILABLE`, or the store's subscriptions page that cannot open),
  `purchaseFailed` (the store refused the purchase), `activationFailed` (the purchase is paid and the backend
  has not taken it yet, after a purchase or a restore), `notVerified` (`PURCHASE_INVALID`), `notYours`
  (`PURCHASE_NOT_YOURS`) and `nothingToRestore` ("Restore purchases" found nothing the store account holds for
  this account; reported by `PaywallViewModel.restore()`, never thrown by a boundary). So the mapper's exhaustive
  switch names one case. Copy: `ErrorMessageMapper.premiumMessage(for:)`
  (`lily/Core/Errors/ErrorMessageMapper+Premium.swift`), chained from `accountMessage(for:)`'s default, so the
  chain is `peopleMessage -> groupChatMessage -> accountMessage -> premiumMessage`; `.premium` rides the people arm
  of `message(for:)`. `premiumMessage(for:)` unwraps the payload (anything else is the generic copy) and a
  private `message(for: PremiumFailure)` switches over the six with no `default`: a new failure does not compile
  until it has copy. `activationFailed` says the purchase went through and will be activated by itself;
  `purchaseFailed` that nothing was charged; `nothingToRestore` reads "Nothing to restore" over "This Apple
  account holds no Premium bought for this iskra account."; each of the six has a title of its own, and a
  purchase the caller closed is no error and never arrives.
- `AppError.photo(PhotoFailure)` (2026-12-22; `lily/Core/Errors/AppError.swift:photo`,
  `lily/Core/Errors/PhotoFailure.swift:PhotoFailure`): one case for a profile photo and a coach's photos, the
  enum's 148th, told apart by its payload, a `nonisolated enum: Equatable, Sendable, CaseIterable` of nine
  (eight until the same day's follow-up added `gone`):
  `disabled` (the backend runs without a place for photos, `PHOTOS_DISABLED`; `GET /api/me` says so too and the
  ways in hide), `tooLarge` (over its cap after the device prepared it, or the backend measured it so,
  `PHOTO_TOO_LARGE`), `notAPicture` (not a picture the device can read, or not one the backend takes,
  `PHOTO_NOT_ALLOWED`), `notFound` (the upload the write names is not in the bucket, `PHOTO_NOT_FOUND`: it
  expired or never arrived), `gone` (the photo a report names is no longer shown: `PHOTO_NOT_FOUND` answered to
  a report, which the moderation repository rethrows as this,
  [Groups Implementations](../../Features/Groups/Implementations/EGM.md); never the mapping of a code),
  `limitReached` (the coach holds as many photos as one may, `PHOTO_LIMIT_REACHED`),
  `uploadFailed` (the ticket, the upload itself or the write that names it failed for a reason without a code;
  another try asks for a new ticket), `updateFailed` (a removal or a change of order failed for a reason without
  a code) and `notAllAdded` (the coach is stored and some of the photos picked in the become-a-coach flow could
  not be added; reported by `CoachPhotosModel.addReady()`, never thrown by a boundary).
  `static func isExpected(_ error: any Error) -> Bool`, in a `nonisolated extension`, is whether an error is a
  refusal the screen expects: `.photo` with `tooLarge`, `notAPicture`, `disabled`, `limitReached` or, since the
  follow-up, `gone` (a reported photo taken down meanwhile). Any other
  failure of a photo, and any error that is no `.photo`, is a fault. The two photo models read it to log a failed
  upload at warning or at error, and the report sheet's view model a failed report
  (`lily/Core/Errors/PhotoFailure.swift:PhotoFailure.isExpected(_:)`,
  `lily/Features/Groups/ViewModels/ReportViewModel.swift:ReportViewModel.submit`). Copy:
  `ErrorMessageMapper.photoMessage(for:)` (`lily/Core/Errors/ErrorMessageMapper+Photos.swift`), chained from
  `premiumMessage(for:)`, whose guard hands on whatever is not Premium's, so the chain is `peopleMessage ->
  groupChatMessage -> accountMessage -> premiumMessage -> photoMessage`; `.photo` rides the people arm of
  `message(for:)`. `photoMessage(for:)` unwraps the payload (anything else is the generic copy) and a private
  `message(for: PhotoFailure)` switches over the nine with no `default`: a new failure does not compile until it
  has copy. The titles: "Photos aren't available right now", "This photo is too large", "Couldn't read this
  photo", "Couldn't add your photo" (over "The upload didn't arrive. Please try again."), "This photo is no
  longer here" (over "It was removed or replaced.", for `gone`), "That's the most photos
  you can have" (over "Remove one to add another."), "Couldn't upload your photo", "Couldn't update your photos"
  and "Some photos weren't added" (over "You can add them from your coach profile.").
- `AppError.recovery(RecoveryFailure)` (2026-12-23; `lily/Core/Errors/AppError.swift:recovery`,
  `lily/Core/Errors/RecoveryFailure.swift:RecoveryFailure`): one case for the way back into an account, the enum's
  149th, told apart by its payload, a `nonisolated enum: Equatable, Sendable, CaseIterable` of five: `codeExpired`
  (the emailed code is past its time, used already or replaced by a newer one; a confirmation's code as well as a
  reset's, which read `invalidConfirmationCode` until this date), `alreadyConfirmed` (a confirm or a resend for an
  account whose address is confirmed already), `passwordNotAccepted` (the pool refused the new password although
  the form's rule let it through), `emailNeeded` (a reset asked for with no valid address typed; judged on the
  device) and `resetFailed` (asking for a reset or confirming one failed for a reason without copy of its own). Who
  throws which: `lily/Core/Auth/Implementations/CognitoAuthService.swift` and `MockAuthService.swift`
  ([`../Auth/Implementations/EGM.md`](../Auth/Implementations/EGM.md)); `emailNeeded` is
  `SessionController.requestPasswordReset(email:)`'s alone ([`../Auth/EGM.md`](../Auth/EGM.md)). Copy:
  `ErrorMessageMapper.recoveryMessage(for:)` (`lily/Core/Errors/ErrorMessageMapper+Recovery.swift`), which unwraps
  the payload (anything else goes on to `transportMessage(for:)`) and a private `message(for: RecoveryFailure)`
  that switches over the five with no `default`: "That code has expired" (over "Ask for a new code and enter that
  one."), "Email already confirmed" (over "Sign in with your password, or reset it if you've forgotten it."),
  "Choose another password" (over "That password can't be used. Try a different one."), "Enter your email first"
  (over "Type the email of your account, then ask for the reset again.") and "Couldn't reset your password" (over
  "Please try again in a moment."). `.recovery` rides the auth arm of `message(for:)`.
- `.emailTaken`'s body (2026-12-23) reads "There's already an account with this email. Sign in, or reset your
  password." ("... Sign in instead." before): the sign-in step it sends to now carries the reset
  (`lily/Core/Errors/ErrorMessageMapper.swift:authMessage(for:)`).
- **2026-12-24, the reviews of the password reset and the claim path's removal.**
  `.emailTaken`'s body is two sentences joined by a space, each a key of its own: the one above, and "If its
  sign-up was never finished, the email frees up in about a day and you can sign up again." It is the one popup of
  a sign-up for an address that has an account, and its words are true of an account that was confirmed and of
  one that never was, which the app is not told apart and does not ask (the pool's own clean-up frees an
  unconfirmed address 24 to 25 hours after its sign-up, hence "in about a day"). `AppError.authTimedOut`
  (`lily/Core/Errors/AppError.swift:authTimedOut`, one more case): a step of the email form had no answer within
  `AppConfig.Auth.stepDeadline`; the form is released and the request may still be on its way, so the popup
  promises no time: "Taking longer than usual" over "There's no answer yet. Wait a moment and try again, or go
  back." (`ErrorMessageMapper.unansweredTitle`, `unansweredBody`, in `ErrorMessageMapper+Recovery.swift`); it
  rides the auth arm of `message(for:)`. `RecoveryFailure.resetUnanswered`
  (`lily/Core/Errors/RecoveryFailure.swift:RecoveryFailure`, one more case): the same for a new password, whose
  body adds "If it went through, sign in with your new password.", because the pool may have taken the password
  before its answer was lost. `.tooManyAttempts`'s body reads "Please try again later." ("Please wait a moment
  before trying again." before, removed from the catalog): the pool's limits last from seconds to a day and it
  does not say which this one is, so no moment is promised; a request its web ACL refuses reads the same
  (`../Auth/Implementations/EGM.md`). Pinned by `ErrorMessageMapperTests.recoveryFailuresSayWhatToDoNext` (the
  three by their words) and `AppErrorCases` (the new case listed)
  (`lily/Core/Errors/ErrorMessageMapper.swift:authMessage(for:)`).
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
  `reviewNotAllowedMessage` and, since 2026-12-07, `staleMessage(for:)`, what changed under the caller, and,
  since 2026-12-12 (Phase 3), `sessionChangeMessage(for:)`, a session's new time and its notes, and, since
  2026-12-12 (Phase 4), `packMessage(for:)`, session packs, with the private `offerHasPacksMessage`,
  `notYourPackMessage`, `packExhaustedMessage`, `packAlreadyRequestedMessage` and
  `tooManyPackRequestsMessage`); private
  `transportMessage(for:)` in `ErrorMessageMapper.swift` for `.network`, `.rateLimited`, `.requestTooLarge` and,
  since 2026-12-06, `.unknown`, which takes its `default`; since 2026-12-12 it is reached through
  `authMessage(for:)`, whose `default` hands those four on to it. Since 2026-12-23 `transportMessage(for:)` is
  internal, no longer private, and `authMessage(for:)`'s `default` is `recoveryMessage(for:)`
  (`ErrorMessageMapper+Recovery.swift`), whose `guard` hands what is not `.recovery` on to it: the chain is
  `authMessage -> recoveryMessage -> transportMessage`.
- `PresentedError` (`lily/Core/Errors/ErrorCenter.swift:PresentedError`): `struct: Identifiable, Equatable` (main-actor);
  `id: UUID`, `error: AppError`, `message: ErrorMessage`.
- `ErrorCenter` (`lily/Core/Errors/ErrorCenter.swift:ErrorCenter`): `@Observable final class`;
  `init(logger: any Logging, autoDismissDelay: Duration? = AppConfig.ErrorPopup.autoDismissDelay)`;
  `private(set) var current: PresentedError?`, `private(set) var presenters: [UUID]`, `let autoDismissDelay: Duration?`,
  `autoDismissDelay(for presented: PresentedError) -> Duration?` (2026-12-25);
  `report(_: AppError)`, `report(_: any Error)`, `dismiss(_ id: PresentedError.ID? = nil)`,
  `beginPresenting(_: UUID)`, `endPresenting(_: UUID)`, `isTopPresenter(_: UUID) -> Bool`.
- **2026-12-23, the cap on upcoming events.** `AppError.eventLimit`
  [`lily/Core/Errors/AppError.swift:AppError.eventLimit`]: the host already hosts
  `AppConfig.Events.maxHostedUpcoming` upcoming events (`EVENT_LIMIT`), on a create or on an edit that moves a
  started event ahead of now. Its copy is `hostMessage`'s
  [`lily/Core/Errors/ErrorMessageMapper+Events.swift:ErrorMessageMapper.eventLimitMessage`]: title "Too many
  upcoming events", body "You can host at most %lld upcoming events. A place frees up once one has started or is
  cancelled." (reworded 2026-12-23, the entry at the end of this section: "…once one of them has started.") with
  the config's number, in seven languages with their plural forms.
- **2026-12-23, three changes of copy and one case.** `AppError.attachmentFilesGone`
  [`lily/Core/Errors/AppError.swift:AppError.attachmentFilesGone`]: the uploads of an unsent message are gone
  and a file of it is no longer on the device; raised by `AttachmentDraft.readyToUploadAgain` and reported by
  `ChatViewModel.uploadAgainAndSend`, never by the backend. Its copy is `attachmentMessage`'s: "Attachment
  missing" over "It is no longer on this device. Delete the message and send it again."
  [`lily/Core/Errors/ErrorMessageMapper+Chat.swift:ErrorMessageMapper.attachmentMessage`]. The body of
  `.attachmentNotFound` is "The upload is no longer there. Tap the message to upload it again." (it read "The
  upload didn't finish. Remove it and add it again."): a tap on the failed bubble uploads its files again. The
  body of `.eventLimit` is "You can host at most %lld upcoming events. A place frees up once one of them has
  started." [`lily/Core/Errors/ErrorMessageMapper+Events.swift:ErrorMessageMapper.eventLimitMessage`]: a host
  can edit an event in the app and neither cancel nor delete one, so no place is promised for doing so.

- **2026-12-24.** `AppError.tryAgainLater(retryAfter: TimeInterval)` [`lily/Core/Errors/AppError.swift:AppError.tryAgainLater`];
  `var asksForAnotherTry: Bool` (`.tryAgain`, `.tryAgainLater`) and `var isRateLimit: Bool` (`.rateLimited`)
  [`lily/Core/Errors/AppError+Wrapping.swift:AppError`].
- Since 2026-12-25: `AppError.eventRemoval(EventRemovalFailure)` with `EventRemovalFailure` `removedByHost | alreadyOut`
  (`CaseIterable`) [`lily/Core/Errors/AppError.swift:AppError.eventRemoval`,
  `lily/Core/Errors/EventRemovalFailure.swift:EventRemovalFailure`]; its copy is
  `ErrorMessageMapper.eventRemovalMessage(for:)`
  [`lily/Core/Errors/ErrorMessageMapper+Events.swift:ErrorMessageMapper.eventRemovalMessage`].

- **2026-12-25** (LG1-06, LH-03). `ErrorCenter.init(logger:autoDismissDelay:screenReader:)` takes `screenReader:
  (any ScreenReading)? = nil`; `speaksErrors: Bool`; `ErrorMessage.spoken: String`
  (`lily/Core/Errors/ErrorCenter.swift:ErrorCenter`, `ErrorMessageMapper.swift:ErrorMessage.spoken`).
- **2026-12-26** (the app's half of Laurel's L4, L9). `[lily/Core/Errors/AppError.swift:AppError.overtaken]`: `case
  overtaken(OvertakenWrite)`, a write the screen offered on what it knew, refused because that changed since.
  `[lily/Core/Errors/OvertakenWrite.swift:OvertakenWrite]`: `nonisolated enum OvertakenWrite: Equatable, Sendable,
  CaseIterable` with `personOutOfReach` (`USER_NOT_FOUND` on an invite or a group chat's people), `reportChanged`
  (`TRY_AGAIN` on a confirmation that named its score), `laterMatchPlayed` (`LATER_MATCH_PLAYED`), `eventBegan`
  (`EVENT_STARTED` on an edit).
  `[lily/Core/Errors/ErrorMessageMapper+Overtaken.swift:ErrorMessageMapper.overtakenMessage]`: `static func
  overtakenMessage(for error: AppError) -> ErrorMessage`, in a `nonisolated extension`.

- **2026-12-26.** `AppError.tournamentRemoval(TournamentRemovalFailure)` with `.byOrganizer`, `.fromTeam`,
  `.inviteeOut` [`lily/Core/Errors/TournamentRemovalFailure.swift:TournamentRemovalFailure`,
  `lily/Core/Errors/AppError.swift:AppError.tournamentRemoval`]; `AppError.isRefusalOfAnyWrite: Bool`
  [`lily/Core/Errors/AppError+Wrapping.swift:AppError.isRefusalOfAnyWrite`].

- **2026-12-26, later (part 11, track t2).** `AppError.startMovesSpent(retryAfter: TimeInterval)`
  [`lily/Core/Errors/AppError.swift:AppError.startMovesSpent`]: an edit moved an event's start once more than the
  backend takes in a day; its copy says that only the start is held, the wait, and that the other changes can be
  saved with the start as it was [`lily/Core/Errors/ErrorMessageMapper+Events.swift:startMovesSpentMessage`].
  `TournamentRemovalFailure.notTheirTeam`
  [`lily/Core/Errors/TournamentRemovalFailure.swift:TournamentRemovalFailure`]: a team's `FORBIDDEN`, said as
  "You can't change this team" and not as a group's admins
  [`lily/Core/Errors/ErrorMessageMapper+Tournaments.swift:tournamentRemovalMessage`]. Pinned by
  `lilyTests/Errors/AppErrorCases.swift` and `lilyTests/Tournaments/TournamentRemovalTests.swift` (written, not run).

## Invariants

- `message(for:)` is an exhaustive `switch` over all 146 cases (147 since 2026-12-19, `.premium` named once in
  the people arm, whatever its payload; 148 since 2026-12-22, `.photo` named once beside it; 137 until Phase 4 of 2026-12-12, 134 until that
  day) with no `default`, so a new
  `AppError` case that is not
  routed is a compile error; `.network`, `.rateLimited`, `.requestTooLarge` and `.unknown` go to `transportMessage(for:)`
  (`.requestTooLarge` reads "Couldn't send that / It's larger than the server
  accepts."), every other case goes to an area function (`ErrorMessageMapper.swift:message(for:)`). Since
  2026-12-12 (Phase 3) those four share the arm of the sign-in and session cases: the arm calls
  `authMessage(for:)`, which names its eight and whose `default` is `transportMessage(for:)`, so the copy of
  each is what it was and the main switch has one arm fewer (the code's comment: "One arm for two switches";
  `CoachesConfigTests.theTransportsFailuresKeepTheirCopyBehindTheSessionsArm`)
  (`ErrorMessageMapper.swift:authMessage(for:)`).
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
  ten arms; the sixth switch, `sessionChangeMessage`, since 2026-12-12 (Phase 3), takes `staleMessage`'s
  `default` and ends the chain in `unknownMessage`: `.proposalExists` reads "A new time is already waiting"
  over "It has to be answered or withdrawn before another time is proposed.", `.proposalNotFound` "No new time
  to answer" over "The proposed time was withdrawn or has passed.", `.bookingNotEnded` "Not over yet" over
  "Notes can be written once the session has ended."; the three ride the coaches arm too. The same day
  `.bookingNotActive`, in `bookingActionMessage`, was reworded from "Nothing to cancel" over "This booking was
  declined or has expired." to "No longer active" over "Nothing more can be changed about this booking.": the
  code now answers a cancel, a new time, the answer to one and the notes, so its words name none of those
  writes and none of the reasons; the seventh switch, `packMessage`, since 2026-12-12 (Phase 4), takes
  `sessionChangeMessage`'s `default` and ends the chain in `unknownMessage`, see the bullet on the packs' copy
  below);
  `.createIdReused`
  shares `.tryAgain`'s copy in `eventMessage` (`CreateFlow` settles it before any popup); `attachmentMessage`
  and `moderationMessage` fall straight to `unknownMessage`, and `authMessage` did until 2026-12-12, since when
  its `default` is `transportMessage(for:)`, which ends in the generic copy (`ErrorMessageMapper*.swift`).
- Every title and body is read through `localized(_:)` (`lily/Core/Localization/Localized.swift`); the limits in the copy
  come from `AppConfig` (`Groups.maxMemberships`, `Moderation.supportEmail`, `People.maxConversations`,
  `GroupChats.maxChats` and, through the shared hint, `GroupChats.memberRange`,
  `Tournaments.maxOrganizedOpen`, `Tournaments.maxPerUser`, `Chat.Attachments.videoMaxDurationSeconds`,
  `Coaches.maxPendingPerBooker`, `Coaches.reviewWindow`); the
  attachment-too-large body is computed from the `AttachmentCaps` carried in the error, bytes to MiB (1024 x 1024) by integer division
  (`ErrorMessageMapper+Chat.swift:attachmentCapsBody`).
- `wrapping` in order: an `AppError` unchanged; any `URLError` to `.network`; anything else (a `CancellationError`
  included) to `.unknown` (`AppError+Wrapping.swift:wrapping`). `isCancellation` is true when the current task is cancelled,
  the error is a `CancellationError`, or a `URLError` with code `.cancelled`; such errors are never shown
  (`AppError+Wrapping.swift:isCancellation`): every path into the mapper filters a cancellation first through it (the view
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
- `autoDismissDelay` is the least a popup stays, `nil` to keep it up until dismissed (`-hold-popups`); the view
  schedules the dismissal, nothing in this directory does (`ErrorCenter.swift:autoDismissDelay`).
- How long one message stays (2026-12-25): `autoDismissDelay(for:)` is `nil` while popups are held; otherwise
  `max(autoDismissDelay, min(words / AppConfig.ErrorPopup.readingWordsPerSecond,
  AppConfig.ErrorPopup.longestAutoDismissDelay))`, the words being `presented.message.wordCount`: the runs
  between white space in title and body that hold a letter or a digit, counted in the text as it was localized
  when the error was reported. With the constants as they are (4 s, 3 words a second, 10 s) a message of up to
  twelve words keeps exactly 4 s, each word more adds a third of a second, and nothing stays past 10 s; a delay
  configured above the ceiling is kept as it is
  (`ErrorCenter.swift:ErrorCenter.autoDismissDelay(for:)`, `ErrorMessageMapper.swift:ErrorMessage.wordCount`).
- `AppError`, `ErrorMessage` and `ErrorMessageMapper` are `nonisolated`, and all nine per-area files are
  `nonisolated extension ErrorMessageMapper`, so copy can be read from any isolation; `PresentedError` and `ErrorCenter`
  are main-actor. The main switch has nine arms since 2026-12-12 (ten until then), each an area function
  (`authMessage`, which since that day also takes the transport's four cases and hands them to
  `transportMessage`, and `eventMessage` in the root file, the other seven in the `+Area` files;
  `groupChatMessage` in `+GroupChats.swift` and
  `accountMessage` in `+Profile.swift` are chained from `peopleMessage`, not arms); `.unknown` had an arm of its own
  until 2026-12-06, when the coaches arm took its place and it joined the transport arm; the chained files keep each
  area switch under SwiftLint's complexity limit.
- Invite link copy (2026-12-02): `.inviteLinkNotFound` reads `AppBranding.GroupChats.InviteLink.deadTitle` over
  `deadMessage` ("This invite link no longer works" / "Ask someone in the chat for a new one."), the same words the
  join sheet's dead state draws; `.inviteLinkUnavailable` reads "Invite link unavailable" over "Please try again in
  a moment."; `.groupChatFull`'s title is `AppBranding.GroupChats.chatFull`, shared with the join sheet's standing
  [`lily/Core/Errors/ErrorMessageMapper+GroupChats.swift:ErrorMessageMapper.groupChatMessage(for:)`].
- The packs' copy (2026-12-12, Phase 4), all in `packMessage(for:)`
  [`lily/Core/Errors/ErrorMessageMapper+Coaches.swift:ErrorMessageMapper.packMessage(for:)`]. `.offerHasPacks`
  reads "This offer has packs" over "Someone asked for a pack of this offer, or holds one whose sessions have
  not all taken place. Answer or close it before you remove the offer or change its length.": it says what
  holds an offer as the backend judges it (a request that waits, and an approved pack until every session of
  it took place, since one booked ahead can still be cancelled back into it), so it never says "sessions
  left", and it tells the coach what to do. `.packNotFound` reads "Pack not found" over "This pack is no longer
  available."; `.packNotPending` "Already answered" over "This request was already answered or withdrawn.",
  the same message as `.bookingNotPending`; `.packNotActive` "Pack not active" over "This pack is not approved
  yet, or it has ended."; `.packExhausted` "No sessions left" over "Every session of this pack is taken. Ask
  for a new pack, or book this session by itself."; `.packIDReused` "Request already sent" (the title of
  `.bookingAlreadyRequested`) over "Your earlier request for this pack went through. You'll find it under My
  sessions."; `.tooManyPackRequests` "Too many requests waiting" (the title of `.bookingLimit`) over a body
  that names `AppConfig.Coaches.pendingPacksLimit` (`lily/Config/AppConfig+Packs.swift`), so the copy never
  disagrees with what is refused; `.packActionFailed` "Couldn't update the pack" over "Please try again in a
  moment."; `.notYourPack` "Not yours to do" over "Only the coach can answer a pack request, and only the
  person who asked can withdraw it.", words of its own and none of a booking's. The nine bodies differ from
  one another and none is the generic copy. The day's cap on pack requests has no case: it arrives as a 429
  and reads as every throttle does (`.rateLimited`, with the long wait's "Try again later.").
- **2026-12-23, `eventLimit`.** `message(for:)` routes it with the events' cases to `eventMessage`, which hands
  what it does not name to `hostMessage`; the number in the body is read from the config at each read, so the
  copy and the mock's rule cannot disagree. `message(for:)` is at the lint's 40 lines with it: its events' arm
  holds twenty cases on three full lines, and the next one needs the switch split
  [`lily/Core/Errors/ErrorMessageMapper.swift:ErrorMessageMapper.message(for:)`].

- **2026-12-24, the copy of a wait.** `.rateLimited` with no wait or one up to `AppConfig.API.longRetryAfter`
  reads "Slow down a moment" / "Too many requests. Try again in a few seconds."; a longer one reads "That's the
  limit for now" / "You've done this as often as you can for now." followed by `AppBranding.Waits.tryAgain(after:)`
  [`lily/Core/Errors/ErrorMessageMapper.swift:ErrorMessageMapper.rateLimitedMessage`]. `.tryAgainLater` reads
  "Still sending" (retitled "Not sent yet" later the same day) / "An earlier try is still going through."
  followed by the same sentence of its wait
  [`lily/Core/Errors/ErrorMessageMapper+Chat.swift:ErrorMessageMapper.chatMessage`]; `.tryAgain` keeps the
  lost-race copy.

- **2026-12-24, the last polish.** `.tryAgainLater` reads "Not sent yet" / "An earlier try is still going through." and the sentence of
  its wait; the copy of `.rateLimited` and `.tryAgainLater` answers for any number, infinity and NaN included
  [`lily/Core/Errors/ErrorMessageMapper+Chat.swift:ErrorMessageMapper.chatMessage`,
  `lily/Core/Errors/ErrorMessageMapper.swift:ErrorMessageMapper.rateLimitedMessage`].
- The host's removal (2026-12-25). No backend code maps to `.eventRemoval`: the repositories restate two codes that
  speak of something else on their own routes (`BANNED` on an event's join and on an event invite's accept is
  `.removedByHost`; `NOT_A_PARTICIPANT` on the host's removal is `.alreadyOut`). The copy: "You can't join this
  event" / "The host removed you from this event." and "They're no longer in this event" / "They had already
  left.". `.eventNotFound` reads "This event is no longer available." since the same date (it is also the
  answer for a private group's game whose group the caller is out of).

- **2026-12-25.** Every `report` announces the message once (`"<title>. <body>"`) to the screen reader it was given;
  a dismissal announces nothing. `autoDismissDelay(for:)` is `nil` while that reader `isRunning`, whatever the
  configured delay: the popup stays until it is dismissed.
- **2026-12-26.** `ErrorMessageMapper.message(for:)` answers `.overtaken` through the people arm, whose chain ends in
  `eventRemovalMessage`'s default, `overtakenMessage(for:)`. The copy: `personOutOfReach` "You can't reach this
  person" / "You no longer share a group, a tournament, a chat or an event with them, or their account is gone.";
  `reportChanged` "The score changed" / "A different score was reported meanwhile. Check it before you confirm.";
  `laterMatchPlayed` "The winner can't change" / "The next match was already played on this result."; `eventBegan`
  "This event has already started" / "Its start can't change any more." `.conversationLimit` reads "You can't start
  more conversations" / "You've started N conversations, the most an account can start." No `.overtaken` case
  `asksForAnotherTry`, so `LostRace` repeats none.

- **2026-12-26.** `isRefusalOfAnyWrite` is true for every `.rateLimited` and for `.contentRejected`, nothing else
  [`lily/Core/Errors/AppError+Wrapping.swift:AppError.isRefusalOfAnyWrite`]. `PhotoFailure.isExpected` is also
  true for a rate limit [`lily/Core/Errors/PhotoFailure.swift:PhotoFailure.isExpected(_:)`].
- **2026-12-26.** `.tournamentRemoval` reads: `.byOrganizer` "You can't enter this tournament" / "The organiser removed
  you from this tournament."; `.fromTeam` "You can't join this team" / "Its captain or the organiser removed
  you."; `.inviteeOut` "This person can't be invited" / "They were removed from this tournament or banned from
  its group." [`lily/Core/Errors/ErrorMessageMapper+Tournaments.swift:ErrorMessageMapper.tournamentRemovalMessage(for:)`].
- **2026-12-26 (part 11).** `AppError.termsRequired` and its copy ("The terms of use changed") are removed with the
  backend code; no `AppError` is produced for the retired refusal
  [`lily/Core/Errors/AppError.swift:AppError`; `lily/Core/Errors/ErrorMessageMapper+Groups.swift:moderationMessage(for:)`].

## Side Effects

- `ErrorCenter.report` logs `"Presenting error: <error>"` at info under `.ui` on every call: the fault itself is logged
  where it happened, this line records what the user was shown (`ErrorCenter.swift:report`).
- Observable mutations: `current` (report, dismiss) and `presenters` (begin/endPresenting) (`ErrorCenter.swift`).
- No `Task`, `Timer` or sleep anywhere in the directory. The mapper is pure: `localized(_:)` and `AppConfig` reads only.
- `AppError.isCancellation` reads the calling task's `Task.isCancelled` (`AppError+Wrapping.swift:isCancellation`; since
  2026-12-19 `AppError+Wrapping.swift:isCancellation`).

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
- The copy of 2026-12-12 (Phase 3), in `lilyTests/Coaches/CoachesConfigTests.swift`:
  `CoachesConfigTests.aNewTimeAndTheNotesHaveTheirOwnRefusalCopy` (the titles and bodies of `.proposalExists`,
  `.proposalNotFound` and `.bookingNotEnded` as above, and each code as a sampled 409 body over the fallback
  `.bookingActionFailed`), `aBookingThatIsNoLongerActiveSaysSoWhateverWasTried` (the new title and body of
  `.bookingNotActive`, which hold none of the words "cancel", "declined", "expired", "notes" or "time", and the
  code's mapping), `theTransportsFailuresKeepTheirCopyBehindTheSessionsArm` (`.network`, `.requestTooLarge`,
  `.rateLimited`, `.sessionExpired` and `.invalidCredentials` still read their own titles through the shared
  arm) and `bookingRefusalsAreExpectedAndFaultsAreNot`, which now holds the three new cases to
  `isBookingRefusal` and `saysTheBookingMoved`
  (`lily/Features/Coaches/Implementations/BookingWriter.swift`). `AppErrorCases.all` lists the three, so
  `everyErrorHasCopy` holds them to copy of their own.
- The packs' cases and copy (2026-12-12, Phase 4): `PackRefusalCopyTests` in
  `lilyTests/Coaches/PackRefusalCopyTests.swift` (`eachPackRefusalSaysWhatHappened`,
  `theOfferRefusalSaysWhatHoldsTheOffer`, which also holds the body to not saying "sessions left",
  `theOtherSidesWriteHasThePacksOwnWords`, `whatReadsAsABookingDoesKeepsItsWords`,
  `theCapOfWaitingRequestsIsNamedFromTheConfiguration`, `noPackErrorReadsTheGenericCopy`, with nine different
  bodies, `theSevenCodesBecomeTheirErrorsOnAnyRoute` and `thePathsAreTheContracts`). `AppErrorCases.all` and its
  exhaustive `listed(_:)` (`lilyTests/Errors/AppErrorCases.swift`) list the nine, so
  `AppErrorCasesTests.everyCaseIsListedOnce` and `ErrorMessageMapperTests.everyErrorHasCopy` cover them, and
  `BackendErrorCodeTests.everyCodeHasItsOwnCopy` holds the seven codes to copy that is not the generic one
  ([`../Networking/EGM.md`](../Networking/EGM.md)). `isPackRefusal` and `saysThePackMoved` are pinned with their
  writer ([`../../Features/Coaches/Implementations/EGM.md`](../../Features/Coaches/Implementations/EGM.md)).
  After the review fixes of the evening of 2026-12-12 nothing could be run on a simulator
  (`docs/notes/build-test-and-simulator.md`, same date): the tree compiles for all three targets and lints,
  and the unit and UI numbers of Phase 4 are owed.
- Premium's case and copy (2026-12-19): `AppErrorCases.all` lists `.premium` once per payload, built from
  `PremiumFailure.allCases` (six entries, and a seventh failure joins by itself), and
  its exhaustive `listed(_:)` names the case once (`lilyTests/Errors/AppErrorCases.swift`), so
  `AppErrorCasesTests.everyCaseIsListedOnce` and `ErrorMessageMapperTests.everyErrorHasCopy` hold each of the
  six to copy that is not the generic one; `BackendErrorCodeTests` (`lilyTests/Errors/BackendErrorCodeTests.swift`)
  holds the three codes to their payloads and to copy of their own ([`../Networking/EGM.md`](../Networking/EGM.md)).
  Which failure a route answers is pinned with its boundary: `RemotePremiumRepositoryTests`
  (`aFailedReadIsPremiumUnavailable`, `aRefusedClaimKeepsItsReason(code:status:expected:)`,
  `aClaimThatFailedWithoutAReasonIsAnActivationFailure`), and `.nothingToRestore` with its one reporter,
  `PaywallViewModelTests.restoringWelcomesAMemberBackAndTellsAnyoneElseThereWasNothing`
  (`lilyTests/Premium`). No test reads a title or a body of `premiumMessage(for:)` by its words.
- Recovery's case and copy (2026-12-23; written with the simulator service down, **run after the reboot the same
  day, green in the hosted run of 5,778 tests**:
  `docs/notes/build-test-and-simulator.md`, same date): `AppErrorCases.all` lists `.recovery` once per payload, from
  `RecoveryFailure.allCases`, and `listed(_:)` names the case, so `everyErrorHasCopy` holds each of the five to
  copy that is not the generic one; `ErrorMessageMapperTests.recoveryFailuresSayWhatToDoNext` reads the five titles,
  `codeExpired`'s body and `.emailTaken`'s new body by their words (`lilyTests/Errors/ErrorHandlingTests.swift`).
  Which failure a call answers is pinned with its owner: `lilyTests/Auth/CognitoAuthServiceResetTests`,
  `MockAuthServiceResetTests`, `SessionControllerPasswordResetTests` (`emailNeeded`, and the level each is logged
  at).
- A photo's case and copy (2026-12-22): `AppErrorCases.all` lists `.photo` once per payload, built from
  `PhotoFailure.allCases` (nine entries since the same day's follow-up, `gone` having joined by itself; eight
  before), and its exhaustive `listed(_:)`
  names the case once (`lilyTests/Errors/AppErrorCases.swift`), so `AppErrorCasesTests.everyCaseIsListedOnce` and
  `ErrorMessageMapperTests.everyErrorHasCopy` hold each of the nine to copy that is not the generic one;
  `BackendErrorCodeTests` holds the five codes to their payloads and to copy of their own
  ([`../Networking/EGM.md`](../Networking/EGM.md)). `PhotoFailure.isExpected(_:)` is pinned by
  `lilyTests/Media/MockPhotoWorldTests.expectedPhotoRefusalsAreToldApartFromFaults`: since the follow-up the
  expected ones are read off `PhotoFailure.allCases` and are exactly `disabled`, `tooLarge`, `notAPicture`,
  `gone` and `limitReached`, with `uploadFailed` and `.network` named as faults. Which failure a route or a step answers is pinned with its
  owner: `lilyTests/Media/PhotoEncodingTests` (`.notAPicture`, `.tooLarge`), `lilyTests/Media/PhotoWireTests`
  (`.uploadFailed` for a refused PUT), `lilyTests/Profile/ProfilePhotoTests` and
  `lilyTests/Coaches/CoachPhotoWritesTests` with `MockCoachPhotoRulesTests` (the routes' fallbacks, `.limitReached`,
  `.notFound`), and `.notAllAdded` with its one reporter, `lilyTests/Coaches/CoachPhotosModelTests`
  (`inTheFlowAPictureThatDidNotMakeItIsToldOnceWithTheLot`), and `.gone` with the report
  (`lilyTests/Media/PhotoReportTests.aPhotoTakenDownBeforeTheReportIsToldAsGone`, which also reads its title and
  body by their words, the one copy of `photoMessage(for:)` a test reads so; `aGonePhotoReachesThePopupAndLogsAtWarning`
  for the level it is logged at).
- **2026-12-23, `eventLimit`.** `lilyTests/Errors/ErrorHandlingTests.theEventLimitNamesTheCapAndWhatFreesAPlace`
  (the English title and body with 30), `AppErrorCases` (listed, so `everyErrorHasCopy` holds it to copy of its
  own), `lilyTests/Localization/LocalizedCatalogTests.theEventLimitAgreesWithItsCount` (the many form in Russian
  and Polish). Passed in the hosted run of 5,789 tests the same day.
- **2026-12-23.** `ErrorHandlingTests.theEventLimitNamesTheCapAndWhatFreesAPlace` (the sentence, and that it
  names neither cancelling nor deleting), `LocalizedCatalogTests.theEventLimitPromisesNoPlaceForCancelling`
  (seven languages) and `theEventLimitAgreesWithItsCount`; `AttachmentUploadAgainTests.theTwoRefusalsSayWhatATapDoes`;
  `AppErrorCases` lists the new case, so `everyErrorHasCopy` covers it.

- **2026-12-24.** `RateLimitCopyTests`; `ErrorMessageMapperTests.everyErrorHasCopy` over `AppErrorCases.all`,
  which lists the new case.

- **2026-12-24, the last polish.** `RateLimitCopyTests.aSendStillHeldSaysSoAndWhenToComeBack`, `.aWaitNoIntegerHoldsStillHasItsCopy`.

- **2026-12-25, how long a popup stays.** `lilyTests/Errors/ErrorPopupDelayTests.swift`: a short message (and one
  of exactly twelve words) keeps `AppConfig.ErrorPopup.autoDismissDelay`; the thirteenth word lengthens it; the
  reset-deadline message in Russian and in Spanish stays at least 8 s; two hundred words stay the ceiling;
  every case of `AppErrorCases.all` in every language stays between the two; held popups have no delay; a
  delay configured above the ceiling is kept; a mark standing alone is no word.
  `AppDependenciesKnobsTests` still reads the stored `autoDismissDelay`.
- 2026-12-25: `lilyTests/Errors/AppErrorCases.swift` lists both removal cases for the suites that walk every error.


- **2026-12-25.** `ErrorPopupSpeechTests` (new, 6 with cases).
- **2026-12-26** (compiled, not run: the simulator service was lost during the step). `AppErrorCases` lists
  `.overtaken` over `OvertakenWrite.allCases`; `ErrorHandlingTests` (the conversations copy);
  `TournamentDetailCorrectionTests.theMessagesSayWhatChanged`; `InviteReachTests`;
  `EditBegunEventTests.theRemoteRepositoryRestatesEventStartedOnAnEdit`.
- **2026-12-26**, under `./scripts/ci.sh unit`: `lilyTests/Tournaments/TournamentRemovalTests.swift` (the three
  sentences), `lilyTests/Errors/AppErrorCases.swift` (the case listed, so `everyErrorHasCopy` reads it),
  `lilyTests/Networking/HourLongWaitTests.swift` (`theWaitIsSaidInWords`).
- 2026-12-26 (part 11): `AppErrorCases` (both lists), `ErrorHandlingTests` (the terms copy's pin removed).

### The room of a started tournament, 2026-12-26 (part 11)

- Interface: `AppError.tournamentRoom(TournamentRoomFailure)` [`lily/Core/Errors/AppError.swift:AppError.tournamentRoom`];
  `TournamentRoomFailure: Equatable, Sendable, CaseIterable` with `removedByOrganizer`, `notInChat`,
  `personNotInChat`, `followsEntry`, `organizerStays` [`lily/Core/Errors/TournamentRoomFailure.swift:TournamentRoomFailure`];
  `ErrorMessageMapper.tournamentRoomMessage(for:)` [`lily/Core/Errors/ErrorMessageMapper+TournamentRooms.swift:ErrorMessageMapper.tournamentRoomMessage(for:)`].
- Invariants: `message(for:)` routes `.tournamentRoom` to `tournamentMessage(for:)`, whose last switch hands it
  on. Copy: "You can't rejoin this chat" / "The organiser removed you from this tournament's chat."; "Not in this
  chat" / "You're not in this tournament's chat."; "Not in this chat" / "This person is not in the tournament's
  chat."; "Registration is still open" / "Until the tournament starts, its chat comes and goes with your entry.";
  "You organise this tournament" / "The organiser can't leave their own tournament's chat." No backend code maps
  to the case: `RemoteTournamentRepository` restates a group's codes on the room's two routes.
- Side Effects: none.
- Verification (written, not run): `AppErrorCases` (both lists, so `everyErrorHasCopy` and the popup's delay read
  the five), `RemoteTournamentRoomTests`.
