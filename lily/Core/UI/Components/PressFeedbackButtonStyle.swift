import SwiftUI

/// Press feedback for a surface that draws itself (a card, a bubble): dimmed and slightly shrunk exactly while the
/// finger holds it, animated fast both ways so the release visibly lets go. Under Reduce Motion the dim stays (a fade
/// in place) and the shrink goes.
struct PressFeedbackButtonStyle: ButtonStyle {
    let motion: MotionPreference

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .pressFeedback(isPressed: configuration.isPressed, motion: motion)
    }
}

extension View {
    /// The look of `PressFeedbackButtonStyle` on whatever is held: the button's own label, or a card together
    /// with what stands over it (`OpenableCard`).
    func pressFeedback(isPressed: Bool, motion: MotionPreference) -> some View {
        opacity(isPressed ? DesignTokens.Opacity.pressedCard : 1)
            .scaleEffect(isPressed && motion.allowsMovement ? DesignTokens.Layout.pressedCardScale : 1)
            .animation(.easeOut(duration: DesignTokens.Duration.fast), value: isPressed)
    }
}
