import SwiftUI

/// What stands where a thing reached by a reference is not drawn: room while it is awaited, and the word that it
/// is gone or that the read failed. It takes the phase as a value, so the state a fade is taking away stays what
/// it was.
struct LoadPhaseRoom: View {
    let phase: LoadPhase
    let gone: EmptyStateView
    let failed: EmptyStateView

    var body: some View {
        switch phase {
        case .waiting, .arrived: LoadingSpace()
        case .gone: gone
        case .failed: failed
        }
    }
}
