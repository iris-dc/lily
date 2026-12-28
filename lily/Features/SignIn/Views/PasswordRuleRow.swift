import SwiftUI

/// The rule a password is held to, under its field, with an action trailing on the same line where the step has
/// one (the sign-in step's way to a forgotten password). The line is no taller for the action, which is laid out
/// as high as its words (`lilyLineTextButton`), so the step with it is as tall as the step without. Where the
/// two do not fit one line the rule steps down first, a point at a time, to a floor (`signInRuleMinimumScale` of
/// its size and never under `signInRuleMinimumPointSize`): at those type sizes the sheet rests by the form's
/// height, and a second line would rest it taller. Past the floor the action takes a line of its own under the
/// rule; at the accessibility sizes, where the sheet is whole, nothing steps down, so it does as soon as the
/// whole rule does not fit. The rule is always drawn whole, never cut, and whether the two fit is measured,
/// never guessed from a size class.
struct PasswordRuleRow<Action: View>: View {
    let rule: String
    /// The step's action on the rule's line; `nil` on a step that has none, where the row is the rule alone.
    let action: Action?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if let action {
            ViewThatFits(in: .horizontal) {
                line(at: nil, with: action)
                ForEach(smallerSizes, id: \.self) { size in
                    line(at: size, with: action)
                }
                VStack(alignment: .trailing, spacing: DesignTokens.Spacing.md) {
                    ruleText(at: nil).frame(maxWidth: .infinity, alignment: .leading)
                    action
                }
            }
        } else {
            ruleText(at: nil).frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// The two on one line, each as wide as its words: a line too wide for the row is not this candidate's to
    /// squeeze, the next one is tried. The line's height and baseline are the action's, set at the full size.
    private func line(at size: CGFloat?, with action: Action) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            ruleText(at: size).lineLimit(1).fixedSize()
            Spacer(minLength: DesignTokens.Spacing.md)
            action.fixedSize()
        }
    }

    /// The rule at `size` points, or at the caption's own size for the reader's type size.
    private func ruleText(at size: CGFloat?) -> some View {
        Text(rule)
            .font(size.map { LilyTheme.Fonts.caption(ofSize: $0) } ?? LilyTheme.Fonts.caption)
            .foregroundStyle(.secondary)
    }

    /// The sizes the rule may step down to, largest first.
    private var smallerSizes: [CGFloat] {
        guard !typeSize.isAccessibilitySize else { return [] }
        let full = LilyTheme.Fonts.captionPointSize(at: typeSize)
        let floor = max(full * DesignTokens.Layout.signInRuleMinimumScale, DesignTokens.Layout.signInRuleMinimumPointSize)
        return Array(stride(from: full - 1, through: floor, by: -1))
    }
}

extension PasswordRuleRow where Action == Never {
    /// The rule alone, for a step with no action on its line.
    init(rule: String) {
        self.init(rule: rule, action: nil)
    }
}

#if DEBUG
#Preview {
    ContentScreen {
        VStack(spacing: DesignTokens.Spacing.xl) {
            PasswordRuleRow(rule: "At least 8 characters",
                            action: Button("Forgot password?") {}.lilyLineTextButton(font: LilyTheme.Fonts.caption))
            PasswordRuleRow(rule: "At least 8 characters")
        }
        .padding()
    }
}
#endif
