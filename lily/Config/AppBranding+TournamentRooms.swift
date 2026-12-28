import Foundation

nonisolated extension AppBranding.Tournaments {
    /// The chat of a tournament past registration: a player's leave and way back, the organiser's removal and
    /// the undo of it, and what their confirmations say stays.
    enum Room {
        static var leave: String { AppBranding.GroupChats.leave }
        static var rejoin: String { localized("Rejoin chat") }
        static var remove: String { localized("Remove from chat") }

        /// Asked on the tournament's own screen, so it needs no name; it names the chat, since the tournament is
        /// not what is left.
        static var leaveConfirmation: String { localized("Leave this tournament's chat?") }
        static var leaveMessage: String {
            localized("You stay in the tournament and keep your matches. You can rejoin the chat later.")
        }

        static func removeConfirmation(name: String) -> String {
            AppBranding.GroupChats.removeConfirmation(memberName: name)
        }

        static var removeMessage: String {
            localized("They stay in the tournament and keep their matches, but can't come back to the chat until you let them.")
        }

        /// The organiser's list of the players they took out, in the detail's menu and as that page's title.
        static var removals: String { localized("Removed from chat") }
        static var noRemovalsTitle: String { localized("Nobody is removed") }
        static var noRemovalsMessage: String {
            localized("People you remove from this tournament's chat show up here, and you can let them back.")
        }
        static var removalsLoadFailedTitle: String { localized("Couldn't load the list") }

        /// A row's line under the name: when the person went out of the chat.
        static func removedOn(_ date: String) -> String {
            localized("Removed \(date)")
        }

        /// The undo, on the player's row in the roster and, shorter, on a row of the list and in its question.
        static var letBackIntoChat: String { localized("Let back into chat") }
        static var letBack: String { localized("Let back") }

        static func letBackConfirmation(name: String) -> String {
            localized("Let \(name) back into the chat?")
        }

        /// The undo puts nobody back and the backend tells nobody: the question says both.
        static var letBackMessage: String {
            localized("They can rejoin the chat themselves. The app doesn't tell them, so let them know.")
        }
    }
}
