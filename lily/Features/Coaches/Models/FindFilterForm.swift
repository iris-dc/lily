import Foundation

/// Whether Find's filter form is up. The form is Find's alone: its presenter, the toolbar's button, stands on
/// that pane only, and a form left up when the pane changed under it (a notice's landing while it showed) would
/// present itself again, unasked, the next time Find came back.
nonisolated struct FindFilterForm: Equatable, Sendable {
    var isPresented = false

    /// The Coaches root shows `pane`: one that is not Find holds no filter form, shown or pending.
    mutating func paneChanged(to pane: CoachesSegment) {
        if pane != .find { isPresented = false }
    }
}
