import SwiftUI

/// How far a floating button rises to stand clear of a panel that came up under it. The "+" on the Explore map
/// rides above the map's panel instead of leaving: a round red button that went and came back in the corner where
/// the panel's own round and red buttons stand read as a blink, however smoothly it faded.
nonisolated enum FloatingButtonLift {
    /// What the button does about a new place to stand.
    enum Move: Equatable {
        /// Up with the panel, at once.
        case rise
        /// Down, once `wait` has passed.
        case fall(after: TimeInterval)
        /// No room above the panel: out of sight.
        case giveWay
        /// Room again: to its place unseen, and into sight once `wait` has passed.
        case comeBack(after: TimeInterval)
    }

    /// The rise for a panel reaching `panelReach` above the bottom edge the button and the panel are both laid out
    /// from; zero with no panel, and for one that stays under the resting button. `nil` where the room above the
    /// panel cannot hold the button under what stands in the top corner (a pulled-up panel on a short screen):
    /// the button then gives way.
    static func lift(panelReach: CGFloat, buttonHeight: CGFloat, containerHeight: CGFloat) -> CGFloat? {
        guard panelReach > 0 else { return 0 }
        let rest = DesignTokens.Layout.floatingButtonBottomPadding
        let lift = max(panelReach + DesignTokens.Layout.floatingButtonPanelGap - rest, 0)
        let top = rest + lift + buttonHeight
        return top <= containerHeight - DesignTokens.Layout.floatingButtonTopClearance ? lift : nil
    }

    /// How the button gets from `lift` to `target`. It never comes down or back into a panel still on its way
    /// out: one that has gone (no reach left) fades where it stood, one that folds takes the panel's own time,
    /// which a button coming down beside it keeps pace with and one coming back into sight waits out.
    static func move(from lift: CGFloat, to target: CGFloat?, isAway: Bool) -> Move {
        guard let target else { return .giveWay }
        let gone = target == 0
        if isAway {
            return .comeBack(after: gone ? DesignTokens.Duration.mapPanelLeave : DesignTokens.Duration.normal)
        }
        if target > lift { return .rise }
        return .fall(after: gone ? DesignTokens.Duration.mapPanelLeave : 0)
    }
}

/// Rests a floating button over the bottom edge of its container and carries it up with a panel and back down
/// after it (`FloatingButtonLift.move`). Up faster than the panel grows, so the button keeps ahead of the panel's
/// edge once the panel's height is known. Where there is no room above the panel the button fades away, and back
/// once there is. Moved or faded, never taken out of the tree, so its return is this modifier's to time.
private struct RidesAbovePanel: ViewModifier {
    let panelReach: CGFloat
    let containerHeight: CGFloat
    @State private var buttonHeight: CGFloat = 0
    @State private var lift: CGFloat = 0
    @State private var isAway = false
    /// Off from the moment the button gives way until it is back in sight, so nothing unseen takes a touch.
    @State private var takesTouches = true
    @Environment(\.motion) private var motion

    private var target: CGFloat? {
        FloatingButtonLift.lift(panelReach: panelReach, buttonHeight: buttonHeight, containerHeight: containerHeight)
    }

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { buttonHeight = $0 }
            .offset(y: -lift)
            .opacity(isAway ? 0 : 1)
            .allowsHitTesting(takesTouches)
            .padding(.bottom, DesignTokens.Layout.floatingButtonBottomPadding)
            .onChange(of: target, initial: true) { _, target in move(to: target) }
    }

    private func move(to target: CGFloat?) {
        let fade = Animation.easeInOut(duration: DesignTokens.Duration.fast)
        switch FloatingButtonLift.move(from: lift, to: target, isAway: isAway) {
        case .giveWay:
            takesTouches = false
            withAnimation(fade) { isAway = true }
        case .comeBack(let wait):
            lift = target ?? 0
            // A panel that cuts instead of moving leaves nothing to wait for.
            withAnimation(fade.delay(motion.allowsMovement ? wait : 0)) {
                isAway = false
            } completion: {
                takesTouches = !isAway
            }
        case .rise:
            withAnimation(motion.allowsMovement ? .snappy(duration: DesignTokens.Duration.fast) : nil) {
                lift = target ?? 0
            }
        case .fall(let wait):
            let fall = Animation.snappy(duration: DesignTokens.Duration.normal).delay(wait)
            withAnimation(motion.allowsMovement ? fall : nil) { lift = target ?? 0 }
        }
    }
}

extension View {
    /// On a floating button in a container `containerHeight` tall: rests it `floatingButtonBottomPadding` above the
    /// container's bottom edge, and rides it above a panel that reaches `panelReach` up from that edge (zero with
    /// none).
    func ridesAbovePanel(reach panelReach: CGFloat, in containerHeight: CGFloat) -> some View {
        modifier(RidesAbovePanel(panelReach: panelReach, containerHeight: containerHeight))
    }
}
