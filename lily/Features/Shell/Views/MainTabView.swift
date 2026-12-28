import SwiftUI
import UIKit

/// The shell's tabs. Copy is read into views as plain strings, so a new language rebuilds the trees of Home, Explore,
/// Coaches and Chats (`.id(language)`) while the bar itself only re-renders its titles: a rebuilt bar slid its indicator in from
/// the first tab and drew the glyphs at its own heavy weight until the tab was tapped again. The profile is no tab: the
/// corner button on every tab root presents it as a sheet mounted here, above each tab's `.id(language)` — a language
/// picked inside it rebuilds the tabs underneath while the sheet, whose content takes the language as an input,
/// re-renders in place — and inside the root's `.id(shellGeneration)`, so a session end tears it down twice over (the
/// flag clears in `sessionDidEnd()` and the generation bump rebuilds this view). The root keeps this view for the
/// app's lifetime, under the landing while signed out; the tabs hold nothing then (`showsContent`), so no screen loads
/// or asks for the position behind the landing.
struct MainTabView: View {
    let dependencies: AppDependencies
    let showsContent: Bool
    @Environment(\.layoutMode) private var layoutMode
    @Environment(\.scenePhase) private var scenePhase
    /// Kept across body runs, so each count's image is rendered once, never per frame.
    @State private var badgeRenderer = TabBadgeRenderer()

    private var language: AppLanguage { dependencies.language.language }

    /// Rooms with unread messages plus the inbox when it holds something unseen: one badge for every conversation.
    private var unreadChats: Int {
        dependencies.unreadCenter.count + (dependencies.inbox.hasUnread ? 1 : 0)
    }

    /// What the review prompt is judged by; a change in any of it is an occasion to look again.
    private struct ReviewOccasion: Hashable {
        let isShellUp: Bool
        let candidateID: String?
        let isProfileUp: Bool
        let isOfferUp: Bool
        let phase: ScenePhase
    }

    /// The shell is up while it shows its tabs and is not on its way out under the landing.
    private var isShellUp: Bool { showsContent && !dependencies.navigation.isLeavingShell }

    var body: some View {
        @Bindable var navigation = dependencies.navigation
        @Bindable var reviewPrompt = dependencies.reviewPrompt
        TabView(selection: $navigation.selectedTab) {
            Tab(value: .home) {
                content { HomeTab(dependencies: dependencies).id(language) }
            } label: {
                tabLabel(for: .home, symbol: DesignTokens.Symbols.home)
            }
            Tab(value: .explore) {
                content { ExploreTab(dependencies: dependencies).id(language) }
            } label: {
                tabLabel(for: .explore, symbol: DesignTokens.Symbols.explore)
            }
            if AppConfig.FeatureFlags.coaches {
                Tab(value: .coaches) {
                    content { CoachesTab(dependencies: dependencies).id(language) }
                } label: {
                    tabLabel(for: .coaches, symbol: DesignTokens.Symbols.coaches)
                }
            }
            if AppConfig.FeatureFlags.chat {
                Tab(value: .chat) {
                    content { ChatTab(dependencies: dependencies).id(language) }
                } label: {
                    chatTabLabel(count: unreadChats, selected: navigation.selectedTab == .chat)
                }
                // The drawn badge is not in the accessibility tree (neither was the system one); the value says what
                // it means for VoiceOver and lets tests see it.
                .accessibilityValue(Text(AppBranding.Chats.unreadChats(unreadChats)), isEnabled: unreadChats > 0)
            }
        }
        // iPadOS draws the tabs as a top bar on its own; the iPhone keeps its floating bar. `.sidebarAdaptable` was tried
        // and dropped: its sidebar only repeated the tabs and iPadOS opened it by itself in landscape,
        // taking 280 pt from the content column.
        .tabBarMinimizeBehavior(navigation.keepsTabBarWhole ? .never : .onScrollDown)
        // Compact widths only: the iPad's top bar never minimizes and is no `UITabBar`, so it has no circle.
        .background {
            if AppConfig.FeatureFlags.chat && !layoutMode.isRegular {
                TabBarBareCircle(count: unreadChats, renderer: badgeRenderer, logger: dependencies.logger)
            }
        }
        // The tabs fill and the bar shows at once, under the landing that the root fades out over them; animated, the
        // bar would slide up into view.
        .animation(nil, value: showsContent)
        // The navigation model stays ignorant of size classes; the shell tells it which Chats layout is on screen.
        .onChange(of: layoutMode.isRegular, initial: true) {
            dependencies.navigation.usesSplitChats = layoutMode.isRegular
        }
        // The profile sheet, presented once for the whole shell; the corner button on every tab root raises the flag.
        .sheet(isPresented: $navigation.isProfilePresented, onDismiss: dependencies.navigation.profileDidDismiss) {
            ProfileView(dependencies: dependencies, language: language)
                // The grabber is the hint that a swipe closes it, as on every swipe-closable sheet.
                .presentationDragIndicator(.visible)
        }
        // The Premium offer, the shell's one cover: Home's card, a member's mark and Profile's card ask for it.
        .fullScreenCover(item: $navigation.premiumOffer, onDismiss: dependencies.premiumOfferDidDismiss) { offer in
            PaywallScreen(viewModel: dependencies.makePaywallViewModel(for: offer),
                          language: language,
                          onClose: { dependencies.navigation.closePremiumOffer() },
                          onSeeProfile: { dependencies.navigation.closePremiumOffer(showingProfile: true) })
                .errorPopup(dependencies.errorCenter)
        }
        // The review of a finished session, presented once for the whole shell: the prompt raises it here, and
        // "Rate" and "Write a review" name their session through the same model.
        .sheet(item: $reviewPrompt.presented) { booking in
            CoachReviewSheet(viewModel: dependencies.makeCoachReviewViewModel(for: booking),
                             errorCenter: dependencies.errorCenter)
        }
        .task(id: ReviewOccasion(isShellUp: isShellUp,
                                 candidateID: reviewPrompt.candidateID,
                                 isProfileUp: navigation.isProfilePresented,
                                 isOfferUp: navigation.premiumOffer != nil,
                                 phase: scenePhase)) {
            guard scenePhase == .active else { return }
            await reviewPrompt.offerWhenFree(shellIsUp: isShellUp)
        }
    }

