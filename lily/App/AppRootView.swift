import SwiftUI

/// Shows the landing over the main shell while signed out, on the session state (which starts from the cache, so the
/// first frame is already one of the two), the interests page and then the Premium welcome offer over it for an
/// account that registered here, and ties
/// `ShellSync` to the scene phase and the user (the restore once, a run whenever either changes). Wiring only: what a
/// run does, and in which order, is `ShellSync`'s. The shell is built once, under the landing, since an iOS 26 tab bar
/// built in view slides its pill in from the first tab and draws heavy glyphs; its tabs hold nothing while covered by
/// the landing or the page (`MainTabView.showsContent`), a sign-out builds the next shell under the landing again
/// (`AppNavigation.shellGeneration`), and UIKit's animations stay off until the first frame has committed
/// (`LaunchAnimations`), so the bar a cold launch shows at once places its pill rather than sliding it. A group chat
/// invite link the app is opened with is taken here too (`inviteLinkSheets`), over the landing and the shell alike.
struct AppRootView: View {
    let dependencies: AppDependencies
    @State private var sync: ShellSync
    @Environment(\.scenePhase) private var scenePhase

    private var session: SessionController { dependencies.sessionController }
    private var language: LanguageStore { dependencies.language }

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        _sync = State(initialValue: dependencies.makeShellSync())
    }

    var body: some View {
        ZStack {
            // Under the interests page the tabs hold nothing, as under the landing: the page is drawn over the shell,
            // not presented, so the shell has to leave the accessibility tree by itself.
            MainTabView(dependencies: dependencies, showsContent: showsShell && !showsEntryPage)
                .id(dependencies.navigation.shellGeneration)
                // On its way out under the landing the shell keeps its content, so it must not keep its touches.
                .allowsHitTesting(!dependencies.navigation.isLeavingShell)
            if showsInterests {
                InterestsOnboardingScreen(viewModel: dependencies.makeInterestsViewModel(),
                                          prompt: dependencies.interestsPrompt)
                    .transition(.opacity)
            }
            if showsWelcomeOffer {
                PaywallScreen(viewModel: dependencies.makePaywallViewModel(for: .welcome),
                              language: language.language,
                              onClose: dependencies.premium.welcome.settle,
                              onSeeProfile: showProfileAfterWelcome)
                    .transition(.opacity)
            }
            if showsLanding {
                // Copy is read into views as plain strings, so a new language needs the tree rebuilt, not re-rendered;
                // the shell rebuilds each tab's tree itself and keeps its bar.
                LandingView(dependencies: dependencies)
                    .id(language.language)
                    // Up over a session still live for the instant a registration's interests check is out, and
                    // while a sign-out says its last word; nothing on it may be tapped or activated through an
                    // assistive technology then.
                    .allowsHitTesting(!session.state.isSignedIn)
                    .accessibilityHidden(session.state.isSignedIn)
            }
        }
        // Under the environment writes below: a sheet reads the environment above its modifier.
        .inviteLinkSheets(dependencies: dependencies)
        .environment(\.sharePresenter, dependencies.sharePresenter)
        .environment(\.photoLoader, dependencies.photos.loader)
        .environment(\.cameraAccess, dependencies.cameraAccess)
        .environment(\.locale, language.locale)
        .environment(\.auroraFrozen, dependencies.freezesAurora)
        .layoutModeProvider()
        .animation(.smooth(duration: DesignTokens.Duration.landingFade), value: showsLanding)
        .animation(.smooth(duration: DesignTokens.Duration.normal), value: showsInterests)
        .animation(.smooth(duration: DesignTokens.Duration.normal), value: showsWelcomeOffer)
        .onChange(of: showsEntryPage) {
            if !showsEntryPage { Task { await sync.interestsDidSettle(active: scenePhase != .background) } }
        }
        .onAppear { LaunchAnimations.resumeAfterFirstFrame() }
        .task { await sync.restore() }
        // What a screen read before the app was in the background is old once it is back.
        .countsStays(dependencies.stays)
        // The last moment to send a small batch, as far as the system leaves the process time for it: nothing
        // holds the process awake, and a post cut by the suspension is lost, like any failed one.
        .onChange(of: scenePhase) {
            if scenePhase == .background { Task { await dependencies.interactionRecorder.flush() } }
        }
        .task(id: SyncKey(phase: scenePhase, userID: session.state.user?.id, language: language.language)) {
            await sync.run(active: scenePhase != .background, user: session.state.user)
        }
        .onChange(of: dependencies.myGroups.groups) { dependencies.myGroupsDidChange() }
        .onChange(of: dependencies.myGroups.loadVersion) { dependencies.myGroupsDidLoad() }
        .errorPopup(dependencies.errorCenter)
        // Outside everything a presentation reads: a sheet reads the environment above its modifier, and every
        // sheet's aurora judges the motion preference too.
        .motionProvider()
    }

    /// A user who just registered on the landing stays on it until their interests check has answered, so what
    /// follows is the page or the shell, never the shell and then the page.
    private var showsShell: Bool { session.state.showsShell && !dependencies.interestsPrompt.holdsLanding }

    /// Over the shell while signed out, and ahead of a sign-out asked for inside the app: the landing fades in over
    /// the shell as it stands, and the session ends once it is covered (`AppNavigation.leaveShell()`).
    private var showsLanding: Bool { !showsShell || dependencies.navigation.isLeavingShell }

    /// Only inside the app: a sign-out takes the page away with the session that was asked.
    private var showsInterests: Bool { showsShell && dependencies.interestsPrompt.isDue }

    /// The welcome offer for an account that registered here, once the interests page has gone: drawn over the
    /// shell like that page, so the two follow each other with the shell never shown between them.
    private var showsWelcomeOffer: Bool { showsShell && !showsInterests && dependencies.premium.welcome.isDue }

    /// A page drawn over the shell at its entry; what waited for the entry to clear starts when the last has gone.
    private var showsEntryPage: Bool { showsInterests || showsWelcomeOffer }

    /// "See my profile" on the welcome: the page goes, and the profile sheet comes up over the shell behind it.
    private func showProfileAfterWelcome() {
        dependencies.premium.welcome.settle()
        dependencies.navigation.isProfilePresented = true
    }

    /// What one run of the sync is for; a new key cancels the run still going for the old one. The language is part of
    /// it so a change registers the device again, in the new language.
    private struct SyncKey: Hashable {
        let phase: ScenePhase
        let userID: String?
        let language: AppLanguage
    }
}

#if DEBUG
#Preview {
    AppRootView(dependencies: .makeMock())
}
#endif
