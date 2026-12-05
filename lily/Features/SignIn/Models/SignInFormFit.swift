import CoreGraphics

/// What the email form needs of the sheet it rests in. The sheet rests half while what the form says shows there,
/// and otherwise as tall as shows the form's whole column: the sign-up form, with its agreement under the buttons,
/// is taller than half a phone, and its last lines stood cut at the sheet's edge. The column's height is the
/// form's to report; what stands around a page of the sheet is read from the options page, which is at rest when
/// it is read: on the form itself the keyboard and the push move those insets about.
nonisolated struct SignInFormFit: Equatable {
    /// The form's column, its padding included; zero while no form is laid out.
    var contentHeight: CGFloat = 0
    /// What stands over a page of the sheet: the bar.
    var topInset: CGFloat = 0
    /// The sheet's own bottom inset, which a page may draw under.
    var bottomInset: CGFloat = 0

    /// The height of the resting sheet that shows the whole column, or `nil` where the half sheet, `half` tall,
    /// already shows all of it but the column's own padding at the foot. Heights are the sheet's content's, the
    /// room under the bottom inset left out, which is how a detent is measured.
    func restHeight(overHalf half: CGFloat, footPadding: CGFloat) -> CGFloat? {
        guard contentHeight > 0 else { return nil }
        let whole = contentHeight + topInset - bottomInset
        return whole - footPadding > half ? whole : nil
    }
}
