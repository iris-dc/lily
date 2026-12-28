import Foundation

/// Copy for the chat of a tournament past registration (`AppError.tournamentRoom`); `tournamentMessage(for:)` hands
/// them on to here through its last switch. Each is said of the tournament's chat, never of a group.
nonisolated extension ErrorMessageMapper {
    static func tournamentRoomMessage(for error: AppError) -> ErrorMessage {
        switch error {
        case .tournamentRoom(.removedFromChat):
            ErrorMessage(title: localized("You can't rejoin this chat"),
                         body: localized("You were removed from this tournament's chat."))
        case .tournamentRoom(.notInChat):
            ErrorMessage(title: localized("Not in this chat"), body: localized("You're not in this tournament's chat."))
        case .tournamentRoom(.personNotInChat):
            ErrorMessage(title: localized("Not in this chat"),
                         body: localized("This person is not in the tournament's chat."))
        case .tournamentRoom(.followsEntry):
            ErrorMessage(title: localized("Registration is still open"),
                         body: localized("Until the tournament starts, its chat comes and goes with your entry."))
        case .tournamentRoom(.organizerStays):
            ErrorMessage(title: localized("You organise this tournament"),
                         body: localized("The organiser can't leave their own tournament's chat."))
        case .tournamentRoom(.removalNotOrganizers):
            ErrorMessage(title: localized("You can't let them back"),
                         body: localized("Only a removal you made yourself can be taken back."))
        default:
            unknownMessage
        }
    }
}
