import SwiftUI

/// The caller's own history, pushed from the profile root: the games they joined that have started, their finished
/// tournaments and, once there are any, their finished coach sessions, each section folded to the latest few with
/// "Show more" revealing the next batch and "Show less" folding it back. The game and tournament rows open the
/// details through `EventDestination` and `TournamentDestination`, which the profile sheet's stack registers; the
/// game rows are led by "Ended", or by "Started" while the game may still be going (the history lists a game
/// from its start). A session's row leaves the sheet for the session's page on the Coaches tab.
struct ActivityScreen: View {
    @State private var viewModel: ActivityViewModel

    private typealias Copy = AppBranding.Activity

    init(viewModel: ActivityViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ContentScreen {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
                    content
                }
                .arrivalFade(on: viewModel.phase)
                .padding(.vertical, DesignTokens.Spacing.xl)
                .readableColumn()
            }
        }
        .navigationTitle(Copy.title)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
    }

    /// One wait, or one retry, for all the lists; they fade in together.
    @ViewBuilder private var content: some View {
        switch viewModel.state {
        case .loading:
            LoadingSpace()
                .frame(maxWidth: .infinity)
                .padding(.vertical, DesignTokens.Spacing.lg)
        case .failed:
            loadFailed
        case .loaded:
            games
            tournaments
            ActivitySessionsSection(viewModel: viewModel)
        }
    }

    private var games: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            RowsSection(title: Copy.pastGamesTitle, emptyNote: Copy.noPastGames, items: viewModel.visibleGames) { event in
                NavigationLink(value: EventDestination(id: event.id, name: event.title)) {
                    SharedEventRow(event: event, historyAt: viewModel.moment)
                }
                .buttonStyle(.plain)
                .lilyHoverable()
            }
            ShowMoreControls(hasMore: viewModel.hasMoreGames,
                             canShowLess: viewModel.canShowLessGames,
                             moreIdentifier: AccessibilityIdentifiers.activityMoreGames,
                             lessIdentifier: AccessibilityIdentifiers.activityLessGames,
                             onMore: viewModel.showMoreGames,
                             onLess: viewModel.showLessGames)
        }
    }

    private var tournaments: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            RowsSection(title: Copy.pastTournamentsTitle,
                        emptyNote: Copy.noPastTournaments,
                        items: viewModel.visibleTournaments) {
                SharedTournamentRow(tournament: $0)
            }
            ShowMoreControls(hasMore: viewModel.hasMoreTournaments,
                             canShowLess: viewModel.canShowLessTournaments,
                             moreIdentifier: AccessibilityIdentifiers.activityMoreTournaments,
                             lessIdentifier: AccessibilityIdentifiers.activityLessTournaments,
                             onMore: viewModel.showMoreTournaments,
                             onLess: viewModel.showLessTournaments)
        }
    }

    /// The popup said what went wrong; the screen offers the retry.
    private var loadFailed: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            SectionNote(text: Copy.loadFailedTitle)
            Button(AppBranding.Groups.tryAgain) { Task { await viewModel.load() } }
                .lilyGlassButton(sizing: .fitted, controlSize: .regular, labelColor: .lilyInk)
                .padding(.horizontal, DesignTokens.Layout.screenMargin)
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        ActivityScreen(viewModel: dependencies.makeActivityViewModel())
    }
}
#endif
