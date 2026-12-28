import SwiftUI

/// The caller's profile (the name other players see, the bio and the interests, with the cards that edit them) and the way into
/// Settings, or the guest prompt with the language, the currency and the contact card inline (a guest has no Settings
/// screen). The content of the profile sheet `MainTabView` presents from the corner button: it owns the sheet's
/// `NavigationStack` and mounts its own `.errorPopup` (the topmost mount draws; the root's popup sits below the
/// sheet). Everything a card opens is a page pushed on that stack (the editors, Activity, Settings, the guest's
/// sign-in), never a second sheet over this one. The screen re-renders in place when the language changes (`language` is an input for that alone; every row
/// reads its copy afresh, or is given the language as its identity when nothing else about it changes), rather than
/// being rebuilt like the tabs, whose rebuild would crossfade over the pick made here.
struct ProfileView: View {
    let dependencies: AppDependencies
    /// The language the copy is in; a change re-runs this body and, through it, every row's.
    let language: AppLanguage
    /// The sheet's own pushes ride this path as values (`ProfileDestinations`).
    @State private var path = NavigationPath()
    /// The caller's photo, held for the sheet's life: its page and the pages over it share the picked picture.
    @State private var photoModel: ProfilePhotoModel
    @Environment(\.motion) private var motion

    init(dependencies: AppDependencies, language: AppLanguage) {
        self.dependencies = dependencies
        self.language = language
        _photoModel = State(initialValue: dependencies.makeProfilePhotoModel())
    }

    private var session: SessionController { dependencies.sessionController }
    private var profile: ProfileStore { dependencies.profile }
    /// Whether the caller wears the subscriber's mark.
    private var isMember: Bool { AppConfig.FeatureFlags.premium && dependencies.premium.store.isPremium }

    var body: some View {
        NavigationStack(path: $path) {
            ContentScreen {
                // The cards outgrow the sheet with a long bio or a large text size; they scroll then, and only then.
                ScrollView {
                    VStack(spacing: DesignTokens.Spacing.xl) {
                        if let user = session.state.user {
                            signedIn(user)
                            // Once the backend has said who the caller is: a member is never shown "See plans".
                            if AppConfig.FeatureFlags.premium, dependencies.premium.store.isKnown {
                                PremiumProfileCard(isMember: isMember) {
                                    Task { await dependencies.openPremiumFromProfile() }
                                }
                                .id(language)
                            }
                            DisplayNameRow(store: profile) { path.append(ProfileEditor.name) }
                                .id(language)
                            AboutRow(store: profile) { path.append(ProfileEditor.about) }
                                .id(language)
                            InterestsRow(store: profile) { path.append(ProfileEditor.interests) }
                                .id(language)
                            activityRow
                            coachingRow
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
            .navigationDestination(for: ProfileEditor.self, destination: editor)
            .profilePhotoPages(model: photoModel, path: $path)
            // The sheet is full height already, so the form's detent has nothing to grow.
            .navigationDestination(for: SignInDestination.self) { _ in
                SignInOptionsScreen(session: session, language: language, detent: .constant(.large))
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
        // A member's mark on a profile pushed on this stack leads straight to the offer: this is a sheet already,
        // and a sheet never presents another. On the stack itself, whose environment its pushed pages read.
        .environment(\.memberMarkOpensOffer, true)
        // A chat a pushed detail or profile opens goes onto this sheet's own path, like every page here, and so
        // does a form a detail would raise as a sheet anywhere else.
        .pushesByValue(onto: $path, inSheet: true)
        .errorPopup(dependencies.errorCenter)
        // A guest who signed in on the pushed pages is back on the root, now their own profile.
        .onChange(of: session.state.user?.id) { _, id in
            if id != nil { path = NavigationPath() }
        }
        // Once per session, and a no-op when the interests check already read it after the sign-in.
        .task(id: session.state.user?.id) { await profile.loadIfNeeded() }
    }

    @ViewBuilder
    private func editor(_ editor: ProfileEditor) -> some View {
        switch editor {
        case .name: DisplayNameScreen(viewModel: dependencies.makeDisplayNameViewModel())
        case .about: AboutScreen(viewModel: dependencies.makeAboutViewModel())
        case .interests: InterestsScreen(viewModel: dependencies.makeInterestsViewModel())
        }
    }

    private func openSignIn() {
        path.append(SignInDestination())
    }

    /// The one guest write: the backend takes a message from an account only, so the contact row signs the guest in first.
    private func openFeedback() {
        dependencies.logger.info(.auth, "Guest asked to send feedback from Profile; showing sign-in")
        openSignIn()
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
                        subtitle: AppBranding.Activity.rowSubtitle(),
                        systemImage: DesignTokens.Symbols.activity,
                        identifier: AccessibilityIdentifiers.profileActivity) { path.append(ActivityDestination()) }
    }

    /// The door into coaching that is always here: the become-a-coach flow for a caller who is no coach, their
    /// Coaching pane for a coach; nothing until the backend said which, nor in a build without the tab.
    @ViewBuilder private var coachingRow: some View {
        if dependencies.navigation.shows(.coaches), let row = dependencies.myCoach.profileRow {
            SettingsLinkRow(title: row.title,
                            subtitle: row.subtitle,
                            systemImage: DesignTokens.Symbols.coaches,
                            identifier: AccessibilityIdentifiers.profileCoaching) { openCoaching(row) }
        }
    }

    /// Either way the sheet goes down and the Coaches tab shows; the flow is asked for once the sheet has gone.
    private func openCoaching(_ row: CoachProfileRow) {
        let navigation = dependencies.navigation
        switch row {
        case .coaching: navigation.showCoaches(.coaching)
        case .become: Task { await navigation.requestCoachWizardFromProfile() }
        }
    }

    /// The name is the backend's, or the last one shown while the load runs: a glyph and an empty line stand in only
    /// for a first load, nothing when it failed (the cards below still write); the name fades into its line as the
    /// glyph crossfades into the initials.
    private func signedIn(_ user: AuthUser) -> some View {
        VStack(spacing: DesignTokens.Spacing.lg) {
            ProfilePhotoButton(displayName: profile.displayName,
                               photo: profile.avatar,
                               isMember: isMember,
                               isOffered: dependencies.offersPhotos) { path.append(ProfilePhotoStep.page) }
            VStack(spacing: DesignTokens.Spacing.xs) {
                if let name = profile.displayName {
                    Text(name).font(LilyTheme.Fonts.cardTitle)
                } else if profile.isLoading {
                    LoadingSpace()
                }
                if let email = user.email {
                    Text(email).font(.subheadline).foregroundStyle(.secondary)
                }
                if isMember {
                    PremiumChip()
                        .padding(.top, DesignTokens.Spacing.xs)
                        .transition(.opacity)
                }
            }
        }
        .animation(.easeInOut(duration: DesignTokens.Duration.fast), value: profile.displayName)
        // The ring and the chip move the header: not the user's own drag, so the motion preference decides.
        .animation(motion.allowsMovement ? .easeInOut(duration: DesignTokens.Duration.fast) : nil, value: isMember)
    }

    /// Laid straight on the screen, not in a card, so the heading shares the navigation title's leading edge.
    private var guest: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            Text(AppBranding.guestProfileTitle).font(LilyTheme.Fonts.cardTitle)
            Text(AppBranding.guestProfileMessage)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button(AppBranding.signInAction, action: openSignIn)
                .lilyProminentButton()
                .padding(.top, DesignTokens.Spacing.sm)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
