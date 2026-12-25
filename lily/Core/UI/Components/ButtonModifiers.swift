import SwiftUI

extension View {
    /// The app's primary call-to-action look: prominent glass capsule in the accent color at the native large size.
    /// `.flexible` fills the available width, `.fitted` hugs the label. `controlSize: nil` keeps the size of the
    /// surroundings, for a toolbar, which sizes its items itself (44pt, matching no control size).
    func lilyProminentButton(sizing: ButtonSizing = .flexible, controlSize: ControlSize? = .large) -> some View {
        buttonStyle(.glassProminent)
            .tint(Color.lilyAccent)
            .lilyButtonMetrics(sizing: sizing, controlSize: controlSize)
    }

    /// Secondary action look: the system's glass capsule over the app's dark underlay (`LilyTheme.glass`) at the
    /// native large size, or at `controlSize` where a capsule sits inside a row or a card (`.regular` beside a 40pt avatar). `.glass` colours its label (text, symbols and
    /// spinner) from the tint: the accent by default, or `labelColor` where the label should read as ink.
    /// (`tint(nil)` would not restore the accent; it leaves the label in the primary colour.)
    func lilyGlassButton(sizing: ButtonSizing = .flexible,
                         controlSize: ControlSize? = .large,
                         labelColor: Color? = nil) -> some View {
        buttonStyle(.glass)
            .tint(labelColor ?? .accentColor)
            .lilyButtonMetrics(sizing: sizing, controlSize: controlSize)
            .glassUnderlay(in: .capsule)
    }

    /// The floating action look (the "+" on Explore): a prominent glass circle in the accent colour. The circle takes its
    /// diameter from the extra-large control size, never from a frame on the label, like every other button, then scales
    /// up slightly (`floatingButtonScale`) — the transform grows the drawn circle and
    /// its hit area together, the one way to a size between the fixed control sizes.
    func lilyFloatingActionButton() -> some View {
        lilyIconButton(controlSize: .extraLarge)
            .scaleEffect(DesignTokens.Layout.floatingButtonScale)
    }

    /// A glyph in a prominent glass circle (Send in the chat composer). At `.large` the circle stands as tall as a
    /// `lilyField()`, so the two read as one row.
    func lilyIconButton(controlSize: ControlSize = .large) -> some View {
        buttonStyle(.glassProminent)
            .tint(Color.lilyAccent)
            .buttonBorderShape(.circle)
            .controlSize(controlSize)
    }

    /// A glyph in a plain glass circle, the quiet sibling of `lilyIconButton()`: the attach menu beside the composer's
    /// field, the viewer's Close and Share. The label reads as ink, like every glass button that is not a call to action.
    /// `.regular` is for a circle inside a line of text (the arrows beside a week's title).
    func lilyGlassIconButton(controlSize: ControlSize = .large) -> some View {
        buttonStyle(.glass)
            .tint(Color.lilyInk)
            .buttonBorderShape(.circle)
            .controlSize(controlSize)
            .glassUnderlay(in: .circle)
    }

    /// A text-only action ("See all", Reset, "Resend code", the terms' links): the label in ink (the accent reads at
    /// about 3:1 as small text over the aurora, so it never colours one), `.secondary` while disabled, dimmed while
    /// pressed, with the standard 44pt hit area built in. `color` is for a label on another fill (white on the caller's
    /// bubble); the accent stays on marks and the prominent capsule.
    func lilyTextButton(font: Font = LilyTheme.Fonts.button,
                        color: Color = .lilyInk,
                        minHeight: CGFloat = DesignTokens.Layout.controlHeight) -> some View {
        buttonStyle(LilyTextButtonStyle(font: font, color: color, minHeight: minHeight))
    }

    /// A text-only action that stands in a line of words (the forgotten password's reset beside the password's rule):
    /// `lilyTextButton`'s label laid out as high as its words, so the line is no taller for it, with a control's tap
    /// room behind it that takes no room in the layout, as a card's control has (`ControlTapRoom`). `roomOffset`
    /// moves the room off the words' middle, toward where the screen has room for it.
    func lilyLineTextButton(font: Font, color: Color = .lilyInk, roomOffset: CGFloat = 0) -> some View {
        buttonStyle(LineTextButtonStyle(font: font, color: color, roomOffset: roomOffset))
    }

