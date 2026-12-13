import SwiftUI

/// The system's calendar editor behind a seam, so a screen names no EventKit type. The editor is the system's own
/// and runs outside the app: the app asks for no calendar access and never learns what the calendars hold.
protocol CalendarEditing {
    associatedtype Editor: View

    /// The editor for a new event filled in from `draft`, to be presented as a sheet; it lowers the sheet itself
    /// once the user saves or cancels.
    func editor(for draft: CalendarDraft) -> Editor
}
