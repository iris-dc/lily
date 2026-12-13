import Foundation

/// Identifiers of what My sessions and the Coaching pane say about a new time and about a session's notes; a UI
/// test that reads one mirrors the literal by hand.
nonisolated extension AccessibilityIdentifiers {
    /// My sessions' first section while a coach's new time waits for the caller's answer, and the number beside
    /// its heading.
    static let sessionsToAnswer = "sessions-to-answer"
    static let sessionsToAnswerCount = "sessions-to-answer-count"

    /// One new time to answer, on either pane: the row that leads to the session's page.
    static func proposalToAnswer(_ id: String) -> String {
        "proposal-answer-\(id)"
    }

    /// The mark on a finished session's card that its coach wrote notes on it.
    static func sessionNotesMark(_ id: String) -> String {
        "session-card-notes-\(id)"
    }
}
