import SwiftUI

/// Sign-in options, presented as a sheet from the landing screen, a guest prompt or an invite link: a navigation bar
/// with Close over `SignInOptionsScreen`. The email form pushed over it puts its own back button in the same bar
/// (`EmailSignInView.backButton`), so the two titles sit at one height; with a bar on the form alone, its title sat a
/// bar's height lower than this one.
struct SignInSheet: View {
    /// Medium for the providers and the form at rest; the form grows the sheet to large before a field takes the focus,
    /// so the keyboard never pushes the sheet and its bar's comings and goings move nothing, and gives it back when the
    /// focus goes (`EmailSignInView.focus`).
    @State private var detent: PresentationDetent = .medium
    private let session: SessionController
    private let errorCenter: ErrorCenter
    /// Rides along for the legal documents the email form's sign-up footnote pushes.
    private let language: AppLanguage
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    init(session: SessionController, errorCenter: ErrorCenter, language: AppLanguage) {
        self.session = session
        self.errorCenter = errorCenter
        self.language = language
    }

    var body: some View {
        NavigationStack {
            SignInOptionsScreen(session: session, language: language, detent: formDetent)
                .onChange(of: typeSize, initial: true) { detent = restDetent }
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) { closeButton }
                }
        }
        .presentationDetents([.medium, .large], selection: $detent)
        // A page taller than the half sheet (the sign-up form with its footnote) scrolls there; a swipe that grew
        // the sheet instead left its last lines out of reach at that size.
        .presentationContentInteraction(.scrolls)
        .lilyFormSheet()
        .errorPopup(errorCenter)
        // Guests are already inside the app, so watch for a user rather than for entering the app.
        .onChange(of: session.state.user) { _, user in
            if user != nil { dismiss() }
        }
    }

    /// Where the sheet rests with no keyboard up: half, or full at the accessibility type sizes, where half shows the
    /// title alone.
    private var restDetent: PresentationDetent { typeSize.isAccessibilitySize ? .large : .medium }

    /// The form's view of the detent: it asks for medium when the focus goes, which here means the resting detent.
    private var formDetent: Binding<PresentationDetent> {
        Binding(get: { detent }, set: { detent = $0 == .medium ? restDetent : $0 })
    }

    private var closeButton: some View {
        Button {
            dismiss()
        } label: {
            Image(systemName: DesignTokens.Symbols.dismiss)
        }
        .accessibilityLabel(AppBranding.Forms.close)
        .accessibilityIdentifier(AccessibilityIdentifiers.signInClose)
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    SignInSheet(session: dependencies.sessionController,
                errorCenter: dependencies.errorCenter,
                language: dependencies.language.language)
}
