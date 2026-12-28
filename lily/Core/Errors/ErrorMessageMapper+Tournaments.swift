import Foundation

/// Copy for tournaments; `message(for:)` routes exactly those cases here, and its exhaustiveness is what makes a
/// forgotten `AppError` case a compile error. Four switches here, so none grows past the complexity limit: the
/// tournament itself, entering it, its matches, then its invites.
nonisolated extension ErrorMessageMapper {
    static func tournamentMessage(for error: AppError) -> ErrorMessage {
        switch error {
        case .tournamentsUnavailable:
            ErrorMessage(title: localized("Tournaments unavailable"),
                         body: localized("We couldn't load tournaments right now. Pull to refresh in a moment."))
        case .tournamentNotFound:
            ErrorMessage(title: localized("Tournament not found"), body: localized("This tournament is no longer available."))
        case .tournamentCreationFailed:
            ErrorMessage(title: localized("Couldn't create your tournament"),
                         body: localized("Check the details and try again in a moment."))
        case .tournamentUpdateFailed:
            ErrorMessage(title: localized("Couldn't save your changes"),
                         body: localized("Check the details and try again in a moment."))
        case .tournamentActionFailed:
            ErrorMessage(title: localized("Couldn't update the tournament"), body: localized("Please try again in a moment."))
        case .notOrganizer:
            ErrorMessage(title: localized("Not your tournament"), body: localized("Only the organiser can do that."))
        case .tournamentLocked:
            ErrorMessage(title: localized("Tournament has started"),
                         body: localized("Only the name, description and place can change now."))
        case .tournamentLimit:
            tournamentLimitMessage
        case .tournamentChatUnavailable:
            ErrorMessage(title: localized("Chat unavailable"),
                         body: localized("The chat isn't available for this tournament."))
        default:
            entryMessage(for: error)
        }
    }

    private static var tournamentLimitMessage: ErrorMessage {
        let limit = AppConfig.Tournaments.maxOrganizedOpen
        return ErrorMessage(title: localized("Too many tournaments"),
                            body: localized("You can run at most \(limit) open tournaments. Finish or cancel one first."))
    }

    private static var tournamentMembershipLimitMessage: ErrorMessage {
        let limit = AppConfig.Tournaments.maxPerUser
        return ErrorMessage(
            title: localized("Too many tournaments"),
            body: localized("You can be in at most \(limit) tournaments. Leave one that hasn't started yet to enter another."))
    }

    /// Entering, leaving and the start.
    private static func entryMessage(for error: AppError) -> ErrorMessage {
        switch error {
        case .registrationClosed:
            ErrorMessage(title: localized("Registration closed"), body: localized("This tournament no longer takes entries."))
        case .tournamentFull:
            ErrorMessage(title: localized("Tournament is full"), body: localized("Every place is taken. Try another tournament."))
        case .alreadyEntered:
            ErrorMessage(title: localized("You're already in"), body: localized("You have already entered this tournament."))
        case .teamFull:
            ErrorMessage(title: localized("Team is full"),
                         body: localized("This team has all its players. Join another one or create your own."))
        case .entryNotFound:
            ErrorMessage(title: localized("Entry not found"), body: localized("This team is no longer in the tournament."))
        case .notEnoughEntries:
            ErrorMessage(title: localized("Not enough entries"),
                         body: localized("More teams or players need to enter before it can start."))
        case .tournamentMembershipLimit:
            tournamentMembershipLimitMessage
        default:
            matchMessage(for: error)
        }
    }

    /// The matches: who may write one, and what it can take.
    private static func matchMessage(for error: AppError) -> ErrorMessage {
        switch error {
        case .notInMatch:
            ErrorMessage(title: localized("Not your match"),
                         body: localized("Only the players of a match can report its result."))
        case .matchNotReady:
            ErrorMessage(title: localized("Match not ready"),
                         body: localized("This match has no result to take yet, or is already decided."))
        case .matchNotFound:
            ErrorMessage(title: localized("Match not found"),
                         body: localized("This match is no longer part of the tournament."))
        case .drawNotAllowed:
            ErrorMessage(title: localized("No draws here"),
                         body: localized("This tournament doesn't allow a draw. Enter a winner."))
        default:
            tournamentInviteMessage(for: error)
        }
    }

    /// Inviting people into a tournament: the backend's `ALREADY_ENTERED` and `FORBIDDEN` read differently here than
    /// on an entry of the caller's own.
    private static func tournamentInviteMessage(for error: AppError) -> ErrorMessage {
        switch error {
        case .inviteeAlreadyEntered:
            ErrorMessage(title: localized("They're already in this tournament"), body: localized("No invite needed."))
        case .cannotInviteToTournament:
            ErrorMessage(title: localized("Only players can invite"),
                         body: localized("Enter the tournament first, or ask the organiser to send the invite."))
        case .tournamentInviteLimit:
            ErrorMessage(title: localized("Can't invite more people"),
                         body: localized("This tournament has invited as many people as it can."))
        default:
            tournamentRemovalMessage(for: error)
        }
    }

    /// A removal from a tournament, as whoever returns to it and whoever would invite them back reads it
    /// (`AppError.tournamentRemoval`). A team's refusal names both who may have removed the caller: the answer
    /// does not say which. Managing a team that is not the caller's is said in the team's words, not a group's.
    private static func tournamentRemovalMessage(for error: AppError) -> ErrorMessage {
        switch error {
        case .tournamentRemoval(.byOrganizer):
            ErrorMessage(title: localized("You can't enter this tournament"),
                         body: localized("The organiser removed you from this tournament."))
        case .tournamentRemoval(.fromTeam):
            ErrorMessage(title: localized("You can't join this team"),
                         body: localized("Its captain or the organiser removed you."))
        case .tournamentRemoval(.inviteeOut):
            ErrorMessage(title: localized("This person can't be invited"),
                         body: localized("They were removed from this tournament or banned from its group."))
        case .tournamentRemoval(.notTheirTeam):
            ErrorMessage(title: localized("You can't change this team"),
                         body: localized("Only its captain or the organiser can add or remove players."))
        default:
            tournamentRoomMessage(for: error)
        }
    }
}
