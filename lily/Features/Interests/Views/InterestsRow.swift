import SwiftUI

/// The way to the interests editor on Profile: the title, the chosen sports by name (or a nudge to choose) and a
/// chevron. A stored type the picker does not offer has no name of its own here and is left out of the line.
struct InterestsRow: View {
    let store: ProfileStore
    let action: () -> Void

    var body: some View {
        SettingsLinkRow(title: AppBranding.Interests.title,
                        subtitle: subtitle,
                        systemImage: DesignTokens.Symbols.interests,
                        identifier: AccessibilityIdentifiers.profileInterests,
                        action: action)
    }

    private var subtitle: String {
        let named = (store.interests ?? []).filter(AppConfig.Interests.offered.contains)
        return named.isEmpty ? AppBranding.Interests.emptySubtitle : AppBranding.Interests.summary(of: named)
    }
}

#if DEBUG
#Preview {
    ContentScreen {
        InterestsRow(store: AppDependencies.makeMock().profile) {}
            .padding(DesignTokens.Layout.screenMargin)
    }
}
#endif
