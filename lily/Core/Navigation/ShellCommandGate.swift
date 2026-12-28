import Foundation

/// Whether a menu command (a keyboard shortcut, the iPadOS menu bar) may act on the shell now. It may only while
/// the tabs are what the user sees: a create asked for under anything else would pop its wizard the moment that
/// closed, or be refused by a presentation that already stands, and a tab switched under a sheet moves the screen
/// behind it.
nonisolated struct ShellCommandGate: Equatable, Sendable {
    /// The session shows the shell at all (not the landing).
    let showsShell: Bool
    /// The shell is on its way out under the landing.
    let isLeavingShell: Bool
    /// A page lies over the whole shell: the interests, the welcome offer.
    let isUnderAPage: Bool
    /// The shell asked for its own sheet or cover (the profile, the Premium offer), up or on its way up.
    let holdsShellSheet: Bool
    /// Anything is presented over the window: another screen's wizard, a form, a review or request sheet, an
    /// invite link's sheet, an alert.
    let isPresenting: Bool

    var allows: Bool {
        showsShell && !isLeavingShell && !isUnderAPage && !holdsShellSheet && !isPresenting
    }
}
