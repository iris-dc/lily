import Foundation

/// Backend error codes with user-facing copy of their own. Anything else falls back to the caller's generic error.
nonisolated enum BackendErrorCode: String, CaseIterable, Sendable {
    case eventNotFound = "EVENT_NOT_FOUND"
    case eventFull = "EVENT_FULL"
    case alreadyJoined = "ALREADY_JOINED"
    case notAParticipant = "NOT_A_PARTICIPANT"
    case hostCannotLeave = "HOST_CANNOT_LEAVE"
    /// An edit by anyone but the host.
    case notHost = "NOT_HOST"
    /// An edit asking for fewer spots than people already in.
    case capacityTooLow = "CAPACITY_TOO_LOW"
    /// The account already hosts as many upcoming events as one may (`AppConfig.Events.maxHostedUpcoming`): a
    /// create, or an edit that moves an event that had started ahead of now.
    case eventLimit = "EVENT_LIMIT"
    /// A write lost a race with another player or was throttled; repeating it is safe.
    case tryAgain = "TRY_AGAIN"
    /// The caller sent too many requests; the backend answers 429 with it and a `Retry-After` header.
    case rateLimited = "RATE_LIMITED"
    /// A 413: the JSON body is over the backend's document limit. Every body the app sends is bounded far below it, so
    /// this is the app's drift, never a state the screen expects.
    case requestTooLarge = "REQUEST_TOO_LARGE"
    case contentRejected = "CONTENT_REJECTED"
    case forbidden = "FORBIDDEN"
    case notAMember = "NOT_A_MEMBER"
    case banned = "BANNED"
    case accountSuspended = "ACCOUNT_SUSPENDED"
    case groupNotFound = "GROUP_NOT_FOUND"
    case messageNotFound = "MESSAGE_NOT_FOUND"
    case userNotFound = "USER_NOT_FOUND"
    /// Another host owns the client id: the generic creation failure, so `CreateFlow`'s refetch by id runs as for
    /// `groupIdTaken` and finds someone else's game, keeping the popup.
    case eventIdTaken = "EVENT_ID_TAKEN"
    /// The same client id sent again with other details: our earlier create landed and its answer was lost, so
    /// `CreateFlow` updates the stored item instead of looking it up (`.createIdReused`).
    case eventIdReused = "EVENT_ID_REUSED"
    /// Another user owns the client id: the generic creation failure, and the refetch by client id that follows every
    /// unknown create outcome finds someone else's group and keeps the popup.
    case groupIdTaken = "GROUP_ID_TAKEN"
    case groupIdReused = "GROUP_ID_REUSED"
    case groupFull = "GROUP_FULL"
    case ownerCannotLeave = "OWNER_CANNOT_LEAVE"
    case memberBanned = "MEMBER_BANNED"
    case membershipLimit = "MEMBERSHIP_LIMIT"
    case inviteExpired = "INVITE_EXPIRED"
    /// Answered already, or the inbox item is unknown or not an invite; either way there is nothing left to answer.
    case inviteNotPending = "INVITE_NOT_PENDING"
    case inboxItemNotFound = "INBOX_ITEM_NOT_FOUND"
    case alreadyMember = "ALREADY_MEMBER"
    case cannotInvite = "CANNOT_INVITE"
    /// The tournament has invited as many distinct people as the backend allows (`tournaments.max-invited`); a group
    /// invite never answers it, and the event invite repository remaps it to the event's own copy.
    case inviteLimit = "INVITE_LIMIT"
    case blockLimit = "BLOCK_LIMIT"
    /// The caller started the most direct conversations an account may start; the ones others opened never count.
    case conversationLimit = "CONVERSATION_LIMIT"
    /// The caller owns the maximum number of group chats; answered by a group chat's create alone.
    case groupChatLimit = "GROUP_CHAT_LIMIT"
    /// A group chat's invite link that is unknown, was reset, or whose chat is gone; one answer for all three.
    case inviteLinkNotFound = "INVITE_LINK_NOT_FOUND"
    /// A reply named a message that is gone, deleted, or below the caller's history floor.
    case replyTargetNotFound = "REPLY_TARGET_NOT_FOUND"
    /// A send named an attachment the bucket does not hold, or another user's upload; also a link to one that is gone.
    case attachmentNotFound = "ATTACHMENT_NOT_FOUND"
    case attachmentTooLarge = "ATTACHMENT_TOO_LARGE"
    case attachmentTypeNotAllowed = "ATTACHMENT_TYPE_NOT_ALLOWED"
    /// The backend has no bucket configured.
    case attachmentsDisabled = "ATTACHMENTS_DISABLED"
    /// A poll sent into a direct conversation.
    case pollsNotAllowed = "POLLS_NOT_ALLOWED"
    case notAPoll = "NOT_A_POLL"
    /// Who voted was asked of an anonymous poll.
    case pollAnonymous = "POLL_ANONYMOUS"
    /// A system row or a deleted message cannot be pinned.
    case notPinnable = "NOT_PINNABLE"
    case tooManyPins = "TOO_MANY_PINS"
    /// Also a private tournament to an outsider.
    case tournamentNotFound = "TOURNAMENT_NOT_FOUND"
    /// Like `GROUP_ID_TAKEN`: the generic creation failure, and the refetch by client id finds another organiser's.
    case tournamentIdTaken = "TOURNAMENT_ID_TAKEN"
    case tournamentIdReused = "TOURNAMENT_ID_REUSED"
    case tournamentLimit = "TOURNAMENT_LIMIT"
    case notOrganizer = "NOT_ORGANIZER"
    case tournamentLocked = "TOURNAMENT_LOCKED"
    case registrationClosed = "REGISTRATION_CLOSED"
    case tournamentFull = "TOURNAMENT_FULL"
    case alreadyEntered = "ALREADY_ENTERED"
    case teamFull = "TEAM_FULL"
    /// The entry is gone, or the player named is not in it.
    case entryNotFound = "ENTRY_NOT_FOUND"
    case notEnoughEntries = "NOT_ENOUGH_ENTRIES"
    /// A well-formed match id that names no match of the tournament.
    case matchNotFound = "MATCH_NOT_FOUND"
    case notInMatch = "NOT_IN_MATCH"
    case matchNotReady = "MATCH_NOT_READY"
    case drawNotAllowed = "DRAW_NOT_ALLOWED"
    /// A correction that would change a match's winner after the next match was played on it.
    case laterMatchPlayed = "LATER_MATCH_PLAYED"
    /// An invite into an event that already started; a join stays allowed, so only the invites close.
    case eventStarted = "EVENT_STARTED"
    /// Also a paused coach on a booking request, and `GET /api/me/coach` for someone who is no coach.
    case coachNotFound = "COACH_NOT_FOUND"
    case offerNotFound = "OFFER_NOT_FOUND"
    /// The offer's length or price is no longer what the request says the caller saw; nothing was written.
    case offerChanged = "OFFER_CHANGED"
    case cannotBookSelf = "CANNOT_BOOK_SELF"
    /// Not an open start, held, too soon, too far ahead, or the coach blocked the caller; one answer for all.
    case slotUnavailable = "SLOT_UNAVAILABLE"
    case bookingLimit = "BOOKING_LIMIT"
    /// The same client id sent again with other details. A booking has no update to send instead, so this is not
    /// `.createIdReused`: the stored request stands.
    case bookingIdReused = "BOOKING_ID_REUSED"
    /// Like `GROUP_ID_TAKEN`: the generic request failure, and the lookup by client id finds another person's.
    case bookingIdTaken = "BOOKING_ID_TAKEN"
    /// Also a booking the caller is no party to.
    case bookingNotFound = "BOOKING_NOT_FOUND"
    case bookingNotPending = "BOOKING_NOT_PENDING"
    case bookingStarted = "BOOKING_STARTED"
    case bookingNotActive = "BOOKING_NOT_ACTIVE"
    /// A new time for a booking that has one waiting for its answer.
    case proposalExists = "PROPOSAL_EXISTS"
    /// An answer to a proposed time that was withdrawn, answered or has passed.
    case proposalNotFound = "PROPOSAL_NOT_FOUND"
    /// Notes for a session that has not ended.
    case bookingNotEnded = "BOOKING_NOT_ENDED"
    case reviewNotAllowed = "REVIEW_NOT_ALLOWED"
    /// A report of a review an operator deleted meanwhile.
    case reviewNotFound = "REVIEW_NOT_FOUND"
    /// A save of the caller's coach while the account still has no display name of its own: a coach is listed
    /// under a name.
    case displayNameRequired = "DISPLAY_NAME_REQUIRED"
    /// A save of the caller's coach that removes or re-times an offer a waiting or running pack names.
    case offerHasPacks = "OFFER_HAS_PACKS"
    /// Also a pack the caller is no party to.
    case packNotFound = "PACK_NOT_FOUND"
    case packNotPending = "PACK_NOT_PENDING"
    /// A close of, or a session from, a pack that is not approved or has ended.
    case packNotActive = "PACK_NOT_ACTIVE"
    /// A session from a pack with none left; also what the loser of a race for the last one is answered.
    case packExhausted = "PACK_EXHAUSTED"
    /// The same client id sent again with other details. A pack has no update to send instead, so this is not
    /// `.createIdReused`: the stored request stands.
    case packIdReused = "PACK_ID_REUSED"
    case tooManyPackRequests = "TOO_MANY_PACK_REQUESTS"
    /// A purchase the backend could not verify as the App Store's, ours and still standing.
    case purchaseInvalid = "PURCHASE_INVALID"
    /// A purchase made for another account.
    case purchaseNotYours = "PURCHASE_NOT_YOURS"
    case premiumUnavailable = "PREMIUM_UNAVAILABLE"
    case photosDisabled = "PHOTOS_DISABLED"
    case photoTooLarge = "PHOTO_TOO_LARGE"
    case photoNotAllowed = "PHOTO_NOT_ALLOWED"
    case photoNotFound = "PHOTO_NOT_FOUND"
    case photoLimitReached = "PHOTO_LIMIT_REACHED"

    /// Exhaustive, so a code added above without a mapping fails to compile.
    var appError: AppError {
        switch self {
        case .eventNotFound: .eventNotFound
        case .eventFull: .eventFull
        case .alreadyJoined: .alreadyJoined
        case .notAParticipant: .notAParticipant
        case .hostCannotLeave: .hostCannotLeave
        case .notHost: .notHost
        case .capacityTooLow: .capacityTooLow
        case .eventLimit: .eventLimit
        case .tryAgain: .tryAgain
        case .rateLimited: .rateLimited(retryAfter: nil)
        case .requestTooLarge: .requestTooLarge
        case .contentRejected: .contentRejected
        case .forbidden: .insufficientRole
        case .notAMember: .notAMember
        case .banned: .bannedFromGroup
        case .accountSuspended: .accountSuspended
        case .groupNotFound: .groupNotFound
        case .messageNotFound: .messageNotFound
        case .userNotFound: .userNotFound
        case .eventIdReused, .groupIdReused, .tournamentIdReused: .createIdReused
        case .eventIdTaken: .eventCreationFailed
        case .groupIdTaken: .groupCreationFailed
        case .groupFull: .groupFull
        case .ownerCannotLeave: .ownerCannotLeave
        case .memberBanned: .memberBanned
        case .membershipLimit: .membershipLimitReached
        case .inviteExpired: .inviteExpired
        case .inviteNotPending, .inboxItemNotFound: .inviteNotPending
        case .alreadyMember: .alreadyMember
        case .cannotInvite: .cannotInvite
        case .inviteLimit: .tournamentInviteLimit
        case .blockLimit: .blockLimitReached
        case .conversationLimit: .conversationLimit
        case .groupChatLimit: .groupChatLimit
        case .inviteLinkNotFound: .inviteLinkNotFound
        case .replyTargetNotFound: .replyTargetNotFound
        case .attachmentNotFound: .attachmentNotFound
        // The code does not say which room; the composer restates the error with the room's caps before the popup.
        case .attachmentTooLarge: .attachmentTooLarge(caps: .group)
        case .attachmentTypeNotAllowed: .attachmentTypeNotAllowed
        case .attachmentsDisabled: .attachmentsDisabled
        case .pollsNotAllowed: .pollsNotAllowed
        case .notAPoll: .notAPoll
        case .pollAnonymous: .pollAnonymous
        case .notPinnable: .notPinnable
        case .tooManyPins: .tooManyPins
        case .tournamentNotFound: .tournamentNotFound
        case .tournamentIdTaken: .tournamentCreationFailed
        case .tournamentLimit: .tournamentLimit
        case .notOrganizer: .notOrganizer
        case .tournamentLocked: .tournamentLocked
        case .registrationClosed: .registrationClosed
        case .tournamentFull: .tournamentFull
        case .alreadyEntered: .alreadyEntered
        case .teamFull: .teamFull
        case .entryNotFound: .entryNotFound
        case .notEnoughEntries: .notEnoughEntries
        case .matchNotFound: .matchNotFound
        case .notInMatch: .notInMatch
        case .matchNotReady: .matchNotReady
        case .drawNotAllowed: .drawNotAllowed
        case .laterMatchPlayed: .overtaken(.laterMatchPlayed)
        case .eventStarted: .eventStarted
        case .coachNotFound: .coachNotFound
        case .offerNotFound: .offerNotFound
        case .offerChanged: .offerChanged
        case .cannotBookSelf: .cannotBookSelf
        case .slotUnavailable: .slotUnavailable
        case .bookingLimit: .bookingLimit
        case .bookingIdReused: .bookingAlreadyRequested
        case .bookingIdTaken: .bookingRequestFailed
        case .bookingNotFound: .bookingNotFound
        case .bookingNotPending: .bookingNotPending
        case .bookingStarted: .bookingStarted
        case .bookingNotActive: .bookingNotActive
        case .proposalExists: .proposalExists
        case .proposalNotFound: .proposalNotFound
        case .bookingNotEnded: .bookingNotEnded
        case .reviewNotAllowed: .reviewNotAllowed
        case .reviewNotFound: .reviewNotFound
        case .displayNameRequired: .displayNameRequired
        case .offerHasPacks: .offerHasPacks
        case .packNotFound: .packNotFound
        case .packNotPending: .packNotPending
        case .packNotActive: .packNotActive
        case .packExhausted: .packExhausted
        case .packIdReused: .packIDReused
        case .tooManyPackRequests: .tooManyPackRequests
        case .purchaseInvalid: .premium(.notVerified)
        case .purchaseNotYours: .premium(.notYours)
        case .premiumUnavailable: .premium(.unavailable)
        case .photosDisabled: .photo(.disabled)
        case .photoTooLarge: .photo(.tooLarge)
        case .photoNotAllowed: .photo(.notAPicture)
        case .photoNotFound: .photo(.notFound)
        case .photoLimitReached: .photo(.limitReached)
        }
    }
}

