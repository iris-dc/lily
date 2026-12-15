import Foundation

/// Copy of the sheet a coach approves a request on: the invitation that goes with the approval.
nonisolated extension AppBranding.Coaches {
    enum ApproveInvite {
        static var title: String { localized("Approve and invite") }
        /// Over the field; the person by their first name, as the greeting has them.
        static func fieldTitle(_ name: String) -> String { localized("Your invitation to \(name)") }
        /// The line the field starts with: the person's first name, the day, the time and the venue, each worded
        /// by the system in the app's language; a session without a venue names none.
        static func greeting(name: String, day: String, time: String, place: String?) -> String {
            guard let place else { return localized("Hi \(name), see you on \(day) at \(time).") }
            return localized("Hi \(name), see you on \(day) at \(time) at \(place).")
        }
        /// Under the field: what the approval tells the person by itself, which is less for a session without
        /// a venue.
        static func confirmationNote(hasVenue: Bool) -> String {
            hasVenue ? localized("The confirmation in your chat carries the place, directions and the calendar.")
                : localized("The confirmation in your chat carries the day and the time. Say here where you meet.")
        }
        static var saveUsual: String { localized("Save as my usual text") }
        /// The same switch once the coach left nothing of the usual text they have stored.
        static var removeUsual: String { localized("Remove my usual text") }
        static var send: String { localized("Approve and send") }
        static var withoutMessage: String { localized("Approve without a message") }
        /// Between the generated line and the coach's usual text.
        static let lineBreak = "\n"
    }
}
