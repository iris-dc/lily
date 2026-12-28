import SwiftUI

/// Sign-in options, presented as a sheet from the landing screen, a guest prompt or an invite link: a navigation bar
/// with Close over `SignInOptionsScreen`. The email form pushed over it puts its own back button in the same bar
/// (`EmailSignInView.backButton`), so the two titles sit at one height; with a bar on the form alone, its title sat a
/// bar's height lower than this one.
struct SignInSheet: View {
    /// Whether the sheet is whole. At rest it is half for the providers and for a form the half sheet shows whole,
    /// and as tall as the form's column otherwise (`restDetent`); the form grows it to large before a field takes
    /// the focus, so the keyboard never pushes the sheet and its bar's comings and goings move nothing, and gives it
    /// back when the focus goes (`EmailSignInView.focus`). The detent is read from this and from where the sheet
    /// rests, so the detents on offer and the one selected never disagree.
    @State private var isLarge = false
    /// What the email form needs of the resting sheet.
    @State private var formFit = SignInFormFit()
    /// The half sheet's height, read once as the sheet comes up.
    @State private var halfHeight: CGFloat?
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
            SignInOptionsScreen(session: session, language: language, detent: detent, formFit: $formFit)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) { closeButton }
                }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
            if halfHeight == nil, height > 0, detent.wrappedValue == .medium { halfHeight = height }
        }
        .presentationDetents([restDetent, .large], selection: detent)
        // A page taller than the sheet at rest (the form at the largest type sizes short of the accessibility
        // ones) scrolls there; a swipe that grew the sheet instead left its last lines out of reach at that size.
        .presentationContentInteraction(.scrolls)
        .lilyFormSheet()
        .errorPopup(errorCenter)
        // Guests are already inside the app, so watch for a user rather than for entering the app.
        .onChange(of: session.state.user) { _, user in
            if user != nil { dismiss() }
        }
    }

    /// Where the sheet rests with no keyboard up: half, as tall as the email form's column where half would cut it
    /// (the sign-up form with its agreement), or full at the accessibility type sizes, where half shows the title
    /// alone.
    private var restDetent: PresentationDetent {
        if typeSize.isAccessibilitySize { return .large }
        guard let halfHeight,
              let height = formFit.restHeight(overHalf: halfHeight,
                                              footPadding: DesignTokens.Layout.signInColumnPadding) else {
            return .medium
        }
        return .height(height)
    }

    /// The sheet's detent, and the form's view of it: the form asks for medium when the focus goes, which here
    /// means wherever the sheet rests.
    private var detent: Binding<PresentationDetent> {
        Binding(get: { isLarge ? .large : restDetent }, set: { isLarge = $0 == .large })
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

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    SignInSheet(session: dependencies.sessionController,
                errorCenter: dependencies.errorCenter,
                language: dependencies.language.language)
}
#endif
