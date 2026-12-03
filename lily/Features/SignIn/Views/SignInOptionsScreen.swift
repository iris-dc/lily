import SwiftUI

/// The sign-in options as a page: the title and the three provider buttons centred in the room below, with the
/// email form pushed over it. `SignInSheet` shows it as its first screen; the guest's profile pushes it on its own
/// stack, so signing in from a sheet never opens a second one.
struct SignInOptionsScreen: View {
    @State private var viewModel: SignInViewModel
    /// The content's height at its smallest: the providers come back into view while a sheet is still shrinking
    /// from the form's large detent, and buttons centred in the taller height jumped to their places at the end.
    /// They are centred in this height whatever the container's.
    @State private var restHeight: CGFloat?
    private let session: SessionController
    /// Rides along for the legal documents the email form's sign-up footnote pushes.
    private let language: AppLanguage
    /// The detent of the sheet the page sits in, which the email form grows before a field takes the focus.
    @Binding private var detent: PresentationDetent

    init(session: SessionController, language: AppLanguage, detent: Binding<PresentationDetent>) {
        self.session = session
        self.language = language
        _detent = detent
        _viewModel = State(initialValue: SignInViewModel(session: session))
    }

    var body: some View {
        ContentScreen {
            GeometryReader { proxy in
                // A scroll view for the accessibility type sizes, where the title and the three buttons outgrow even
                // the full sheet; a fixed column squeezed the title out of view and cut the labels to "Continue…".
                ScrollView {
                    column
                        .frame(minHeight: restHeight ?? proxy.size.height, alignment: .top)
                }
                .scrollBounceBehavior(.basedOnSize)
                .onChange(of: proxy.size.height, initial: true) { _, height in
                    if height > 0 { restHeight = min(restHeight ?? height, height) }
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $viewModel.isEmailFormPresented) {
            EmailSignInView(session: session, language: language, detent: $detent)
        }
        // Covered by the email form or gone with its sheet: no provider may finish signing in behind either.
        .onDisappear { viewModel.cancel() }
    }

    private var column: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
            ScreenTitle(text: AppBranding.signInSheetTitle, subtitle: AppBranding.signInSheetSubtitle)
            Spacer(minLength: 0)
            providers
            Spacer(minLength: 0)
        }
        .padding(DesignTokens.Spacing.xl)
        .readableColumn()
    }

    private var providers: some View {
        GlassEffectContainer(spacing: DesignTokens.Spacing.md) {
            VStack(spacing: DesignTokens.Spacing.md) {
                ProviderButton(provider: .apple,
                               isLoading: viewModel.authenticatingProvider == .apple,
                               isDisabled: viewModel.isBusy) {
                    viewModel.signInWithApple()
                }
                ProviderButton(provider: .google,
                               isLoading: viewModel.authenticatingProvider == .google,
                               isDisabled: viewModel.isBusy) {
                    viewModel.signInWithGoogle()
                }
                ProviderButton(provider: .email, isDisabled: viewModel.isBusy) {
                    viewModel.presentEmailForm()
                }
            }
        }
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        SignInOptionsScreen(session: dependencies.sessionController, language: .english, detent: .constant(.large))
    }
}
