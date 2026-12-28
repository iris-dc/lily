import Foundation

nonisolated struct ErrorMessage: Equatable, Sendable {
    let title: String
    let body: String

    /// The message as one utterance: the title, a pause, the body.
    var spoken: String { "\(title). \(body)" }

    /// The words a reader has to get through, title and body: runs between white space that hold a letter or a
    /// digit, so a dash or a question mark standing alone is none.
    var wordCount: Int {
        "\(title) \(body)".split(whereSeparator: \.isWhitespace)
            .count { word in word.contains { $0.isLetter || $0.isNumber } }
    }
}

/// The one place where typed errors become user-facing copy.
nonisolated enum ErrorMessageMapper {
    static func message(for error: AppError) -> ErrorMessage {
        switch error {
        // One arm for two switches: what `authMessage` does not name falls through to the transport's copy, and
        // `.unknown` rides with those cases, whose switch already ends in the generic copy.
        case .authFailed, .providerUnavailable, .invalidCredentials, .emailTaken, .emailNotConfirmed, .recovery, .network,
             .invalidConfirmationCode, .tooManyAttempts, .authTimedOut, .sessionExpired, .rateLimited, .requestTooLarge, .unknown:
            authMessage(for: error)
        case .eventFull, .alreadyJoined, .notAParticipant, .hostCannotLeave, .tryAgain, .participationFailed, .eventsUnavailable,
             .eventCreationFailed, .createIdReused, .notHost, .capacityTooLow, .eventLimit, .eventUpdateFailed, .startMovesSpent,
             .eventNotFound, .eventStarted, .inviteeAlreadyJoined, .cannotInviteToEvent, .eventInviteLimit, .eventChatUnavailable:
            eventMessage(for: error)
        case .groupsUnavailable, .groupNotFound, .groupFull, .notAMember, .bannedFromGroup, .memberBanned,
             .ownerCannotLeave, .insufficientRole, .membershipLimitReached, .groupCreationFailed, .groupActionFailed,
             .contentRejected, .inviteExpired, .inviteUnavailable, .inboxUnavailable, .inviteActionFailed,
             .inviteNotPending, .alreadyMember, .cannotInvite:
            groupMessage(for: error)
        case .chatUnavailable, .messageSendFailed, .messageNotFound, .replyTargetNotFound, .pollsNotAllowed, .notAPoll,
             .pollAnonymous, .voteFailed, .notPinnable, .tooManyPins, .pinFailed, .tryAgainLater:
            chatMessage(for: error)
        case .attachmentNotFound, .attachmentTooLarge, .attachmentTypeNotAllowed, .attachmentsDisabled,
             .attachmentUploadFailed, .attachmentUnavailable, .attachmentFilesGone:
            attachmentMessage(for: error)
        case .reportFailed, .blockLimitReached, .userNotFound, .accountSuspended, .feedbackFailed:
            moderationMessage(for: error)
        case .profileUnavailable, .profileUpdateFailed, .aboutUpdateFailed, .interestsUpdateFailed, .conversationFailed,
             .conversationLimit, .deletionPlanUnavailable, .accountDeletionFailed, .groupChatCreationFailed,
             .groupChatUpdateFailed, .groupChatPeopleUnavailable, .groupChatLimit, .groupChatFull, .inviteLinkNotFound,
             .inviteLinkUnavailable, .displayNameRequired, .premium, .photo, .eventRemoval, .overtaken:
            peopleMessage(for: error)
        case .tournamentsUnavailable, .tournamentNotFound, .tournamentCreationFailed, .tournamentUpdateFailed,
             .tournamentActionFailed, .registrationClosed, .tournamentFull, .alreadyEntered, .teamFull, .entryNotFound,
             .notOrganizer, .tournamentLocked, .notEnoughEntries, .notInMatch, .matchNotReady, .matchNotFound,
             .drawNotAllowed, .tournamentLimit, .tournamentMembershipLimit, .inviteeAlreadyEntered,
             .cannotInviteToTournament, .tournamentInviteLimit, .tournamentChatUnavailable, .tournamentRemoval, .tournamentRoom:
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
    /// refused as too large; `recoveryMessage(for:)` hands exactly those cases on to here, and `.unknown`, which reads
    /// the generic copy.
    /// A moment's throttle asks for a few seconds. A wait named in minutes or hours is an account's allowance used
    /// up (games made in an hour, tournaments in a day, renames, requests to a coach): said as that, with the wait.
    private static func rateLimitedMessage(retryAfter: TimeInterval?) -> ErrorMessage {
        guard let retryAfter, retryAfter > AppConfig.API.longRetryAfter else {
            return ErrorMessage(title: localized("Slow down a moment"),
                                body: localized("Too many requests. Try again in a few seconds."))
        }
        return ErrorMessage(title: localized("That's the limit for now"), body: [
            localized("You've done this as often as you can for now."),
            AppBranding.Waits.tryAgain(after: retryAfter)
        ].joined(separator: " "))
    }

    static func transportMessage(for error: AppError) -> ErrorMessage {
        switch error {
        case .network:
            ErrorMessage(title: localized("You're offline"), body: localized("Check your connection and try again."))
        case .rateLimited(let retryAfter):
            rateLimitedMessage(retryAfter: retryAfter)
        case .requestTooLarge:
            ErrorMessage(title: localized("Couldn't send that"), body: localized("It's larger than the server accepts."))
        default:
            unknownMessage
        }
    }

    /// Copy for signing in, signing up and the session; `message(for:)` routes those cases here together with the
    /// way back into an account and the transport's, which go on to `recoveryMessage(for:)`.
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
            // True of an account that was confirmed and of one that never was: the app is not told which.
            ErrorMessage(title: localized("Email already in use"), body: [
                localized("There's already an account with this email. Sign in, or reset your password."),
                localized("If its sign-up was never finished, the email frees up in about a day and you can sign up again.")
            ].joined(separator: " "))
        case .emailNotConfirmed:
            ErrorMessage(title: localized("Confirm your email"),
                         body: localized("Enter the code we sent you to finish setting up your account."))
        case .invalidConfirmationCode:
            ErrorMessage(title: localized("That code didn't match"),
                         body: localized("Check the code in your email, or ask for a new one."))
        case .tooManyAttempts:
            // The pool's limits last from seconds to a day, and it does not say which this one is.
            ErrorMessage(title: localized("Too many attempts"), body: localized("Please try again later."))
        case .authTimedOut:
            ErrorMessage(title: unansweredTitle, body: unansweredBody)
        case .sessionExpired:
            ErrorMessage(title: localized("Session expired"), body: localized("Please sign in again to continue."))
        default:
            recoveryMessage(for: error)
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
            ErrorMessage(title: localized("Event not found"), body: localized("This event is no longer available."))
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
