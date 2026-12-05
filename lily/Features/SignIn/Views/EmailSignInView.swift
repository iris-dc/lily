import SwiftUI

/// Email + password form, pushed inside the sign-in sheet. Its third step, the confirmation code, replaces the
/// credential fields once the pool asks for the code. Its navigation bar holds a back button, as the sheet's first
/// screen's holds Close, so the two titles sit at one height and nothing shifts after the push. The legal documents
/// the sign-up footnote names are pushed over the form on the same stack (`EmailSignInView+Agreement`).
struct EmailSignInView: View {
    @State private var viewModel: EmailSignInViewModel
    @FocusState private var focusedField: Field?
    /// The sheet's detent, the sheet's own state: the form grows the sheet before a field takes the focus and gives it
    /// back when the focus goes (`focus(_:)`, `goBack`).
    @Binding private var detent: PresentationDetent
    /// What the form needs of the resting sheet, the sheet's to act on; the form reports its column's height.
    @Binding private var fit: SignInFormFit
    private let language: AppLanguage
    /// The legal document pushed over the form.
    @State private var presentedLegal: LegalDocument?
    /// Whether the eye shows the password as typed; hidden again at every change of step.
    @State private var showsPassword = false
    @Environment(\.dismiss) private var dismiss

    private enum Field { case email, password, code }

    init(session: SessionController,
         language: AppLanguage,
         detent: Binding<PresentationDetent>,
         fit: Binding<SignInFormFit> = .constant(SignInFormFit())) {
        _viewModel = State(initialValue: EmailSignInViewModel(session: session))
        self.language = language
        _detent = detent
        _fit = fit
    }

