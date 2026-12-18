import Foundation

/// Copy of a session's own page and of the card of the next session.
nonisolated extension AppBranding.Coaches {
    /// A session's page: its title, the grid's actions, "Where it stands" and the note.
    enum SessionPage {
        static var title: String { localized("Session") }
        /// What a card that leads to the page reads aloud: a notice in the inbox, the request card in a chat.
        static var open: String { localized("Open session") }
        static var directions: String { localized("Directions") }
        static var addToCalendar: String { localized("Add to calendar") }
        static var standing: String { localized("Where it stands") }
        static var note: String { localized("Note for the coach") }

        /// The first line of "Where it stands"; the schedule's legend has its own "Requested", a half hour's.
        static var requested: String { localized("Requested (session)") }
        /// Whose answer a request waits for, by name, as the person who booked reads it: the coach's. Languages
        /// that name the part say "the coach" here.
        static func awaiting(_ coach: String) -> String { localized("Waiting for \(coach)'s answer") }
        /// The same as the coach reads it of a time they proposed: the answer of the person who booked, who
        /// is the client in the languages that name the part.
        static func awaitingClient(_ client: String) -> String { localized("Waiting for \(client)'s answer (client)") }
        static var awaitingYou: String { localized("Waiting for your answer") }
        static var reminder: String { localized("Reminder an hour before") }
        static var rate: String { localized("Rate your session") }

        /// Who called a session off, as the side `viewer` is on reads it: themselves, or the other side by its
        /// part, never by a name a verb would have to agree with. A side this build cannot name says no more
        /// than the chip.
        static func cancelled(by side: BookingRole?, for viewer: BookingRole) -> String {
            guard let side, !side.isUnknown else { return AppBranding.Coaches.statusCancelled }
            let isViewersOwn = (side == .coach) == (viewer == .coach)
            if isViewersOwn { return localized("Cancelled by you") }
            return side == .coach ? localized("Cancelled by the coach") : localized("Cancelled by the client")
        }
    }

    /// The card of the next confirmed session, on My sessions and on Home.
    enum NextSession {
        static var caption: String { localized("Your next session") }
    }
}
