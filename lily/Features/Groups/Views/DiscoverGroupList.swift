import SwiftUI

/// Discover's cards with cursor paging, and the empty state around them, one state cross-fading into the next.
/// Scrolling and pull-to-refresh live here; the screen owns the search field and the toolbar. Where the pages
/// read last showed nothing new and more remain, the list offers to look further itself, since no card will.
struct DiscoverGroupList: View {
    let viewModel: DiscoverGroupsViewModel

    var body: some View {
        states
            .animation(.easeInOut(duration: DesignTokens.Duration.normal),
                       value: [viewModel.isInitialLoad, viewModel.nothingMatched, viewModel.canLookFurther])
    }

    @ViewBuilder private var states: some View {
        if viewModel.isInitialLoad {
            LoadingSpace()
        } else if viewModel.nothingMatched || viewModel.foundNothingSoFar {
            refreshableScroll { nothingFoundState.readableColumn().containerRelativeFrame(.vertical) }
        } else {
            refreshableScroll {
                cards
                if viewModel.canLookFurther { lookFurtherButton }
            }
        }
    }

    /// The next page is asked for when the last card shows and lands under it with no mark in between; `canLoadMore`
    /// keeps one request in flight at a time. One column on a compact width, as many as fit on a regular one.
    private var cards: some View {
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
        .padding(.horizontal, DesignTokens.Layout.screenMargin)
        .padding(.bottom, viewModel.canLookFurther ? 0 : DesignTokens.Spacing.xxl)
    }

    /// Under the cards, where the list would otherwise read as ended.
    private var lookFurtherButton: some View {
        Button(AppBranding.Groups.discoverLookFurther, action: lookFurther)
            .lilyTextButton()
            .accessibilityIdentifier(AccessibilityIdentifiers.groupsLookFurther)
            .padding(.bottom, DesignTokens.Spacing.xxl)
    }

    /// At the list's end nothing matched; short of it the same words stand over the offer to look further.
    private var nothingFoundState: EmptyStateView {
        var state = EmptyStateView(symbolName: DesignTokens.Symbols.groups,
                                   title: AppBranding.Groups.discoverEmptyTitle,
                                   message: AppBranding.Groups.discoverEmptyMessage)
        if viewModel.canLookFurther {
            state.actionTitle = AppBranding.Groups.discoverLookFurther
            state.action = { lookFurther() }
        }
        return state
    }

    private func lookFurther() {
        Task { await viewModel.loadMore() }
    }

    private func refreshableScroll(@ViewBuilder _ content: @escaping () -> some View) -> some View {
        ScrollView { content() }
            .refreshable { await viewModel.search() }
    }
}
