import SwiftUI

/// The how-full panel of the event detail: a tall capsule whose accent fill slides to the occupied share, the count
/// riding on it ("6 of 10 joined"); amber when nearly full, muted when full (the `CapacityMeter` colours). The fill
/// slides in on appear and follows every join and leave; under Reduce Motion it just is. Cards keep the thin
/// `CapacityMeter`; a game without a limit has no share to fill, so its caller shows the count as a plain caption.
struct CapacityPanel: View {
    let fillRatio: Double
    let text: String
    var isFull = false
    var isNearlyFull = false
    @Environment(\.motion) private var motion
    @State private var shownRatio: Double = 0

    var body: some View {
        Text(text)
            .font(LilyTheme.Fonts.caption)
            .padding(.horizontal, DesignTokens.Spacing.md)
            .frame(maxWidth: .infinity, minHeight: DesignTokens.Layout.capacityPanelHeight, alignment: .leading)
            .background {
                Capsule()
                    .fill(Color.lilyInk.opacity(DesignTokens.Opacity.capacityTrack))
                    .overlay(alignment: .leading) {
                        GeometryReader { proxy in
                            Capsule()
                                .fill(fillStyle)
                                .frame(width: fillWidth(in: proxy.size.width))
                                .frame(maxHeight: .infinity)
                        }
                    }
                    .clipShape(.capsule)
            }
            .onChange(of: fillRatio, initial: true) { _, ratio in
                guard motion.allowsMovement else {
                    shownRatio = ratio
                    return
                }
                withAnimation(.spring(duration: DesignTokens.Duration.normal)) { shownRatio = ratio }
            }
            .accessibilityElement(children: .combine)
    }

    /// At least the capsule's own round end once anyone is in, so a low share still reads as a fill.
    private func fillWidth(in width: CGFloat) -> CGFloat {
        guard shownRatio > 0 else { return 0 }
        return min(max(width * shownRatio, DesignTokens.Layout.capacityPanelHeight), width)
    }

    private var fillStyle: AnyShapeStyle {
        if isFull { return AnyShapeStyle(.secondary) }
        if isNearlyFull { return AnyShapeStyle(Color.lilySecondary) }
        return AnyShapeStyle(Color.lilyAccent)
    }
}

extension CapacityPanel {
    /// An event's share of its capacity with its count; callers gate on `playerLimit.hasCapacity`.
    init(event: SportEvent) {
        self.init(fillRatio: event.fillRatio,
                  text: event.capacityText,
                  isFull: event.isFull,
                  isNearlyFull: event.isNearlyFull)
    }
}

#Preview {
    ContentScreen {
        VStack(spacing: DesignTokens.Spacing.lg) {
            CapacityPanel(fillRatio: 0.6, text: "6 of 10 joined")
            CapacityPanel(fillRatio: 0.9, text: "9 of 10 joined", isNearlyFull: true)
            CapacityPanel(fillRatio: 1, text: "Full", isFull: true)
        }
        .padding()
    }
}
