import SwiftUI

/// A card that opens something wherever it is tapped and carries controls of its own. The card is one real
/// button, and it answers the finger as the app's cards do (`pressFeedback(isPressed:motion:)`). It keeps the
/// controls' room as the last of its content (`room`), and the controls themselves stand over that room, outside
/// the button: a tap on one is never the card's, and assistive technology finds the card and each control
/// apart. Everything else on the card opens, its padding and the room between two controls included. While the
/// card is held its controls dim and shrink with it, as one surface.
struct OpenableCard<Card: View, Controls: View>: View {
    /// The button that opens: the card's lines, read as one element.
    let identifier: String
    /// How far inside the card's edges its content stands, where the controls are laid over their room.
    let inset: CGFloat
    let onOpen: () -> Void
    /// The card as it is drawn, round `room`: the room of the controls, which stands last in the card's
    /// content, at its leading edge and `inset` from the card's own.
    @ViewBuilder let card: (_ room: CardControlsRoom<Controls>) -> Card
    @ViewBuilder let controls: () -> Controls

    @Environment(\.motion) private var motion
    @State private var isPressed = false

    var body: some View {
        Button(action: onOpen) {
            card(CardControlsRoom(controls: controls))
        }
        .buttonStyle(PressReportingButtonStyle(isPressed: $isPressed))
        .lilyHoverable()
        .accessibilityIdentifier(identifier)
        .overlay(alignment: .bottomLeading) {
            controls().padding(inset)
        }
        .pressFeedback(isPressed: isPressed, motion: motion)
    }
}

/// The room a card keeps for its controls: as large as they are, drawn as nothing, taking no tap and read by
/// nobody.
struct CardControlsRoom<Controls: View>: View {
    @ViewBuilder let controls: () -> Controls

    var body: some View {
        controls()
            .hidden()
            .accessibilityHidden(true)
    }
}

/// A button that draws nothing of a press itself and tells it to whoever draws the card: the card and the
/// controls over it answer together, and the controls are no part of the button's label.
private struct PressReportingButtonStyle: ButtonStyle {
    @Binding var isPressed: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { _, pressed in
                isPressed = pressed
            }
    }
}

/// The preview's controls under a name: the card's closure is given its room by type.
private struct PreviewControls: View {
    var body: some View {
        CardButtonsRow {
            Button("Approve") {}
                .lilyCardButton(.primary)
            Button("Decline") {}
                .lilyCardButton()
        }
    }
}

#if DEBUG
#Preview {
    let open: () -> Void = {}
    ContentScreen {
        OpenableCard(identifier: "card",
                     inset: DesignTokens.Layout.cardInset,
                     onOpen: open) { (room: CardControlsRoom<PreviewControls>) in
            GlassCard {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                    Text("Private lesson")
                        .font(LilyTheme.Fonts.itemTitle)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    room
                }
            }
        } controls: {
            PreviewControls()
        }
        .padding()
    }
}
#endif
