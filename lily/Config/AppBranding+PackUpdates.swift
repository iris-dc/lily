import Foundation

/// Copy of what a conversation and the inbox tell of a pack of sessions: the caption of each event's card and
/// notice, the sentence a notice says under it, where a tap leads in words, and the plain line of an update this
/// build cannot name. A conversation's card says the caption over the offer's name; a notice goes to whoever
/// did not act and names who did, in a sentence worded as a session's notice words its own, the offer's name
/// before the word "pack", and so that no verb takes the person's gender.
nonisolated extension AppBranding.Coaches {
    enum PackUpdate {
        static var requestedTitle: String { localized("Pack requested") }
        static var approvedTitle: String { localized("Pack confirmed") }
        static var declinedTitle: String { localized("Pack declined") }
        /// The person who asked took the request back before the coach answered.
        static var withdrawnTitle: String { localized("Request withdrawn") }
        static var closedTitle: String { localized("Pack closed") }
        /// The line of an update a newer backend names.
        static var updated: String { localized("Pack updated") }

        /// "Piotr asks for the Lesson pack": to the coach.
        static func requested(by person: String, offer: String) -> String {
            localized("\(person) asks for the \(offer) pack")
        }
        /// "Marta confirms the Lesson pack": to the person who asked.
        static func approved(by coach: String, offer: String) -> String {
            localized("\(coach) confirms the \(offer) pack")
        }
        static func declined(by coach: String, offer: String) -> String {
            localized("\(coach) declines the \(offer) pack")
        }
        /// "Piotr withdraws the request for the Lesson pack": to the coach, the request taken back unanswered.
        static func withdrawn(by person: String, offer: String) -> String {
            localized("\(person) withdraws the request for the \(offer) pack")
        }
        /// "Marta closes the Lesson pack": to the other side, whichever closed it.
        static func closed(by person: String, offer: String) -> String {
            localized("\(person) closes the \(offer) pack")
        }

        /// What VoiceOver says a tap on a pack's card or notice opens: the pane it lands on, in words. A tap
        /// lands on Coaching or on My sessions, never on Find.
        static func open(_ pane: CoachesSegment) -> String {
            switch pane {
            case .coaching: AppBranding.Coaches.Become.openCoaching
            case .mySessions, .find: openMySessions
            }
        }
        static var openMySessions: String { localized("Open my sessions") }
    }
}
