import Foundation

/// Copy of the page a session request's sheet turns into once the request was sent, with "Say hello".
nonisolated extension AppBranding.Coaches {
    enum RequestSent {
        static var title: String { localized("Request sent") }
        static var sayHello: String { localized("Say hello") }
        /// The ready lines, sent to the coach as they stand: what one says or asks before a first session,
        /// whatever the sport.
        static var firstSession: String { localized("It's my first session") }
        static var whatToBring: String { localized("What should I bring?") }
        static var whereToMeet: String { localized("Where exactly do we meet?") }
        /// The field's placeholder, with the name the coach is called by.
        static func writeTo(_ coach: String) -> String { localized("Write to \(coach)…") }
        /// What VoiceOver says of a ready line that went out.
        static var sent: String { localized("Sent") }
    }
}
