import SwiftUI

/// The short meter of what a pack has left, drawn beside the words that say the same: on the pack's card under
/// "My packs" and on the Coaching pane. It fills with the pack's own share (`SessionPack.leftShare`) and is not
/// read aloud; the words are.
struct PackLeftMeter: View {
    let share: Double

    var body: some View {
        CapacityMeter(fillRatio: share)
            .frame(width: DesignTokens.Layout.packMeterWidth)
    }
}

#if DEBUG
#Preview {
    ContentScreen {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            PackLeftMeter(share: 1)
            PackLeftMeter(share: 0.4)
            PackLeftMeter(share: 0)
        }
    }
}
#endif
