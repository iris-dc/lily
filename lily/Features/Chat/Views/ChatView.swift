import SwiftUI

/// A group's chat room: the transcript over the aurora, the composer pinned to the bottom, the group's name and
/// member count in the bar and an info button that leads to the group. A direct conversation is titled with the other
/// person, has no member count and its info button leads to their profile. On a compact width the tab bar hides
/// while it is open; on a regular width the room sits in a split view's detail beside the tabs' top bar. While a
/// picture opens out of its tile or closes back into it, the chat draws the picture's part under the composer itself
/// (`ViewerStage`) and the composer fades, so the whole picture moves and the composer's glass comes back over it.
struct ChatView: View {
    @State private var viewModel: ChatViewModel
    /// What the transcript's tiles and the viewer share for the viewer's coming and going.
    @State private var hero: ViewerHero
    /// What the composer hands back to the transcript when a draft goes.
    @State private var giveBack = ComposerGiveBack()
    private let dependencies: AppDependencies
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dismiss) private var dismiss

    init(viewModel: ChatViewModel, dependencies: AppDependencies) {
        _viewModel = State(initialValue: viewModel)
        _hero = State(initialValue: ViewerHero(logger: viewModel.logger))
        self.dependencies = dependencies
    }

    private var group: SportGroup { viewModel.group }

    var body: some View {
        ContentScreen {
            ChatTranscript(viewModel: viewModel, dependencies: dependencies, hero: hero, giveBack: giveBack)
                .overlay { placeholder }
                .overlay { ViewerStage(hero: hero) }
                .pinnedBottomBar {
                    MessageComposer(viewModel: viewModel, giveBack: giveBack)
                        .opacity(ViewerGeometry.chromeOpacity(progress: hero.progress, drag: hero.drag))
                }
        }
        .navigationTitle(group.name)
        .navigationSubtitle(ifPresent: viewModel.subtitle)
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBarOnCompact()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { infoButton }
        }
        .task { await viewModel.appear() }
        .onDisappear { Task { await viewModel.cancel() } }
        .onChange(of: scenePhase) {
            switch scenePhase {
            case .background: Task { await viewModel.sceneDidEnterBackground() }
            case .active: viewModel.sceneDidBecomeActive()
            default: break
            }
        }
        // A catch-up this screen did not run may bring the message a failed bubble stands for.
        .onChange(of: viewModel.landedBubbleIDs) {
            Task { await viewModel.retireLandedBubbles() }
        }
        // Out of the group, the group is gone, or the conversation was deleted: nothing left to show here.
        .onChange(of: viewModel.isGone) {
            if viewModel.isGone { dismiss() }
        }
    }

    /// The group's detail (a group chat's info screen), the other person's profile in a direct conversation (reached
    /// from the chat, so it offers no "Message" back into it), the tournament of a tournament's room or the event of
    /// an event's room (both fetched by id behind their loaders); one identifier either way.
    private var infoButton: some View {
        Group {
            if let counterpart = group.counterpart {
                NavigationLink(value: counterpart.profile(context: .fromChat)) { infoLabel(AppBranding.profileTitle) }
            } else if group.isTournamentRoom {
                NavigationLink(value: TournamentDestination(id: group.id, name: group.name, context: .fromChat)) {
                    infoLabel(AppBranding.Tournaments.tournament)
                }
            } else if group.isEventRoom {
                NavigationLink(value: EventDestination(id: group.id, name: group.name, context: .fromChat)) {
                    infoLabel(AppBranding.Events.event)
                }
            } else {
                NavigationLink(value: GroupInfoDestination(group: group)) {
                    infoLabel(group.isGroupChat ? AppBranding.GroupChats.kind : AppBranding.Groups.title)
                }
            }
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.chatTitle)
    }

    private func infoLabel(_ title: String) -> some View {
        Label(title, systemImage: DesignTokens.Symbols.info)
    }

    /// Over an empty transcript once its history is no longer awaited (nothing is drawn until then), fading in: Try
    /// again when the load failed, else the empty state (also for a room just cleared).
    private var placeholder: some View {
        FadingPresence(isShown: viewModel.rows.isEmpty && !viewModel.isAwaitingHistory, animation: .firstPageFade) { emptyState }
    }

    @ViewBuilder private var emptyState: some View {
        if viewModel.historyLoadFailed {
            EmptyStateView.loadFailed(title: AppBranding.Chat.loadFailedTitle,
                                      message: AppBranding.Groups.loadFailedMessage,
                                      actionTitle: AppBranding.Groups.tryAgain) {
                Task { await viewModel.loadHistory() }
            }
        } else {
            EmptyStateView(symbolName: DesignTokens.Symbols.chat,
                           title: AppBranding.Chat.emptyTitle,
                           message: AppBranding.Chat.emptyMessage)
        }
    }
}

private extension View {
    /// The subtitle when the room has one; a conversation's title alone names its two people.
    @ViewBuilder func navigationSubtitle(ifPresent subtitle: String?) -> some View {
        if let subtitle {
            navigationSubtitle(subtitle)
        } else {
            self
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        ChatView(viewModel: dependencies.makeChatViewModel(for: MockGroupFixtures.make(now: .now)[0]),
                 dependencies: dependencies)
    }
}
#endif
