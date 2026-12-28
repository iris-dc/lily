import Foundation

/// Every failure the app can surface to the user. Mapped to copy in `ErrorMessageMapper`.
nonisolated enum AppError: Error, Equatable, Sendable {
    case authFailed(provider: AuthProvider.Kind)
    /// Apple and Google stay on the sheet but have no identity provider in the pool yet.
    case providerUnavailable(provider: AuthProvider.Kind)
    case invalidCredentials
    case emailTaken
    /// The account exists but the emailed code was never entered; the form offers the code step, no popup.
    case emailNotConfirmed
    case invalidConfirmationCode
    case tooManyAttempts
    /// A step of the email form had no answer within `AppConfig.Auth.stepDeadline`: its request may still be out.
    case authTimedOut
    /// What can go wrong on the way back into an account, told apart by `RecoveryFailure`.
    case recovery(RecoveryFailure)
    /// The backend rejected the token (401), or Amplify could not refresh it.
    case sessionExpired
    /// The backend throttled the caller (429 `RATE_LIMITED`): fine to repeat after `retryAfter` s, when the header named them.
    case rateLimited(retryAfter: TimeInterval?)
    /// A body refused as too large (413 `REQUEST_TOO_LARGE`): the app's own drift, every body being bounded; no repeat helps.
    case requestTooLarge
    case network
    case eventsUnavailable
    case eventNotFound
    case eventFull
    case alreadyJoined
    case notAParticipant
    case hostCannotLeave
    case tryAgain
    /// `TRY_AGAIN` that names its wait (`Retry-After`): an earlier request of the same write still holds it.
    case tryAgainLater(retryAfter: TimeInterval)
    /// A join or leave failed for a reason without copy of its own (a 500, an unreadable body).
    case participationFailed
    /// Creating an event failed for a reason without copy of its own (a 500, a validation the form did not catch).
    case eventCreationFailed
    /// An edit moved an event's start once more than the backend takes in a day (a 429 on the edit, with its wait);
    /// an edit that keeps the start is taken.
    case startMovesSpent(retryAfter: TimeInterval)
    /// The same client id was sent again with other details (`*_ID_REUSED`, on an event, group or tournament create):
    /// our earlier create landed and its answer was lost; `CreateFlow` updates the stored item with the latest details.
    case createIdReused
    /// The backend refused an edit by someone other than the host (`NOT_HOST`).
    case notHost
    /// An edit asked for fewer spots than people already in the game (`CAPACITY_TOO_LOW`).
    case capacityTooLow
    /// The host already hosts `AppConfig.Events.maxHostedUpcoming` upcoming events (`EVENT_LIMIT`), on a create or
    /// on an edit that moves a started event ahead of now; the draft stays for when a place is free.
    case eventLimit
    /// Editing an event failed for a reason without copy of its own (a 500, a validation the form did not catch).
    case eventUpdateFailed
    case groupsUnavailable
    /// Also what a private group answers to anyone who is not a member, on reads and writes alike.
    case groupNotFound
    case groupFull
    case notAMember
    /// The caller was banned from the group; disclosed only by a join attempt.
    case bannedFromGroup
    /// The target of a removal is a banned marker; the bans route is the way to unban.
    case memberBanned
    case ownerCannotLeave
    /// The backend refused an action the caller's role does not allow (`FORBIDDEN`).
    case insufficientRole
    case membershipLimitReached
    /// Creating a group failed for a reason without copy of its own, including an id another user owns.
    case groupCreationFailed
    /// A group write (join, leave, update, role change, invite) failed for a reason without copy of its own.
    case groupActionFailed
    /// A name the service keeps for itself or one that shows nothing, or a link in a name or a description
    /// (`CONTENT_REJECTED`). No text is refused for its words, and a message is held to no content rule.
    case contentRejected
    /// The invite's seven days are over (`INVITE_EXPIRED`); a verdict on the invite, never retried.
    case inviteExpired
    /// Sending an invite failed for a reason without a code of its own (a 500, an unreadable body).
    case inviteUnavailable
    /// The inbox page or the read marker failed for a reason without a code of its own.
    case inboxUnavailable
    /// Accepting or declining failed for a reason without a code of its own; repeating the tap is safe.
    case inviteActionFailed
    /// The invite was answered already, or the item is gone (`INVITE_NOT_PENDING`, `INBOX_ITEM_NOT_FOUND`).
    case inviteNotPending
    /// The person invited is in the group already (`ALREADY_MEMBER`).
    case alreadyMember
    /// The person invited is banned from the group (`CANNOT_INVITE`).
    case cannotInvite
    case chatUnavailable
    case messageSendFailed
    case messageNotFound
    /// The message a reply answers is gone (deleted, or below the caller's history floor; `REPLY_TARGET_NOT_FOUND`).
    case replyTargetNotFound
    /// A send named an attachment the bucket does not hold, or one another user uploaded (`ATTACHMENT_NOT_FOUND`).
    case attachmentNotFound
    /// The attachment is over its cap after the device prepared it, or the backend measured it so (`ATTACHMENT_TOO_LARGE`).
    /// `caps` are the room's (`AttachmentCaps`), so the popup names the numbers that apply there.
    case attachmentTooLarge(caps: AttachmentCaps)
    /// Not a picture the app can send, or a type the backend refuses (`ATTACHMENT_TYPE_NOT_ALLOWED`).
    case attachmentTypeNotAllowed
    /// The backend runs without a bucket (`ATTACHMENTS_DISABLED`); `GET /api/me` says so too and the button hides.
    case attachmentsDisabled
    /// The upload ticket or the PUT itself failed for a reason without a code of its own; Retry asks for a new ticket.
    case attachmentUploadFailed
    /// A link refresh or a download failed for a reason without a code of its own.
    case attachmentUnavailable
    /// The uploads of an unsent message are gone and a file of it is no longer on the device, so nothing is left to
    /// send again; its bubble offers Delete alone.
    case attachmentFilesGone
    /// A poll sent into a direct conversation (`POLLS_NOT_ALLOWED`).
    case pollsNotAllowed
    /// A vote on a message that is no poll (`NOT_A_POLL`).
    case notAPoll
    /// Who voted was asked of an anonymous poll (`POLL_ANONYMOUS`).
    case pollAnonymous
    /// A vote failed for a reason without a code of its own.
    case voteFailed
    /// A system row or a deleted message (`NOT_PINNABLE`).
    case notPinnable
    /// The chat holds the most pins it may (`TOO_MANY_PINS`).
    case tooManyPins
    /// A pin or an unpin failed for a reason without a code of its own.
    case pinFailed
    case reportFailed
    case blockLimitReached
    case userNotFound
    /// The caller's account was suspended by an operator.
    case accountSuspended
    /// Loading a person's profile failed for a reason without a code of its own.
    case profileUnavailable
    /// Saving the caller's display name failed for a reason without a code of its own; the draft stays for a repeat.
    case profileUpdateFailed
    /// Saving the caller's bio failed for a reason without a code of its own; the draft stays for a repeat.
    case aboutUpdateFailed
    /// Saving the caller's interests failed for a reason without a code of its own; the choice stays for a repeat.
    case interestsUpdateFailed
    /// Starting a direct conversation failed for a reason without a code of its own; repeating is safe (one id per pair).
    case conversationFailed
    /// The caller started `AppConfig.People.maxConversations` conversations already (`CONVERSATION_LIMIT`).
    case conversationLimit
    /// Creating a group chat failed for a reason without a code of its own, including an id someone else owns.
    case groupChatCreationFailed
    /// Adding people to a group chat or renaming it failed for a reason without a code of its own.
    case groupChatUpdateFailed
    /// The people a chat may take could not be loaded.
    case groupChatPeopleUnavailable
    /// The caller owns `AppConfig.GroupChats.maxChats` group chats already (`GROUP_CHAT_LIMIT`).
    case groupChatLimit
    /// The people do not fit under a chat's size (`GROUP_FULL` on a chat's add); restated so the popup speaks of the
    /// chat and its size, not of a group.
    case groupChatFull
    /// The invite link is dead: reset, never issued, or its chat deleted (`INVITE_LINK_NOT_FOUND`, one answer for all).
    case inviteLinkNotFound
    /// Reading a chat's invite link, previewing one or joining by one failed for a reason without a code of its own.
    case inviteLinkUnavailable
    /// The deletion-plan preview failed for a reason without a code of its own (a 500, an unreadable body).
    case deletionPlanUnavailable
    /// `DELETE /api/me` failed before the backend claimed the job; a 401 instead means it landed (`DeletionSettle`).
    case accountDeletionFailed
    case tournamentsUnavailable
    /// Also what a private tournament answers to an outsider, and what a deleted one answers.
    case tournamentNotFound
    /// Creating a tournament failed for a reason without copy of its own, including an id another organiser owns.
    case tournamentCreationFailed
    case tournamentUpdateFailed
    /// A tournament write (an entry, a result, a cancel) failed for a reason without copy of its own.
    case tournamentActionFailed
    /// Entries are over: the tournament started, was cancelled or passed its deadline (`REGISTRATION_CLOSED`).
    case registrationClosed
    case tournamentFull
    /// The caller holds an entry already, alone or in a team (`ALREADY_ENTERED`).
    case alreadyEntered
    case teamFull
    /// The entry is gone, or the player is not in it (`ENTRY_NOT_FOUND`).
    case entryNotFound
    /// The backend refused what only the organiser may do (`NOT_ORGANIZER`).
    case notOrganizer
    /// After the start only the name, description and place may change; completed and cancelled lock everything.
    case tournamentLocked
    case notEnoughEntries
    /// A result from someone who is on neither side of the match (`NOT_IN_MATCH`).
    case notInMatch
    /// The match misses a side, is decided already, or the tournament is not in progress (`MATCH_NOT_READY`).
    case matchNotReady
    /// A well-formed match id that names no match of the tournament (`MATCH_NOT_FOUND`).
    case matchNotFound
    case drawNotAllowed
    /// The organiser runs `AppConfig.Tournaments.maxOrganizedOpen` open tournaments already (`TOURNAMENT_LIMIT`).
    case tournamentLimit
    /// `MEMBERSHIP_LIMIT` answered by a tournament route or a tournament invite: the caller is in
    /// `AppConfig.Tournaments.maxPerUser` open tournaments already (finished and cancelled ones never count).
    case tournamentMembershipLimit
    /// The person invited into a tournament is in it already (`ALREADY_ENTERED` on an invite).
    case inviteeAlreadyEntered
    /// Only entrants and the organiser invite into a tournament (`FORBIDDEN` on an invite).
    case cannotInviteToTournament
    /// The tournament has invited as many distinct people as the backend allows (`INVITE_LIMIT` on an invite).
    case tournamentInviteLimit
    /// The tournament's room is not fetchable (`GROUP_NOT_FOUND` on the room read: the backend holds none, or the
    /// caller may not read it); remapped by the detail's chat opener, so the popup speaks of the tournament's chat.
    case tournamentChatUnavailable
    /// The person invited into an event is in it already (`ALREADY_JOINED` on an invite).
    case inviteeAlreadyJoined
    /// Only the host and participants invite into an event (`FORBIDDEN` on an invite).
    case cannotInviteToEvent
    /// Invites close once the event starts (`EVENT_STARTED`); joining stays open.
    case eventStarted
    /// The event takes no more invites: its cap of distinct people, or its host is suspended (`INVITE_LIMIT`).
    case eventInviteLimit
    /// The same for an event's room: the popup speaks of the event's chat, not of a group.
    case eventChatUnavailable
    /// What taking somebody out of a game or a tournament answers either side, and what a started tournament's
    /// chat answers a departure, a removal or a return, each told apart by its failure.
    case eventRemoval(EventRemovalFailure), tournamentRemoval(TournamentRemovalFailure), tournamentRoom(TournamentRoomFailure)
    /// A write the screen offered on what it knew, refused because that changed since, told apart by `OvertakenWrite`.
    case overtaken(OvertakenWrite)
    /// A message to us (the contact form) failed for a reason without a code of its own; Send stays available.
    case feedbackFailed
    /// The coaches list, a coach's page, slots or reviews failed to load for a reason without a code of its own.
    case coachesUnavailable
    /// The coach is gone, deleted or suspended, or (on a booking request) paused; also `GET /api/me/coach` for someone
    /// who is no coach, which the repository reads as "no coach" (`COACH_NOT_FOUND`).
    case coachNotFound
    /// The offer left the coach's list (`OFFER_NOT_FOUND`).
    case offerNotFound
    /// The coach changed the offer's length or price after the caller saw it (`OFFER_CHANGED`); nothing was booked.
    case offerChanged
    /// A request for a session with oneself (`CANNOT_BOOK_SELF`).
    case cannotBookSelf
    /// The start is not open, is held by another request, is too soon or too far ahead (`SLOT_UNAVAILABLE`): what a
    /// request and a proposed new time are both answered.
    case slotUnavailable
    /// The caller has `AppConfig.Coaches.maxPendingPerBooker` requests waiting already (`BOOKING_LIMIT`).
    case bookingLimit
    /// The booking id was sent again with other details (`BOOKING_ID_REUSED`): the earlier request landed and its
    /// answer was lost. A booking has no update, so the stored request stands and the caller is told where it is.
    case bookingAlreadyRequested
    /// A booking request failed for a reason without a code of its own, including an id another person owns.
    case bookingRequestFailed
    /// The caller's bookings, or one of them, failed to load for a reason without a code of its own.
    case bookingsUnavailable
    /// The booking is gone, or the caller is neither its coach nor its booker (`BOOKING_NOT_FOUND`).
    case bookingNotFound
    /// An approve or a decline of a request that was answered or cancelled already (`BOOKING_NOT_PENDING`).
    case bookingNotPending
    /// The session's start has passed: too late to answer, cancel or move it (`BOOKING_STARTED`).
    case bookingStarted
    /// A cancel, a new time or the answer to one for a booking that was declined, cancelled or expired, or notes
    /// for one that is not a confirmed session or whose booker's account is gone (`BOOKING_NOT_ACTIVE`).
    case bookingNotActive
    /// A new time for a booking that has one waiting for its answer (`PROPOSAL_EXISTS`).
    case proposalExists
    /// An answer to a proposed time that is no longer there: withdrawn, answered, passed, or replaced by another
    /// than the one the answer names (`PROPOSAL_NOT_FOUND`).
    case proposalNotFound
    /// Notes for a session that has not ended yet (`BOOKING_NOT_ENDED`).
    case bookingNotEnded
    /// The other side's action: only the coach answers a request and writes the notes, only the booker reviews,
    /// nobody answers their own proposal (`FORBIDDEN` on a booking).
    case notYourBooking
    /// An answer, a cancel, a new time or its answer, or the notes failed for a reason without a code of its own;
    /// repeating is safe.
    case bookingActionFailed
    /// The session was not approved, has not ended, or its review window passed (`REVIEW_NOT_ALLOWED`).
    case reviewNotAllowed
    /// Posting a review failed for a reason without a code of its own; repeating answers the stored review.
    case reviewFailed
    /// The review is gone, deleted by an operator (`REVIEW_NOT_FOUND`): what a report of it is answered.
    case reviewNotFound
    /// Saving the caller's coach failed for a reason without a code of its own (a 500, a validation the form missed).
    case coachUpdateFailed
    /// The caller's coach was not saved because the account has no display name of its own yet
    /// (`DISPLAY_NAME_REQUIRED`): a coach is listed under a name, never under the backend's default.
    case displayNameRequired
    /// The caller's own schedule failed to load for a reason without a code of its own.
    case scheduleUnavailable
    /// Setting or resetting a date's hours failed for a reason without a code of its own; repeating is safe.
    case availabilityUpdateFailed
    /// A save that removes or re-times an offer a waiting or running pack names (`OFFER_HAS_PACKS`).
    case offerHasPacks
    /// The pack is gone, or the caller is neither its coach nor the person who asked (`PACK_NOT_FOUND`).
    case packNotFound
    /// An answer to, or a withdrawal of, a pack request that is no longer waiting (`PACK_NOT_PENDING`).
    case packNotPending
    /// A close of, or a session from, a pack that is not approved or has ended (`PACK_NOT_ACTIVE`).
    case packNotActive
    /// A session from a pack whose sessions are all taken (`PACK_EXHAUSTED`).
    case packExhausted
    /// The pack id was sent again with other details (`PACK_ID_REUSED`): the earlier request stands.
    case packIDReused
    /// The caller has `AppConfig.Coaches.pendingPacksLimit` pack requests waiting (`TOO_MANY_PACK_REQUESTS`).
    case tooManyPackRequests
    /// An answer to a pack request, its withdrawal or a close failed for a reason without a code of its own.
    case packActionFailed
    /// The other side's write on a pack: the coach answers a request, its asker takes it back (`FORBIDDEN` there).
    case notYourPack
    /// Premium's failures, told apart by `PremiumFailure`.
    case premium(PremiumFailure)
    /// A photo's failures, told apart by `PhotoFailure`.
    case photo(PhotoFailure)
    case unknown
}