    /// A tab's screen, or nothing while the landing covers the shell; the bar hides then, which keeps it built, so it
    /// is out of the accessibility tree without being rebuilt when the shell comes back.
    @ViewBuilder
    private func content(@ViewBuilder _ screen: () -> some View) -> some View {
        if showsContent {
            screen()
        } else {
            Color.clear.toolbarVisibility(.hidden, for: .tabBar)
        }
    }

    /// A bold outline glyph over the title. `Tab(_:systemImage:)` would draw the symbol at the bar's own weight
    /// and fill it in both states; a `UIImage` with a symbol configuration is the one route the iOS 26 tab bar honours
    /// (`DesignTokens.TabBar`). The tab stays findable by its title, the one `AppTab.title` the shortcuts menu names it by.
    private func tabLabel(for tab: AppTab, symbol: String) -> some View {
        let configuration = UIImage.SymbolConfiguration(weight: DesignTokens.TabBar.symbolWeight)
        return Label {
            Text(tab.title)
        } icon: {
            Image(uiImage: UIImage(systemName: symbol, withConfiguration: configuration) ?? UIImage())
                .renderingMode(.template)
        }
    }

    /// The Chats label with the unread count drawn into the glyph (`TabBadgeRenderer`): the system badge cannot move
    /// and the bar honours only the label's title and `UIImage`, so the count rides the image itself. The composite
    /// is `.alwaysOriginal`, which the bar does not tint, so the glyph's colour follows the selection here; at zero
    /// the plain template label stands, tinted by the bar like every other tab. The minimized circle would draw
    /// this composite unscaled and cut the count at its rim, so `TabBarBareCircle` keeps the circle's mirrored
    /// glyph plain — the count fades out with the menu and returns with the expand.
    @ViewBuilder
    private func chatTabLabel(count: Int, selected: Bool) -> some View {
        let glyphColor = selected ? UIColor(Color.lilyAccent) : DesignTokens.TabBar.unselectedGlyphColor
        if let image = badgeRenderer.icon(symbol: DesignTokens.Symbols.chat,
                                          count: count,
                                          glyphColor: glyphColor,
                                          badgeColor: UIColor(Color.lilyAccent)) {
            Label {
                Text(AppTab.chat.title)
            } icon: {
                Image(uiImage: image)
            }
        } else {
            tabLabel(for: .chat, symbol: DesignTokens.Symbols.chat)
        }
    }
}

#if DEBUG
#Preview {
    MainTabView(dependencies: .makeMock(), showsContent: true)
}
#endif
