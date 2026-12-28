import Foundation

nonisolated extension AppBranding.Groups {
    /// What goes with leaving a private group, said under the question: its events and its tournaments follow the
    /// membership.
    static var leavePrivateMessage: String {
        localized("You'll leave its events and tournaments, and the ones you host or run in it will be cancelled.")
    }

    /// The page of a group's invites that nobody answered yet, for its owner and admins.
    enum PendingInvites {
        static var title: String { localized("Pending invites") }
        static var emptyTitle: String { localized("No pending invites") }
        static var emptyMessage: String { localized("Invites that nobody has answered yet show up here.") }
        static var loadFailedTitle: String { localized("Couldn't load the invites") }
        static var withdraw: String { AppBranding.Coaches.NewTime.withdraw }

        /// A row's caption: who sent the invite.
        static func invitedBy(name: String) -> String {
            localized("Invited by \(name)")
        }

        static func withdrawConfirmation(name: String) -> String {
            localized("Withdraw the invite for \(name)?")
        }
    }
}

nonisolated extension AppBranding.People {
    /// The host's question before taking somebody out of their event, and what it means for that person.
    static func removeConfirmation(name: String) -> String {
        localized("Remove \(name) from the event?")
    }

    static var removeConfirmationMessage: String { localized("They can join again only if you invite them.") }
}
