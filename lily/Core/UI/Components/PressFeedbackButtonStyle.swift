import SwiftUI

/// Press feedback for a surface that draws itself (a card, a bubble): dimmed and slightly shrunk exactly while the
/// finger holds it, animated fast both ways so the release visibly lets go. Under Reduce Motion the dim stays (a fade
/// in place) and the shrink goes.
struct PressFeedbackButtonStyle: ButtonStyle {
    let motion: MotionPreference

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? DesignTokens.Opacity.pressedCard : 1)
            .scaleEffect(configuration.isPressed && motion.allowsMovement ? DesignTokens.Layout.pressedCardScale : 1)
            .animation(.easeOut(duration: DesignTokens.Duration.fast), value: configuration.isPressed)
    }
}
