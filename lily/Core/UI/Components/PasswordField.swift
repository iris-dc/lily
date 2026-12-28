import SwiftUI

/// A password field with an eye at its trailing edge that shows what was typed and hides it again. One secure field
/// does all the editing, shown or hidden, and never loses the focus to the eye: while the password shows, its dots
/// and caret are cleared and the text is drawn over them. A second, plain field handing the focus back and forth
/// was tried first: a secure field that regains the focus wipes its text at the next keystroke, and the plain one
/// typed differently (smart punctuation, another layout). The price is the caret: the dots' places are not the
/// letters', so while the password shows a tap on it only focuses the field, and typing goes on at the caret, which
/// is at the end unless it was moved while hidden. `interceptsTaps` hands every tap on the text to `takeFocus`, for
/// a caller that has something to do before the field focuses. A password that shows is hidden again when the
/// scene is no longer active: drawn as text it would stand readable in the app switcher's picture of the app.
struct PasswordField<Focus: Hashable>: View {
    let placeholder: String
    @Binding var text: String
    @Binding var isRevealed: Bool
    let contentType: UITextContentType
    /// The caller's focus and the value it reads while this field has it. Bound on the secure field itself: a
    /// binding on the capsule around it also takes in the eye.
    let focus: FocusState<Focus?>.Binding
    let focusValue: Focus
    let identifiers: PasswordFieldIdentifiers
    let interceptsTaps: Bool
    let takeFocus: () -> Void
    let onSubmit: () -> Void

    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            SecureField(placeholder, text: $text)
                .textContentType(contentType)
                .submitLabel(.go)
                .onSubmit(onSubmit)
                .foregroundStyle(showsText ? AnyShapeStyle(.clear) : AnyShapeStyle(.primary))
                .tint(showsText ? Color.clear : nil)
                .focused(focus, equals: focusValue)
                .accessibilityIdentifier(identifiers.field)
                .frame(minHeight: DesignTokens.Layout.fieldHeight)
                .overlay(alignment: .leading) { shownText }
                .overlay { tapCatcher }
            revealButton
        }
        .lilyField()
        .onChange(of: scenePhase) {
            if scenePhase != .active { isRevealed = false }
        }
    }

    /// An empty field keeps its placeholder, shown or hidden.
    private var showsText: Bool { isRevealed && !text.isEmpty }

    /// The password as typed, where the dots were; its tail stays in view, since that is where the typing goes on.
    @ViewBuilder private var shownText: some View {
        if showsText {
            Text(verbatim: text)
                .lineLimit(1)
                .truncationMode(.head)
                .frame(maxWidth: .infinity, alignment: .leading)
                .allowsHitTesting(false)
                .accessibilityIdentifier(identifiers.shownText)
        }
    }

    @ViewBuilder private var tapCatcher: some View {
        if showsText || interceptsTaps {
            Color.clear
                .contentShape(.rect)
                .onTapGesture(perform: takeFocus)
                .accessibilityHidden(true)
        }
    }

    private var revealButton: some View {
        Button {
            isRevealed.toggle()
        } label: {
            Image(systemName: isRevealed ? DesignTokens.Symbols.passwordHide : DesignTokens.Symbols.passwordShow)
                .frame(minWidth: DesignTokens.Layout.controlHeight, alignment: .trailing)
        }
        .lilyTextButton(font: .body, color: .secondary)
        .accessibilityLabel(isRevealed ? AppBranding.hidePasswordAction : AppBranding.showPasswordAction)
        .accessibilityIdentifier(identifiers.reveal)
    }
}

/// The secure field's identifier, the shown text's and the eye's.
nonisolated struct PasswordFieldIdentifiers: Sendable {
    let field: String
    let shownText: String
    let reveal: String
}
