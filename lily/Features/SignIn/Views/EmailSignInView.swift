import SwiftUI

/// Email + password form, pushed inside the sign-in sheet. Its steps are states of the one page, drawn by what
/// each holds (`EmailAuthMode`, `EmailSignInView+Fields`): sign in and sign up, and the code steps that follow once
/// the pool has mailed a code (a sign-up's confirmation, and the password reset, which takes the new password
/// under the code). Its navigation bar holds a back button, as the sheet's first
/// screen's holds Close, so the two titles sit at one height and nothing shifts after the push. The legal documents
/// the sign-up footnote names are pushed over the form on the same stack (`EmailSignInView+Agreement`).
struct EmailSignInView: View {
    /// Internal, with the focus, the detent and the eye, for the fields' file.
    @State var viewModel: EmailSignInViewModel
    @FocusState var focusedField: Field?
    /// The sheet's detent, the sheet's own state: the form grows the sheet before a field takes the focus and gives it
    /// back when the focus goes (`focus(_:)`, `goBack`).
    @Binding var detent: PresentationDetent
    /// What the form needs of the resting sheet, the sheet's to act on; the form reports its column's height.
    @Binding private var fit: SignInFormFit
    private let language: AppLanguage
    /// The legal document pushed over the form.
    @State private var presentedLegal: LegalDocument?
    /// Whether the eye shows the password as typed; hidden again at every change of step.
    @State var showsPassword = false
    /// Counts the seconds of the pause between two mails, so the resend's label is drawn again as they pass.
    @State private var pauseTick = 0
    @Environment(\.dismiss) private var dismiss

    enum Field { case email, password, code }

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
                    fields
                    submitButton
                    textActions
                    if viewModel.mode.showsAgreement {
                        agreementFootnote
                    }
                    if let help = viewModel.missingCodeHelp {
                        missingCodeFootnote(help)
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
        // No swipe ends a code step's call: the way back and the back button are held with it (`holdsThePage`).
        .interactiveDismissDisabled(viewModel.holdsThePage)
        .onChange(of: viewModel.mode) { _, mode in
            showsPassword = false
            focus(mode.asksForCode ? .code : .email)
            announce(mode)
        }
        .task(id: viewModel.resendFreeAt) { await countDownThePause() }
        .onChange(of: restsLarge) { settleSheet() }
        .onChange(of: viewModel.isBusy) { settleSheet() }
        .navigationDestination(item: $presentedLegal) { document in
            LegalDocumentScreen(document: document, language: language)
        }
        // The sheet cannot reach this view model, so the form stops its own submit when it goes away. A document
        // pushed over the form hides it too, which is why none opens while a call is out (`openLegal`).
        .onDisappear { viewModel.cancel() }
    }

    /// A code step replaces the page under a focus that stays on the code's field, so VoiceOver would read
    /// nothing of it: the step's title and what was mailed are said, ahead of the field the focus moves to in
    /// the same turn.
    private func announce(_ mode: EmailAuthMode) {
        guard mode.asksForCode else { return }
        var words = AttributedString("\(mode.title). \(viewModel.subtitle)")
        words.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(words).post()
    }

    private func countDownThePause() async {
        while viewModel.resendFreeAt != nil, !Task.isCancelled {
            try? await Task.sleep(for: AppConfig.Auth.mailPauseTick)
            pauseTick += 1
        }
    }

    /// What keeps the whole sheet: a focused field (one that takes the focus with the sheet still half, as VoiceOver
    /// may, grows it late rather than leaving the keyboard to push it), a document being read, and a code step,
    /// which is all keyboard, so its sheet is large before the field focuses and never moves under it.
    private var restsLarge: Bool {
        focusedField != nil || presentedLegal != nil || viewModel.mode.asksForCode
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

    /// The keyboard never moves the sheet: a half sheet the keyboard pushes up follows every change of the keyboard's
    /// height, and the keyboard's bar (the password manager's suggestions, on both fields) is dropped and rebuilt at
    /// every change of focus, so the sheet dipped and came back each time. The sheet grows to its large detent first,
    /// above where the keyboard reaches, and the field takes the focus once it has; from a sheet already large, at once.
    func focus(_ field: Field) {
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
        .disabled(viewModel.holdsThePage)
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

    /// The text actions under the submit. A code step's two stack flush: each label carries its own 44 pt hit
    /// area, whose slack keeps them apart while they read as one group. The forgotten password's reset is not
    /// among them: it stands on the rule's line under the password (`EmailSignInView+Fields`), where it costs the
    /// sign-in step no row.
    private var textActions: some View {
        VStack(spacing: DesignTokens.Spacing.stackedTextActions) {
            if viewModel.mode.asksForCode {
                resendButton
            }
            modeToggle
        }
    }

    /// Held for a moment after a mail was asked for, with the seconds left on it; `tick` is read so the label is
    /// drawn again as they pass.
    private var resendButton: some View {
        textButton(resendLabel(tick: pauseTick), identifier: AccessibilityIdentifiers.authResendCode) {
            viewModel.resendCode()
        }
        .disabled(!viewModel.canResend)
    }

    private func resendLabel(tick: Int) -> String {
        viewModel.resendLabel
    }

    private var modeToggle: some View {
        textButton(viewModel.mode.toggleLabel, identifier: AccessibilityIdentifiers.authModeToggle) {
            withAnimation(.smooth(duration: DesignTokens.Duration.fast)) { viewModel.toggleMode() }
        }
        .disabled(viewModel.holdsThePage)
    }

    /// Text-only action in ink with the standard 44pt hit area. A label that wraps (the largest type sizes) keeps
    /// its lines centred like the label itself.
    private func textButton(_ title: String, identifier: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
        .lilyTextButton(font: LilyTheme.Fonts.caption)
        .accessibilityIdentifier(identifier)
    }

    /// The reset step's last line, set like the sign-up's agreement: what to do when the code does not come. It
    /// stands under the step's actions, so they stay over the number pad.
    private func missingCodeFootnote(_ help: String) -> some View {
        Text(help)
            .font(LilyTheme.Fonts.caption)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .accessibilityIdentifier(AccessibilityIdentifiers.authCodeHelp)
    }
}

#if DEBUG
#Preview {
    @Previewable @State var detent: PresentationDetent = .medium
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        EmailSignInView(session: dependencies.sessionController, language: .english, detent: $detent)
    }
}
#endif
