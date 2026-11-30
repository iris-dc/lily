/// What stands in a detail bar's primary slot: the caller's own action (join, leave, enter) where there is one,
/// else the chat, else the invite, so a bar with anything to do never ends on a lone circle. The action that takes
/// the slot is not drawn as a circle as well.
nonisolated enum DetailBarPrimary: Equatable, Sendable {
    case action
    case chat
    case invite
    case none

    init(offersAction: Bool, canOpenChat: Bool, canInvite: Bool) {
        if offersAction {
            self = .action
        } else if canOpenChat {
            self = .chat
        } else if canInvite {
            self = .invite
        } else {
            self = .none
        }
    }
}
