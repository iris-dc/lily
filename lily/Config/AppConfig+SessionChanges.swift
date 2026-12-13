import Foundation

nonisolated extension AppConfig.Coaches {
    /// The longest summary of a session's notes, counted in code points as the backend counts it.
    static let notesSummaryLimit = 1000
    /// The longest homework of a session's notes, in code points.
    static let notesHomeworkLimit = 600
}

nonisolated extension AppConfig.API.Paths {
    /// `POST` proposes a new time for the session, `DELETE` takes the caller's own proposal back.
    static func bookingProposal(id: String) -> String {
        "\(booking(id: id))/proposal"
    }

    /// `POST`: the side that did not propose takes the new time.
    static func bookingProposalAccept(id: String) -> String {
        "\(bookingProposal(id: id))/accept"
    }

    /// `POST`: the side that did not propose keeps the session's time.
    static func bookingProposalDecline(id: String) -> String {
        "\(bookingProposal(id: id))/decline"
    }

    /// `PUT` writes the coach's notes on a finished session, `DELETE` takes them down.
    static func bookingNotes(id: String) -> String {
        "\(booking(id: id))/notes"
    }

    /// `GET`: the starts the booking could move to, for its two parties.
    static func bookingSlots(id: String) -> String {
        "\(booking(id: id))/slots"
    }
}
