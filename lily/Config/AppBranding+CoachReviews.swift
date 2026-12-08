import Foundation

/// Copy of writing a review and of what the app says about a booking elsewhere: the inbox's cards, the chat's
/// request card and Settings' two switches.
nonisolated extension AppBranding.Coaches {
    /// The review sheet: the question, the quick tags, the optional text.
    enum Review {
        /// The sheet's question; the coach by their whole name, since the app knows no first names.
        static func title(coach: String) -> String { localized("How was your session with \(coach)?") }
        static var notNow: String { localized("Not now") }
        /// Over the quick tags.
        static var tagsCaption: String { localized("What stood out?") }
        static var textPlaceholder: String { localized("Tell others how it went (optional)") }
        static var post: String { localized("Post review") }
        /// On a coach's page, while the caller has a finished session with them not yet reviewed.
        static var write: String { localized("Write a review") }
        /// A star of the input, read aloud.
        static func stars(_ count: Int) -> String { localized("\(count) stars") }
        static var report: String { localized("Report review") }
    }

    /// A notice about a booking: the inbox's five cards, the Chats row's caption and the chat's request card.
    enum Notice {
        static var requestedTitle: String { localized("Session request") }
        static var approvedTitle: String { localized("Session confirmed") }
        static var declinedTitle: String { localized("Request declined") }
        static var cancelledTitle: String { localized("Session cancelled") }
        static var reminderTitle: String { localized("Session reminder") }
        /// "Piotr asks for Lesson": who asked the coach for which offer.
        static func requested(by booker: String, offer: String) -> String { localized("\(booker) asks for \(offer)") }
        /// "Private lesson with Marta Kowalska is confirmed", worded so that no verb takes the coach's gender.
        static func approved(by coach: String, offer: String) -> String { localized("\(offer) with \(coach) is confirmed") }
        static func declined(by coach: String, offer: String) -> String { localized("\(coach) can't take \(offer)") }
        /// The other side called the session off.
        static func cancelled(by person: String, offer: String) -> String { localized("\(person) cancels \(offer)") }
        /// "Private lesson with Marta Kowalska": what a reminder is about.
        static func session(offer: String, with person: String) -> String { localized("\(offer) with \(person)") }
        static var openCoaching: String { localized("Open Coaching") }
        static var openSessions: String { localized("Open My sessions") }
        /// The chat card's line when the caller is the one who asked.
        static func youRequested(offer: String) -> String { localized("You asked for \(offer)") }
    }
}
