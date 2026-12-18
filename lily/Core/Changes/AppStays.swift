import SwiftUI

/// Counts the times the app went to the background: the stay it is in now. What reaches the backend while the
/// app is away reaches a screen by no notice, so a copy read in an earlier stay is older than the app's last
/// return: a screen stamps what it reads with the stay it asked in, and one that writes on a copy holds the
/// stamp against the stay it is in. Only the background counts. While the scene is merely inactive (Control
/// Centre, a system alert, the app switcher's peek) the app keeps its realtime connection and hears what
/// changes. One instance for the app, told by the root view.
@Observable
final class AppStays {
    private(set) var current = 0

    func appWentToBackground() {
        current += 1
    }
}

extension View {
    /// Tells `stays` each time the scene reaches the background. It stands on the root view, where the scene's
    /// phase is read for the app's whole life: a page under a pushed one, or under a sheet, is told nothing by
    /// its own view.
    func countsStays(_ stays: AppStays) -> some View {
        modifier(StayCounter(stays: stays))
    }
}

private struct StayCounter: ViewModifier {
    let stays: AppStays
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content.onChange(of: scenePhase) {
            if scenePhase == .background { stays.appWentToBackground() }
        }
    }
}
