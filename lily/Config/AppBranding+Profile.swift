import Foundation

nonisolated extension AppBranding {
    /// The tombstone of a deleted account, wherever their messages, games and results remain (`Tombstone`).
    enum DeletedUser {
        static var name: String { localized("Deleted user") }
    }

    /// Copy of the delete-account flow: the Settings row and the page it pushes — the summary (one plural line per
    /// non-zero count, composed by `DeleteAccountViewModel.rows(for:)`, with the always-true messages sentence), the
    /// destructive confirmation, the locked wait and the one-time acknowledgment.
    enum DeleteAccount {
        static var title: String { localized("Delete account") }
        static var approximate: String { localized("These counts are approximate.") }
        static var messagesSentence: String { localized("Your messages will show as Deleted user.") }
        static var irreversible: String { localized("Deleting your account cannot be undone.") }
        static var dialogTitle: String { localized("Delete your account?") }
        static var confirmAction: String { localized("Delete my account") }
        static var deleting: String { localized("Deleting your account…") }
        static var deletedTitle: String { localized("Your account was deleted") }
        static var deletedMessage: String { localized("Your sign-in and profile were removed.") }
        static var acknowledgeAction: String { AppBranding.done }

        static func groupsTransferring(_ count: Int) -> String { localized("\(count) groups will pass to another member") }
        static func groupsDeleted(_ count: Int) -> String { localized("\(count) groups will be deleted") }
        static func eventsCancelled(_ count: Int) -> String {
            localized("\(count) upcoming games you host will be cancelled")
        }
        static func entriesWithdrawn(_ count: Int) -> String { localized("\(count) tournament entries will be withdrawn") }
        static func tournamentsCancelled(_ count: Int) -> String {
            localized("\(count) tournaments you organize will be cancelled")
        }
        static func bookingsCancelled(_ count: Int) -> String {
            localized("\(count) coaching sessions and requests will be cancelled")
        }
        static func packsClosed(_ count: Int) -> String {
            localized("\(count) session packs and pack requests will be closed")
        }
    }

    /// Copy of the display name: the card on Profile and the page that edits it.
    enum DisplayName {
        static var title: String { localized("Display name") }
        static var subtitle: String { localized("What other players see") }
        /// The card's line while the name is still the backend's default: a nudge to pick one.
        static var defaultSubtitle: String { localized("Choose a name other players will see") }
        static var placeholder: String { localized("Your name") }
        static var footer: String { localized("Shown on the events you host, in groups and in chats.") }
        static var save: String { Events.Edit.save }

        /// Under the field once the name is over the backend's cap.
        static func tooLong(limit: Int) -> String {
            localized("Keep your name under \(limit) characters")
        }
    }

    /// Copy of the bio: the "About you" card on Profile and the page that edits it.
    enum About {
        static var title: String { localized("About you") }
        /// The card's line while nothing is written: a nudge to write something.
        static var emptySubtitle: String { localized("Tell other players about yourself") }
        static var placeholder: String { localized("A few words about you") }
        static var footer: String { localized("Shown on your profile to other players.") }
        /// Under the field once a save was refused for a suspended account: the backend hides its bio from
        /// everyone else and takes no new one, a blank excepted.
        static var suspendedFooter: String {
            localized("While your account is suspended, other players don't see this text. You can remove it, but not change it.")
        }
        static var save: String { Events.Edit.save }

        /// Under the field once the text is over the backend's cap.
        static func tooLong(limit: Int) -> String {
            localized("Keep it under \(limit) characters")
        }
    }

    /// Copy of the caller's own history: the link row on the profile root and the screen it pushes, with the games
    /// they joined that have started, their finished tournaments and their finished coach sessions.
    enum Activity {
        /// The screen's title and the link row that opens it.
        static var title: String { localized("Activity") }

        /// Under the link row's title: what the screen holds, the sessions only in a build with coaches.
        static func rowSubtitle(coaches: Bool = AppConfig.FeatureFlags.coaches) -> String {
            coaches ? localized("Past games, tournaments and sessions") : localized("Past games and tournaments")
        }

        static var pastGamesTitle: String { localized("Past games") }
        static var noPastGames: String { localized("No past games yet") }
        static var pastTournamentsTitle: String { localized("Past tournaments") }
        static var noPastTournaments: String { localized("No past tournaments yet") }
        static var pastSessionsTitle: String { localized("Past sessions") }
        /// Leads a session row's caption: who the person the row names was to the caller.
        static var yourCoach: String { localized("Your coach") }
        static var yourClient: String { localized("Your client") }
        /// Under a section still holding hidden rows: reveals the next batch.
        static var showMore: String { localized("Show more") }
        /// The quiet line when the load failed; the popup said why, the screen offers the retry.
        static var loadFailedTitle: String { localized("Couldn't load your activity") }
    }
}
