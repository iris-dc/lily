import Foundation

/// The tabs of the main shell, in bar order. `AppNavigation.selectedTab` holds the current one; `coaches` and `chat`
/// exist only while their feature flags are on. The profile is no tab: the corner button on every tab root presents
/// it as a sheet (`AppNavigation.isProfilePresented`).
nonisolated enum AppTab: Hashable, CaseIterable, Sendable {
    case home, explore, coaches, chat

    /// The tabs the shell draws, in bar order: the ⌘1 to ⌘4 shortcuts follow this list, so the numbers never skip.
    static var shown: [AppTab] {
        shown(coaches: AppConfig.FeatureFlags.coaches, chat: AppConfig.FeatureFlags.chat)
    }

    /// The tabs the feature flags offer, in declaration order; Home and Explore always ship.
    static func shown(coaches: Bool, chat: Bool) -> [AppTab] {
        allCases.filter { tab in
            switch tab {
            case .home, .explore: true
            case .coaches: coaches
            case .chat: chat
            }
        }
    }

    /// The tab's title, which is also its root's navigation title.
    var title: String {
        switch self {
        case .home: AppBranding.homeTitle
        case .explore: AppBranding.exploreTitle
        case .coaches: AppBranding.coachesTitle
        case .chat: AppBranding.chatsTitle
        }
    }
}
