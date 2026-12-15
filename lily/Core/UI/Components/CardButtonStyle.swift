import SwiftUI

/// How much a button on a card asks for the eye.
enum CardButtonEmphasis {
    /// The card's main action, in the accent: at most one on a card.
    case primary
    /// Every other action, the ones that cancel or decline included: a shade under the card inside a hairline,
    /// with an ink label.
    case quiet
}

extension View {
    /// A labelled action on a card: a capsule at the size a card has room for, hugging a label in the cards'
    /// button font, so every action on every card is one height and one hand, with a glyph or without. `.primary`
    /// is the accent capsule, `.quiet` the rimmed one with an ink label. Neither is glass: glass inside a glass
    /// card loses its rim, and a control must read as one on every card it stands on.
    func lilyCardButton(_ emphasis: CardButtonEmphasis = .quiet) -> some View {
        buttonStyle(CardButtonStyle(look: emphasis == .primary ? .primary : .quiet))
    }

    /// An action on a card that is a glyph alone (the way to a conversation): the quiet look as a circle as tall
    /// as the capsules of `lilyCardButton(_:)` beside it. The caller names it for assistive technology.
    func lilyCardIconButton() -> some View {
        buttonStyle(CardButtonStyle(look: .icon))
    }
}

/// The look behind `lilyCardButton(_:)` and `lilyCardIconButton()`. A primitive style, since it draws the
/// control and then gives it a tap room: a capsule on a card is lower than a finger, so a tap that lands just
/// beside it still presses it. The room takes none in the layout: the capsule and the circle are laid out as
/// they are drawn, flush with whatever they stand beside, and what keeps two of them apart is the row's own gap
/// (`DesignTokens.Layout.cardControlGap`, `cardControlStackGap`).
struct CardButtonStyle: PrimitiveButtonStyle {
    enum Look {
        case primary
        case quiet
        case icon
    }

    let look: Look

    func makeBody(configuration: Configuration) -> some View {
        CardButtonBody(configuration: configuration, look: look)
    }
}

/// A view of its own, so the button's enabled state is read where the tap beside the capsule is taken.
private struct CardButtonBody: View {
    let configuration: PrimitiveButtonStyleConfiguration
    let look: CardButtonStyle.Look
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(configuration)
            .buttonStyle(CardControlFace(look: look))
            .background {
                // A full control's room, centred on the capsule and reaching past it where the capsule is
                // smaller. It belongs to the button, which assistive technology finds as one element, in the
                // whole of its room. The circle's reaches the control beside it, a gap away, so no strip of
                // the card is left between the two.
                Color.clear
                    .frame(minWidth: DesignTokens.Layout.controlHeight, minHeight: DesignTokens.Layout.controlHeight)
                    .contentShape(.rect)
                    .onTapGesture {
                        if isEnabled { configuration.trigger() }
                    }
                    .accessibilityHidden(true)
                    .padding(.horizontal, look == .icon ? -DesignTokens.Layout.cardControlGap : 0)
            }
    }
}

/// A card's control as it is drawn, answering the finger as a surface that draws itself does.
private struct CardControlFace: ButtonStyle {
    let look: CardButtonStyle.Look

    func makeBody(configuration: Configuration) -> some View {
        CardControlLabel(configuration: configuration, look: look)
    }
}

private struct CardControlLabel: View {
    let configuration: ButtonStyleConfiguration
    let look: CardButtonStyle.Look
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.motion) private var motion
    @Environment(\.dynamicTypeSize) private var typeSize

    private typealias Metrics = DesignTokens.Layout

    var body: some View {
        content
            .font(LilyTheme.Fonts.cardButton)
            .foregroundStyle(look == .primary ? Color.white : Color.lilyInk)
            .background(fill, in: outline)
            .overlay {
                if look != .primary {
                    outline.strokeBorder(Color.lilyInk.opacity(DesignTokens.Opacity.cardControlRim),
                                         lineWidth: Metrics.cardControlRim)
                }
            }
            .contentShape(outline)
            .opacity(isEnabled ? 1 : DesignTokens.Opacity.cardControlDisabled)
            .pressFeedback(isPressed: configuration.isPressed, motion: motion)
    }

    /// A capsule round one line of words; round more, corners with one line's rounding, which is half the
    /// height of a control of one line at this type size.
    private var outline: LineCapsule {
        LineCapsule(lineRadius: typeSize.cardControlLine / 2 + Metrics.cardControlVerticalPadding)
    }

    private var fill: Color {
        look == .primary ? .lilyAccent : .black.opacity(DesignTokens.Opacity.cardControlFill)
    }

    @ViewBuilder private var content: some View {
        if look == .icon {
            // The glyph lies over a line of the capsules' words, so its circle is exactly as tall as they are.
            AsWideAsTall {
                textLine
                    .padding(.vertical, Metrics.cardControlVerticalPadding)
                    .overlay { configuration.label }
            }
        } else {
            ZStack {
                textLine
                configuration.label
                    .labelStyle(.lineHigh)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, Metrics.cardControlPadding)
            .padding(.vertical, Metrics.cardControlVerticalPadding)
        }
    }

    /// The room of one line of the control's words, drawn as nothing.
    private var textLine: some View {
        Text(verbatim: " ").hidden()
    }
}

nonisolated extension DynamicTypeSize {
    /// The height of a line of a card control's words at this type size (`LilyTheme.Fonts.cardButton`).
    var cardControlLine: CGFloat {
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(self))
        return UIFont.preferredFont(forTextStyle: .subheadline, compatibleWith: traits).lineHeight
    }
}

/// A label that is as high as its words: the glyph takes its width beside them and no height, so a line of
/// words is one height with a glyph or without, whatever the glyph.
struct LineHighLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: DesignTokens.Layout.cardControlGlyphGap) {
            configuration.icon
                .frame(height: 0)
            configuration.title
        }
    }
}

extension LabelStyle where Self == LineHighLabelStyle {
    static var lineHigh: LineHighLabelStyle { LineHighLabelStyle() }
}

/// What it holds, in a square as wide as that is tall: a line of words with its room over and under it becomes
/// the box of a circle of one line's height.
private struct AsWideAsTall: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let size = subviews.first?.sizeThatFits(.unspecified) else { return .zero }
        let side = max(size.width, size.height)
        return CGSize(width: side, height: side)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: CGPoint(x: bounds.midX, y: bounds.midY), anchor: .center, proposal: .unspecified)
    }
}
