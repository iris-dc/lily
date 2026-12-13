import Foundation

/// Copy of a finished session's notes: the section on the session's page, the sheet the coach writes them on, and
/// the mark of a card whose session has some.
nonisolated extension AppBranding.Coaches {
    enum Notes {
        /// The section's caption on the session's page, and the sheet's title.
        static var title: String { localized("Session notes") }
        /// The block under what was worked on: what to do before the next session.
        static var homework: String { localized("Homework") }
        /// The short mark a finished session's card shows when it has notes.
        static var cardMark: String { localized("Notes") }

        /// To the coach of a finished session nothing is written about yet.
        static var invitation: String {
            localized("Write down what you worked on and what to practise. Your client reads it here.")
        }
        static var write: String { localized("Write notes") }
        static var edit: String { AppBranding.Events.Edit.action }
        /// Beside the moment the notes were written, once they were changed.
        static var edited: String { localized("edited (notes)") }

        /// Over the sheet's two fields.
        static var summaryField: String { localized("What you worked on") }
        static var homeworkField: String { localized("Homework, optional") }
        static var save: String { AppBranding.Events.Edit.save }

        /// Under the fields of notes that exist, and the word that confirms the question it raises.
        static var remove: String { localized("Remove notes") }
        static var removeTitle: String { localized("Remove these notes?") }
        static var removeMessage: String { localized("Your client will no longer see them.") }

        /// When the notes were written, as the section's last line: "Tue 8 Dec, 20:00", and once they were
        /// changed "Tue 8 Dec, 20:00 · edited".
        static func stamp(_ moment: String, isEdited: Bool) -> String {
            AppBranding.Groups.caption(isEdited ? [moment, edited] : [moment])
        }
    }
}