extension APIError {
    /// A 401 means the token was rejected, a 429 that the caller was throttled and a 413 that the body was over the
    /// server's limit, whatever was asked (each may come without a body); a known backend code becomes its own case,
    /// `TRY_AGAIN` with a `Retry-After` the one that carries the wait; every other API failure becomes `fallback`.
    func appError(fallback: AppError) -> AppError {
        guard case .http(let status, let body, let retryAfter) = self else { return fallback }
        if status == AppConfig.API.unauthorizedStatus { return .sessionExpired }
        if status == AppConfig.API.rateLimitedStatus { return .rateLimited(retryAfter: retryAfter) }
        if status == AppConfig.API.contentTooLargeStatus { return .requestTooLarge }
        guard let body, let code = BackendErrorCode(rawValue: body.code) else { return fallback }
        if code == .tryAgain, let retryAfter, retryAfter > 0 { return .tryAgainLater(retryAfter: retryAfter) }
        return code.appError
    }

    /// How long to wait before a read the backend asked to be made again (`TRY_AGAIN`): the wait it names when the
    /// app sits it out, the usual pause where it names none; `nil` for every other answer and for a longer wait.
    var pauseBeforeReadingAgain: Duration? {
        guard case .http(_, let body, let retryAfter) = self, body?.code == BackendErrorCode.tryAgain.rawValue else {
            return nil
        }
        guard let retryAfter, retryAfter > 0 else { return AppConfig.API.tryAgainDelay }
        return retryAfter <= AppConfig.API.tryAgainLaterMaxWait ? .seconds(retryAfter) : nil
    }

    /// A 401 the backend wrote itself. The app never sends a signed-in caller's request without a token the
    /// security chain takes, so on the account's own routes this is the caller gate refusing a deleted account;
    /// the chain's 401 for a token it does not take has no body, and neither has the client's own.
    var saysTheAccountIsDeleted: Bool {
        guard case .http(let status, let body, _) = self, status == AppConfig.API.unauthorizedStatus else { return false }
        return body?.code == AppConfig.API.unauthenticatedCode
    }

    /// The backend does not serve the route, as one that has not got the feature yet: a 404 whose body names no
    /// code the app knows (a thing a route looked for and did not find carries a code of its own), or a 405,
    /// which a path answers that is there for another method alone.
    var saysTheRouteIsMissing: Bool {
        guard case .http(let status, let body, _) = self else { return false }
        if status == AppConfig.API.methodNotAllowedStatus { return true }
        return status == AppConfig.API.notFoundStatus && body.flatMap { BackendErrorCode(rawValue: $0.code) } == nil
    }
}
