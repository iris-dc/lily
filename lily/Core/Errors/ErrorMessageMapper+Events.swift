import Foundation

/// Copy for what a host does to their own game (creating and editing it, taking somebody out of it), for inviting
/// people into one and for the event's room when none can be fetched; `eventMessage(for:)` falls through to here,
/// so every switch stays under the complexity limit.
nonisolated extension ErrorMessageMapper {
    static func hostMessage(for error: AppError) -> ErrorMessage {
        switch error {
        case .eventCreationFailed:
            ErrorMessage(title: localized("Couldn't create your event"),
                         body: localized("Check the details and try again in a moment."))
        case .eventUpdateFailed:
            ErrorMessage(title: localized("Couldn't save your changes"),
                         body: localized("Check the details and try again in a moment."))
        case .startMovesSpent(let retryAfter):
            startMovesSpentMessage(retryAfter: retryAfter)
        case .notHost:
            ErrorMessage(title: localized("Not your event"), body: localized("Only the host can change an event."))
        case .capacityTooLow:
            ErrorMessage(title: localized("Too few spots"),
                         body: localized("Keep at least as many spots as players who already joined."))
        case .eventLimit:
            eventLimitMessage
        case .eventChatUnavailable:
            ErrorMessage(title: localized("Chat unavailable"),
                         body: localized("The chat isn't available for this event."))
        default:
            eventInviteMessage(for: error)
        }
    }

    /// What frees a place is said as the app offers it: a host can edit an event, never cancel or delete one, so
    /// a place comes back when one of theirs starts.
    private static var eventLimitMessage: ErrorMessage {
        let limit = AppConfig.Events.maxHostedUpcoming
        return ErrorMessage(title: localized("Too many upcoming events"),
                            body: localized("""
                                You can host at most \(limit) upcoming events. A place frees up once one of them \
                                has started.
                                """))
    }

    /// Only the start is held, and only for a while: the popup says when it may move again and that the rest of
    /// the form still saves.
    private static func startMovesSpentMessage(retryAfter: TimeInterval) -> ErrorMessage {
        ErrorMessage(title: localized("The start can't move again yet"), body: [
            localized("This event's start has changed as often as it can in a day."),
            AppBranding.Waits.tryAgain(after: retryAfter),
            localized("Your other changes can still be saved with the start as it was.")
        ].joined(separator: " "))
    }

    /// Inviting people into an event: the join codes read differently on an invite, plus the start-time refusal the
    /// backend answers with `EVENT_STARTED` (joining stays open; only the invites close).
    private static func eventInviteMessage(for error: AppError) -> ErrorMessage {
        switch error {
        case .eventStarted:
            ErrorMessage(title: localized("This event has already started"),
                         body: localized("Invites can only be sent before the start."))
        case .inviteeAlreadyJoined:
            ErrorMessage(title: localized("They're already in this event"), body: localized("No invite needed."))
        case .cannotInviteToEvent:
            ErrorMessage(title: localized("Only players can invite"),
                         body: localized("Join the event first, or ask the host to send the invite."))
        case .eventInviteLimit:
            ErrorMessage(title: localized("Can't invite more people"), body: localized("""
                This event has invited as many people as it can, or isn't taking new people at the moment.
                """))
        default:
            unknownMessage
        }
    }

    /// The host taking somebody out of their game, as each side reads it (`AppError.eventRemoval`, routed with the
    /// other failures that carry a type of their own).
    static func eventRemovalMessage(for error: AppError) -> ErrorMessage {
        switch error {
        case .eventRemoval(.removedByHost):
            ErrorMessage(title: localized("You can't join this event"),
                         body: localized("The host removed you from this event."))
        case .eventRemoval(.alreadyOut):
            ErrorMessage(title: localized("They're no longer in this event"), body: localized("They had already left."))
        case .eventRemoval(.gameBegan):
            ErrorMessage(title: localized("This event has already started"),
                         body: localized("Nobody can be removed from it any more."))
        default:
            overtakenMessage(for: error)
        }
    }
}
