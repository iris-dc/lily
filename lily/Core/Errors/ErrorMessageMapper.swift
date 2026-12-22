import Foundation

nonisolated struct ErrorMessage: Equatable, Sendable {
    let title: String
    let body: String
}

/// The one place where typed errors become user-facing copy.
nonisolated enum ErrorMessageMapper {
    static func message(for error: AppError) -> ErrorMessage {
        switch error {
        // One arm for two switches: what `authMessage` does not name falls through to the transport's copy, and
        // `.unknown` rides with those cases, whose switch already ends in the generic copy.
        case .authFailed, .providerUnavailable, .invalidCredentials, .emailTaken, .emailNotConfirmed,
             .invalidConfirmationCode, .tooManyAttempts, .sessionExpired, .network, .rateLimited, .requestTooLarge, .unknown:
            authMessage(for: error)
        case .eventsUnavailable, .eventNotFound, .eventFull, .alreadyJoined, .notAParticipant, .hostCannotLeave, .tryAgain,
             .participationFailed, .eventCreationFailed, .createIdReused, .notHost, .capacityTooLow, .eventUpdateFailed,
             .placeNotFound, .eventStarted, .inviteeAlreadyJoined, .cannotInviteToEvent, .eventInviteLimit, .eventChatUnavailable:
            eventMessage(for: error)
        case .groupsUnavailable, .groupNotFound, .groupFull, .notAMember, .bannedFromGroup, .memberBanned,
             .ownerCannotLeave, .insufficientRole, .membershipLimitReached, .groupCreationFailed, .groupActionFailed,
             .contentRejected, .inviteExpired, .inviteUnavailable, .inboxUnavailable, .inviteActionFailed,
             .inviteNotPending, .alreadyMember, .cannotInvite:
            groupMessage(for: error)
        case .chatUnavailable, .messageSendFailed, .messageNotFound, .replyTargetNotFound, .pollsNotAllowed, .notAPoll,
             .pollAnonymous, .voteFailed, .notPinnable, .tooManyPins, .pinFailed:
            chatMessage(for: error)
        case .attachmentNotFound, .attachmentTooLarge, .attachmentTypeNotAllowed, .attachmentsDisabled,
             .attachmentUploadFailed, .attachmentUnavailable:
            attachmentMessage(for: error)
        case .reportFailed, .blockLimitReached, .userNotFound, .accountSuspended, .termsRequired, .feedbackFailed:
            moderationMessage(for: error)
        case .profileUnavailable, .profileUpdateFailed, .aboutUpdateFailed, .interestsUpdateFailed, .conversationFailed,
             .conversationLimit, .deletionPlanUnavailable, .accountDeletionFailed, .groupChatCreationFailed,
             .groupChatUpdateFailed, .groupChatPeopleUnavailable, .groupChatLimit, .groupChatFull, .inviteLinkNotFound,
             .inviteLinkUnavailable, .displayNameRequired, .premium, .photo:
            peopleMessage(for: error)
        case .tournamentsUnavailable, .tournamentNotFound, .tournamentCreationFailed, .tournamentUpdateFailed,
             .tournamentActionFailed, .registrationClosed, .tournamentFull, .alreadyEntered, .teamFull, .entryNotFound,
             .notOrganizer, .tournamentLocked, .notEnoughEntries, .notInMatch, .matchNotReady, .matchNotFound,
             .drawNotAllowed, .tournamentLimit, .tournamentMembershipLimit, .inviteeAlreadyEntered,
             .cannotInviteToTournament, .tournamentInviteLimit, .tournamentChatUnavailable:
            tournamentMessage(for: error)
        case .coachesUnavailable, .coachNotFound, .offerNotFound, .cannotBookSelf, .slotUnavailable, .bookingLimit,
             .bookingAlreadyRequested, .bookingRequestFailed, .bookingsUnavailable, .bookingNotFound, .bookingNotPending,
             .bookingStarted, .bookingNotActive, .notYourBooking, .bookingActionFailed, .reviewNotAllowed, .reviewFailed,
             .coachUpdateFailed, .scheduleUnavailable, .availabilityUpdateFailed, .offerChanged, .reviewNotFound,
             .proposalExists, .proposalNotFound, .bookingNotEnded, .offerHasPacks, .packNotFound, .packNotPending,
             .packNotActive, .packExhausted, .packIDReused, .tooManyPackRequests, .packActionFailed, .notYourPack:
            coachMessage(for: error)
        }
    }

    /// The fallback of every domain branch, so a case missing from one reads generic instead of crashing.
    static var unknownMessage: ErrorMessage {
        ErrorMessage(title: localized("Something went wrong"), body: localized("An unexpected error occurred. Please try again."))
    }

    /// Copy for what the transport answered before any route's logic ran: no connection, a throttle, a body the backend
    /// refused as too large; `authMessage(for:)` hands exactly those cases on to here, and `.unknown`, which reads the
    /// generic copy.
    private static func transportMessage(for error: AppError) -> ErrorMessage {
        switch error {
        case .network:
            ErrorMessage(title: localized("You're offline"), body: localized("Check your connection and try again."))
        case .rateLimited(let retryAfter):
            // A wait of hours (a day's cap) is not "a few seconds".
            ErrorMessage(title: localized("Slow down a moment"),
                         body: (retryAfter ?? 0) > AppConfig.API.longRetryAfter
                             ? localized("Too many requests. Try again later.")
                             : localized("Too many requests. Try again in a few seconds."))
        case .requestTooLarge:
            ErrorMessage(title: localized("Couldn't send that"), body: localized("It's larger than the server accepts."))
        default:
            unknownMessage
        }
    }

    /// Copy for signing in, signing up and the session; `message(for:)` routes those cases here together with the
    /// transport's, which fall through to `transportMessage(for:)`.
    private static func authMessage(for error: AppError) -> ErrorMessage {
        switch error {
        case .authFailed(let provider):
            ErrorMessage(title: localized("Couldn't sign in"),
                         body: localized("\(provider.displayName) sign-in didn't go through. Please try again."))
        case .providerUnavailable(let provider):
            ErrorMessage(title: localized("Coming soon"),
                         body: localized("Sign in with \(provider.displayName) isn't available yet. Use your email for now."))
        case .invalidCredentials:
            ErrorMessage(title: localized("Check your details"), body: localized("The email or password doesn't look right."))
        case .emailTaken:
            ErrorMessage(title: localized("Email already in use"),
                         body: localized("There's already an account with this email. Sign in instead."))
        case .emailNotConfirmed:
            ErrorMessage(title: localized("Confirm your email"),
                         body: localized("Enter the code we sent you to finish setting up your account."))
        case .invalidConfirmationCode:
            ErrorMessage(title: localized("That code didn't match"),
                         body: localized("Check the code in your email, or ask for a new one."))
        case .tooManyAttempts:
            ErrorMessage(title: localized("Too many attempts"), body: localized("Please wait a moment before trying again."))
        case .sessionExpired:
            ErrorMessage(title: localized("Session expired"), body: localized("Please sign in again to continue."))
        default:
            transportMessage(for: error)
        }
    }

    /// Copy for browsing, joining and leaving events; `message(for:)` routes exactly those cases here, and what a host
    /// does to their own game falls through to `hostMessage(for:)`.
    private static func eventMessage(for error: AppError) -> ErrorMessage {
        switch error {
        case .eventsUnavailable:
            ErrorMessage(title: localized("Events unavailable"),
                         body: localized("We couldn't load events right now. Pull to refresh in a moment."))
        case .eventNotFound:
            ErrorMessage(title: localized("Event not found"),
                         body: localized("This event no longer exists. Pull to refresh the list."))
        case .eventFull:
            ErrorMessage(title: localized("Event is full"),
                         body: localized("Someone took the last spot. Try another event nearby."))
        case .alreadyJoined:
            ErrorMessage(title: localized("You're already in"), body: localized("You have already joined this event."))
        case .notAParticipant:
            ErrorMessage(title: localized("Not in this event"),
                         body: localized("You're not on the list for this event, so there is nothing to leave."))
        case .hostCannotLeave:
            ErrorMessage(title: localized("You're the host"), body: localized("Hosts can't leave their own event."))
        // `CreateFlow` settles a reused id by updating under it before any popup; should it ever leak, another tap runs
        // that update again, so the lost-race copy fits.
        case .tryAgain, .createIdReused:
            ErrorMessage(title: localized("Please try again"),
                         body: localized("Someone made a change at the same moment. Give it another tap."))
        case .participationFailed:
            ErrorMessage(title: localized("Couldn't update your spot"), body: localized("Please try again in a moment."))
        default:
            hostMessage(for: error)
        }
    }
}
