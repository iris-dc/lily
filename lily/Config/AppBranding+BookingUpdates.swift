import Foundation

/// Copy of the chat rows that say what became of a session: the card of an approval, a decline or a cancellation,
/// of a new time proposed, accepted, declined or taken back, and of the coach's notes, and the plain line of an
/// update this build cannot name. The first three captions and the other side's sentences are the notices'
/// (`AppBranding.Coaches.Notice`); the inbox's notices of a new time and of the notes read the copy here, and
/// the line under a proposed time is the lists' (`SessionProposals.insteadOf`). The other side's sentences
/// are worded so that no verb takes the person's gender.
nonisolated extension AppBranding.Coaches {
    enum BookingUpdate {
        /// The line of an update a newer backend names.
        static var updated: String { localized("Session updated") }
        /// The card's line for whoever called the session off; the other side reads the notice's sentence.
        static func youCancelled(offer: String) -> String { localized("You cancelled \(offer)") }
        /// The short title of the card's way into the calendar; read aloud as the session page's "Add to calendar".
        static var calendar: String { localized("Calendar") }

        static var timeProposedTitle: String { localized("New time proposed") }
        static var timeAcceptedTitle: String { localized("New time confirmed") }
        static var timeDeclinedTitle: String { localized("New time declined") }
        static var timeWithdrawnTitle: String { localized("New time withdrawn") }
        /// "Marta proposes a new time for Lesson": to the side that answers.
        static func timeProposed(by person: String, offer: String) -> String {
            localized("\(person) proposes a new time for \(offer)")
        }
        /// The card's line for whoever proposed.
        static func youProposedTime(offer: String) -> String { localized("You proposed a new time for \(offer)") }
        /// "Marta accepts the new time for Lesson": the notice to the side that proposed.
        static func timeAccepted(by person: String, offer: String) -> String {
            localized("\(person) accepts the new time for \(offer)")
        }
        /// The card's line once the proposed time was declined or taken back, whoever reads it.
        static func keepsItsTime(offer: String) -> String { localized("\(offer) keeps its time") }
        /// "Lesson with Marta keeps its time": the notice to the side whose proposal was declined.
        static func keepsItsTime(offer: String, with person: String) -> String {
            localized("\(offer) with \(person) keeps its time")
        }

        /// The caption of the coach's notes; neither the card nor the notice carries a word of them.
        static var notesTitle: String { localized("Session notes") }
        /// "Marta leaves notes on Lesson": to the person who booked.
        static func notesLeft(by coach: String, offer: String) -> String { localized("\(coach) leaves notes on \(offer)") }
        /// The card's line for the coach who wrote them.
        static func youLeftNotes(offer: String) -> String { localized("You left notes on \(offer)") }
    }
}
