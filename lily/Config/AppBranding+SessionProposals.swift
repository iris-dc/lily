import Foundation

nonisolated extension AppBranding.Coaches {
    /// A new time proposed for a session, as My sessions and the Coaching pane say it: the row under "To answer"
    /// and the line on the session's card.
    enum SessionProposals {
        /// The heading of a row under "To answer": who proposes, by the name their cards show.
        static func proposes(_ name: String) -> String { localized("\(name) proposes a new time") }

        /// Under the proposed time on that row: the time the session has now, by its date.
        static func insteadOf(_ time: String) -> String { localized("Instead of \(time)") }

        /// A card's line to the side that did not propose.
        static func proposed(_ time: String) -> String { localized("New time proposed: \(time)") }

        /// A card's line to the side that proposed, `role`, which waits for the other by the name they are
        /// called by. Two keys: a language that does not decline a name says whose answer it is before it.
        static func waiting(_ time: String, for name: String, as role: BookingRole) -> String {
            role == .coach
                ? localized("You proposed \(time), waiting for \(name) (the client)")
                : localized("You proposed \(time), waiting for \(name) (the coach)")
        }
    }
}
