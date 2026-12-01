import SwiftUI

/// The caller's profile (the name other players see, the bio and the interests, with the cards that edit them) and the way into
/// Settings, or the guest prompt with the language, the currency and the contact card inline (a guest has no Settings
/// screen). The content of the profile sheet `MainTabView` presents from the corner button: it owns the sheet's
/// `NavigationStack` and mounts its own `.errorPopup` (the topmost mount draws; the root's popup sits below the
/// sheet). The screen re-renders in place when the language changes (`language` is an input for that alone; every row
/// reads its copy afresh, or is given the language as its identity when nothing else about it changes), rather than
/// being rebuilt like the tabs, whose rebuild would crossfade over the pick made here.
struct ProfileView: View {
    let dependencies: AppDependencies
    /// The language the copy is in; a change re-runs this body and, through it, every row's.
    let language: AppLanguage
    @State private var isSignInPresented = false
    @State private var isNamePresented = false
    @State private var isAboutPresented = false
    @State private var isInterestsPresented = false
    /// The sheet's own pushes ride this path as values (`ProfileDestinations`).
    @State private var path = NavigationPath()

    private var session: SessionController { dependencies.sessionController }
    private var profile: ProfileStore { dependencies.profile }

    var body: some View {
        NavigationStack(path: $path) {
            ContentScreen {
                // The cards outgrow the sheet with a long bio or a large text size; they scroll then, and only then.
                ScrollView {
                    VStack(spacing: DesignTokens.Spacing.xl) {
                        if let user = session.state.user {
                            signedIn(user)
                            DisplayNameRow(store: profile) { isNamePresented = true }
                                .id(language)
                            AboutRow(store: profile) { isAboutPresented = true }
                                .id(language)
                            InterestsRow(store: profile) { isInterestsPresented = true }
                                .id(language)
                            activityRow
                            settingsRow
                        } else {
                            guest
                            LanguageRow(language: dependencies.language)
                            CurrencyRow(currency: dependencies.currency)
                            // Its only input is a closure, which SwiftUI does not count as a change, so it would keep the old copy.
                            FeedbackRow(action: openFeedback)
                                .id(language)
                        }
                    }
                    .padding(.horizontal, DesignTokens.Layout.screenMargin)
                    .padding(.vertical, DesignTokens.Spacing.xl)
                    .readableColumn()
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            // `.contain` first, or the identifier stamps every child and overrides theirs.
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.profileSheet)
            .navigationTitle(AppBranding.profileTitle)
            .navigationDestination(for: SettingsDestination.self) { _ in
                SettingsScreen(dependencies: dependencies, language: language)
            }
            .navigationDestination(for: ActivityDestination.self) { _ in
                ActivityScreen(viewModel: dependencies.makeActivityViewModel())
            }
            // The history's rows push the shared destinations, which the sheet's stack registers like every tab root.
            // Settings and Activity ride the path as values: a value link never resolves inside an `isPresented` push.
            .groupDestinations(dependencies: dependencies)
            // A group reached from the history lists its games, and a card there pushes the game itself.
            .navigationDestination(for: SportEvent.self) { event in
                EventDetailView(viewModel: dependencies.makeEventDetailViewModel(for: event) { _ in
                    dependencies.eventChanges.recordChange()
                }, dependencies: dependencies)
            }
        }
        .errorPopup(dependencies.errorCenter)
        .sheet(isPresented: $isSignInPresented) {
            SignInSheet(session: session, errorCenter: dependencies.errorCenter, language: language)
        }
        .sheet(isPresented: $isNamePresented) {
            DisplayNameSheet(viewModel: dependencies.makeDisplayNameViewModel(), errorCenter: dependencies.errorCenter)
        }
        .sheet(isPresented: $isAboutPresented) {
            AboutSheet(viewModel: dependencies.makeAboutViewModel(), errorCenter: dependencies.errorCenter)
        }
        .sheet(isPresented: $isInterestsPresented) {
            InterestsSheet(viewModel: dependencies.makeInterestsViewModel(), errorCenter: dependencies.errorCenter)
        }
        // Once per session, and a no-op when the interests check already read it after the sign-in.
        .task(id: session.state.user?.id) { await profile.loadIfNeeded() }
    }

    /// The one guest write: the backend takes a message from an account only, so the contact row signs the guest in first.
    private func openFeedback() {
        dependencies.logger.info(.auth, "Guest asked to send feedback from Profile; showing sign-in")
        isSignInPresented = true
    }

    /// The way into Settings; its title and subtitle are inputs the language re-render recomputes, so no identity is needed.
    private var settingsRow: some View {
        SettingsLinkRow(title: AppBranding.Settings.title,
                        subtitle: AppBranding.Settings.rowSubtitle,
                        systemImage: DesignTokens.Symbols.settings,
                        identifier: AccessibilityIdentifiers.profileSettings) { path.append(SettingsDestination()) }
    }

    /// The way into the caller's own history; like the Settings row, its inputs are recomputed on a language change.
    private var activityRow: some View {
        SettingsLinkRow(title: AppBranding.Activity.title,
                        subtitle: AppBranding.Activity.rowSubtitle,
                        systemImage: DesignTokens.Symbols.activity,
                        identifier: AccessibilityIdentifiers.profileActivity) { path.append(ActivityDestination()) }
    }

    /// The name is the backend's, or the last one shown while the load runs: a glyph and a spinner stand in only for a
    /// first load, nothing when it failed (the cards below still write); the glyph crossfades into the initials.
    private func signedIn(_ user: AuthUser) -> some View {
        VStack(spacing: DesignTokens.Spacing.lg) {
            AvatarCircle(initials: profile.displayName?.initials ?? "",
                         systemImage: profile.displayName == nil ? DesignTokens.Symbols.profile : nil)
            VStack(spacing: DesignTokens.Spacing.xs) {
                if let name = profile.displayName {
                    Text(name).font(LilyTheme.Fonts.cardTitle)
                } else if profile.isLoading {
                    ProgressView().controlSize(.small)
                }
                if let email = user.email {
                    Text(email).font(.subheadline).foregroundStyle(.secondary)
                }
            }
        }
        .animation(.easeInOut(duration: DesignTokens.Duration.fast), value: profile.displayName)
    }

    /// Laid straight on the screen, not in a card, so the heading shares the navigation title's leading edge.
    private var guest: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            Text(AppBranding.guestProfileTitle).font(LilyTheme.Fonts.cardTitle)
            Text(AppBranding.guestProfileMessage)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button(AppBranding.signInAction) { isSignInPresented = true }
                .lilyProminentButton()
                .padding(.top, DesignTokens.Spacing.sm)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
