import SwiftUI

/// A screen reached by a reference alone (an id and a name): the name titles it at once over the room kept for
/// what is being fetched, and the detail fades in when the fetch answers; what is gone, or a read that failed,
/// says so in that room. The detail stands whole under the waiting screen, which leaves by fading: two opaque
/// screens fading across each other would dim the aurora they share.
struct LoaderScreen<Detail: View>: View {
    let title: String
    let phase: LoadPhase
    /// What the room says when the thing is no longer to be had, and when the read failed.
    let gone: EmptyStateView
    let failed: EmptyStateView
    /// The detail, drawn once the phase says it arrived.
    @ViewBuilder let detail: () -> Detail

    var body: some View {
        ZStack {
            if phase == .arrived {
                detail()
            }
            FadingPresence(isShown: phase != .arrived, animation: .arrival) {
                waiting
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBarOnCompact()
    }

    private var waiting: some View {
        ContentScreen {
            LoadPhaseRoom(phase: phase, gone: gone, failed: failed)
                .arrivalFade(on: phase)
        }
        // One layer, so the fade dims the screen as a whole and not its aurora and grain each by itself.
        .compositingGroup()
        .navigationTitle(title)
    }
}
