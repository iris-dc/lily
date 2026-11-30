import SwiftUI

/// Discover's cards with cursor paging, and the empty state around them, one state cross-fading into the next.
/// Scrolling and pull-to-refresh live here; the screen owns the search field and the toolbar.
struct DiscoverGroupList: View {
    let viewModel: DiscoverGroupsViewModel

    var body: some View {
        states
            .animation(.easeInOut(duration: DesignTokens.Duration.normal),
                       value: [viewModel.isInitialLoad, viewModel.nothingMatched])
    }

    @ViewBuilder private var states: some View {
        if viewModel.isInitialLoad {
            ProgressView()
        } else if viewModel.nothingMatched {
            refreshableScroll { nothingFoundState.readableColumn().containerRelativeFrame(.vertical) }
        } else {
            refreshableScroll { cards }
        }
    }

    /// The next page is asked for when the last card shows; `canLoadMore` keeps one request in flight at a time. One
    /// column on a compact width, as many as fit on a regular one.
    private var cards: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            AdaptiveCardGrid(data: viewModel.groups) { group in
                NavigationLink(value: group) {
                    GroupCard(group: group, distance: viewModel.distanceText(for: group))
                }
                .buttonStyle(.plain)
                .lilyHoverable()
                .accessibilityIdentifier(AccessibilityIdentifiers.groupRow(group.id))
                .onAppear {
                    if group.id == viewModel.groups.last?.id, viewModel.canLoadMore {
                        Task { await viewModel.loadMore() }
                    }
                }
            }
            if viewModel.isLoadingMore {
                ProgressView().padding(DesignTokens.Spacing.lg)
            }
        }
        .padding(.horizontal, DesignTokens.Layout.screenMargin)
        .padding(.bottom, DesignTokens.Spacing.xxl)
    }

    private var nothingFoundState: EmptyStateView {
        EmptyStateView(symbolName: DesignTokens.Symbols.groups,
                       title: AppBranding.Groups.discoverEmptyTitle,
                       message: AppBranding.Groups.discoverEmptyMessage)
    }

    private func refreshableScroll(@ViewBuilder _ content: @escaping () -> some View) -> some View {
        ScrollView { content() }
            .refreshable { await viewModel.search() }
    }
}
