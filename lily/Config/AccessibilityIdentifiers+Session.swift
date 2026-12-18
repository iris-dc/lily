import Foundation

/// Identifiers of a session's own page, of the next session's card and of a session card's way to the
/// conversation; a UI test that reads one mirrors the literal by hand.
nonisolated extension AccessibilityIdentifiers {
    /// A session's page: how the booking stands, the other person's line, the map, "Where it stands" with the way
    /// to the review, the note, and the writes (the coach's two answers, the cancel at the foot).
    static let sessionPageStatus = "session-page-status"
    static let sessionPagePerson = "session-page-person"
    static let sessionPageMap = "session-page-map"
    static let sessionPageTimeline = "session-page-timeline"
    static let sessionPageRate = "session-page-rate"
    static let sessionPageNote = "session-page-note"
    static let sessionPageApprove = "session-page-approve"
    static let sessionPageDecline = "session-page-decline"
    static let sessionPageCancel = "session-page-cancel"

    /// One button per action of the page's grid: `session-action-message`, `-directions`, `-calendar`.
    static func sessionPageAction(_ action: SessionAction) -> String {
        "session-action-\(action.rawValue)"
    }

    /// One line per step of "Where it stands", by what it says: `session-step-requested`, `-waiting`,
    /// `-confirmed`, `-reminder`, `-ended`.
    static func sessionPageStep(_ kind: SessionStep.Kind) -> String {
        switch kind {
        case .requested: "session-step-requested"
        case .awaitingAnswer, .awaitingBooker: "session-step-waiting"
        case .confirmed: "session-step-confirmed"
        case .reminder: "session-step-reminder"
        case .review: "session-step-review"
        case .ended: "session-step-ended"
        }
    }

    /// The circle on a card of My sessions that opens the conversation with the coach.
    static func sessionMessage(_ id: String) -> String {
        "session-message-\(id)"
    }

    /// The card of the next confirmed session: the card, its lines, which open the session as a tap anywhere on
    /// the card does, and its two buttons.
    static let nextSession = "next-session"
    static let nextSessionOpen = "next-session-open"
    static let nextSessionMessage = "next-session-message"
    static let nextSessionDirections = "next-session-directions"
}
