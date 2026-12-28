import SwiftUI

/// Every public tournament open for entries, pushed from the carousel's "See all": the cards nearest first around a
/// position, like the backend's ranked answer, and by start without one, with distances, and a type dropdown in the
/// toolbar. It opens on what the carousel shows, so the push lands on content, and its states cross-fade. Works for
/// guests; a card opens the tournament's detail.
struct DiscoverTournamentsView: View {
    @State private var viewModel: TournamentListViewModel
    /// The screen's bottom safe area: the type panel ends above it.
    @State private var footInset: CGFloat = 0
    private let dependencies: AppDependencies

    private typealias Copy = AppBranding.Tournaments

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        let viewModel = dependencies.makeTournamentListViewModel(scope: .upcoming)
        viewModel.start(from: dependencies.lists.exploreTournaments)
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        ContentScreen {
            content
                .animation(.easeInOut(duration: DesignTokens.Duration.normal), value: viewModel.listState)
        }
        .onGeometryChange(for: CGFloat.self, of: \.safeAreaInsets.bottom) { footInset = $0 }
        .navigationTitle(Copy.discoverTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                TypeFilterButton(typeFilter: $viewModel.typeFilter,
                                 identifier: AccessibilityIdentifiers.tournamentsTypeFilter,
                                 footInset: footInset)
            }
        }
        // Re-runs on a change made elsewhere; the position first, so the one request is ranked by distance.
        .task(id: dependencies.tournamentChanges.version) {
            await viewModel.loadIfStaleNearTheUser()
        }
    }

    @ViewBuilder private var content: some View {
        if viewModel.isInitialLoad {
            LoadingSpace()
        } else if viewModel.visibleTournaments.isEmpty {
            refreshableScroll {
                emptyState.readableColumn().containerRelativeFrame(.vertical)
            }
        } else {
            refreshableScroll {
                TournamentCardList(tournaments: viewModel.visibleTournaments, distance: viewModel.distanceText)
                    .padding(.vertical, DesignTokens.Spacing.md)
                    .padding(.bottom, DesignTokens.Spacing.xxl)
            }
        }
    }

    private var emptyState: EmptyStateView {
        if viewModel.loadFailed {
            EmptyStateView.loadFailed(title: Copy.loadFailedTitle,
                                      message: AppBranding.Events.loadFailedMessage)
        } else if viewModel.typeFilter != nil {
            EmptyStateView(symbolName: DesignTokens.Symbols.tournament,
                           title: AppBranding.Groups.discoverEmptyTitle,
                           message: Copy.discoverEmptyMessage)
        } else {
            EmptyStateView(symbolName: DesignTokens.Symbols.tournament, title: Copy.emptyTitle, message: Copy.emptyMessage)
        }
    }

    private func refreshableScroll(@ViewBuilder _ content: @escaping () -> some View) -> some View {
        ScrollView { content() }
            .refreshable { await viewModel.load() }
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        DiscoverTournamentsView(dependencies: .makeMock())
    }
}
#endif
