import Foundation

/// Copy for coaches; `message(for:)` routes exactly those cases here. Seven switches, so none grows past the
/// complexity limit: finding a coach, asking for a session, a booking's later life, the coach's own side, what
/// changed under the caller, a session's new time and its notes, then session packs.
nonisolated extension ErrorMessageMapper {
    static func coachMessage(for error: AppError) -> ErrorMessage {
        switch error {
        case .coachesUnavailable:
            ErrorMessage(title: localized("Coaches unavailable"),
                         body: localized("We couldn't load coaches right now. Pull to refresh in a moment."))
        case .coachNotFound:
            ErrorMessage(title: localized("Coach not found"), body: localized("This coach is no longer available."))
        case .offerNotFound:
            ErrorMessage(title: localized("Session not on offer"),
                         body: localized("The coach no longer offers this session. Pick another one."))
        case .bookingsUnavailable:
            ErrorMessage(title: localized("Sessions unavailable"),
                         body: localized("We couldn't load your sessions right now. Pull to refresh in a moment."))
        case .bookingNotFound:
            ErrorMessage(title: localized("Booking not found"), body: localized("This booking is no longer available."))
        default:
            bookingRequestMessage(for: error)
        }
    }

    /// Asking a coach for a session.
    private static func bookingRequestMessage(for error: AppError) -> ErrorMessage {
        switch error {
        case .cannotBookSelf:
            ErrorMessage(title: localized("That's you"), body: localized("You can't book a session with yourself."))
        case .slotUnavailable:
            ErrorMessage(title: localized("That time is taken"),
                         body: localized("Someone got there first, or it starts too soon. Pick another time."))
        case .bookingLimit:
            bookingLimitMessage
        case .bookingAlreadyRequested:
            bookingAlreadyRequestedMessage
        case .bookingRequestFailed:
            ErrorMessage(title: localized("Couldn't send your request"), body: localized("Please try again in a moment."))
        default:
            bookingActionMessage(for: error)
        }
    }

    private static var bookingAlreadyRequestedMessage: ErrorMessage {
        ErrorMessage(
            title: localized("Request already sent"),
            body: localized("Your earlier request for this session went through. You'll find it under My sessions."))
    }

    private static var bookingLimitMessage: ErrorMessage {
        let limit = AppConfig.Coaches.maxPendingPerBooker
        return ErrorMessage(
            title: localized("Too many requests waiting"),
            body: localized("You can have at most \(limit) requests waiting. Cancel one, or wait for a coach to answer."))
    }

    /// Answering, cancelling and reviewing a booking.
    private static func bookingActionMessage(for error: AppError) -> ErrorMessage {
        switch error {
        case .bookingNotPending:
            ErrorMessage(title: localized("Already answered"),
                         body: localized("This request was already answered or withdrawn."))
        case .bookingStarted:
            ErrorMessage(title: localized("Too late for that"), body: localized("The session's start time has passed."))
        case .bookingNotActive:
            ErrorMessage(title: localized("No longer active"),
                         body: localized("Nothing more can be changed about this booking."))
        case .notYourBooking:
            ErrorMessage(title: localized("Not your booking"),
                         body: localized("Only the coach and the person who booked can do that."))
        case .bookingActionFailed:
            ErrorMessage(title: localized("Couldn't update the booking"), body: localized("Please try again in a moment."))
        case .reviewNotAllowed:
            reviewNotAllowedMessage
        case .reviewFailed:
            ErrorMessage(title: localized("Couldn't post your review"), body: localized("Please try again in a moment."))
        default:
            coachingMessage(for: error)
        }
    }

    private static var reviewNotAllowedMessage: ErrorMessage {
        let days = Int(AppConfig.Coaches.reviewWindow / .day)
        return ErrorMessage(
            title: localized("Can't review this session"),
            body: localized("A confirmed session can be reviewed once it has ended, for \(days) days."))
    }

    /// The caller's own coach: the profile, the schedule and its hours.
    private static func coachingMessage(for error: AppError) -> ErrorMessage {
        switch error {
        case .coachUpdateFailed:
            ErrorMessage(title: localized("Couldn't save your coach profile"),
                         body: localized("Check the details and try again in a moment."))
        case .scheduleUnavailable:
            ErrorMessage(title: localized("Couldn't load your schedule"), body: localized("Please try again in a moment."))
        case .availabilityUpdateFailed:
            ErrorMessage(title: localized("Couldn't save your hours"), body: localized("Please try again in a moment."))
        default:
            staleMessage(for: error)
        }
    }

    /// What changed under the caller: an offer the coach edited, a review an operator removed.
    private static func staleMessage(for error: AppError) -> ErrorMessage {
        switch error {
        case .offerChanged:
            ErrorMessage(title: localized("This offer has changed"),
                         body: localized("The coach changed its length or price. Check it and ask again."))
        case .reviewNotFound:
            ErrorMessage(title: localized("Review not found"), body: localized("This review is no longer available."))
        default:
            sessionChangeMessage(for: error)
        }
    }

    /// A new time for a session, and the coach's notes on one.
    private static func sessionChangeMessage(for error: AppError) -> ErrorMessage {
        switch error {
        case .proposalExists:
            ErrorMessage(title: localized("A new time is already waiting"),
                         body: localized("It has to be answered or withdrawn before another time is proposed."))
        case .proposalNotFound:
            ErrorMessage(title: localized("No new time to answer"),
                         body: localized("The proposed time was withdrawn or has passed."))
        case .bookingNotEnded:
            ErrorMessage(title: localized("Not over yet"), body: localized("Notes can be written once the session has ended."))
        default:
            packMessage(for: error)
        }
    }

    /// Session packs: asking for one, answering and closing it, booking from it, and an offer a pack still names.
    private static func packMessage(for error: AppError) -> ErrorMessage {
        switch error {
        case .offerHasPacks:
            offerHasPacksMessage
        case .packNotFound:
            ErrorMessage(title: localized("Pack not found"), body: localized("This pack is no longer available."))
        case .packNotPending:
            ErrorMessage(title: localized("Already answered"),
                         body: localized("This request was already answered or withdrawn."))
        case .packNotActive:
            ErrorMessage(title: localized("Pack not active"),
                         body: localized("This pack is not approved yet, or it has ended."))
        case .packExhausted:
            packExhaustedMessage
        case .packIDReused:
            packAlreadyRequestedMessage
        case .tooManyPackRequests:
            tooManyPackRequestsMessage
        case .packActionFailed:
            ErrorMessage(title: localized("Couldn't update the pack"), body: localized("Please try again in a moment."))
        case .notYourPack:
            notYourPackMessage
        default:
            unknownMessage
        }
    }

    /// What holds an offer: a request that waits, and an approved pack until every session of it took place,
    /// since one booked ahead can still be cancelled back into it.
    private static var offerHasPacksMessage: ErrorMessage {
        ErrorMessage(
            title: localized("This offer has packs"),
            body: localized("""
            Someone asked for a pack of this offer, or holds one whose sessions have not all taken place. \
            Answer or close it before you remove the offer or change its length.
            """))
    }

    private static var notYourPackMessage: ErrorMessage {
        ErrorMessage(
            title: localized("Not yours to do"),
            body: localized("Only the coach can answer a pack request, and only the person who asked can withdraw it."))
    }

    private static var packExhaustedMessage: ErrorMessage {
        ErrorMessage(
            title: localized("No sessions left"),
            body: localized("Every session of this pack is taken. Ask for a new pack, or book this session by itself."))
    }

    private static var packAlreadyRequestedMessage: ErrorMessage {
        ErrorMessage(
            title: localized("Request already sent"),
            body: localized("Your earlier request for this pack went through. You'll find it under My sessions."))
    }

    private static var tooManyPackRequestsMessage: ErrorMessage {
        let limit = AppConfig.Coaches.pendingPacksLimit
        return ErrorMessage(
            title: localized("Too many requests waiting"),
            body: localized("You can have at most \(limit) pack requests waiting. Withdraw one, or wait for a coach to answer."))
    }
}
