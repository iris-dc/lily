import SwiftUI

/// How far something has come, as a line that fills: an upload's share. Nothing in the app spins, and this does
/// not either. VoiceOver reads the share as a percentage under the label it is given.
struct ProgressLine: View {
    /// Zero to one.
    let progress: Double
    let label: String

    private var share: Double { CapacityFill.share(progress) }

    var body: some View {
        Capsule()
            .fill(Color.primary.opacity(DesignTokens.Opacity.progressTrack))
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    Capsule()
                        .fill(Color.lilyAccent)
                        .frame(width: proxy.size.width * share)
                }
            }
            .clipShape(.capsule)
            .frame(height: DesignTokens.Layout.progressLineHeight)
            .animation(.easeOut(duration: DesignTokens.Duration.fast), value: share)
            .accessibilityElement()
            .accessibilityLabel(label)
            .accessibilityValue(share.formatted(.percent.precision(.fractionLength(0)).locale(AppLocale.locale)))
    }
}
