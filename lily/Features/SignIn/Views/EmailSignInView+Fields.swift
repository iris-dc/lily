import SwiftUI

/// The email form's fields, drawn by what the step's page holds (`EmailAuthMode`): the code's boxes on a code step,
/// the email on the two credential steps, and the password wherever one is typed, over the rule it is held to,
/// which on the sign-in step shares its line with the way to a forgotten password.
extension EmailSignInView {
    var fields: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            if viewModel.mode.asksForCode {
                codeField
            }
            if viewModel.mode.asksForEmail {
                emailField
            }
            if viewModel.mode.asksForPassword {
                passwordField
                passwordHint
            }
        }
    }

    private var emailField: some View {
        TextField(AppBranding.emailFieldPlaceholder, text: $viewModel.email)
            .textContentType(.username)
            .keyboardType(.emailAddress)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .focused($focusedField, equals: .email)
            .submitLabel(.next)
            .onSubmit { focus(.password) }
            .lilyField()
            .firstTapGrowsTheSheet(detent: detent) { focus(.email) }
            .accessibilityIdentifier(AccessibilityIdentifiers.authEmail)
    }

    /// The one password field of every step that asks for one: recalled on sign-in, chosen on sign-up and on the
    /// reset, where it is named the new one.
    private var passwordField: some View {
        PasswordField(placeholder: viewModel.passwordPlaceholder,
                      text: $viewModel.password,
                      isRevealed: $showsPassword,
                      contentType: viewModel.mode.choosesPassword ? .newPassword : .password,
                      focus: $focusedField,
                      focusValue: .password,
                      identifiers: Self.passwordIdentifiers,
                      interceptsTaps: detent != .large,
                      takeFocus: { focus(.password) },
                      onSubmit: { viewModel.submit() })
    }

    /// Under every password field, the sign-in's too: its submit waits for a password of that length as well. On
    /// the sign-in step the forgotten password's reset stands trailing on the rule's line.
    private var passwordHint: some View {
        PasswordRuleRow(rule: viewModel.passwordHint,
                        action: viewModel.mode.offersPasswordReset ? forgotPasswordButton : nil)
    }

    /// Never disabled for want of an address: the popup says what is missing. Set at the rule's size, as high as
    /// its words, so the line is no taller for it; its tap room comes from the gaps over and under the line.
    private var forgotPasswordButton: some View {
        Button {
            viewModel.requestPasswordReset()
        } label: {
            Text(AppBranding.PasswordReset.forgotAction)
                .multilineTextAlignment(.trailing)
        }
        .lilyLineTextButton(font: LilyTheme.Fonts.caption, roomOffset: DesignTokens.Layout.signInRuleActionRoomOffset)
        .disabled(viewModel.isBusy)
        .accessibilityIdentifier(AccessibilityIdentifiers.authForgotPassword)
    }

    private var codeField: some View {
        CodeBoxesField(code: $viewModel.code,
                       length: AppConfig.Cognito.confirmationCodeLength,
                       label: AppBranding.confirmationCodeLabel,
                       identifier: AccessibilityIdentifiers.authConfirmationCode,
                       focus: $focusedField,
                       focusValue: .code)
            .firstTapGrowsTheSheet(detent: detent) { focus(.code) }
    }

    private static let passwordIdentifiers = PasswordFieldIdentifiers(field: AccessibilityIdentifiers.authPassword,
                                                                      shownText: AccessibilityIdentifiers.authPasswordShown,
                                                                      reveal: AccessibilityIdentifiers.authPasswordReveal)
}

private extension View {
    /// While the sheet is still half, a tap on the field is taken here and runs `action` (the growth, then the focus)
    /// instead of focusing the field at once, which would bring the keyboard before the sheet has grown and let it push
    /// the sheet. Once the sheet is large the field takes its taps itself.
    func firstTapGrowsTheSheet(detent: PresentationDetent, action: @escaping () -> Void) -> some View {
        overlay {
            if detent != .large {
                Color.clear
                    .contentShape(.rect)
                    .onTapGesture(perform: action)
                    .accessibilityHidden(true)
            }
        }
    }
}
