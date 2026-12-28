import SwiftUI

/// The heading of a section that folds down to it: the section's name, how many rows it holds and a chevron that
/// points the way a tap goes ("Past · 6"). The whole line is the button, which tells assistive technology whether
/// the section is open. The tap is the caller's to time, and so is the chevron's turn (`turn`): it moves on the
/// animation the caller changes the section on and flips in one frame where there is none, never on the one a
/// button gives its own label as the finger lifts.
/// It takes the room of its words alone, as a section's title does (`SectionTitle`), so it stands as far from
/// its neighbours as one; the button is laid over that room and keeps a finger's height, reaching past the line
/// over and under it.
struct FoldHeading: View {
    let title: String
    /// How many rows the section holds, shown or not.
    let count: Int
    let isOpen: Bool
    let identifier: String
    /// What the chevron turns on: the animation the caller changes the section on, or none to flip it.
    var turn: Animation?
    let onToggle: () -> Void

    var body: some View {
        line
            .font(LilyTheme.Fonts.sectionTitle)
            .hidden()
            .accessibilityHidden(true)
            .overlay {
                Button(action: onToggle) { line }
                .lilyTextButton(font: LilyTheme.Fonts.sectionTitle)
                .accessibilityValue(isOpen ? AppBranding.Fold.expanded : AppBranding.Fold.collapsed)
                .accessibilityIdentifier(identifier)
            }
            .padding(.horizontal, DesignTokens.Layout.screenMargin)
            // One piece of geometry: moved by a list that settles, its words and its chevron travel as one,
            // not each on the clock of its own place in the button.
            .geometryGroup()
    }

    /// The heading's words and its chevron: once as the room the heading takes, once as the button's label.
    private var line: some View {
        HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Spacing.sm) {
            Text("\(title)\(Text(countSuffix).foregroundStyle(.secondary))")
                .multilineTextAlignment(.leading)
            Spacer(minLength: DesignTokens.Spacing.sm)
            FoldChevron(isOpen: isOpen, turn: turn)
                .font(LilyTheme.Fonts.caption)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
    }

    /// " · 6", in the app's language.
    private var countSuffix: String {
        AppBranding.Events.captionSeparator + count.formatted(.number.locale(AppLocale.locale))
    }
}

/// A fold's chevron: down while the section is folded, up while it is open, turning half round from one to the
/// other on `turn`. At rest it is the state's own glyph, where that glyph's ink stands; the two are each other
/// turned half round, so while they turn they pass for one.
private struct FoldChevron: View {
    let isOpen: Bool
    let turn: Animation?

    var body: some View {
        // The state's glyph takes the room, unseen; the ones that are seen turn over it.
        Image(systemName: isOpen ? DesignTokens.Symbols.chevronUp : DesignTokens.Symbols.chevronDown)
            .hidden()
            .overlay { glyph(DesignTokens.Symbols.chevronDown, turnedBy: isOpen ? .pi : 0, isShown: !isOpen) }
            .overlay { glyph(DesignTokens.Symbols.chevronUp, turnedBy: isOpen ? 0 : -.pi, isShown: isOpen) }
            // The tap that changes the section also ends a press, and the button animates its label as the
            // finger lifts: the turn is taken out of that, onto the caller's animation or none.
            .transaction(value: isOpen) { $0.animation = turn }
    }

    private func glyph(_ symbol: String, turnedBy radians: Double, isShown: Bool) -> some View {
        Image(systemName: symbol)
            .rotationEffect(Angle(radians: radians))
            .opacity(isShown ? 1 : 0)
    }
}

#if DEBUG
#Preview {
    ContentScreen {
        VStack(alignment: .leading) {
            FoldHeading(title: "Called off", count: 2, isOpen: false, identifier: "called-off", onToggle: {})
            FoldHeading(title: "Past", count: 6, isOpen: true, identifier: "past", onToggle: {})
        }
    }
}
#endif
