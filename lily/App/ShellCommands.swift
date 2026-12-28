import SwiftUI

/// The scene's menu commands, which a hardware keyboard reaches as shortcuts (and iPadOS lists in its menu bar):
/// ⌘1 onward select the shown tabs in bar order, ⌘N, ⌘⇧N and ⌘⇧T ask Explore for a new game, group or tournament (a guest
/// is offered sign-in there, as from the "+" button). The commands only touch `AppNavigation`; the views do the rest.
/// Nothing happens on the launch or landing screens, nor under anything that stands over the tabs (the profile
/// sheet, a page over the whole shell, another screen's wizard or sheet, an alert): a create parked there would
/// pop its sheet the moment the user entered the app or closed what covered it (`ShellCommandGate`).
struct ShellCommands: Commands {
    let dependencies: AppDependencies
    /// What is presented over the window, whichever screen presented it.
    var probe: any PresentationProbing = WindowPresentationProbe()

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

    private func inShell(_ action: (AppNavigation) -> Void) {
        guard gate.allows else { return }
        action(navigation)
    }

    /// Read when a command is picked, never kept: every part of it moves.
    private var gate: ShellCommandGate {
        ShellCommandGate(showsShell: dependencies.sessionController.state.showsShell,
                         isLeavingShell: navigation.isLeavingShell,
                         isUnderAPage: dependencies.interestsPrompt.coversShell || dependencies.premium.welcome.isDue,
                         holdsShellSheet: navigation.holdsShellSheet,
                         isPresenting: probe.isPresenting)
    }
}
