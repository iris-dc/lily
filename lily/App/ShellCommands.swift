import SwiftUI

/// The scene's menu commands, which a hardware keyboard reaches as shortcuts (and iPadOS lists in its menu bar):
/// ⌘1 onward select the shown tabs in bar order, ⌘N, ⌘⇧N and ⌘⇧T ask Explore for a new game, group or tournament (a guest
/// is offered sign-in there, as from the "+" button). The commands only touch `AppNavigation`; the views do the rest.
/// Nothing happens on the launch or landing screens: a create parked there would pop its sheet the moment the user
/// entered the app.
struct ShellCommands: Commands {
    let dependencies: AppDependencies

    private var navigation: AppNavigation { dependencies.navigation }

    var body: some Commands {
        CommandGroup(after: .newItem) {
            Button(AppBranding.Events.Create.title) { inShell { $0.requestCreate(.game) } }
                .keyboardShortcut("n", modifiers: .command)
            if AppConfig.FeatureFlags.groups {
                Button(AppBranding.Groups.Create.title) { inShell { $0.requestCreate(.group) } }
                    .keyboardShortcut("n", modifiers: [.command, .shift])
            }
            if AppConfig.FeatureFlags.tournaments {
                Button(AppBranding.Tournaments.Create.title) { inShell { $0.requestCreate(.tournament) } }
                    .keyboardShortcut("t", modifiers: [.command, .shift])
            }
        }
        CommandGroup(after: .toolbar) {
            ForEach(Array(AppTab.shown.enumerated()), id: \.element) { index, tab in
                Button(tab.title) { inShell { $0.selectedTab = tab } }
                    .keyboardShortcut(KeyEquivalent(Character(String(index + 1))), modifiers: .command)
            }
        }
    }

    /// Not under the interests page or a Premium offer either: a wizard asked for there would pop up the moment
    /// it closes. Nor in a shell on its way out under the landing.
    private func inShell(_ action: (AppNavigation) -> Void) {
        guard dependencies.sessionController.state.showsShell, !isCovered, !navigation.isLeavingShell else { return }
        action(navigation)
    }

    /// A page stands over the whole shell: the interests, the welcome offer, or the offer's cover.
    private var isCovered: Bool {
        dependencies.interestsPrompt.coversShell || dependencies.premium.welcome.isDue || navigation.premiumOffer != nil
    }
}
