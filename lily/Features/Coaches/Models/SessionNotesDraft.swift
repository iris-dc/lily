import Foundation

/// The coach's notes on a finished session as their sheet fills them: what was worked on is required, the homework
/// is not. Both travel trimmed, and a blank homework not at all.
nonisolated struct SessionNotesDraft: Hashable, Sendable {
    /// A rule of the notes' route the draft breaks.
    enum Issue: CaseIterable, Hashable, Sendable {
        case summaryMissing
        case summaryTooLong
        case homeworkTooLong
    }

    var summary: String
    var homework: String

    init(summary: String = "", homework: String = "") {
        self.summary = summary
        self.homework = homework
    }

    /// What an edit starts from: the stored notes, or nothing for the first write.
    init(notes: BookingNotes?) {
        self.init(summary: notes?.summary ?? "", homework: notes?.homework ?? "")
    }

    var trimmedSummary: String { summary.trimmed }
    /// The homework as it is sent; `nil` when nothing but whitespace was written.
    var trimmedHomework: String? { homework.nonBlankTrimmed }

    /// Every rule the draft breaks, the summary's first; lengths are counted in code points, as the backend
    /// counts them.
    var issues: [Issue] {
        var found: [Issue] = []
        if trimmedSummary.isEmpty { found.append(.summaryMissing) }
        if trimmedSummary.codePointCount > AppConfig.Coaches.notesSummaryLimit { found.append(.summaryTooLong) }
        if (trimmedHomework?.codePointCount ?? 0) > AppConfig.Coaches.notesHomeworkLimit { found.append(.homeworkTooLong) }
        return found
    }

    var isValid: Bool { issues.isEmpty }

    /// Whether `notes` are this draft as the backend stored it: how a save whose answer was lost is recognised,
    /// and how a sheet tells that nothing was edited.
    func describes(_ notes: BookingNotes) -> Bool {
        notes.summary == trimmedSummary && notes.homework == trimmedHomework
    }
}