    /// A scroll view, not a fixed column: at accessibility type sizes the form with the keyboard up outgrows the sheet,
    /// and a fixed `VStack` gets compressed instead (the title rides up under the back button, both header lines truncate).
    /// No field takes focus on appearance: the keyboard would arrive a beat after the push and lift the half sheet with
    /// it, which read as a stutter; the user's tap on a field grows the sheet and brings the keyboard.
    var body: some View {
        ContentScreen {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
                    ScreenTitle(text: viewModel.mode.title, subtitle: viewModel.subtitle)
                    if viewModel.mode == .confirm {
                        codeField
                    } else {
                        credentialFields
                    }
                    submitButton
                    textActions
                    if viewModel.mode == .signUp {
                        agreementFootnote
                    }
                }
                .padding(DesignTokens.Layout.signInColumnPadding)
                .readableColumn()
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { fit.contentHeight = $0 }
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) { backButton }
        }
        .onChange(of: viewModel.mode) { _, mode in
            showsPassword = false
            focus(mode == .confirm ? .code : .email)
        }
        .onChange(of: restsLarge) { settleSheet() }
        .onChange(of: viewModel.isBusy) { settleSheet() }
        .navigationDestination(item: $presentedLegal) { document in
            LegalDocumentScreen(document: document, language: language)
        }
        // The sheet cannot reach this view model, so the form stops its own submit when it goes away. A document
        // pushed over the form hides it too, which is why none opens while a call is out (`openLegal`).
        .onDisappear { viewModel.cancel() }
    }

    /// What keeps the whole sheet: a focused field (one that takes the focus with the sheet still half, as VoiceOver
    /// may, grows it late rather than leaving the keyboard to push it), a document being read, and the code step,
    /// which is all keyboard, so its sheet is large before the field focuses and never moves under it.
    private var restsLarge: Bool {
        focusedField != nil || presentedLegal != nil || viewModel.mode == .confirm
    }

    /// Grows the sheet for what needs it and gives the size back when nothing does, but never while a call is out:
    /// the keyboard's Go drops the focus, and a sheet that shrank then grew again a moment later for the code step,
    /// under a keyboard already on its way up.
    private func settleSheet() {
        guard restsLarge || !viewModel.isBusy else { return }
        withAnimation(.smooth(duration: DesignTokens.Duration.normal)) {
            detent = restsLarge ? .large : .medium
        }
    }

    /// Pushes a legal document over the form; the keyboard goes as the page comes. Not while a call is out: the push
    /// would end it (`onDisappear`) with its outcome unknown.
    func openLegal(_ document: LegalDocument) {
        guard !viewModel.isBusy else { return }
        presentedLegal = document
        focusedField = nil
    }

    private var credentialFields: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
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
            PasswordField(placeholder: AppBranding.passwordFieldPlaceholder,
                          text: $viewModel.password,
                          isRevealed: $showsPassword,
                          contentType: viewModel.mode == .signUp ? .newPassword : .password,
                          focus: $focusedField,
                          focusValue: .password,
                          identifiers: Self.passwordIdentifiers,
                          interceptsTaps: detent != .large,
                          takeFocus: { focus(.password) },
                          onSubmit: { viewModel.submit() })
            Text(viewModel.passwordHint)
                .font(LilyTheme.Fonts.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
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

    /// The keyboard never moves the sheet: a half sheet the keyboard pushes up follows every change of the keyboard's
    /// height, and the keyboard's bar (the password manager's suggestions, on both fields) is dropped and rebuilt at
    /// every change of focus, so the sheet dipped and came back each time. The sheet grows to its large detent first,
    /// above where the keyboard reaches, and the field takes the focus once it has; from a sheet already large, at once.
    private func focus(_ field: Field) {
        guard detent != .large else {
            focusedField = field
            return
        }
        withAnimation(.smooth(duration: DesignTokens.Duration.normal)) { detent = .large }
        // The next turn of the main queue, once the detent has reached UIKit; measured, the keyboard then starts 0.3 s
        // after the tap and the sheet never overshoots.
        DispatchQueue.main.async { focusedField = field }
    }

    /// Back in the bar of our own, so the keyboard can start down before the pop. The system back button pops with the
    /// field still focused, and UIKit then takes the keyboard away with no animation: the sheet snapped to its resting
    /// place under the keyboard still up, or the keyboard vanished in a frame over the sheet's extended bottom.
    private var backButton: some View {
        Button(action: goBack) {
            Image(systemName: DesignTokens.Symbols.back)
        }
        .accessibilityLabel(AppBranding.Forms.back)
        .accessibilityIdentifier(AccessibilityIdentifiers.authBack)
    }

    private func goBack() {
        // The options rest half, whatever kept the sheet taller for the form: the code step, focused or not, and a
        // column the half sheet cut.
        withAnimation(.smooth(duration: DesignTokens.Duration.normal)) {
            fit.contentHeight = 0
            detent = .medium
        }
        guard focusedField != nil else {
            dismiss()
            return
        }
        focusedField = nil
        // The next turn of the main queue: the keyboard is on its way down and the sheet shrinking when the pop starts.
        DispatchQueue.main.async { dismiss() }
    }

    private var submitButton: some View {
        Button {
            viewModel.submit()
        } label: {
            Text(viewModel.mode.submitLabel)
        }
        .lilyProminentButton()
        // The submit keeps its look through its own request; the view model ignores a second tap.
        .disabled(!viewModel.canSubmit && !viewModel.isSubmitting)
        .accessibilityIdentifier(AccessibilityIdentifiers.authSubmit)
    }

    /// The text actions under the submit. The code step's two stack flush: each label carries its own 44 pt hit
    /// area, whose slack keeps them apart while they read as one group.
    private var textActions: some View {
        VStack(spacing: DesignTokens.Spacing.stackedTextActions) {
            if viewModel.mode == .confirm {
                resendButton
            }
            modeToggle
        }
    }

    private var resendButton: some View {
        textButton(AppBranding.resendCodeAction, identifier: AccessibilityIdentifiers.authResendCode) {
            viewModel.resendCode()
        }
        .disabled(viewModel.isBusy)
    }

    private var modeToggle: some View {
        textButton(viewModel.mode.toggleLabel, identifier: AccessibilityIdentifiers.authModeToggle) {
            withAnimation(.smooth(duration: DesignTokens.Duration.fast)) { viewModel.toggleMode() }
        }
    }

    /// Text-only action in ink with the standard 44pt hit area.
    private func textButton(_ title: String, identifier: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .lilyTextButton(font: LilyTheme.Fonts.caption)
        .accessibilityIdentifier(identifier)
    }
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

#Preview {
    @Previewable @State var detent: PresentationDetent = .medium
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        EmailSignInView(session: dependencies.sessionController, language: .english, detent: $detent)
    }
}
