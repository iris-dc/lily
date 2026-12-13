import Foundation

/// Identifiers of a finished session's notes on its page and of the sheet the coach writes them on; a UI test
/// that reads one mirrors the literal by hand.
nonisolated extension AccessibilityIdentifiers {
    /// The section on the session's page: what was worked on, the homework, when the notes were written, and the
    /// coach's two ways to the sheet (the first write, an edit).
    static let sessionNotes = "session-notes"
    static let sessionNotesSummary = "session-notes-summary"
    static let sessionNotesHomework = "session-notes-homework"
    static let sessionNotesStamp = "session-notes-stamp"
    static let sessionNotesWrite = "session-notes-write"
    static let sessionNotesEdit = "session-notes-edit"

    /// The sheet: its two fields, Save and Cancel, and under the fields of notes that exist the way to remove them.
    static let sessionNotesSummaryField = "session-notes-summary-field"
    static let sessionNotesHomeworkField = "session-notes-homework-field"
    static let sessionNotesSave = "session-notes-save"
    static let sessionNotesCancel = "session-notes-cancel"
    static let sessionNotesRemove = "session-notes-remove"
}