    /// A plain text action in an iOS 26 toolbar (Cancel, Done, Send, Edit): the bar draws the item's glass capsule and
    /// colours the label from the tint, so the ink goes in through the tint. A `.borderless` or custom style there
    /// collapses the item to an icon-sized circle (`DraftScreen` records the "Ca…"), and the bar still dims a disabled
    /// tinted label itself.
    func lilyToolbarTextButton() -> some View {
        tint(Color.lilyInk)
    }
}

/// The look behind `lilyTextButton(font:color:minHeight:)`. A style rather than a `.borderless` button with an explicit
/// foreground style, because an explicit style would never dim: the disabled look needs `isEnabled` read by the
/// label the style builds.
struct LilyTextButtonStyle: ButtonStyle {
    let font: Font
    let color: Color
    let minHeight: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        LilyTextButtonLabel(configuration: configuration, font: font, color: color, minHeight: minHeight)
    }
}

/// The label of a `lilyTextButton`, dimmed while a finger is on it. The finger is heard as it lands
/// (`TouchDownGesture`), beside the button's own pressed state, which inside a scroll view comes a beat late and for
/// a quick tap not at all.
private struct LilyTextButtonLabel: View {
    let configuration: ButtonStyleConfiguration
    let font: Font
    let color: Color
    let minHeight: CGFloat
    @Environment(\.isEnabled) private var isEnabled
    @State private var isTouched = false

    private var isHeld: Bool { isEnabled && (configuration.isPressed || isTouched) }

    var body: some View {
        configuration.label
            .font(font)
            .foregroundStyle(isEnabled ? AnyShapeStyle(color) : AnyShapeStyle(.secondary))
            // Dimmed at once, back over a moment: a quick tap is over in a few frames and would not be seen. The
            // dimming alone is animated, never what the tap itself changes in the label.
            .animation(isHeld ? nil : .easeOut(duration: DesignTokens.Duration.fast)) { label in
                label.opacity(isHeld ? DesignTokens.Opacity.pressedTextButton : 1)
            }
            .tappableLabel(minHeight: minHeight)
            .gesture(TouchDownGesture { isTouched = $0 })
            // A press the button gave up (a context menu rising under the finger) ends the dimming with it.
            .onChange(of: configuration.isPressed) { _, isPressed in
                if !isPressed { isTouched = false }
            }
    }
}

/// The look behind `lilyLineTextButton(font:color:roomOffset:)`. A primitive style, as a card's control's is: it
/// draws the words and then gives them a tap room.
struct LineTextButtonStyle: PrimitiveButtonStyle {
    let font: Font
    let color: Color
    let roomOffset: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        LineTextButtonBody(configuration: configuration, font: font, color: color, roomOffset: roomOffset)
    }
}

/// A view of its own, so the button's enabled state is read where the tap beside the words is taken.
private struct LineTextButtonBody: View {
    let configuration: PrimitiveButtonStyleConfiguration
    let font: Font
    let color: Color
    let roomOffset: CGFloat
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(configuration)
            .buttonStyle(LilyTextButtonStyle(font: font, color: color, minHeight: 0))
            // As high as its words under any proposal: a column short of room must not take the line's height.
            .fixedSize(horizontal: false, vertical: true)
            .background {
                ControlTapRoom(isEnabled: isEnabled, trigger: configuration.trigger)
                    .offset(y: roomOffset)
            }
    }
}

private extension View {
    /// Height and padding come from the control size and sizing, never from a frame on the label, so the
    /// capsule matches every other iOS 26 button and still grows with Dynamic Type. The size is a parameter because a
    /// `.controlSize` applied outside this modifier would lose to the one applied here.
    func lilyButtonMetrics(sizing: ButtonSizing, controlSize: ControlSize?) -> some View {
        buttonBorderShape(.capsule)
            // `.controlSize(_:)` is this environment write; `nil` leaves the inherited size alone.
            .transformEnvironment(\.controlSize) { size in
                if let controlSize { size = controlSize }
            }
            .buttonSizing(sizing)
            .font(LilyTheme.Fonts.button)
    }
}
