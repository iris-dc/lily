import Foundation

/// Copy of a session's new time: the action on the session's page, the page where the start is picked, the card
/// of a proposal that stands, and the questions before one is declined or withdrawn.
nonisolated extension AppBranding.Coaches {
    enum NewTime {
        /// The action on a session's page, and the title of the page it opens.
        static var title: String { localized("New time") }
        /// Over the grid: the time the session has now.
        static func current(_ session: String) -> String { localized("Now: \(session)") }
        static var propose: String { localized("Propose this time") }

        /// The card's first line: who proposes, as the side that reads it is told, in the words the lists'
        /// row under "To answer" has.
        static func proposes(_ person: String) -> String { AppBranding.Coaches.SessionProposals.proposes(person) }
        static var youProposed: String { localized("You proposed a new time") }
        /// For a reader whose side, or the proposer's, this build cannot name.
        static var proposed: String { localized("A new time is proposed") }
        /// Under the proposed time: the time the session has, which it would replace, as the lists say it.
        static func instead(of session: String) -> String { AppBranding.Coaches.SessionProposals.insteadOf(session) }
        /// The proposer's line: whose answer is awaited.
        static func waiting(for person: String) -> String { localized("Waiting for \(person)") }
        static var accept: String { AppBranding.Inbox.accept }
        static var decline: String { AppBranding.Inbox.decline }
        static var withdraw: String { localized("Withdraw") }

        static var declineTitle: String { localized("Decline the new time?") }
        /// What a decline leads to: the proposer, named by their part, is told.
        static func declineMessage(tellingTheCoach: Bool) -> String {
            tellingTheCoach
                ? localized("The coach is told, and the session keeps its time.")
                : localized("The person is told, and the session keeps its time.")
        }
        static var withdrawTitle: String { localized("Withdraw the new time?") }
        static var withdrawMessage: String { localized("The session keeps its time.") }
        /// On the session's page after a withdrawal the other side's accept overtook: why the session moved all
        /// the same.
        static var takenFirst: String {
            localized("The new time was accepted before you withdrew it, so the session has moved.")
        }
        /// The way out of either question.
        static var notNow: String { AppBranding.Coaches.Review.notNow }
    }
}
