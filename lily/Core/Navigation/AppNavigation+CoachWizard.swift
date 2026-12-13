import Foundation

/// The become-a-coach flow as an intent: asked for from outside the Coaches tab (the profile's row), taken by
/// that tab, which owns the flow's presentation, as Explore takes a create.
extension AppNavigation {
    /// Lands on Find and asks the Coaches tab for the become-a-coach flow; the tab takes the intent once it is
    /// on screen and decides what the caller gets (the flow, the sign-in sheet, or the Coaching pane a coach
    /// already has). Nothing in a build without the tab. A caller that stands on the profile sheet lowers it
    /// first and asks once it has gone (`closeProfile()`): the tab presents the flow, and a presentation begun
    /// under a sheet that is still on its way down is refused.
    func requestCoachWizard() {
        guard shows(.coaches) else { return }
        showCoaches(.find)
        pendingCoachWizard = true
    }

    /// The ask made on the profile sheet: the sheet goes down first, and the flow is asked for once it has gone.
    /// A session that ended meanwhile took the ask with it.
    func requestCoachWizardFromProfile() async {
        let generation = shellGeneration
        await closeProfile()
        guard generation == shellGeneration else { return }
        requestCoachWizard()
    }

    /// The Coaches tab takes the intent: answers whether one was waiting, and leaves none behind.
    func takeCoachWizard() -> Bool {
        guard pendingCoachWizard else { return false }
        pendingCoachWizard = false
        return true
    }
}
