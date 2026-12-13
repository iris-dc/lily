import SwiftUI

nonisolated extension DesignTokens.Symbols {
    /// The mark of a session's notes: beside a card's "Notes".
    static let sessionNotes = "note.text"
    /// The mark beside "Homework" on a session's page.
    static let homework = "checklist"
    /// On the coach's way to the first write.
    static let writeNotes = "square.and.pencil"
}

nonisolated extension DesignTokens.Layout {
    /// The sheet's field for what was worked on: room for a short paragraph, growing with more.
    static let notesSummaryLines = 4...12
    /// The sheet's field for the homework: room for a line or two, growing with more.
    static let notesHomeworkLines = 2...8
}
